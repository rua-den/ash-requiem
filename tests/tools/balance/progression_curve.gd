extends SceneTree

# Skill tree PROGRESSION CURVE harness (M1.5 exit criterion: how many runs does the tree take at the income a run really banks?).
# Two phases, both deterministic and headless, never touching the real user://skills.cfg:
#
#   phase=sample  One real arena run (real player, enemies, souls, style meter, MasteryTracker, RunSettlement) with a scripted bot.
#                 Prints  PROGRESSION_SAMPLE {json}  with what the run banked (base soul value, win/loss, style rank, Cinders)
#                 and the Mastery xp per Style, exactly as the arena settled it.
#     godot --headless --fixed-fps 60 --path . --script res://tests/tools/balance/progression_curve.gd -- \
#         phase=sample scenario=lab|endless seed=N bot=baseline|guard weapon=katana waves=8
#
#   phase=sim     A spending simulation over the measured samples (no arena). Each simulated run settles one sample through the
#                 measured paid Cinders and post-scale Style XP on a real SkillProfile (temp state in memory), then a greedy player buys nodes with
#                 SkillProfile.unlock (requires, Mastery rank gating and the Temper fork choice A all enforced by the profile).
#                 Prints  PROGRESSION_CURVE {json}  per sample group and strategy.
#     godot --headless --path . --script res://tests/tools/balance/progression_curve.gd -- \
#         phase=sim samples=<abs path of samples.jsonl> runs=400 shown=30 flat=45
#
# scripts/progression_curve.py runs the samples in child processes, calls the sim once, and prints the tables.
# The progression fixture supplies its own profile only inside the sample phase.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const PROFILE_PATH := "user://iso_progression_curve_profile.cfg"
const LAB_MAX_TICKS := 12000
const ENDLESS_MAX_TICKS := 18000
const SETTLE_SOULS_TICKS := 240
## The bot swings only when the nearest enemy is this close (metres). Same numbers as skill_tree_balance.gd.
const ATTACK_DIST := 2.3
const ABSORB_FREE_DIST := 2.6
## The guard bot also absorbs with enemies close (the risky play that pays Pyre mastery), and guards instead of dodging.
const ABSORB_RISKY_DIST := 1.5
const DODGE_DIST := 3.4
## Guard bot: hold guard from this many ticks before a strike until GUARD_HOLD_TICKS later.
const GUARD_DIST := 3.4
const GUARD_LEAD_TICKS := 8.0
const GUARD_HOLD_TICKS := 30
const CYCLE_LEN := 330
const LIGHT_GAP := 6

const STYLES: Array[SkillNode.Style] = [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]
const FOCUS_NONE := -1
const MAX_SIM_RUNS_DEFAULT := 400

static func _cycle() -> Dictionary:
	var out: Dictionary = {}
	var taps: Array[int] = []
	for t in range(0, 112, LIGHT_GAP):
		taps.append(t)
	for t in range(140, 200, LIGHT_GAP):
		taps.append(t)
	for t in range(300, 330, LIGHT_GAP):
		taps.append(t)
	for t in taps:
		out[t] = [["attack", true], ["attack", false]]
	out[120] = [["launcher", true]]
	out[136] = [["launcher", false]]
	out[210] = [["slam", true], ["slam", false]]
	out[230] = [["heavy_attack", true]]
	out[290] = [["heavy_attack", false]]
	return out

var _cycle_map: Dictionary = _cycle()
var _arena: Node
var _player: Node3D
var _motor: Node3D
var _held: Dictionary = {}
var _keys: Dictionary = {}
var _guard_release_tick := -1
var _perfect_guards := 0
var _issens := 0
var _hits_taken := 0

func _initialize() -> void:
	call_deferred("_main")

func _arg(key: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.trim_prefix(key + "=")
	return fallback

func _main() -> void:
	if _arg("phase", "sample") == "sim":
		_sim_phase()
		quit(0)
		return
	var sampled := await _sample_phase()
	quit(0 if sampled else 1)

# ------------------------------------------------------------------ sample phase (real arena)

func _sample_phase() -> bool:
	var scenario := _arg("scenario", "lab")
	var seed_value := int(_arg("seed", "1"))
	var bot := _arg("bot", "baseline")
	var weapon_id := StringName(_arg("weapon", "katana"))
	var wave_target := int(_arg("waves", "8"))
	IsolatedUserConfig.begin("progression_curve")
	SkillProfile.config_path = PROFILE_PATH
	_wipe_profile()
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = scenario == "endless"
	PlaytestSession.fixed_seed = seed_value
	SkillRuntime.profile = SkillProfile.new()
	await _build_arena(weapon_id)
	var result := await _play(scenario, seed_value, bot, wave_target)
	var valid := not result.is_empty()
	if valid:
		result["scenario"] = scenario
		result["seed"] = seed_value
		result["bot"] = bot
		result["waves"] = wave_target if scenario == "endless" else 0
		result["weapon"] = String(weapon_id)
		print("PROGRESSION_SAMPLE ", JSON.stringify(result))
	_wipe_profile()
	SkillRuntime.profile = null
	PlaytestSession.endless = false
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	return valid

func _wipe_profile() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))

func _build_arena(weapon_id: StringName) -> void:
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	for i in 240:
		await physics_frame
		if bool(_arena.get("ready_ok")):
			break
	_player = _arena.get("player")
	_motor = _player.get_node("Motor") as Node3D
	var loadout := WeaponLoadout.new()
	loadout.slots = [WeaponRegistry.get_def(weapon_id)]
	_player.set_loadout(loadout)
	for action in ["attack", "heavy_attack", "launcher", "slam", "guard", "dodge", "absorb_souls", "move_up", "move_down", "move_left", "move_right"]:
		_keys[action] = _key_code(action)
	# The default fighter's passive stretches the Issen slow-mo by wall-clock milliseconds (RoninKit._process), the one thing in the
	# arena that is not tick-driven. It is presentation only (the bot acts per physics tick), so it is switched off here to keep
	# identical seeds identical.
	var kit := _arena.get("character_kit") as Node
	if kit != null:
		kit.set_process(false)
	_player.damaged.connect(_on_player_damaged)
	_player.issen_performed.connect(func(_k: Variant, _t: Variant) -> void: _issens += 1)

func _on_player_damaged(result: Dictionary) -> void:
	match String(result.get("outcome", "")):
		"hit":
			_hits_taken += 1
		"perfect_guard":
			_perfect_guards += 1

# ------------------------------------------------------------------ input

func _key_code(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := e as InputEventKey
			return int(k.physical_keycode if k.physical_keycode != 0 else k.keycode)
	return 0

func _press(action: String, pressed: bool) -> void:
	if _held.get(action, false) == pressed:
		return
	_held[action] = pressed
	_raw(int(_keys[action]), pressed)

func _tap(action: String) -> void:
	_press(action, true)
	_press(action, false)

func _release_attacks() -> void:
	for action in ["attack", "heavy_attack", "launcher", "slam"]:
		_press(action, false)

func _release_all() -> void:
	for action: String in _keys:
		_press(action, false)

## Eight-way stick toward a world direction, through the player's camera basis.
func _steer(world: Vector3) -> void:
	var flat := Vector3(world.x, 0.0, world.z)
	if flat.length_squared() < 0.0001:
		for action in ["move_left", "move_right", "move_up", "move_down"]:
			_press(action, false)
		return
	flat = flat.normalized()
	var x := flat.dot(_player.camera_right as Vector3)
	var y := flat.dot(_player.camera_back as Vector3)
	_press("move_right", x > 0.38)
	_press("move_left", x < -0.38)
	_press("move_down", y > 0.38)
	_press("move_up", y < -0.38)

func _raw(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _enemies() -> Array:
	var out: Array = []
	for g in _arena.get("grunts"):
		if is_instance_valid(g) and bool(g.get("alive")):
			out.append(g)
	return out

# ------------------------------------------------------------------ one real run

func _play(scenario: String, seed_value: int, bot: String, wave_target: int) -> Dictionary:
	var max_ticks := ENDLESS_MAX_TICKS if scenario == "endless" else LAB_MAX_TICKS
	var cycle_clock := 47 * seed_value
	var absorb_cooldown := 0
	var dodge_cooldown := 0
	var tick := 0
	var forced := ""
	var settle_wait := 0
	var absorb_dist := ABSORB_RISKY_DIST if bot == "guard" else ABSORB_FREE_DIST
	var souls := _arena.get("souls") as AshSoulDirector
	while tick < max_ticks and not bool(_arena.get("finished")):
		await physics_frame
		tick += 1
		var alive := _enemies()
		# Endless has no victory: the bot "dies" at wave `wave_target` after absorbing what is left (a loss, banked at 50%).
		if scenario == "endless" and int(_arena.get("wave")) >= wave_target and alive.is_empty():
			settle_wait += 1
			if souls.rules.souls.is_empty() or settle_wait > SETTLE_SOULS_TICKS:
				forced = "ENDLESS_WAVE_CAP"
				break
		var nearest: Node3D = null
		var nearest_d := INF
		for e in alive:
			var d := (e as Node3D).global_position - _motor.global_position
			d.y = 0.0
			if d.length() < nearest_d:
				nearest_d = d.length()
				nearest = e
		var guarding := bool(_held.get("guard", false))
		if guarding and tick >= _guard_release_tick:
			_press("guard", false)
			guarding = false
		if nearest != null:
			_steer(nearest.global_position - _motor.global_position)
			if nearest_d < ATTACK_DIST and not guarding:
				for entry: Array in _cycle_map.get(cycle_clock % CYCLE_LEN, []):
					_press(String(entry[0]), bool(entry[1]))
				cycle_clock += 1
		else:
			_steer(Vector3.ZERO)
			_press("heavy_attack", false)
		dodge_cooldown = maxi(dodge_cooldown - 1, 0)
		if bot == "guard":
			if not guarding:
				for e in alive:
					if (e as Node3D).global_position.distance_to(_motor.global_position) > GUARD_DIST or not e.has_method("get_threat"):
						continue
					var threat: Dictionary = e.get_threat()
					if bool(threat.get("threatening", false)) and float(threat.get("seconds_to_strike", 99.0)) * 60.0 <= GUARD_LEAD_TICKS:
						_release_attacks()
						_press("guard", true)
						_guard_release_tick = tick + GUARD_HOLD_TICKS
						break
		elif dodge_cooldown == 0:
			for e in alive:
				if (e as Node3D).global_position.distance_to(_motor.global_position) > DODGE_DIST or not e.has_method("get_threat"):
					continue
				var threat: Dictionary = e.get_threat()
				if bool(threat.get("threatening", false)) and bool(threat.get("in_cue", false)):
					_tap("dodge")
					dodge_cooldown = 45
					break
		absorb_cooldown = maxi(absorb_cooldown - 1, 0)
		if absorb_cooldown == 0 and not souls.rules.souls.is_empty() and not souls.rules.absorbing and nearest_d > absorb_dist:
			_tap("absorb_souls")
			absorb_cooldown = 18
	_release_all()
	var outcome := ""
	if bool(_arena.get("finished")):
		outcome = String((_arena.get("_last_summary") as Dictionary).get("outcome", ""))
	else:
		# Ran out of ticks (lab) or hit the endless wave cap: settle as a loss through the arena's own path.
		outcome = "TIMEOUT" if forced == "" else forced
		_arena.call("_finish", "DEFEAT")
	# The native arena defers settlement to the next process frame. Never read an
	# unpaid summary or force a flush: allow the actual disk commit to finish.
	var summary: Dictionary = _arena.get("_last_summary")
	for _frame in 8:
		if summary.has("economy") or bool(summary.get("progression_save_failed", false)):
			break
		await process_frame
		summary = _arena.get("_last_summary")
	var economy: Dictionary = summary.get("economy", {})
	if economy.is_empty() or bool(summary.get("progression_save_failed", false)):
		push_error("progression sample has no successful native settlement (%s)" % outcome)
		return {}
	var bank: Dictionary = economy.get("cinders", {})
	var mastery: Dictionary = economy.get("mastery", {})
	var tracker := _arena.get("mastery") as MasteryTracker
	# The sample starts from a new empty profile in its private user directory.
	# Verify the raw saved award, not load_profile's empty-on-corruption fallback.
	var saved := SkillProfile._read(PROFILE_PATH)
	var current := SkillRuntime.current_profile()
	if saved == null or bank.is_empty() or int(bank.get("base", -1)) != tracker.absorbed_base_value \
			or int(bank.get("base", -1)) < 0 or int(bank.get("total", -1)) < 0 \
			or int(bank["total"]) > CinderBanking.RUN_CAP or int(bank.get("balance", -1)) != int(bank["total"]) \
			or saved.cinders != int(bank["balance"]) or current.cinders != saved.cinders:
		push_error("progression sample saved Cinders do not match the actual settlement")
		return {}
	var lab := load("res://game/playtest/encounter/combat_lab.tres") as AshEncounterDef if scenario == "lab" else null
	var xp_scales := [lab.edge_xp_permille, lab.vigil_xp_permille, lab.pyre_xp_permille] if lab != null else [1000, 1000, 1000]
	if int(bank.get("encounter_permille", -1)) != (lab.cinder_permille if lab != null else 1000):
		push_error("progression sample has the wrong encounter payout scale")
		return {}
	var xp: Dictionary = {}
	var raw_xp: Dictionary = {}
	for i: int in STYLES.size():
		var style := STYLES[i]
		var key := String(SkillNode.STYLE_NAMES[style])
		var paid: Dictionary = mastery.get(key, {})
		var raw := tracker.run_xp(style)
		var gain := int(paid.get("xp", -1))
		if raw < 0 or raw > MasteryTracker.RUN_XP_CAP or gain != MasteryTracker.scaled_xp(raw, int(xp_scales[i])) \
				or int(paid.get("total", -1)) != gain or int(saved.mastery_xp.get(key, -1)) != gain \
				or int(current.mastery_xp.get(key, -1)) != gain:
			push_error("progression sample saved Style XP does not match the actual settlement: " + key)
			return {}
		xp[key] = gain
		raw_xp[key] = raw
	return {
		"outcome": outcome, "won": String(summary.get("outcome", "")) == "VICTORY", "rank": String(summary.get("rank", "D")),
		"base": int(bank.get("base", -1)), "cinders": int(bank.get("total", -1)), "souls_absorbed": tracker.souls_absorbed,
		"kills": int(_arena.get("kills")), "wave": int(_arena.get("wave")), "ticks": tick, "xp": xp,
		"max_combo": int(summary.get("max_combo", 0)), "hits_taken": _hits_taken, "perfect_guards": _perfect_guards, "issens": _issens,
		"summary_outcome": summary.get("outcome", ""), "banking_rank": _arena.style_meter.banking_rank(String(summary.get("rank", "D"))),
		"raw_style_xp": raw_xp, "saved_cinders": saved.cinders, "saved_style_xp": saved.mastery_xp.duplicate(),
		"settlement_bank": bank.duplicate(), "settlement_mastery": mastery.duplicate(true), "progression_save_failed": false,
	}

# ------------------------------------------------------------------ sim phase (no arena)

func _sim_phase() -> void:
	var tree := SkillTree.shared()
	var path := _arg("samples", "")
	var max_runs := int(_arg("runs", str(MAX_SIM_RUNS_DEFAULT)))
	var shown := int(_arg("shown", "30"))
	var flat := int(_arg("flat", "0"))
	var samples := _read_samples(path)
	var groups: Dictionary = {}
	for sample: Dictionary in samples:
		var kind := "endless@w%d" % int(sample["waves"]) if sample["scenario"] == "endless" else String(sample["scenario"])
		var label := "%s/%s" % [kind, sample["bot"]]
		if not groups.has(label):
			groups[label] = []
		(groups[label] as Array).append(sample)
	var labels: Array = groups.keys()
	labels.sort()
	var tree_info := _tree_info(tree)
	for label: String in labels:
		var list: Array = groups[label]
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seed"]) < int(b["seed"]))
		_emit_group(label, list, tree, tree_info, max_runs, shown)
	if flat > 0 and not samples.is_empty():
		# Control: the plan's flat per-run income with the measured lab Mastery xp, so only the Cinder rate differs.
		var source: Array = groups.get("lab/baseline", groups[labels[0]])
		var synthetic: Array = []
		for sample: Dictionary in source:
			var copy: Dictionary = (sample as Dictionary).duplicate(true)
			copy["flat_cinders"] = flat
			synthetic.append(copy)
		_emit_group("plan/flat%d" % flat, synthetic, tree, tree_info, max_runs, shown)

func _read_samples(path: String) -> Array:
	var out: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("cannot read samples %s" % path)
		return out
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line == "":
			continue
		var parsed: Variant = JSON.parse_string(line)
		if typeof(parsed) == TYPE_DICTIONARY:
			out.append(parsed)
	return out

func _tree_info(tree: SkillTree) -> Dictionary:
	var info: Dictionary = {"nodes": tree.nodes.size(), "total_cost": tree.total_cost(), "buyable": 0, "buyable_cost": 0, "not_buyable": [],
		"thresholds": Array(tree.mastery_xp_thresholds), "styles": {}}
	for style in STYLES:
		var count := 0
		var cost := 0
		for node in tree.nodes_of_style(style):
			if SkillRuntime.is_buyable_kind(node):
				count += 1
				cost += node.cost
				info["buyable"] = int(info["buyable"]) + 1
				info["buyable_cost"] = int(info["buyable_cost"]) + node.cost
			else:
				(info["not_buyable"] as Array).append(String(node.id))
		(info["styles"] as Dictionary)[String(SkillNode.STYLE_NAMES[style])] = {"nodes": count, "cost": cost}
	return info

func _emit_group(label: String, list: Array, tree: SkillTree, tree_info: Dictionary, max_runs: int, shown: int) -> void:
	var stats := _income_stats(list)
	var strategies: Array[Dictionary] = [{"name": "cheapest", "focus": FOCUS_NONE}]
	for style in STYLES:
		strategies.append({"name": "focus_%s" % SkillNode.STYLE_NAMES[style], "focus": int(style)})
	var out: Array = []
	for strategy: Dictionary in strategies:
		var gated := _simulate(list, tree, int(strategy["focus"]), max_runs, true)
		var ungated := _simulate(list, tree, int(strategy["focus"]), max_runs, false)
		out.append({
			"strategy": strategy["name"],
			"milestones": gated["milestones"], "milestones_ungated": ungated["milestones"],
			"rows": (gated["rows"] as Array).slice(0, shown),
			"stalled_runs": gated["stalled_runs"], "idle_cinders_at_end": gated["idle_cinders_at_end"],
		})
	print("PROGRESSION_CURVE ", JSON.stringify({"group": label, "income": stats, "tree": tree_info, "strategies": out}))

func _income_stats(list: Array) -> Dictionary:
	var n := list.size()
	var cinders: Array[int] = []
	var xp := {"edge": 0, "vigil": 0, "pyre": 0}
	var wins := 0
	var base_sum := 0
	for sample: Dictionary in list:
		cinders.append(int(sample.get("flat_cinders", sample["cinders"])))
		base_sum += int(sample["base"])
		if bool(sample["won"]):
			wins += 1
		for key: String in xp:
			xp[key] = int(xp[key]) + int((sample["xp"] as Dictionary)[key])
	cinders.sort()
	var total := 0
	for c in cinders:
		total += c
	return {"samples": n, "wins": wins, "cinders_mean": snappedf(float(total) / maxf(n, 1.0), 0.01), "cinders_min": cinders[0] if n > 0 else 0,
		"cinders_median": cinders[n / 2] if n > 0 else 0, "cinders_max": cinders[n - 1] if n > 0 else 0, "base_mean": snappedf(float(base_sum) / maxf(n, 1.0), 0.01),
		"xp_mean": {"edge": snappedf(float(xp["edge"]) / maxf(n, 1.0), 0.01), "vigil": snappedf(float(xp["vigil"]) / maxf(n, 1.0), 0.01), "pyre": snappedf(float(xp["pyre"]) / maxf(n, 1.0), 0.01)}}

## `gated` false gives the profile full Mastery from the start, so the difference to the gated run is the cost of Mastery gating.
func _simulate(list: Array, tree: SkillTree, focus: int, max_runs: int, gated: bool) -> Dictionary:
	var profile := SkillProfile.new()
	if not gated:
		for style in STYLES:
			profile.add_mastery_xp(style, 1 << 20, tree)
	var rows: Array = []
	var milestones: Dictionary = {"first_node": -1, "first_fork": -1, "first_tier4": -1, "branch_done": {"edge": -1, "vigil": -1, "pyre": -1},
		"mastery_rank": {"edge": [-1, -1, -1], "vigil": [-1, -1, -1], "pyre": [-1, -1, -1]}, "full_tree": -1}
	var buyable: Array[SkillNode] = []
	for node in tree.nodes:
		if SkillRuntime.is_buyable_kind(node):
			buyable.append(node)
	var stalled_runs := 0
	for run in range(1, max_runs + 1):
		var sample: Dictionary = list[(run - 1) % list.size()]
		# Replay the paid sample, not its base soul value. The arena already
		# applied encounter scales, loss, banking rank and caps to this payout.
		var banked := int(sample.get("flat_cinders", sample["cinders"]))
		profile.cinders += banked
		var xp := sample["xp"] as Dictionary
		for style in STYLES:
			profile.add_mastery_xp(style, int(xp[String(SkillNode.STYLE_NAMES[style])]), tree)
		var bought := _buy_all(profile, tree, buyable, focus)
		_note_milestones(milestones, run, profile, tree, buyable, bought)
		var stalled := _stalled_by_mastery(profile, tree, buyable)
		if stalled:
			stalled_runs += 1
		if rows.size() < max_runs:
			rows.append(_row(run, banked, profile, tree, bought, stalled))
		if int(milestones["full_tree"]) >= 0 and run >= 30:
			break
	return {"rows": rows, "milestones": milestones, "stalled_runs": stalled_runs, "idle_cinders_at_end": profile.cinders}

func _row(run: int, banked: int, profile: SkillProfile, tree: SkillTree, bought: Array[String], stalled: bool) -> Dictionary:
	var branches: Dictionary = {}
	var ranks: Dictionary = {}
	for style in STYLES:
		var key := String(SkillNode.STYLE_NAMES[style])
		var owned := 0
		for node in tree.nodes_of_style(style):
			if profile.is_unlocked(node.id):
				owned += 1
		branches[key] = owned
		ranks[key] = profile.mastery_rank(style, tree)
	return {"run": run, "banked": banked, "balance": profile.cinders, "nodes": profile.unlocked.size(), "bought": bought, "owned_by_style": branches,
		"ranks": ranks, "xp": profile.mastery_xp.duplicate(), "stalled": stalled}

## Greedy: the cheapest legal node first (tier, then id, break ties); with a focus Style its nodes come first.
func _buy_all(profile: SkillProfile, tree: SkillTree, buyable: Array[SkillNode], focus: int) -> Array[String]:
	var bought: Array[String] = []
	while true:
		var pick: SkillNode = null
		for node in buyable:
			var fork: StringName = &"a" if node.has_fork() else &""
			if profile.why_not(node, fork, tree) != "":
				continue
			if pick == null or _prefer(node, pick, focus):
				pick = node
		if pick == null:
			break
		# A focused player saves for the focus branch instead of spending on the others while one of its nodes is only short of Cinders.
		if focus != FOCUS_NONE and int(pick.style) != focus and _saving_for(profile, tree, buyable, focus):
			break
		profile.unlock(pick.id, &"a" if pick.has_fork() else &"", tree)
		bought.append(String(pick.id))
	return bought

## True when a node of the focus Style has its requirements and Mastery rank met and only lacks Cinders.
func _saving_for(profile: SkillProfile, tree: SkillTree, buyable: Array[SkillNode], focus: int) -> bool:
	for node in buyable:
		if int(node.style) != focus or profile.is_unlocked(node.id) or profile.cinders >= node.cost:
			continue
		var ready := profile.mastery_rank(node.style, tree) >= node.mastery_rank_required
		for req in node.requires:
			ready = ready and profile.is_unlocked(req)
		if ready:
			return true
	return false

func _prefer(a: SkillNode, b: SkillNode, focus: int) -> bool:
	if focus != FOCUS_NONE and (int(a.style) == focus) != (int(b.style) == focus):
		return int(a.style) == focus
	if a.cost != b.cost:
		return a.cost < b.cost
	if a.tier != b.tier:
		return a.tier < b.tier
	return String(a.id) < String(b.id)

## True when an unowned node has its requirements met and is affordable but only its Mastery rank is missing.
func _stalled_by_mastery(profile: SkillProfile, tree: SkillTree, buyable: Array[SkillNode]) -> bool:
	for node in buyable:
		if profile.is_unlocked(node.id) or profile.cinders < node.cost:
			continue
		var reqs := true
		for req in node.requires:
			reqs = reqs and profile.is_unlocked(req)
		if reqs and profile.mastery_rank(node.style, tree) < node.mastery_rank_required:
			return true
	return false

func _note_milestones(m: Dictionary, run: int, profile: SkillProfile, tree: SkillTree, buyable: Array[SkillNode], bought: Array[String]) -> void:
	if not bought.is_empty() and int(m["first_node"]) < 0:
		m["first_node"] = run
	for id in bought:
		var node := tree.find(StringName(id))
		if node.has_fork() and int(m["first_fork"]) < 0:
			m["first_fork"] = run
		if node.tier >= 4 and int(m["first_tier4"]) < 0:
			m["first_tier4"] = run
	var all_owned := true
	for style in STYLES:
		var key := String(SkillNode.STYLE_NAMES[style])
		var done := true
		for node in buyable:
			if node.style == style and not profile.is_unlocked(node.id):
				done = false
		if done and int((m["branch_done"] as Dictionary)[key]) < 0:
			(m["branch_done"] as Dictionary)[key] = run
		all_owned = all_owned and done
		var rank := profile.mastery_rank(style, tree)
		for r in rank:
			if int(((m["mastery_rank"] as Dictionary)[key] as Array)[r]) < 0:
				((m["mastery_rank"] as Dictionary)[key] as Array)[r] = run
	if all_owned and int(m["full_tree"]) < 0:
		m["full_tree"] = run
