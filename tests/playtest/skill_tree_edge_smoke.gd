extends SceneTree

# Skill tree S4 (Edge): every Edge node and Temper fork changes exactly its own field by exactly its value through
# SkillRuntime, flag OFF and Training leave every resource untouched, Mastery gates tiers 4 to 6, pending effects stay
# excluded, the player reads the aerial budget / weapon offsets / charge thresholds, and the replay regression holds
# (empty profile = tree off, a fixed max profile replays identically twice) plus the balance smokes pass with a max profile.
#   godot --headless --path . --script res://tests/playtest/skill_tree_edge_smoke.gd

const TRACE_SCRIPT := "res://tests/playtest/support/replay_trace_run.gd"
## Balance smokes re-run with every node owned (ASH_SKILL_TREE_MAX): fork A everywhere, then fork B.
const GUARD_A: Array[String] = ["aerial", "issen", "chain_issen", "souls", "style"]
const GUARD_B: Array[String] = ["aerial", "souls", "style", "weapon"]
const WEAPON_IDS: Array[StringName] = [&"katana", &"twin_blades", &"gauntlets", &"bow", &"chain_whip"]

var _fails := 0
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_fails += 1
		print("SKILL_TREE_EDGE_SMOKE FAIL ", label)

func _profile(id: StringName, fork: StringName = &"") -> SkillProfile:
	var profile := SkillProfile.new()
	profile.unlocked[String(id)] = String(fork)
	return profile

## Names of the script variables whose value differs between two resources.
func _changed(a: Resource, b: Resource) -> Array[String]:
	var out: Array[String] = []
	for prop in a.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and a.get(prop["name"]) != b.get(prop["name"]):
			out.append(String(prop["name"]))
	return out

func _by_kind(kind: String, base: Resource) -> Resource:
	match kind:
		"character":
			return SkillRuntime.character_def(base as CharacterDef)
		"weapon":
			return SkillRuntime.weapon_def(base as WeaponDef)
		"style":
			return SkillRuntime.style_config(base as StyleConfig)
		_:
			return SkillRuntime.aerial_tuning(base as AshAerialTuning)

func _run() -> void:
	IsolatedUserConfig.begin("skill_tree_edge_smoke")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var tree := SkillTree.shared()
	var warden := load("res://game/characters/data/warden.tres") as CharacterDef
	var katana := WeaponRegistry.get_def(&"katana")
	var twin := WeaponRegistry.get_def(&"twin_blades")
	var gauntlets := WeaponRegistry.get_def(&"gauntlets")
	var bow := WeaponRegistry.get_def(&"bow")
	var style_base := StyleConfig.new()
	var aerial := AshAerialTuning.shared()

	# --- the Edge branch as shipped: nine nodes, none pending, Edge enabled
	var edge_nodes := tree.nodes_of_style(SkillNode.Style.EDGE)
	_check(edge_nodes.size() == 9, "Edge has 9 nodes")
	_check(SkillRuntime.ENABLED_STYLES.has(SkillNode.Style.EDGE), "Edge is an enabled Style")
	for node in edge_nodes:
		_check(not node.pending_field and not node.any_pending() and SkillRuntime.is_buyable_kind(node), "%s is buyable" % node.id)
		_check(not node.description.contains("nearest") and not node.description.contains("field") and not node.description.contains("TODO"), "%s has no dev text" % node.id)
	_check(SkillTreeValidator.validate(tree).is_empty(), "shipped tree validates")

	# --- flag off and Training: the very same resources come back
	var everything := SkillRuntime.max_profile(&"a")
	SkillRuntime.profile = everything
	_check(not SkillTreeFlags.enabled, "flag off by default")
	_check(SkillRuntime.aerial_tuning(aerial) == aerial and SkillRuntime.weapon_def(katana) == katana, "flag off: aerial and weapon untouched")
	_check(SkillRuntime.character_def(warden) == warden and SkillRuntime.style_config(style_base) == style_base, "flag off: character and style untouched")
	SkillTreeFlags.enabled = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(SkillRuntime.aerial_tuning(aerial) == aerial and SkillRuntime.weapon_def(bow) == bow and SkillRuntime.character_def(warden) == warden, "Training ignores the tree")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkillRuntime.profile = SkillProfile.new()
	_check(_changed(SkillRuntime.weapon_def(katana), katana).is_empty() and _changed(SkillRuntime.character_def(warden), warden).is_empty(), "flag on with an empty profile changes nothing")
	_check(_changed(SkillRuntime.aerial_tuning(aerial), aerial).is_empty() and _changed(SkillRuntime.style_config(style_base), style_base).is_empty(), "empty profile: aerial and style unchanged")

	# --- each node / fork changes exactly its field by exactly its value, on shared resources that stay untouched
	# [node, fork, kind, base, field, expected value]
	var rows: Array = [
		[&"edge_honed_edge", &"", "character", warden, "damage_mult", warden.damage_mult + 0.04],
		[&"edge_opener_haste", &"a", "weapon", katana, "first_light_startup_ticks", katana.first_light_startup_ticks - 1],
		[&"edge_opener_haste", &"b", "weapon", katana, "first_light_recovery_ticks", katana.first_light_recovery_ticks - 1],
		[&"edge_steady_draw", &"a", "weapon", bow, "charge_level_ticks", PackedInt32Array([bow.charge_level_ticks[0], bow.charge_level_ticks[1], bow.charge_level_ticks[2] - 3])],
		[&"edge_steady_draw", &"b", "weapon", bow, "charge_level_ticks", PackedInt32Array([bow.charge_level_ticks[0], bow.charge_level_ticks[1] - 3, bow.charge_level_ticks[2]])],
		[&"edge_twin_cadence", &"a", "weapon", twin, "third_light_reach_m", twin.third_light_reach_m + 0.1],
		[&"edge_twin_cadence", &"b", "weapon", twin, "third_light_startup_ticks", twin.third_light_startup_ticks - 1],
		[&"edge_launcher_reach", &"a", "weapon", katana, "launcher_arc_m", katana.launcher_arc_m + 0.2],
		[&"edge_launcher_reach", &"b", "weapon", katana, "launcher_startup_ticks", katana.launcher_startup_ticks - 2],
		[&"edge_variety_edge", &"a", "style", style_base, "variety_per_distinct", style_base.variety_per_distinct + 0.01],
		[&"edge_variety_edge", &"b", "style", style_base, "variety_cap", style_base.variety_cap + 0.04],
		[&"edge_air_appetite", &"", "aerial", aerial, "player_max_air_actions", aerial.player_max_air_actions + 1],
		[&"edge_charged_fist", &"", "weapon", gauntlets, "charge_level_ticks", PackedInt32Array([gauntlets.charge_level_ticks[0], gauntlets.charge_level_ticks[1] - 4, gauntlets.charge_level_ticks[2]])],
		[&"edge_ruinous_chain", &"", "style", style_base, "route_style_bonus", style_base.route_style_bonus + 30.0],
		[&"edge_ruinous_chain", &"", "character", warden, "damage_mult", warden.damage_mult + 0.02],
	]
	var covered: Dictionary = {}
	for row: Array in rows:
		SkillRuntime.profile = _profile(row[0], row[1])
		covered[row[0]] = true
		var base: Resource = row[3]
		var out := _by_kind(row[2], base)
		var field := String(row[4])
		var label := "%s %s sets %s" % [row[0], row[1], field]
		var changed := _changed(out, base)
		_check(out != base and changed.size() == 1 and changed[0] == field, label + " and nothing else (changed: %s)" % str(changed))
		var got: Variant = out.get(field)
		var want: Variant = row[5]
		_check((is_equal_approx(float(got), float(want)) if typeof(want) != TYPE_PACKED_INT32_ARRAY else got == want), label + " to exactly its value")
		_check(base.get(field) != want, label + ": shared resource not mutated")
	for node in edge_nodes:
		_check(covered.has(node.id), "%s is covered by a row" % node.id)
	for id: StringName in [&"edge_opener_haste", &"edge_twin_cadence", &"edge_launcher_reach", &"edge_steady_draw", &"edge_charged_fist"]:
		_check(tree.find(id).has_fork() == (id != &"edge_charged_fist"), "%s fork shape" % id)

	# --- Opener Haste reaches every weapon (ALL_WEAPONS); weapon-flavoured nodes stay inert on other weapons
	SkillRuntime.profile = _profile(&"edge_opener_haste", &"a")
	for id in WEAPON_IDS:
		var def := WeaponRegistry.get_def(id)
		_check(SkillRuntime.weapon_def(def).first_light_startup_ticks == def.first_light_startup_ticks - 1, "Opener Haste A reaches %s" % id)
	SkillRuntime.profile = _profile(&"edge_twin_cadence", &"a")
	_check(_changed(SkillRuntime.weapon_def(katana), katana).is_empty() and _changed(SkillRuntime.weapon_def(gauntlets), gauntlets).is_empty(), "Twin Cadence is inert off twin_blades")
	SkillRuntime.profile = _profile(&"edge_steady_draw", &"a")
	_check(_changed(SkillRuntime.weapon_def(gauntlets), gauntlets).is_empty() and _changed(SkillRuntime.weapon_def(katana), katana).is_empty(), "Steady Draw is inert off the bow")
	SkillRuntime.profile = _profile(&"edge_charged_fist", &"")
	_check(_changed(SkillRuntime.weapon_def(bow), bow).is_empty(), "Charged Fist is inert off the gauntlets")
	SkillRuntime.profile = _profile(&"edge_launcher_reach", &"a")
	_check(_changed(SkillRuntime.weapon_def(twin), twin).is_empty(), "Launcher Reach is inert off the katana")

	# --- the tree only buffs: every Edge value moves in the player's favour; Honed Edge stays within the damage budget
	SkillRuntime.profile = SkillRuntime.max_profile(&"a")
	for id in WEAPON_IDS:
		var def := WeaponRegistry.get_def(id)
		var out := SkillRuntime.weapon_def(def)
		_check(out.first_light_startup_ticks <= def.first_light_startup_ticks and out.third_light_startup_ticks <= def.third_light_startup_ticks and out.launcher_startup_ticks <= def.launcher_startup_ticks, "%s: max profile never slows an action" % id)
		_check(out.third_light_reach_m >= def.third_light_reach_m and out.launcher_arc_m >= def.launcher_arc_m, "%s: max profile never shortens reach" % id)
	for node in edge_nodes:
		for variant: Array in node.all_variants():
			for effect: SkillEffect in variant:
				_check(SkillTreeValidator.benefits_player(effect), "%s.%s moves in the player's favour" % [node.id, effect.field])
	var nerfed := SkillTree.shared().duplicate(true) as SkillTree
	nerfed.find(&"edge_opener_haste").fork_a[0].value = 1.0
	nerfed.find(&"edge_opener_haste").fork_a[0].cap = 5.0
	var nerf_problems := SkillTreeValidator.validate(nerfed).filter(func(p: String) -> bool: return p.contains("nerf"))
	_check(not nerf_problems.is_empty(), "the validator rejects an Edge node that slows an action")
	_check(SkillRuntime.character_def(warden).damage_mult <= warden.damage_mult + tree.damage_budget + 0.0001, "max profile stays inside the damage budget")

	# --- Mastery gates tiers 4 to 6 (Cinders and prerequisites are not the limit here)
	for node in edge_nodes:
		var expected := 0 if node.tier <= 3 else node.tier - 3
		_check(node.mastery_rank_required == expected, "%s (tier %d) needs rank %d" % [node.id, node.tier, expected])
	var gated := SkillProfile.new()
	gated.cinders = 5000
	for id: Array in [[&"edge_honed_edge", &""], [&"edge_opener_haste", &"a"], [&"edge_steady_draw", &"b"], [&"edge_twin_cadence", &"a"], [&"edge_launcher_reach", &"b"]]:
		_check(gated.unlock(id[0], id[1], tree) == "", "%s buyable without Mastery" % id[0])
	# [node, rank needed, fork, prerequisites owned first]
	for step: Array in [[&"edge_variety_edge", 1, &"a", []], [&"edge_air_appetite", 2, &"", [&"edge_variety_edge"]], [&"edge_charged_fist", 2, &"", []], [&"edge_ruinous_chain", 3, &"", [&"edge_air_appetite", &"edge_charged_fist"]]]:
		var node := tree.find(step[0])
		var rank: int = step[1]
		gated.mastery_xp["edge"] = tree.mastery_xp_thresholds[rank - 1] - 1
		_check(SkillRuntime.status(node, gated, tree) == SkillRuntime.Status.LOCKED and gated.unlock(node.id, step[2], tree) != "", "%s is locked one xp below Mastery rank %d" % [node.id, rank])
		gated.mastery_xp["edge"] = tree.mastery_xp_thresholds[rank - 1]
		_check(SkillRuntime.status(node, gated, tree) == SkillRuntime.Status.AVAILABLE, "%s opens at Mastery rank %d" % [node.id, rank])
		_check(gated.unlock(node.id, step[2], tree) == "", "%s bought at Mastery rank %d" % [node.id, rank])
	_check(gated.mastery_rank(SkillNode.Style.EDGE, tree) == 3, "Edge reached rank 3")

	# --- pending effects stay excluded (marked on a copy so the check does not depend on shipped data)
	var real_tree := SkillTree.shared()
	var copy := real_tree.duplicate(true) as SkillTree
	var pending_node := copy.find(&"edge_air_appetite")
	for effect in pending_node.effects:
		effect.pending_field = true
	SkillTree._shared = copy
	var rich := SkillProfile.new()
	rich.cinders = 5000
	rich.mastery_xp["edge"] = 5000
	SkillRuntime.profile = _profile(&"edge_air_appetite", &"")
	_check(SkillRuntime.status(pending_node, rich, copy) == SkillRuntime.Status.PENDING and not SkillRuntime.is_buyable_kind(pending_node), "a pending Edge node is PENDING and not buyable")
	_check(_changed(SkillRuntime.aerial_tuning(aerial), aerial).is_empty(), "a pending effect never reaches the aerial tuning")
	SkillTree._shared = real_tree
	_check(SkillRuntime.enabled_only(SkillRuntime.max_profile(&"a")).unlocked.size() == real_tree.nodes.size(), "the runtime profile keeps every node of the enabled Styles")

	# --- player read sites: aerial budget, per-action offsets, charge thresholds
	SkillRuntime.profile = SkillProfile.new()
	for id in ["edge_honed_edge", "edge_opener_haste", "edge_launcher_reach", "edge_air_appetite", "edge_steady_draw"]:
		SkillRuntime.profile.unlocked[id] = "a" if id in ["edge_opener_haste", "edge_launcher_reach", "edge_steady_draw"] else ""
	var scene := load("res://game/player/player_combat.tscn") as PackedScene
	var player := scene.instantiate()
	root.add_child(player)
	await physics_frame
	var hero := warden.duplicate() as CharacterDef
	player.apply_character_stats(hero)
	_check(is_equal_approx(player.damage_mult, hero.damage_mult + 0.07), "flag on: player damage +7% (Honed Edge 4% + Air Appetite 3%)")
	var loadout := WeaponLoadout.new()
	loadout.slots = [katana, bow]
	player.set_loadout(loadout)
	var slot_actions: Array = player._slots[0]["actions"]
	var opener: CombatAction
	var launcher: CombatAction
	for action: CombatAction in slot_actions:
		if action.action_id == katana.opener_id:
			opener = action
		elif action.action_id == AshAerialMoveset.LAUNCHER:
			launcher = action
	var authored_opener := load("res://game/combat/moveset/light_opener.tres") as CombatAction
	_check(opener != null and is_equal_approx(opener.startup_seconds, authored_opener.startup_seconds - 1.0 / 60.0), "flag on: katana first light starts 1 tick sooner")
	_check(launcher != null and is_equal_approx(launcher.arc_max_distance, _authored_arc(katana, AshAerialMoveset.LAUNCHER) + 0.2), "flag on: katana launcher arc +0.2 m")
	_check(is_equal_approx(authored_opener.startup_seconds, opener.startup_seconds + 1.0 / 60.0), "shared opener resource not mutated")
	_check((player._slots[1]["def"] as WeaponDef).charge_level_ticks[2] == bow.charge_level_ticks[2] - 3 and bow.charge_level_ticks[2] == 54, "flag on: bow full draw 3 ticks sooner, shared def untouched")
	_check(player._aerial.tuning.player_max_air_actions == aerial.player_max_air_actions + 1 and aerial.player_max_air_actions == 6, "flag on: aerial budget +1, shared tuning untouched")
	player._aerial._takeoff()
	_check(player.action_runner.air_action_budget == 7, "flag on: takeoff sets the runner air budget to 7")
	player.queue_free()
	await process_frame
	SkillTreeFlags.enabled = false
	var off_player := scene.instantiate()
	root.add_child(off_player)
	await physics_frame
	off_player.apply_character_stats(warden.duplicate() as CharacterDef)
	off_player.set_loadout(loadout)
	_check(off_player._aerial.tuning == aerial and is_equal_approx(off_player.damage_mult, warden.damage_mult), "flag off: player keeps the shared aerial tuning and damage")
	_check(off_player._slots[0]["actions"].size() > 0 and (off_player._slots[0]["def"] as WeaponDef) == katana and (off_player._slots[1]["def"] as WeaponDef) == bow, "flag off: player uses the authored weapons")
	off_player.queue_free()
	await process_frame

	# --- replay regression: cold child processes, identical traces
	var off_hash := _trace("off", "")
	var empty_hash := _trace("empty", "")
	var off_again := _trace("off", "")
	_check(off_hash != "" and off_hash == off_again, "tree off replays identically twice")
	_check(off_hash == empty_hash, "empty profile with the flag on is byte-identical to the flag off")
	var max_one := _trace("env", "a")
	var max_two := _trace("env", "a")
	_check(max_one != "" and max_one == max_two, "fixed max-Edge profile replays identically twice")
	_check(max_one != off_hash, "the max profile really changes the run")
	var max_b := _trace("env", "b")
	_check(max_b != "" and max_b != max_one and max_b != off_hash, "fork B plays differently from fork A")
	print("SKILL_TREE_EDGE_SMOKE replay off=%s max_a=%s max_b=%s" % [off_hash.substr(0, 16), max_one.substr(0, 16), max_b.substr(0, 16)])

	# --- balance guardrails: existing smokes still pass with every node owned
	for name in GUARD_A:
		_check(_guard(name, "a"), "%s smoke passes with the max profile (fork A)" % name)
	for name in GUARD_B:
		_check(_guard(name, "b"), "%s smoke passes with the max profile (fork B)" % name)

	SkillTree._shared = real_tree
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	IsolatedUserConfig.end()
	print("SKILL_TREE_EDGE_SMOKE %s checks=%d fails=%d" % ["FAILED" if _fails > 0 else "OK", _checks, _fails])
	quit(1 if _fails > 0 else 0)

func _authored_arc(def: WeaponDef, action_id: StringName) -> float:
	for action: CombatAction in AshAerialMoveset.augment(def.actions, def.animation_library, def.opener_id, def.neutral_heavy_id):
		if action.action_id == action_id:
			return action.arc_max_distance
	return NAN

## Runs one smoke (or the trace) in a cold child process of this same binary.
func _child(script: String, args: PackedStringArray, env_fork: String) -> Array:
	var output: Array = []
	var all_args := PackedStringArray(["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "--script", script])
	all_args.append_array(args)
	# OS.execute inherits this process's environment; the override is set here and cleared right after.
	if env_fork != "":
		OS.set_environment(SkillTreeFlags.SMOKE_ENV, env_fork)
	var code := OS.execute(OS.get_executable_path(), all_args, output, true)
	OS.unset_environment(SkillTreeFlags.SMOKE_ENV)
	return [code, "\n".join(PackedStringArray(output))]

func _trace(mode: String, env_fork: String) -> String:
	var result := _child(TRACE_SCRIPT, PackedStringArray(["--", "mode=" + mode]), env_fork)
	var text: String = result[1]
	var at := text.find("REPLAY_TRACE hash=")
	if int(result[0]) != 0 or at < 0 or text.contains("SCRIPT ERROR"):
		return ""
	return text.substr(at + 18, 64)

func _guard(name: String, fork: String) -> bool:
	var result := _child("res://tests/playtest/%s_smoke.gd" % name, PackedStringArray(), fork)
	var text: String = result[1]
	if int(result[0]) != 0 or text.contains("SCRIPT ERROR"):
		print("SKILL_TREE_EDGE_SMOKE guard %s fork %s exit=%d: %s" % [name, fork, int(result[0]), text.right(600)])
		return false
	return true
