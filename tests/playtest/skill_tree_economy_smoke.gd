extends SceneTree

# Skill tree economy (S5 groundwork): normal end-of-run Cinder banking and Mastery xp.
#   godot --headless --path . --script res://tests/playtest/skill_tree_economy_smoke.gd
# Writes only to a throwaway user:// profile; the real user://skills.cfg is never touched.

const ARENA := "res://game/playtest/playtest_arena.tscn"
const SOUL_TUNING := "res://game/souls/soul_tuning.tres"
const LAB_ENCOUNTER := "res://game/playtest/encounter/combat_lab.tres"
const PROFILE_PATH := "user://iso_skill_economy_profile.cfg"
const SEED := 4242

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	IsolatedUserConfig.begin("skill_economy")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.endless = false
	PlaytestSession.fixed_seed = SEED
	SkillProfile.config_path = PROFILE_PATH
	_wipe()
	_test_banking()
	_test_lab_payout()
	_test_lab_mastery()
	_test_tracker_caps()
	_test_tracker_events()
	_test_income_ignores_tree()
	await _test_arena()
	await _test_style_rank_income()
	_wipe()
	SkillRuntime.profile = null
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	print("SKILL_TREE_ECONOMY_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _wipe() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))

# --- pure banking ----------------------------------------------------------------------------------

func _test_banking() -> void:
	_check(CinderBanking.bank(40, true, "S")["total"] == 150, "rank S pays x1.25 (x3 Cinders per soul value)")
	_check(CinderBanking.bank(40, true, "A")["total"] == 132, "rank A pays x1.1")
	_check(CinderBanking.bank(40, true, "B")["total"] == 120 and CinderBanking.bank(40, true, "D")["total"] == 120, "other ranks pay x1")
	_check(CinderBanking.bank(40, false, "S")["total"] == 75, "a loss pays half before the rank multiplier")
	_check(CinderBanking.bank(10000, true, "S")["total"] == 200 and CinderBanking.RUN_CAP == 200, "one run never banks more than 200")

## The Lab grew from 14 to 44 base soul value; a full win must still pay what the short Lab paid.
func _test_lab_payout() -> void:
	const OLD_BASE := 14  # 9 grunts, 2 casters and one elite
	var tuning := load(SOUL_TUNING) as AshSoulTuning
	var lab := load(LAB_ENCOUNTER) as AshEncounterDef
	var full := 0
	for wave in lab.waves:
		for group in wave.groups:
			full += group.count * (tuning.elite_value if group.kind == &"elite" else tuning.grunt_value)
	for rank: String in ["B", "A", "S"]:
		var old_total: int = CinderBanking.bank(OLD_BASE, true, rank)["total"]
		var new_total: int = CinderBanking.bank(full, true, rank, 1.0, lab.cinder_permille)["total"]
		_check(new_total == old_total, "a full Lab win at rank %s pays the old %d Cinders (%d base banks %d)" % [rank, old_total, full, new_total])
	var half: int = full / 2
	var partial: int = CinderBanking.bank(half, false, "B", 1.0, lab.cinder_permille)["total"]
	_check(partial == 10, "a defeat halfway through banks half of half a win (%d)" % partial)
	var previous := 0
	for base in range(full + 1):
		var loss: int = CinderBanking.bank(base, false, "B", 1.0, lab.cinder_permille)["total"]
		var won: int = CinderBanking.bank(base, true, "B", 1.0, lab.cinder_permille)["total"]
		_check(loss >= previous and loss <= won and (base == 0) == (loss == 0), "a defeat at %d base grows with progress, never beats a win, never rounds to nothing" % base)
		previous = loss

## Mastery: the Lab scales each Style by its own number, from the bot means measured old against new Lab.
func _test_lab_mastery() -> void:
	var lab := load(LAB_ENCOUNTER) as AshEncounterDef
	# [permille, old mean xp per win, unscaled long-Lab mean xp per win] (seeds 1-6, both bots)
	for row: Array in [[lab.edge_xp_permille, 29, 43], [lab.vigil_xp_permille, 17, 51], [lab.pyre_xp_permille, 20, 81]]:
		var now := MasteryTracker.scaled_xp(row[2], row[0])
		_check(absi(now - row[1]) <= 1, "a full Lab win's %d xp awards about the old %d (got %d)" % [row[2], row[1], now])
		_check(MasteryTracker.scaled_xp(0, row[0]) == 0 and MasteryTracker.scaled_xp(1, row[0]) == 1, "no activity awards nothing, any activity at least 1")
	_check(MasteryTracker.scaled_xp(37, 1000) == 37, "unscaled xp is unchanged")

# --- tracker: caps ---------------------------------------------------------------------------------

func _soul(id: int, value: int, flying: bool) -> Dictionary:
	return {"id": id, "value": value, "arrive_tick": 100 if flying else -1}

func _test_tracker_caps() -> void:
	var t := MasteryTracker.new()
	for i in 500:
		t.on_hit("launcher_hit")
	_check(t.run_xp(SkillNode.Style.EDGE) == MasteryTracker.DISTINCT_MOVE_XP + MasteryTracker.AERIAL_HITS_PER_MOVE * MasteryTracker.AERIAL_HIT_XP,
		"spamming one launcher pays one distinct move plus %d aerial hits (%d xp)" % [MasteryTracker.AERIAL_HITS_PER_MOVE, t.run_xp(SkillNode.Style.EDGE)])
	for i in 500:
		t.on_hit("air_light_%d_hit" % i)
		t.on_hit("move_%d_hit" % i)
		t.on_weapon_used(StringName("w%d" % i))
		t.on_perfect_guard()
		t.on_issen()
		t.on_kill(true)
	_check(t.run_xp(SkillNode.Style.EDGE) == MasteryTracker.RUN_XP_CAP, "Edge stops at the per-run cap")
	_check(t.run_xp(SkillNode.Style.VIGIL) == MasteryTracker.RUN_XP_CAP, "Vigil stops at the per-run cap")
	var grinder := MasteryTracker.new()
	for i in 500:
		grinder.on_perfect_guard()
	_check(grinder.run_xp(SkillNode.Style.VIGIL) == MasteryTracker.PERFECT_GUARD_XP * MasteryTracker.PERFECT_GUARD_PAID, "perfect guard xp has a paid-events limit")
	var pyre := MasteryTracker.new()
	for i in 200:
		pyre.observe_souls([_soul(i + 1, 1, true)], 5)
		pyre.observe_souls([], 5)
	_check(pyre.run_xp(SkillNode.Style.PYRE) <= MasteryTracker.RUN_XP_CAP and pyre.souls_absorbed == 200 and pyre.absorbed_base_value == 200,
		"Pyre xp is capped while every absorbed soul still counts for Cinders (xp %d)" % pyre.run_xp(SkillNode.Style.PYRE))
	_check(MasteryTracker.is_aerial_move("launcher_hit") and MasteryTracker.is_aerial_move("slam_hit") and MasteryTracker.is_aerial_move("air_finisher_hit")
		and MasteryTracker.is_aerial_move("bow_air_shot_hit") and not MasteryTracker.is_aerial_move("light_opener_hit"), "aerial move classification")

# --- tracker: event rules ----------------------------------------------------------------------------

func _test_tracker_events() -> void:
	var t := MasteryTracker.new()
	t.on_hit("light_opener_hit")
	t.on_hit("light_opener_hit")
	t.on_hit("light_follow_hit")
	_check(t.run_xp(SkillNode.Style.EDGE) == 2 * MasteryTracker.DISTINCT_MOVE_XP, "Edge: only the first use of a move counts as variety")
	t.on_weapon_used(&"katana")
	t.on_weapon_used(&"katana")
	_check(t.run_xp(SkillNode.Style.EDGE) == 2 * MasteryTracker.DISTINCT_MOVE_XP + MasteryTracker.NEW_WEAPON_XP, "Edge: a weapon pays once")
	t.on_kill(false)
	_check(t.run_xp(SkillNode.Style.VIGIL) == 0, "a normal kill is not a Vigil action")
	t.on_kill(true)
	t.on_perfect_guard()
	t.on_issen()
	_check(t.run_xp(SkillNode.Style.VIGIL) == MasteryTracker.ISSEN_KILL_XP + MasteryTracker.PERFECT_GUARD_XP + MasteryTracker.ISSEN_STRIKE_XP, "Vigil: Issen kill, perfect guard, Issen strike")

	# Souls: only a soul that vanishes while in flight was absorbed; an expired one is not Cinder income.
	var s := MasteryTracker.new()
	s.observe_souls([_soul(1, 1, false), _soul(2, 3, false)], 0)
	s.observe_souls([_soul(2, 3, true)], 0)  # soul 1 expired grounded, soul 2 launched
	s.observe_souls([], 0)  # soul 2 arrived with nobody alive
	_check(s.absorbed_base_value == 3 and s.souls_absorbed == 1, "only the soul that flew in counts (value %d)" % s.absorbed_base_value)
	_check(s.run_xp(SkillNode.Style.PYRE) == 0, "Pyre: absorbing with no enemies alive earns no xp")
	s.observe_souls([_soul(3, 1, true)], 1)
	s.observe_souls([], 1)
	_check(s.run_xp(SkillNode.Style.PYRE) == MasteryTracker.ABSORB_SOUL_XP, "Pyre: absorb with an enemy alive pays")
	s.observe_souls([_soul(4, 1, true)], MasteryTracker.PRESSURE_ENEMIES)
	s.observe_souls([], MasteryTracker.PRESSURE_ENEMIES)
	_check(s.run_xp(SkillNode.Style.PYRE) == 2 * MasteryTracker.ABSORB_SOUL_XP + MasteryTracker.PRESSURE_BONUS_XP, "Pyre: pressure pays extra")

	# Settlement: ranks follow the shared thresholds, a tracker settles once.
	var tree := SkillTree.shared()
	var profile := SkillProfile.new()
	profile.mastery_xp = {"edge": 90}
	var edge := MasteryTracker.new()
	for i in 4:
		edge.on_hit("move_%d_hit" % i)  # 12 xp
	var report := edge.settle(profile, true, "B", tree)
	_check(profile.mastery_rank(SkillNode.Style.EDGE, tree) == 1 and int((report["mastery"] as Dictionary)["edge"]["rank"]) == 1
		and int((report["mastery"] as Dictionary)["edge"]["rank_before"]) == 0, "90 + 12 xp crosses the 100 threshold to rank 1")
	_check(edge.settle(profile, true, "B", tree).is_empty() and int(profile.mastery_xp["edge"]) == 102, "a tracker settles only once")

# --- the tree never changes income ---------------------------------------------------------------------

func _all_nodes_profile(tree: SkillTree) -> SkillProfile:
	var profile := SkillProfile.new()
	for node in tree.nodes:
		profile.unlocked[String(node.id)] = "a" if node.has_fork() else ""
	profile.mastery_xp = {"edge": 1500, "vigil": 1500, "pyre": 1500}
	return profile

func _fed_tracker() -> MasteryTracker:
	var t := MasteryTracker.new()
	for i in 20:
		t.observe_souls([_soul(i + 1, 3 if i % 4 == 0 else 1, true)], 2)
		t.observe_souls([], 2)
	return t

func _test_income_ignores_tree() -> void:
	var tree := SkillTree.shared()
	var empty := SkillProfile.new()
	var maxed := _all_nodes_profile(tree)
	empty.cinders = 7
	maxed.cinders = 7
	for rank in ["S", "A", "C"]:
		for won in [true, false]:
			var a := _fed_tracker().settle(_copy(empty), won, rank, tree)
			var b := _fed_tracker().settle(_copy(maxed), won, rank, tree)
			_check(int((a["cinders"] as Dictionary)["total"]) == int((b["cinders"] as Dictionary)["total"]) and (a["cinders"] as Dictionary)["total"] > 0,
				"income is the same with every node owned (rank %s, won %s)" % [rank, str(won)])
	# Owned nodes do not leak into the base number either: tuned souls are worth the same base value.
	var tuned := SkillApplier.apply(SkillRuntime.enabled_only(maxed, tree), [], {&"soul": load(SOUL_TUNING)}).get(&"soul") as AshSoulTuning
	var base := load(SOUL_TUNING) as AshSoulTuning
	_check(tuned.grunt_value == base.grunt_value and tuned.elite_value == base.elite_value, "no tree effect touches soul base value")

func _copy(source: SkillProfile) -> SkillProfile:
	var copy := SkillProfile.new()
	copy.cinders = source.cinders
	copy.unlocked = source.unlocked.duplicate()
	copy.mastery_xp = source.mastery_xp.duplicate()
	return copy

# --- through the real arena ----------------------------------------------------------------------------

func _new_arena() -> Node:
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	return arena

func _free_arena(arena: Node) -> void:
	arena.queue_free()
	current_scene = null
	await _frames(3)

func _wait_ready(arena: Node) -> void:
	for i in 240:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	var player: Node = arena.get("player")
	player.set("max_health", 99999.0)
	player.set("health", 99999.0)

## Plays a scripted mini run: some Edge/Vigil actions, then 8 grunt souls and 1 elite soul absorbed with enemies
## alive, then the encounter ends. Returns the arena's summary after `_finish`.
func _scripted_run(training: bool, outcome: String, fail_save_and_retry: bool = false) -> Dictionary:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING if training else PlaytestSession.Mode.PLAY
	SkillRuntime.profile = null
	var arena := _new_arena()
	await _wait_ready(arena)
	for i in 600:
		if not (arena.get("grunts") as Array).is_empty():
			break
		await physics_frame
	var player: Node = arena.get("player")
	var grunt: Node = (arena.get("grunts") as Array)[0] if not (arena.get("grunts") as Array).is_empty() else null
	if grunt != null:
		for move in ["light_opener_hit", "launcher_hit", "air_light_1_hit"]:
			grunt.hit_taken.emit(grunt, {"style_event": move})
	for i in 3:
		player.damaged.emit({"outcome": "perfect_guard", "damage": 0.0})
	player.issen_performed.emit("true", null)
	player.issen_performed.emit("true", null)
	var souls: AshSoulDirector = arena.get("souls")
	var motor := player.get_node("Motor") as Node3D
	for i in 8:
		souls.rules.spawn(motor.global_position + Vector3(2.0 + i * 0.4, 0, 0), souls.rules.value_for(false), souls.tick)
	souls.rules.spawn(motor.global_position + Vector3(0, 0, 3.0), souls.rules.value_for(true), souls.tick)
	souls.rules.absorbing = true
	souls.rules.absorb_start_tick = souls.tick
	for i in 300:
		await physics_frame
		if souls.rules.souls.is_empty():
			break
	var expected_ok: bool = souls.rules.souls.is_empty()
	_check(expected_ok, "the scripted absorb pulled every soul in")
	(arena.get("stats") as AshRunStats).best_rank = "S"
	(arena.get("stats") as AshRunStats).best_rank_index = 99
	var old_file := ""
	var old_balance := 0
	var old_mastery: Dictionary = {}
	const BAD_PATH := "user://skill_economy_missing_parent/skills.cfg"
	if fail_save_and_retry:
		var profile := SkillRuntime.current_profile()
		old_file = FileAccess.get_file_as_string(PROFILE_PATH)
		old_balance = profile.cinders
		old_mastery = profile.mastery_xp.duplicate()
		_check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(BAD_PATH.get_base_dir())), "failure fixture points to a nonexistent parent directory")
		SkillProfile.config_path = BAD_PATH
	arena.call("_finish", outcome)
	# A second finish event for the same actual arena must not bank twice.
	arena.call("_finish", outcome)
	_check(not (arena.get("_last_summary") as Dictionary).has("economy"), "nothing promises a reward before the I/O frame")
	if fail_save_and_retry:
		_check(SkillRuntime.current_profile().cinders == old_balance and SkillRuntime.current_profile().mastery_xp == old_mastery, "kill frame leaves cached progression unchanged")
	await process_frame  # writes are performed without building the Results UI
	await process_frame  # Results are built with the definitive save outcome
	var summary: Dictionary = (arena.get("_last_summary") as Dictionary).duplicate(true)
	var results := arena.get("results") as AshResultsScreen
	var display: Control = results.economy_box
	if results.review_button.visible and not fail_save_and_retry:
		while not results.accepting_input():
			await process_frame
		results.review_button.pressed.emit()
		display = results.progression.body
	summary["_results_economy_visible"] = display.is_visible_in_tree()
	summary["_results_text"] = _economy_text(display)
	summary["_tracker_value"] = (arena.get("mastery") as MasteryTracker).absorbed_base_value
	summary["_pyre_raw"] = (arena.get("mastery") as MasteryTracker).run_xp(SkillNode.Style.PYRE)
	if fail_save_and_retry:
		var message := String(summary["_results_text"])
		var receipt: Dictionary = summary.get("progression_receipt", {})
		_check(receipt.get("failed", []).has(&"economy") and receipt.get("score_cinders", -1) == 0 and receipt.get("style_mastery", {}).is_empty(), "failed scored save reports no successful payout")
		_check(bool(summary.get("progression_save_failed", false)) and not summary.has("economy"), "failed write produces only a failure, not an economy report")
		_check(results.visible and bool(summary["_results_economy_visible"]) and message.contains("could not be saved") and not message.contains("+"), "actual Results warns without showing earned Cinders or XP")
		_check(SkillRuntime.current_profile().cinders == old_balance and SkillRuntime.current_profile().mastery_xp == old_mastery, "failed commit does not leak staged Cinders or Mastery into the live profile")
		_check(not FileAccess.file_exists(BAD_PATH) and FileAccess.get_file_as_string(PROFILE_PATH) == old_file, "failed write leaves the previously earned profile bytes intact")
		SkillProfile.config_path = PROFILE_PATH
		arena.call("_flush_settlement")
		var original_arena_id := arena.get_instance_id()
		results.retry_requested.emit()
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.get_instance_id() != original_arena_id, "real Results Retry signal starts a fresh arena")
		_check(FileAccess.get_file_as_string(PROFILE_PATH) == old_file, "repeated flush and exit/retry do not bank the failed award")
		var restored := SkillProfile.load_profile(PROFILE_PATH)
		_check(restored.cinders == old_balance and restored.mastery_xp == old_mastery, "reopening the profile shows the original earned progress")
		if current_scene != null:
			arena = current_scene
		else:
			return summary
	await _free_arena(arena)
	return summary

func _economy_text(display: Control) -> String:
	var text := ""
	for node in display.find_children("*", "Label", true, false):
		text += (node as Label).text + "|"
	return text

func _expected_base() -> int:
	var tuning := load(SOUL_TUNING) as AshSoulTuning
	return 8 * tuning.grunt_value + tuning.elite_value

func _lab_permille() -> int:
	return (load(LAB_ENCOUNTER) as AshEncounterDef).cinder_permille

func _test_arena() -> void:
	var expected_total := int(CinderBanking.bank(_expected_base(), true, "S", 1.0, _lab_permille())["total"])

	_wipe()
	var training := await _scripted_run(true, "VICTORY")
	_check(not training.has("economy") and not FileAccess.file_exists(PROFILE_PATH), "Training banks no Cinders and writes no profile")
	_check(not bool(training["_results_economy_visible"]) and String(training["_results_text"]) == "", "Training results show no progression")
	_check(int(training["_tracker_value"]) == 0, "Training tracks no progression; it only reads bought weapon upgrades")

	# Normal PLAY, empty earned profile.
	var on := await _scripted_run(false, "VICTORY")
	_check(on.has("economy"), "normal PLAY: the summary carries the economy report")
	var receipt: Dictionary = on.get("progression_receipt", {})
	_check(receipt.get("mode") == "lab" and receipt.get("score_cinders", -1) == expected_total and receipt.get("style_mastery", {}) == on.economy.mastery and receipt.get("has_delta", false), "scored receipt is the existing actual economy transaction")
	_check(not training.get("progression_receipt", {}).get("has_delta", true), "practice produces no progression step")
	var cinders: Dictionary = (on.get("economy", {}) as Dictionary).get("cinders", {})
	var mastery: Dictionary = (on.get("economy", {}) as Dictionary).get("mastery", {})
	_check(int(cinders.get("base", -1)) == _expected_base(), "banked from base soul value (%s)" % str(cinders.get("base")))
	_check(int(cinders.get("total", -1)) == expected_total and expected_total > 0, "rank S win banks %d Cinders (%s)" % [expected_total, str(cinders.get("total"))])
	var lab := load(LAB_ENCOUNTER) as AshEncounterDef
	var edge_raw := 3 * MasteryTracker.DISTINCT_MOVE_XP + 2 * MasteryTracker.AERIAL_HIT_XP
	var vigil_raw := 3 * MasteryTracker.PERFECT_GUARD_XP + 2 * MasteryTracker.ISSEN_STRIKE_XP
	_check(int((mastery.get("edge", {}) as Dictionary).get("xp", -1)) == MasteryTracker.scaled_xp(edge_raw, lab.edge_xp_permille), "Edge xp from the three distinct hits, two aerial, at the Lab scale")
	_check(int((mastery.get("vigil", {}) as Dictionary).get("xp", -1)) == MasteryTracker.scaled_xp(vigil_raw, lab.vigil_xp_permille), "Vigil xp from perfect guards and Issen, at the Lab scale")
	for style: String in ["edge", "vigil", "pyre"]:
		var shown := int((mastery.get(style, {}) as Dictionary).get("xp", -1))
		_check(String(on["_results_text"]).contains("+%d XP" % shown) and SkillProfile.load_profile(PROFILE_PATH).mastery_xp.get(style, 0) == shown,
			"Results shows the %s xp that was saved (%d)" % [style, shown])
	_check(int((mastery.get("pyre", {}) as Dictionary).get("xp", 0)) > 0, "Pyre xp from absorbing with enemies alive")
	_check(bool(on["_results_economy_visible"]) and String(on["_results_text"]).contains("+%d" % expected_total) and String(on["_results_text"]).contains("EDGE MASTERY"),
		"normal PLAY: results screen shows Cinders and Mastery (%s)" % String(on["_results_text"]))
	var saved := SkillProfile.load_profile(PROFILE_PATH)
	_check(saved.cinders == expected_total and int(saved.mastery_xp.get("edge", 0)) == int((mastery["edge"] as Dictionary)["xp"]), "the profile persisted exactly one reward despite duplicate finish")

	# A failed defeat awards nothing and real Retry starts fresh; a valid subsequent run still settles normally.
	await _scripted_run(false, "DEFEAT", true)
	# A second successful run adds on top, and a run with every node owned pays the same.
	var second := await _scripted_run(false, "VICTORY")
	_check(int(((second["economy"] as Dictionary)["cinders"] as Dictionary)["total"]) == expected_total
		and SkillProfile.load_profile(PROFILE_PATH).cinders == 2 * expected_total, "a second run banks on top of the first")
	_wipe()
	var owned := SkillProfile.new()
	for id in ["pyre_open_hand", "pyre_quicker_rite", "vigil_steady_guard"]:
		var node := SkillTree.shared().find(StringName(id))
		_check(node != null, "demo node %s exists" % id)
		if node != null:
			owned.unlocked[id] = "a" if node.has_fork() else ""
	owned.save(PROFILE_PATH)
	var with_nodes := await _scripted_run(false, "VICTORY")
	_check(int(((with_nodes["economy"] as Dictionary)["cinders"] as Dictionary)["total"]) == expected_total
		and SkillProfile.load_profile(PROFILE_PATH).cinders == expected_total, "owning tree nodes does not change the run's Cinder income")

	# A loss pays half.
	_wipe()
	var loss := await _scripted_run(false, "DEFEAT")
	var loss_total := int(((loss["economy"] as Dictionary)["cinders"] as Dictionary)["total"])
	_check(loss_total == int(CinderBanking.bank(_expected_base(), false, "S", 1.0, _lab_permille())["total"]) and loss_total < expected_total, "a defeat banks the reduced amount (%d)" % loss_total)

	# Endless keeps the unscaled income.
	_wipe()
	PlaytestSession.endless = true
	var endless := await _scripted_run(false, "DEFEAT")
	PlaytestSession.endless = false
	var endless_bank: Dictionary = (endless["economy"] as Dictionary)["cinders"]
	var endless_mastery: Dictionary = (endless["economy"] as Dictionary)["mastery"]
	_check(int((endless_mastery["edge"] as Dictionary)["xp"]) == edge_raw and int((endless_mastery["vigil"] as Dictionary)["xp"]) == vigil_raw
		and int((endless_mastery["pyre"] as Dictionary)["xp"]) == int(endless["_pyre_raw"]) and int(endless["_pyre_raw"]) > 0,
		"Endless awards unscaled Mastery xp (%s)" % str(endless_mastery))
	_check(int(endless_bank["total"]) == int(CinderBanking.bank(_expected_base(), false, "S")["total"]) and int(endless_bank["encounter_permille"]) == 1000,
		"Endless banks the same Cinders as before (%s)" % str(endless_bank))

	# Corrupted profile file: falls back to an empty profile, then the run banks into a fresh valid file.
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	file.store_string("[skills]\nversion=1\ncinders=\"lots\"\nunlocked=[1,2\n")
	file.close()
	var corrupt := await _scripted_run(false, "VICTORY")
	_check(corrupt.has("economy") and int(((corrupt["economy"] as Dictionary)["cinders"] as Dictionary)["total"]) == expected_total, "corrupt profile: the run still banks")
	var healed := SkillProfile.load_profile(PROFILE_PATH)
	_check(healed.cinders == expected_total, "corrupt profile: replaced by a valid file holding only this run's Cinders")


## Identical scoring events straddle the A multiplier threshold only with Slow Embers B.
## Use the real arena, progression reload, soul observer, settlement and profile save.
func _style_income_run(with_embers: bool, exercise_peak := false) -> Dictionary:
	_wipe()
	var profile := SkillProfile.new()
	if with_embers:
		var tree := SkillTree.shared()
		profile.cinders = 65
		_check(profile.unlock(&"pyre_open_hand", &"", tree) == ""
			and profile.unlock(&"pyre_grave_harvest", &"a", tree) == ""
			and profile.unlock(&"pyre_slow_embers", &"b", tree) == ""
			and profile.cinders == 0 and profile.save(PROFILE_PATH) == OK, "valid earned Slow Embers B fixture starts with zero balance")
	SkillRuntime.profile = null
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	VowRun.set_picked([])
	var arena := _new_arena()
	await _wait_ready(arena)
	var meter := arena.get("style_meter") as StyleMeter
	var stats := arena.get("stats") as AshRunStats
	for i in 18:
		meter.record(&"hit", StringName("banking_probe_%d" % (i % 6)))
		stats.observe_style(meter.snapshot())
		meter.advance(9)
	meter.record(&"issen_true")
	stats.observe_style(meter.snapshot())
	meter.advance(41)
	for i in 3:
		meter.record(&"kill")
		stats.observe_style(meter.snapshot())
		meter.advance(3)
	meter.advance(480)
	meter.record(&"hit", &"banking_probe_follow")
	stats.observe_style(meter.snapshot())
	meter.advance(12)
	meter.record(&"dodge")
	stats.observe_style(meter.snapshot())
	meter.advance(2)
	meter.record(&"issen_true")
	stats.observe_style(meter.snapshot())
	if exercise_peak:
		# The unmodified run also reaches A here. Later decay must not erase that earned peak.
		for i in 4:
			meter.record(&"hit", StringName("banking_peak_%d" % i))
			stats.observe_style(meter.snapshot())
		meter.advance(60 * 40)

	var mastery := arena.get("mastery") as MasteryTracker
	mastery.observe_souls([_soul(120, 10, true)], 1)
	mastery.observe_souls([], 1)
	arena.call("_finish", "VICTORY")
	await process_frame
	await process_frame
	await process_frame
	var summary: Dictionary = (arena.get("_last_summary") as Dictionary).duplicate(true)
	summary["balance"] = SkillProfile.load_profile(PROFILE_PATH).cinders
	summary["points"] = meter.points
	await _free_arena(arena)
	return summary

func _test_style_rank_income() -> void:
	var stock := await _style_income_run(false)
	var embers := await _style_income_run(true)
	var stock_bank: Dictionary = stock.get("economy", {}).get("cinders", {})
	var embers_bank: Dictionary = embers.get("economy", {}).get("cinders", {})
	print("STYLE_INCOME_WITNESS stock=%s/%.5f/%s embers=%s/%.5f/%s" % [stock.get("rank"), stock["points"], stock_bank.get("total"), embers.get("rank"), embers["points"], embers_bank.get("total")])
	_check(stock.get("rank") == "B" and embers.get("rank") == "A" and float(embers["points"]) > float(stock["points"]),
		"Slow Embers B still preserves visible Style and moves the same run from B to A")
	_check(stock_bank == CinderBanking.bank(10, true, "B", 1.0, _lab_permille()).merged({"balance": 9}) and stock["balance"] == 9,
		"stock run banks the Lab B-rank income (10 base x3 x0.319) and saves it")
	_check(embers_bank == stock_bank and embers["balance"] == stock["balance"],
		"identical earned souls and scoring events bank the same Cinders despite Slow Embers B crossing into A")
	var peaked := await _style_income_run(true, true)
	var peak_bank: Dictionary = peaked.get("economy", {}).get("cinders", {})
	_check(peaked.get("rank") == "A" and float(peaked["points"]) < 500.0
		and peak_bank == CinderBanking.bank(10, true, "A", 1.0, _lab_permille()).merged({"balance": 10}) and peaked["balance"] == 10,
		"after later decay, the bank still pays for the A peak actually earned without any tree bonus")
