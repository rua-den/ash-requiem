extends SceneTree

# Skill tree S1: data validation, applier goldens, profile persistence, Cinder banking, Mastery gating, determinism.
#   godot --headless --path . --script res://tests/playtest/skill_tree_smoke.gd
# Writes only to a throwaway user:// file; the real user://skills.cfg is protected by UserConfig.

const TMP := "user://skill_tree_smoke_profile.cfg"
const WEAPON_PATHS: Dictionary = {
	&"katana": "res://game/weapons/katana/katana.tres",
	&"twin_blades": "res://game/weapons/twin_blades/twin_blades.tres",
	&"gauntlets": "res://game/weapons/gauntlets/gauntlets.tres",
	&"bow": "res://game/weapons/bow/bow.tres",
	&"chain_whip": "res://game/weapons/chain_whip/chain_whip.tres",
}

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _tuning() -> Dictionary:
	var weapons: Dictionary = {}
	for id: StringName in WEAPON_PATHS:
		weapons[id] = load(WEAPON_PATHS[id])
	return {
		&"soul": load("res://game/souls/soul_tuning.tres"),
		&"style": StyleConfig.new(),
		&"chain_issen": load("res://game/player/chain_issen_tuning.tres"),
		&"aerial": load("res://game/combat/aerial/aerial_tuning.tres"),
		&"character": load("res://game/characters/data/warden.tres"),
		&"weapons": weapons,
	}

func _snap(res: Resource) -> Dictionary:
	var out: Dictionary = {}
	for prop in res.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			out[prop["name"]] = var_to_str(res.get(prop["name"]))
	return out

func _snap_all(tuning: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in tuning:
		if key == &"weapons":
			for id: Variant in (tuning[key] as Dictionary):
				out["weapon:%s" % id] = _snap((tuning[key] as Dictionary)[id])
		else:
			out[String(key)] = _snap(tuning[key])
	return out

func _flat(tuning: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in tuning:
		if key == &"weapons":
			for id: Variant in (tuning[key] as Dictionary):
				out["weapon:%s" % id] = (tuning[key] as Dictionary)[id]
		else:
			out[String(key)] = tuning[key]
	return out

func _profile_with(tree: SkillTree, entries: Dictionary) -> SkillProfile:
	var profile := SkillProfile.new()
	for id: Variant in entries:
		profile.unlocked[String(id)] = String(entries[id])
	return profile

## Resource keys (in _flat naming) an effect is allowed to touch.
func _targets(effect: SkillEffect, node: SkillNode, flat: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	match effect.target:
		SkillEffect.Target.GUARD, SkillEffect.Target.ISSEN, SkillEffect.Target.ALL_WEAPONS:
			for k: String in flat:
				if k.begins_with("weapon:"):
					keys.append(k)
		SkillEffect.Target.WEAPON:
			keys.append("weapon:%s" % node.weapon)
		_:
			keys.append(String(effect.target_name()))
	return keys

func _expected(old: Variant, effect: SkillEffect) -> Variant:
	var v := float(old) + effect.value if effect.op == SkillEffect.Op.ADD else float(old) * effect.value
	if effect.value > 0.0 or (effect.op == SkillEffect.Op.MUL and effect.value > 1.0):
		v = minf(v, effect.cap) if v >= float(old) else v
		v = maxf(v, float(old)) if v < float(old) else v
	else:
		v = maxf(v, effect.cap) if v <= float(old) else v
		v = minf(v, float(old)) if v > float(old) else v
	return roundi(v) if typeof(old) == TYPE_INT else v

func _run() -> void:
	var tree := SkillTree.shared()
	var vow_set := VowSet.shared()

	# --- flag and data validation
	_check(SkillRuntime.active(), "normal play uses earned skill progress without opt-in")
	_check(SkillProfile.config_path == "user://skills.cfg", "default profile path")
	var problems := SkillTreeValidator.validate(tree)
	for p in problems:
		print("PROBLEM ", p)
	_check(problems.is_empty(), "tree validates with no problems")
	var vow_problems := SkillTreeValidator.validate_vows(vow_set)
	for p in vow_problems:
		print("VOW PROBLEM ", p)
	_check(vow_problems.is_empty(), "vows validate with no problems")
	_check(tree.nodes.size() == 27, "27 nodes")
	for style in SkillNode.Style.values():
		_check(tree.nodes_of_style(style).size() == 9, "9 nodes in style %d" % style)
	_check(tree.total_cost() == 1290, "tree costs 1290 Cinders in total (3 x 430)")
	_check(vow_set.vows.size() == 5, "5 vows")
	var pending: Array[String] = []
	for node in tree.nodes:
		if node.pending_field:
			pending.append(String(node.id))
	print("PENDING_NODES ", pending)
	for node in tree.nodes:
		if node.tier >= 2 and node.tier <= 4:
			_check(node.has_fork() and node.effects.is_empty(), "%s has a fork" % node.id)
		_check(node.cost == [10, 20, 35, 50, 70, 120][node.tier - 1], "%s tier cost" % node.id)

	# --- validator rejects broken trees
	_expect_rejected("unknown field", "unknown field", func(t: SkillTree) -> void:
		t.find(&"edge_air_appetite").effects[0].field = &"not_a_real_field")
	_expect_rejected("cycle", "cycle", func(t: SkillTree) -> void:
		t.find(&"edge_honed_edge").requires = [&"edge_ruinous_chain"] as Array[StringName])
	_expect_rejected("missing requirement", "missing requirement", func(t: SkillTree) -> void:
		t.find(&"edge_air_appetite").requires = [&"ghost"] as Array[StringName])
	_expect_rejected("damage budget", "damage", func(t: SkillTree) -> void:
		t.find(&"edge_honed_edge").effects[0].value = 0.2)
	_expect_rejected("window budget", "window", func(t: SkillTree) -> void:
		t.find(&"vigil_deflect_echo").effects[0].value = 2.0)
	_expect_rejected("fork equivalence", "fork power", func(t: SkillTree) -> void:
		t.find(&"pyre_richer_souls").fork_b[0].power = 3.0)
	_expect_rejected("missing cap", "cap is not set", func(t: SkillTree) -> void:
		t.find(&"pyre_pressure_reward").effects[0].cap = INF)
	_expect_rejected("tier cost", "cost", func(t: SkillTree) -> void:
		t.find(&"pyre_greater_hold").cost = 40)
	_expect_rejected("mastery rank", "mastery rank", func(t: SkillTree) -> void:
		t.find(&"pyre_greater_hold").mastery_rank_required = 0)
	_expect_rejected("nerf effect", "would nerf", func(t: SkillTree) -> void:
		t.find(&"pyre_open_hand").effects[0].value = -1.0)
	_expect_rejected("nerf effect (lower is better)", "would nerf", func(t: SkillTree) -> void:
		t.find(&"pyre_quicker_rite").fork_a[0].value = 3)
	_expect_rejected("stray target", "not an allowed target", func(t: SkillTree) -> void:
		t.find(&"pyre_pressure_reward").effects[0].target = SkillEffect.Target.AERIAL
		t.find(&"pyre_pressure_reward").effects[0].field = &"max_air_hits")
	var easy := vow_set.duplicate(true) as VowSet
	easy.vows[2].effects[0].value = 2.0
	_check(_has(SkillTreeValidator.validate_vows(easy), "easier"), "validator rejects an easier Vow")
	var rich := vow_set.duplicate(true) as VowSet
	rich.vows[0].cinder_step = 0.9
	_check(_has(SkillTreeValidator.validate_vows(rich), "cinder_step"), "validator rejects an oversized Vow step")

	# --- applier goldens: each node alone changes exactly its field by exactly its value
	var base := _tuning()
	var base_snap := _snap_all(base)
	var golden_effects := 0
	for node in tree.nodes:
		var variants: Array = [&"a", &"b"] if node.has_fork() else [&""]
		for fork: StringName in variants:
			var profile := _profile_with(tree, {node.id: fork})
			var out := SkillApplier.apply(profile, [], base)
			var out_flat := _flat(out)
			var before_flat := _flat(base)
			var after_snap := _snap_all(out)
			var expected_change: Dictionary = {}
			for effect in node.effects_for(fork):
				if effect.pending_field:
					continue
				golden_effects += 1
				var hit := false
				for key in _targets(effect, node, out_flat):
					var old: Variant = before_flat[key].get(effect.field)
					var now: Variant = out_flat[key].get(effect.field)
					if effect.index >= 0:
						old = old[effect.index]
						now = now[effect.index]
					var want: Variant = _expected(old, effect)
					_check(is_equal_approx(float(now), float(want)), "%s/%s %s.%s = %s expected %s" % [node.id, fork, key, effect.field, now, want])
					if not is_equal_approx(float(old), float(now)):
						hit = true
					expected_change["%s|%s" % [key, effect.field]] = true
				_check(hit, "%s/%s changes %s on at least one resource" % [node.id, fork, effect.field])
			for key: String in after_snap:
				for field: String in after_snap[key]:
					if after_snap[key][field] != base_snap[key][field]:
						_check(expected_change.has("%s|%s" % [key, field]), "%s/%s changed unexpected %s.%s" % [node.id, fork, key, field])
	_check(golden_effects >= 25, "golden tests covered %d real effects" % golden_effects)
	# pending nodes change nothing at all
	for node in tree.nodes:
		if node.pending_field and not node.has_fork() and node.effects[0].pending_field:
			var out := SkillApplier.apply(_profile_with(tree, {node.id: &""}), [], base)
			_check(_snap_all(out) == base_snap, "%s (pending) changes nothing" % node.id)

	# --- inputs are never mutated, outputs are copies
	var untouched := _snap_all(base)
	var maxed := _profile_with(tree, _all_nodes(tree, &"a"))
	var out_a := SkillApplier.apply(maxed, vow_set.vows, base)
	_check(_snap_all(base) == untouched, "apply does not mutate the input resources")
	_check(_snap_all(_tuning()) == untouched, "on-disk resources are unchanged")
	_check(out_a[&"soul"] != base[&"soul"] and out_a[&"character"] != base[&"character"], "outputs are duplicates")
	var shared_soul: AshSoulTuning = load("res://game/souls/soul_tuning.tres")
	_check(shared_soul.heal_per_value == 6.0 and shared_soul.lifetime_ticks == 480, "shared soul tuning keeps its authored values")

	# --- all three styles maxed stay inside the budgets (both fork choices)
	for fork_choice: StringName in [&"a", &"b"]:
		var m := SkillApplier.apply(_profile_with(tree, _all_nodes(tree, fork_choice)), [], base)
		var ch: CharacterDef = m[&"character"]
		var ch0: CharacterDef = base[&"character"]
		_check(ch.damage_mult - ch0.damage_mult <= 0.30 + 0.000001, "maxed %s: damage budget" % fork_choice)
		_check(ch.max_health - ch0.max_health <= 8.0, "maxed %s: health budget" % fork_choice)
		var window := 0.0
		for id: StringName in WEAPON_PATHS:
			var w: WeaponDef = (m[&"weapons"] as Dictionary)[id]
			var w0: WeaponDef = (base[&"weapons"] as Dictionary)[id]
			window = maxf(window, float(w.perfect_guard_ticks - w0.perfect_guard_ticks))
		window += float(ch.dodge_invuln_ticks - ch0.dodge_invuln_ticks)
		window += float((m[&"chain_issen"] as AshChainIssenTuning).window_ticks - (base[&"chain_issen"] as AshChainIssenTuning).window_ticks)
		_check(window <= 2.0, "maxed %s: window budget (%s ticks)" % [fork_choice, window])
		_check((m[&"aerial"] as AshAerialTuning).player_max_air_actions - (base[&"aerial"] as AshAerialTuning).player_max_air_actions <= 1, "maxed %s: air budget" % fork_choice)

	# --- vows
	_check(vow_set.pick([&"no_mercy", &"no_mercy", &"fading_souls", &"hard_guard", &"early_elite", &"ghost"]).size() == 3, "at most 3 distinct known vows per run")
	var all_vows := vow_set.pick([&"hastened_dead", &"fading_souls", &"no_mercy"])
	_check(is_equal_approx(vow_set.multiplier(all_vows), 1.35), "vow multiplier is the sum of flat steps")
	_check(vow_set.multiplier(vow_set.vows) <= 1.5, "vow multiplier capped at x1.5")
	var three := vow_set.pick([&"fading_souls", &"no_mercy", &"hard_guard"])
	var v_out := SkillApplier.apply(SkillProfile.new(), three, base)
	_check((SkillApplier.apply(SkillProfile.new(), vow_set.vows, base)[&"soul"] as AshSoulTuning).heal_per_value == 6.0, "applier ignores vows beyond 3 (id order cut)")
	_check((v_out[&"soul"] as AshSoulTuning).heal_per_value == 0.0 and (v_out[&"soul"] as AshSoulTuning).lifetime_ticks == 320, "vows apply tuning effects (no heal, faster fade)")
	_check(is_equal_approx(float((v_out[&"weapons"] as Dictionary)[&"chain_whip"].guard_chip), 0.525), "Hard Guard raises guard chip")
	var rules := SkillApplier.vow_rules(vow_set.vows)  # raw merge, not limited to 3
	_check(rules.get(&"enemy_speed_mult") == 1.15 and rules.get(&"first_elite_wave") == 1.0, "vow rules merged")

	# --- Cinder banking
	_check(CinderBanking.bank(40, true, "B")["total"] == 120, "win, rank B: base x3")
	_check(CinderBanking.bank(40, true, "S")["total"] == 150, "win, rank S x1.25")
	_check(CinderBanking.bank(40, true, "A")["total"] == 132, "win, rank A x1.1")
	_check(CinderBanking.bank(40, false, "B")["total"] == 60, "loss banks 50%")
	_check(CinderBanking.bank(40, true, "B", 1.35)["total"] == 162, "vow multiplier applies")
	_check(CinderBanking.bank(40, true, "B", 9.0)["total"] == 180, "vow multiplier clamps at x1.5")
	_check(CinderBanking.bank(30, true, "A")["total"] == 99, "no float drift (30 x3 x1.1)")
	_check(CinderBanking.bank(-5, true, "S")["total"] == 0, "negative base banks nothing")
	_check(CinderBanking.bank(5000, true, "S")["total"] == CinderBanking.RUN_CAP, "per-run cap")
	var income_off := CinderBanking.bank(37, true, "A", 1.2)
	var with_tree := SkillApplier.apply(maxed, vow_set.vows, base)
	var income_on := CinderBanking.bank(37, true, "A", 1.2)
	_check(income_off == income_on and (with_tree[&"soul"] as AshSoulTuning).grunt_value == (base[&"soul"] as AshSoulTuning).grunt_value, "Cinder income and base soul value are identical with and without the tree")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	SkillRuntime.profile = maxed
	_check(SkillRuntime.soul_tuning(base[&"soul"]) == base[&"soul"], "Training returns the inputs untouched")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkillRuntime.profile = null

	# --- profile: mastery gating, unlocking, respec, presets
	var profile := SkillProfile.new()
	profile.cinders = 2000
	_check(profile.unlock(&"edge_variety_edge", &"a", tree) != "", "cannot skip prerequisites")
	for step: Array in [[&"edge_honed_edge", &""], [&"edge_opener_haste", &"a"], [&"edge_steady_draw", &"b"], [&"edge_twin_cadence", &"a"], [&"edge_launcher_reach", &"b"]]:
		_check(profile.unlock(step[0], step[1], tree) == "", "unlock %s" % step[0])
	_check(profile.cinders == 2000 - 10 - 20 - 20 - 35 - 35, "cinders are spent")
	_check(profile.unlock(&"edge_variety_edge", &"a", tree) == "needs edge mastery rank 1", "tier 4 needs mastery rank 1")
	_check(profile.add_mastery_xp(SkillNode.Style.EDGE, 99, tree) == 0, "99 xp is still rank 0")
	_check(profile.unlock(&"edge_variety_edge", &"a", tree) != "", "rank 0 still blocked")
	_check(profile.add_mastery_xp(SkillNode.Style.EDGE, 1, tree) == 1, "100 xp reaches rank 1")
	_check(profile.unlock(&"edge_variety_edge", &"", tree) == "choose fork a or b", "forked node needs a fork choice")
	_check(profile.unlock(&"edge_variety_edge", &"a", tree) == "", "tier 4 opens at rank 1")
	_check(profile.mastery_rank(SkillNode.Style.VIGIL, tree) == 0, "mastery is per style")
	_check(profile.unlock(&"edge_air_appetite", &"", tree) == "needs edge mastery rank 2", "tier 5 needs rank 2")
	profile.add_mastery_xp(SkillNode.Style.EDGE, 99999, tree)
	_check(profile.mastery_rank(SkillNode.Style.EDGE, tree) == 3 and int(profile.mastery_xp["edge"]) == 750, "mastery caps at rank 3")
	_check(profile.unlock(&"edge_air_appetite", &"", tree) == "", "tier 5 opens at rank 2+")
	_check(profile.unlock(&"edge_air_appetite", &"", tree) == "already owned", "no double buy")
	_check(profile.set_fork(&"edge_variety_edge", &"b", tree) == "" and profile.fork_of(&"edge_variety_edge") == &"b", "fork switch is free")
	var spent := profile.cinders
	_check(profile.save_preset(&"warden", 0) and not profile.save_preset(&"warden", 3), "preset slots 0..2")
	var back := profile.respec_value(tree)
	var full := 0
	var share := 0
	for id: String in profile.unlocked:
		var cost := tree.find(StringName(id)).cost
		full += cost
		share += cost * 7 / 10
	profile.respec(tree)
	_check(back == share and back < full and profile.unlocked.is_empty() and profile.cinders == spent + share, "respec refunds 70%, floored per node")
	_check(int(profile.mastery_xp["edge"]) == 750, "respec keeps mastery")
	var skipped := profile.load_preset(&"warden", 0, tree)
	_check(skipped.is_empty() and profile.cinders == spent + share - full and profile.fork_of(&"edge_variety_edge") == &"b", "preset restores the build at full price")

	# --- persistence at a settable, throwaway path
	var saved_path := SkillProfile.config_path
	SkillProfile.config_path = TMP
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	_check(profile.save() == OK, "save to throwaway path")
	var loaded := SkillProfile.load_profile()
	_check(loaded.cinders == profile.cinders and loaded.unlocked == profile.unlocked and loaded.mastery_xp == profile.mastery_xp and loaded.presets == profile.presets, "profile round trip")
	_check(SkillApplier.apply(loaded, [], base)[&"style"].variety_cap == SkillApplier.apply(profile, [], base)[&"style"].variety_cap, "loaded profile applies identically")
	var bad_texts: Array[String] = [
		"this is not a config file ][ ===",
		"[skills]\nversion=99\ncinders=5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=1\ncinders=\"lots\"\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=1\ncinders=5\nunlocked=[1,2]\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=1\ncinders=5\nunlocked={ \"edge_honed_edge\": 3 }\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=1\ncinders=-5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=\"1\"\ncinders=5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=[1]\ncinders=5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion={}\ncinders=5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=true\ncinders=5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\ncinders=5\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=1\nunlocked={}\nmastery_xp={}\npresets={}\n",
		"[skills]\nversion=1\ncinders=5\nunlocked={}\nmastery_xp={ \"edge\": \"9\" }\npresets={}\n",
		"",
	]
	for text in bad_texts:
		var f := FileAccess.open(TMP, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		var empty := SkillProfile.load_profile()
		_check(empty != null and empty.cinders == 0 and empty.unlocked.is_empty() and empty.mastery_xp.is_empty() and empty.presets.is_empty(), "corrupt file loads empty: %s" % text.substr(0, 28).replace("\n", " "))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	_check(SkillProfile.load_profile().cinders == 0, "missing file loads empty")
	var cheat := FileAccess.open(TMP, FileAccess.WRITE)
	cheat.store_string("[skills]\nversion=1\ncinders=5\nunlocked={ \"pyre_pyre_ledger\": \"\", \"ghost\": \"\" }\nmastery_xp={}\npresets={}\n")
	cheat.close()
	_check(SkillProfile.load_profile().unlocked.is_empty(), "hand-edited unreachable nodes are dropped on load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	# --- a malformed preset is dropped alone; the rest of the profile survives
	var good := "{ \"edge_honed_edge\": \"\" }"
	var kept := "\"nokori\": { \"1\": %s }" % good
	# [presets text, expected presets after load]
	var sound := {"nokori": {"1": {"edge_honed_edge": ""}}}
	var both := {"nokori": {"1": {"edge_honed_edge": ""}}, "warden": {"1": {"edge_honed_edge": ""}}}
	var cases: Array = [
		["3", {}],
		["[1]", {}],
		["{ \"warden\": 3, %s }" % kept, sound],
		["{ 7: { \"0\": %s }, %s }" % [good, kept], sound],
		["{ \"warden\": { \"0\": [1], \"1\": %s }, %s }" % [good, kept], both],
		["{ \"warden\": { \"0\": { \"edge_honed_edge\": 3 }, \"1\": %s }, %s }" % [good, kept], both],
		["{ \"warden\": { \"0\": { 3: \"\" }, \"1\": %s }, %s }" % [good, kept], both],
		["{ \"warden\": { 0: %s, \"1\": %s }, %s }" % [good, good, kept], both],
	]
	for i in cases.size():
		var text := "[skills]\nversion=1\ncinders=5\nunlocked=%s\nmastery_xp={ \"edge\": 120 }\npresets=%s\n" % [good, cases[i][0]]
		var backup := TMP + ".bak"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup))
		var file := FileAccess.open(TMP, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var partial := SkillProfile.load_profile()
		_check(partial.cinders == 5 and partial.unlocked == {"edge_honed_edge": ""} and partial.mastery_xp == {"edge": 120},
			"bad preset %d keeps Cinders, unlocks and Mastery" % i)
		_check(partial.presets == cases[i][1], "bad preset %d drops only the bad entry: %s" % [i, str(partial.presets)])
		partial.respec(tree)
		for character: StringName in [&"warden", &"nokori"]:
			for slot in SkillProfile.PRESET_SLOTS:
				partial.load_preset(character, slot, tree)
		_check(partial.save() == OK and FileAccess.get_file_as_string(backup) == text, "bad preset %d file is kept before the save drops it" % i)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup))
		_check(partial.save() == OK and not FileAccess.file_exists(backup), "bad preset %d: the cleaned file needs no backup" % i)

	# --- a damaged file is copied aside before a save replaces it
	var backups: Array[String] = [TMP + ".bak", TMP + ".bak2", TMP + ".bak3"]
	for path: String in [TMP] + backups:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(profile.save() == OK and profile.save() == OK and not FileAccess.file_exists(backups[0]), "saving over a good file makes no backup")
	var damaged: Array[String] = ["not a config ][", "[skills]\nversion=99\ncinders=5\n"]
	for i in damaged.size():
		var broken := FileAccess.open(TMP, FileAccess.WRITE)
		broken.store_string(damaged[i])
		broken.close()
		_check(profile.save() == OK and SkillProfile.load_profile().cinders == profile.cinders, "save replaces damaged file %d" % i)
		_check(FileAccess.get_file_as_string(backups[i]) == damaged[i], "damaged file %d is kept beside it" % i)
	_check(FileAccess.get_file_as_string(backups[0]) == damaged[0] and not FileAccess.file_exists(backups[2]), "earlier backup is not overwritten")
	for path: String in [TMP] + backups:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	SkillProfile.config_path = saved_path
	# the real file is guarded in test mode
	var blocked_before := UserConfig.blocked_count
	_check(profile.save("user://skills.cfg") == ERR_UNAUTHORIZED and UserConfig.blocked_count == blocked_before + 1, "UserConfig refuses the real skills.cfg in test mode")

	# --- determinism
	var snapshot_1 := _snap_all(SkillApplier.apply(maxed, vow_set.vows, _tuning()))
	var snapshot_2 := _snap_all(SkillApplier.apply(maxed, vow_set.vows, _tuning()))
	_check(snapshot_1 == snapshot_2, "same inputs give identical outputs")
	var reversed := SkillProfile.new()
	var keys: Array = maxed.unlocked.keys()
	keys.reverse()
	for k in keys:
		reversed.unlocked[k] = maxed.unlocked[k]
	_check(_snap_all(SkillApplier.apply(reversed, vow_set.vows, _tuning())) == snapshot_1, "result does not depend on insertion order")
	var rev_vows := vow_set.vows.duplicate()
	rev_vows.reverse()
	_check(_snap_all(SkillApplier.apply(maxed, rev_vows, _tuning())) == snapshot_1, "result does not depend on vow order")
	_check(_snap_all(SkillApplier.apply(SkillProfile.new(), [], base)) == base_snap, "empty profile leaves tuning identical")

	await _check_unpended_fields(tree)

	print("SKILL_TREE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _all_nodes(tree: SkillTree, fork: StringName) -> Dictionary:
	var out: Dictionary = {}
	for node in tree.nodes:
		out[node.id] = fork if node.has_fork() else &""
	return out

func _has(problems: Array[String], needle: String) -> bool:
	for p in problems:
		if p.contains(needle):
			return true
	return false

func _expect_rejected(label: String, needle: String, mutate: Callable) -> void:
	var copy := SkillTree.shared().duplicate(true) as SkillTree
	mutate.call(copy)
	var found := SkillTreeValidator.validate(copy)
	_check(_has(found, needle), "validator rejects: %s (%s)" % [label, str(found.slice(0, 2))])

## Nodes whose tuning field was added after S1: field exists, default equals the old behaviour, read site works.
const STILL_PENDING: Array[String] = []

func _check_unpended_fields(tree: SkillTree) -> void:
	var still: Array[String] = []
	for node in tree.nodes:
		if node.pending_field:
			still.append(String(node.id))
	still.sort()
	_check(still == STILL_PENDING, "only %s stay pending, got %s" % [STILL_PENDING, still])
	var pending_effects := 0
	for node in tree.nodes:
		for variant in node.all_variants():
			for effect: SkillEffect in variant:
				pending_effects += 1 if effect.pending_field else 0
	_check(pending_effects == 0, "no pending effects remain")

	# defaults equal the pre-change behaviour (the tree is disabled, so nothing may move)
	var character := load("res://game/characters/data/warden.tres") as CharacterDef
	_check(character.post_hit_invuln_ticks == 24 and character.last_stand_heal == 0.0, "character defaults: post-hit invuln 24 ticks, Last Stand off")
	for def in CharacterRegistry.all():
		_check(def.post_hit_invuln_ticks == 24 and def.last_stand_heal == 0.0, "%s keeps the old post-hit invulnerability" % def.id)
	for id: StringName in WEAPON_PATHS:
		var w := load(WEAPON_PATHS[id]) as WeaponDef
		_check(is_equal_approx(w.issen_slowmo_seconds, 0.25) and w.issen_slowmo_lead_ticks == 0 and w.elite_true_issen_posture == 0.0, "%s Issen defaults (0.25 s slow-mo, no lead, no elite bonus)" % id)
		_check(w.first_light_startup_ticks == 0 and w.first_light_recovery_ticks == 0 and w.third_light_startup_ticks == 0 and w.launcher_startup_ticks == 0 and w.third_light_reach_m == 0.0 and w.launcher_arc_m == 0.0, "%s action offsets default to zero" % id)
		_check(WeaponActionTuning.is_neutral(w), "%s is neutral for WeaponActionTuning" % id)
	var soul := AshSoulTuning.new()
	_check(soul.chain_pull_soul_lifetime_ticks == 0 and soul.issen_kill_soul_heal == 0.0, "soul defaults: no chain-pull lifetime, no Ledger heal")
	var style := StyleConfig.new()
	_check(style.route_style_bonus == 0.0 and style.weapon_switch_counts_as_move == 0.0, "style defaults: route bonus and weapon rhythm off")

	# each un-pended node, taken alone, moves exactly the new field to its new value on the right resource
	var base := _tuning()
	var expect: Dictionary = {
		&"edge_opener_haste": [&"a", "weapon:katana", &"first_light_startup_ticks", -1],
		&"edge_twin_cadence": [&"b", "weapon:twin_blades", &"third_light_startup_ticks", -1],
		&"edge_launcher_reach": [&"a", "weapon:katana", &"launcher_arc_m", 0.2],
		&"edge_ruinous_chain": [&"", "style", &"route_style_bonus", 30.0],
		&"pyre_open_hand": [&"", "soul", &"soul_flight_speed", 12.5],
		&"pyre_greater_hold": [&"a", "soul", &"max_heal_per_absorb", 17.0],
		&"vigil_ember_skin": [&"a", "character", &"post_hit_invuln_ticks", 26],
		&"vigil_longer_breath": [&"a", "weapon:katana", &"issen_slowmo_seconds", 0.35],
		&"vigil_last_stand": [&"", "character", &"last_stand_heal", 5.0],
		&"vigil_unbroken_vow": [&"", "weapon:katana", &"elite_true_issen_posture", 1.0],
		&"pyre_grave_harvest": [&"a", "soul", &"chain_pull_soul_lifetime_ticks", 60],
		&"pyre_weapon_rhythm": [&"", "style", &"weapon_switch_counts_as_move", 1.0],
		&"pyre_pyre_ledger": [&"", "soul", &"issen_kill_soul_heal", 3.0],
	}
	for id: StringName in expect:
		var row: Array = expect[id]
		var out := _flat(SkillApplier.apply(_profile_with(tree, {id: row[0]}), [], base))
		_check(is_equal_approx(float(out[row[1]].get(row[2])), float(row[3])), "%s sets %s.%s to %s" % [id, row[1], row[2], row[3]])
	# M1.5 option 1 + 2: each capstone carries +0.02 and each tier 5 node +0.03 damage; the tree spends 0.28 of the 0.30 budget
	var damage_total := 0.0
	for node in tree.nodes:
		var node_damage := 0.0
		for variant: Array in node.all_variants():
			var variant_damage := 0.0
			for effect: SkillEffect in variant:
				if effect.limit_key() == "character.damage_mult" and not effect.pending_field:
					variant_damage += absf(effect.signed_delta())
			node_damage = maxf(node_damage, variant_damage)
		damage_total += node_damage
	_check(is_equal_approx(damage_total, 0.28) and damage_total <= tree.damage_budget, "worst-case damage budget used is 0.28 of 0.30 (got %s)" % damage_total)
	for id: StringName in [&"edge_ruinous_chain", &"vigil_unbroken_vow", &"pyre_pyre_ledger"]:
		var applied := SkillApplier.apply(_profile_with(tree, {id: &""}), [], base)
		var gained := (applied[&"character"] as CharacterDef).damage_mult - (base[&"character"] as CharacterDef).damage_mult
		_check(is_equal_approx(gained, 0.02), "%s adds +0.02 damage_mult" % id)
		_check(tree.find(id).description.ends_with("Damage +2%."), "%s description states the damage" % id)
	for id: StringName in [&"edge_air_appetite", &"edge_charged_fist", &"vigil_deflect_echo", &"vigil_last_stand", &"pyre_weapon_rhythm", &"pyre_pressure_reward"]:
		var applied5 := SkillApplier.apply(_profile_with(tree, {id: &""}), [], base)
		var gained5 := (applied5[&"character"] as CharacterDef).damage_mult - (base[&"character"] as CharacterDef).damage_mult
		_check(is_equal_approx(gained5, 0.03), "%s adds +0.03 damage_mult" % id)
		_check(tree.find(id).description.ends_with("Damage +3%."), "%s description states the damage" % id)
	var twin := SkillApplier.apply(_profile_with(tree, {&"edge_twin_cadence": &"a"}), [], base)
	_check(is_equal_approx(((twin[&"weapons"] as Dictionary)[&"twin_blades"] as WeaponDef).third_light_reach_m, 0.1), "Twin Cadence A adds 0.1 m reach")
	var all_light := _flat(SkillApplier.apply(_profile_with(tree, {&"edge_opener_haste": &"b"}), [], base))
	var recovery_hits := 0
	for k: String in all_light:
		if k.begins_with("weapon:") and all_light[k].first_light_recovery_ticks == -1:
			recovery_hits += 1
	_check(recovery_hits == WEAPON_PATHS.size(), "Opener Haste B reaches every weapon (%d)" % recovery_hits)

	# WeaponActionTuning: identity while neutral, never mutates the shared actions, keeps actions valid
	var katana := load(WEAPON_PATHS[&"katana"]) as WeaponDef
	var authored: Array[CombatAction] = AshAerialMoveset.augment(katana.actions, katana.animation_library, katana.opener_id, katana.neutral_heavy_id)
	_check(WeaponActionTuning.apply(katana, authored) == authored, "neutral WeaponDef returns the very same action array")
	var tuned_def := katana.duplicate() as WeaponDef
	tuned_def.first_light_startup_ticks = -1
	tuned_def.first_light_recovery_ticks = -1
	tuned_def.third_light_startup_ticks = -2
	tuned_def.third_light_reach_m = 0.1
	tuned_def.launcher_startup_ticks = -2
	tuned_def.launcher_arc_m = 0.2
	var tuned := WeaponActionTuning.apply(tuned_def, authored)
	var by_old := _by_id(authored)
	var by_new := _by_id(tuned)
	var opener_old: CombatAction = by_old[katana.opener_id]
	var opener_new: CombatAction = by_new[katana.opener_id]
	_check(is_equal_approx(opener_new.startup_seconds, opener_old.startup_seconds - 1.0 / 60.0), "first light starts 1 tick sooner")
	_check(is_equal_approx(opener_new.recovery_seconds, opener_old.recovery_seconds - 1.0 / 60.0), "first light recovers 1 tick sooner")
	_check(is_equal_approx(opener_new.hit_windows[0].x, opener_old.hit_windows[0].x - 1.0 / 60.0), "hit window moves with the startup")
	_check(is_equal_approx(opener_new.active_seconds, opener_old.active_seconds), "active time is untouched")
	var third_id: StringName = katana.light_chain[2]
	_check(is_equal_approx((by_new[third_id] as CombatAction).arc_max_distance, (by_old[third_id] as CombatAction).arc_max_distance + 0.1), "third light reach +0.1 m")
	_check(is_equal_approx((by_new[third_id] as CombatAction).startup_seconds, maxf((by_old[third_id] as CombatAction).startup_seconds - 2.0 / 60.0, 0.0)), "third light starts 2 ticks sooner")
	_check(is_equal_approx((by_new[&"launcher"] as CombatAction).arc_max_distance, (by_old[&"launcher"] as CombatAction).arc_max_distance + 0.2), "launcher arc +0.2 m")
	_check(is_equal_approx((by_new[&"launcher"] as CombatAction).startup_seconds, (by_old[&"launcher"] as CombatAction).startup_seconds - 2.0 / 60.0), "launcher starts 2 ticks sooner")
	_check(is_equal_approx(opener_old.startup_seconds, (load("res://game/combat/moveset/light_opener.tres") as CombatAction).startup_seconds), "shared action resources are not mutated")
	var action_errors := CombatActionValidator.new().validate(tuned, katana.animation_library)
	_check(action_errors.is_empty(), "tuned katana actions still validate %s" % str(action_errors.slice(0, 2)))
	var floored := katana.duplicate() as WeaponDef
	floored.launcher_startup_ticks = -600
	_check(((WeaponActionTuning.apply(floored, authored) as Array[CombatAction]).filter(func(a: CombatAction) -> bool: return a.action_id == &"launcher")[0] as CombatAction).startup_seconds == 0.0, "startup never goes below zero")

	# Style rules: identical scoring with the defaults; each rule works once enabled
	var plain := StyleMeter.new(StyleConfig.new())
	var ruled_config := StyleConfig.new()
	ruled_config.route_style_bonus = 25.0
	ruled_config.weapon_switch_counts_as_move = 1.0
	var ruled := StyleMeter.new(ruled_config)
	for move: StringName in [&"light_opener_hit", &"air_light_1_hit", &"slam_hit"]:
		plain.advance(6)
		ruled.advance(6)
		plain.record(&"hit", move, &"t")
		ruled.record(&"hit", move, &"t")
	_check(is_equal_approx(ruled.points - plain.points, 25.0), "route bonus pays once for ground + air + slam (%s)" % (ruled.points - plain.points))
	plain.record(&"hit", &"light_follow_hit", &"u")
	ruled.record(&"hit", &"light_follow_hit", &"u")
	_check(is_equal_approx(ruled.points - plain.points, 25.0), "route bonus does not pay twice in one combo")
	var untouched_a := StyleMeter.new(StyleConfig.new())
	var untouched_b := StyleMeter.new(StyleConfig.new())
	for move: StringName in [&"light_opener_hit", &"air_light_1_hit", &"slam_hit", &"light_opener_hit"]:
		untouched_a.record(&"hit", move, &"t")
		untouched_b.record(&"hit", move, &"t")
		untouched_b.note_weapon_switch(&"katana")
	_check(untouched_a.snapshot() == untouched_b.snapshot() and untouched_a.points == untouched_b.points, "weapon switch hook does nothing while the rule is off")
	var rhythm := StyleMeter.new(ruled_config)
	rhythm.record(&"hit", &"light_opener_hit", &"t")
	var before := rhythm.record(&"hit", &"light_opener_hit", &"t")["variety"] as float
	rhythm.note_weapon_switch(&"twin_blades")
	var after := rhythm.record(&"hit", &"light_opener_hit", &"t")["variety"] as float
	_check(after > before, "weapon switch adds a distinct move to variety (%s -> %s)" % [before, after])

	# Souls: lifetime bonus and the once-per-wave Issen-kill heal; unchanged with the defaults
	var rules := AshSoulRules.new(AshSoulTuning.new())
	var plain_id := rules.spawn(Vector3.ZERO, 1, 0)
	var bonus_id := rules.spawn(Vector3.ZERO, 1, 0, 60, false)
	var lifetime := rules.tuning.lifetime_ticks
	_check(int(rules.souls[0]["expire_tick"]) == lifetime and int(rules.souls[1]["expire_tick"]) == lifetime + 60 and plain_id != bonus_id, "soul lifetime bonus is added only when given")
	var ledger_tuning := AshSoulTuning.new()
	ledger_tuning.issen_kill_soul_heal = 3.0
	var ledger := AshSoulRules.new(ledger_tuning)
	var heals: Array[float] = []
	for round_index in 3:
		ledger.spawn(Vector3.ZERO, 1, 0, 0, true)
		ledger.spawn(Vector3.ZERO, 1, 0, 0, round_index == 0)
		ledger.step(10, Vector3.ZERO, true, true, true)
		ledger.step(10 + ledger_tuning.absorb_startup_ticks, Vector3.ZERO, false, false, true)
		var result := ledger.step(10 + ledger_tuning.absorb_startup_ticks + 40, Vector3.ZERO, false, false, true)
		heals.append(float(result["heal"]))
		if round_index == 1:
			ledger.begin_wave()
	_check(is_equal_approx(heals[0], 15.0) and is_equal_approx(heals[1], 12.0) and is_equal_approx(heals[2], 15.0), "Ledger heal pays once per wave (%s)" % str(heals))
	var off := AshSoulRules.new(AshSoulTuning.new())
	off.spawn(Vector3.ZERO, 1, 0, 0, true)
	off.step(10, Vector3.ZERO, true, true, true)
	off.step(10 + off.tuning.absorb_startup_ticks, Vector3.ZERO, false, false, true)
	var off_result := off.step(10 + off.tuning.absorb_startup_ticks + 40, Vector3.ZERO, false, false, true)
	_check(is_equal_approx(float(off_result["heal"]), 6.0), "no Ledger bonus while the field is 0")

	# Player read sites: post-hit invulnerability and Last Stand
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var scene := load("res://game/player/player_combat.tscn") as PackedScene
	var player := scene.instantiate()
	root.add_child(player)
	await physics_frame
	var hero := character.duplicate() as CharacterDef
	player.apply_character_stats(hero)
	_check(player.post_hit_invuln_ticks == 24, "player reads the 24-tick default from the CharacterDef")
	player.receive_enemy_attack({"damage": 1.0})
	_check(player._invuln_left == player.HITSTUN_TICKS + 24, "post-hit invulnerability is hitstun + 24 ticks by default")
	hero.post_hit_invuln_ticks = 26
	player.apply_character_stats(hero)
	player._invuln_left = 0
	player.receive_enemy_attack({"damage": 1.0})
	_check(player._invuln_left == player.HITSTUN_TICKS + 26, "post-hit invulnerability follows the CharacterDef field")
	player.health = 10.0
	player._try_last_stand()
	_check(player.health == 10.0, "Last Stand is off while last_stand_heal is 0")
	player.last_stand_heal = 5.0
	player.health = 60.0
	player._try_last_stand()
	_check(player.health == 60.0, "Last Stand needs health below 25%")
	player.health = 10.0
	player._try_last_stand()
	_check(player.health == 15.0, "Last Stand heals once when low")
	player._try_last_stand()
	_check(player.health == 15.0, "Last Stand does not heal twice in a wave")
	player.begin_wave()
	player._try_last_stand()
	_check(player.health == 20.0, "a new wave re-arms Last Stand")
	player.queue_free()
	await process_frame

func _by_id(actions: Array[CombatAction]) -> Dictionary:
	var out: Dictionary = {}
	for action in actions:
		out[action.action_id] = action
	return out
