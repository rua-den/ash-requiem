extends SceneTree

# Combat Lab encounter: wave script, results metrics, restart cleanliness, caster fallback.
#   godot --headless --path . --script res://tests/playtest/encounter_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
const LAB := "res://game/playtest/encounter/combat_lab.tres"
const GRUNT_PATH := "res://game/enemy/grunt.tscn"
const SEED := 4242
const RECORDS_PATH := "user://iso_encounter_chain_count.cfg"

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	IsolatedUserConfig.begin("encounter_smoke")
	var saved_records_path := RunRecords.config_path
	RunRecords.config_path = RECORDS_PATH
	_seed_legacy_records()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true  # the intro card gates the encounter
	PlaytestSession.endless = false
	PlaytestSession.fixed_seed = SEED
	_test_runner()
	_test_stats()
	await _test_full_run()
	await _test_defeat_zero_actions()
	await _test_endless_chain_and_retry()
	await _test_restart_soak()
	await _test_caster_fallback()
	PlaytestSession.fixed_seed = -1
	RunRecords.config_path = saved_records_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS_PATH))
	IsolatedUserConfig.end()
	print("ENCOUNTER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _new_arena(caster_path := "") -> Node:
	var arena := (load(ARENA) as PackedScene).instantiate()
	if caster_path != "":
		arena.set("caster_scene_path", caster_path)
	root.add_child(arena)
	current_scene = arena
	return arena

func _wait_ready(arena: Node) -> void:
	for i in 240:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	var player: Node = arena.get("player")
	player.set("max_health", 99999.0)
	player.set("health", 99999.0)

# --- pure wave logic ---------------------------------------------------------------------------

func _test_runner() -> void:
	var def := load(LAB) as AshEncounterDef
	_check(def != null and def.waves.size() == 3, "combat_lab.tres loads with 3 waves")
	var runner := AshEncounterRunner.new(def)
	var started: Array[int] = []
	var cleared: Array[int] = []
	var done := [false]
	runner.wave_started.connect(func(i: int, _t: String) -> void: started.append(i))
	runner.wave_cleared.connect(func(i: int) -> void: cleared.append(i))
	runner.completed.connect(func() -> void: done[0] = true)
	var alive := 0
	var spawned := {}
	var since_spawn := 0
	var living: Array[StringName] = []
	var most := {&"all": 0, &"grunt": 0, &"caster": 0, &"elite": 0}
	for kind: StringName in def.scenes:
		most[kind] = 0
	var by_wave: Array[Dictionary] = [{}, {}, {}]
	for tick in 60 * 600:
		for kind in runner.advance(1.0 / 60.0, alive):
			spawned[kind] = int(spawned.get(kind, 0)) + 1
			by_wave[runner.wave_index][kind] = int(by_wave[runner.wave_index].get(kind, 0)) + 1
			living.append(kind)
			alive += 1
			since_spawn = 0
			most[&"all"] = maxi(most[&"all"], alive)
			most[kind] = maxi(most[kind], living.count(kind))
		since_spawn += 1
		if alive > 0 and since_spawn > 90:
			living.pop_front()  # player kills the oldest enemy every 1.5 s once nothing new arrives
			alive -= 1
			since_spawn = 60
		if runner.is_done():
			break
	_check(started == [0, 1, 2], "waves start in order %s" % str(started))
	_check(cleared == [0, 1, 2], "waves clear in order %s" % str(cleared))
	_check(done[0] and runner.is_done(), "completion fires after the last wave")
	_check(int(spawned.get(&"grunt", 0)) == 23 and int(spawned.get(&"caster", 0)) == 9 and int(spawned.get(&"elite", 0)) == 2,
		"spawn totals grunt 23 / caster 9 / elite 2 (%s)" % str(spawned))
	_check(by_wave[0] == {&"grunt": 8, &"caster": 1}
		and by_wave[1] == {&"grunt": 10, &"caster": 5, &"lancer": 1, &"assassin": 2, &"chainbearer": 1}
		and by_wave[2] == {&"grunt": 5, &"caster": 3, &"elite": 2, &"burster": 1, &"lancer": 1},
		"per wave composition: learning, pressure with pairs, two elite beats and a pair (%s)" % str(by_wave))
	_check(most[&"all"] <= 5 and most[&"grunt"] <= 5 and most[&"caster"] <= 2 and most[&"elite"] <= 1,
		"alive stays within the pools (%s)" % str(most))
	_check(def.scenes.keys().all(func(k: StringName) -> bool: return most[k] <= def.pool_size(k)),
		"and the pairs within theirs (%s)" % str(most))
	# Previous-down group must not release while something is alive.
	var r2 := AshEncounterRunner.new(def)
	for i in 60:
		r2.advance(1.0 / 60.0, 0)  # intro (0.5 s) -> wave 1 active, first spawn out at once
	var out: Array[StringName] = []
	for i in 60 * 6:
		out.append_array(r2.advance(1.0 / 60.0, 1))  # something always alive
	_check(out.size() <= 1, "no PREVIOUS_DOWN spawn while enemies are alive (%d extra)" % out.size())
	var empty := AshEncounterRunner.new(AshEncounterDef.new())
	_check(empty.is_done() and empty.advance(1.0, 0).is_empty(), "empty encounter is done and spawns nothing")

# --- metrics -----------------------------------------------------------------------------------

func _test_stats() -> void:
	var s := AshRunStats.new()
	var zero := s.summary(0.0, "DEFEAT")
	_check(zero["rank"] == "D" and zero["max_combo"] == 0 and zero["issen_true"] == 0 and zero["issen_deflect"] == 0
		and zero["issen_chain"] == 0 and zero["damage_taken"] == 0.0 and zero["kills"] == 0 and zero["time"] == 0.0,
		"zero-action summary is all zeros / rank D")
	s.observe_style({})
	_check(s.best_rank == "D" and s.max_combo == 0, "empty style snapshot keeps defaults")
	s.on_issen("true")
	s.on_issen("true")
	s.on_issen("deflect")
	s.on_issen("chain")
	s.on_issen("bogus")
	s.on_damaged({"outcome": "hit", "damage": 10.0})
	s.on_damaged({"outcome": "dodge", "damage": 0.0})
	s.on_damaged({"outcome": "guard", "damage": 2.0})
	s.on_damaged({"outcome": "hit", "damage": 5.5})
	s.on_kill()
	s.observe_style({"rank": "B", "rank_index": 2, "best_combo": 7})
	s.observe_style({"rank": "C", "rank_index": 1, "best_combo": 3})
	var sum := s.summary(61.0, "VICTORY")
	_check(sum["issen_true"] == 2 and sum["issen_deflect"] == 1 and sum["issen_chain"] == 1, "issen counts by kind")
	_check(is_equal_approx(sum["damage_taken"], 15.5) and sum["hits_taken"] == 2, "only hits count as damage taken")
	_check(sum["rank"] == "B" and sum["max_combo"] == 7 and sum["kills"] == 1 and sum["time"] == 61.0, "highest rank / max combo retained")
	var fatal := AshRunStats.new()
	fatal.on_damaged({"outcome": "hit", "damage": 3.0, "health": 4.0, "attack": "prior_strike", "tick": 10})
	fatal.on_damaged({"outcome": "hit", "damage": 12.0, "health": 0.0, "attack": "caster_bolt", "tick": 11})
	var fatal_sum := fatal.summary(8.0, "DEFEAT")
	_check(fatal_sum["defeat_attack"] == "caster_bolt" and fatal_sum["defeat_damage"] == 12.0 and fatal_sum["defeat_tick"] == 11,
		"fatal result records the exact lethal hit, not the preceding hit")
	fatal.reset()
	fatal.on_damaged({"outcome": "hit", "damage": 9.0, "health": 0.0})
	var neutral_sum := fatal.summary(2.0, "DEFEAT")
	_check(neutral_sum["defeat_attack"] == "" and neutral_sum["defeat_damage"] == 9.0,
		"missing fatal metadata stays neutral")
	fatal.reset()
	var victory_sum := fatal.summary(2.0, "VICTORY")
	_check(victory_sum["defeat_attack"] == "" and victory_sum["defeat_damage"] == 0.0 and victory_sum["defeat_tick"] == -1,
		"reset clears defeat context before victory")

# --- full run through the real arena -------------------------------------------------------------

func _kill_all(arena: Node) -> void:
	for g in (arena.get("grunts") as Array).duplicate():
		if is_instance_valid(g) and not g.is_dead():
			g.call("_die")

func _first_spawn_pos(arena: Node) -> Vector3:
	for i in 600:
		await physics_frame
		var list: Array = arena.get("grunts")
		if not list.is_empty():
			return (list[0] as Node3D).global_position
	return Vector3(INF, 0, INF)

func _run_to_end(arena: Node, seen_paths: Dictionary = {}, max_frames := 9000) -> Array[int]:
	var waves_seen: Array[int] = []
	for i in max_frames:
		await physics_frame
		var w := int(arena.get("wave"))
		if w > 0 and (waves_seen.is_empty() or waves_seen[-1] != w):
			waves_seen.append(w)
		for g in arena.get("grunts"):
			seen_paths[(g as Node).scene_file_path] = true
		_kill_all(arena)
		if bool(arena.get("finished")):
			break
	return waves_seen

func _test_full_run() -> void:
	var arena := _new_arena()
	await _wait_ready(arena)
	_check(arena.get("encounter") != null and arena.get("runner") != null, "play mode uses the combat lab encounter")
	_check((arena.get("director") as AshGruntDirector).ranged_view.is_valid(), "Lab casters take turns and shoot only on screen")
	var player: Node = arena.get("player")
	player.damaged.emit({"outcome": "hit", "damage": 12.0})
	player.damaged.emit({"outcome": "dodge", "damage": 0.0})
	var stats: AshRunStats = arena.get("stats")
	var mastery: MasteryTracker = arena.get("mastery")
	player.issen_performed.emit("true", null)
	_check(stats.issen == {"true": 1, "deflect": 0, "chain": 0}, "first Issen is not a chain continuation")
	player.issen_performed.emit("deflect", null)
	player.issen_chain.emit(2, "deflect", null)
	_check(stats.issen == {"true": 1, "deflect": 1, "chain": 1}, "link 2 adds exactly one continuation")
	player.issen_performed.emit("true", null)
	player.issen_chain.emit(3, "true", null)
	_check(stats.issen == {"true": 2, "deflect": 1, "chain": 2}, "link 3 adds one, not the max chain length")
	_check(mastery.run_xp(SkillNode.Style.VIGIL) == 3 * MasteryTracker.ISSEN_STRIKE_XP, "chain signal does not duplicate mastery already awarded for the strike")
	_check(int(arena.logger.get("_stats")["max_issen_chain"]) == 3, "logger max length stays 3 while run continuations are 2")
	var waves: Array[int] = await _run_to_end(arena)
	await _frames(3)  # Results and record file settle after the victory frame.
	_check(waves == [1, 2, 3], "arena advances waves in order %s" % str(waves))
	_check(bool(arena.get("finished")), "last wave cleared completes the encounter")
	var results: AshResultsScreen = arena.get("results")
	_check(results != null and results.visible, "results screen shown on completion")
	_check(results.title_label.text.replace(" ", "") == "VICTORY", "results titled VICTORY (%s)" % results.title_label.text)
	var sum: Dictionary = arena.get("_last_summary")
	_check(_count_issen(sum, 2, 1, 2), "arena summary separates True, Deflect and continuation counts")
	_check(_results_issen(results, 2, 1, 2), "Results shows the same distinct Issen counts")
	var records := RunRecords.load_records()
	var lab := records.entries(RunRecords.BOARD_LAB)
	_check(lab.size() == 1 and _count_issen(lab[0], 2, 1, 2), "new Lab record persisted the same distinct counts")
	_check(records.entries(RunRecords.BOARD_ENDLESS) == [_legacy_entry()], "the short-Lab row is dropped, prior v1 Endless entries are preserved")
	_check(is_equal_approx(sum["damage_taken"], 12.0), "arena fed damage taken (%.1f)" % sum["damage_taken"])
	_check(sum["kills"] == 40, "40 kills across three waves (%d)" % sum["kills"])
	_check(sum["rank"] != "D" and sum["max_combo"] >= 1, "highest style and combo tracked (%s, %d)" % [sum["rank"], sum["max_combo"]])
	_check(sum["time"] > 5.0, "clear time recorded (%.1f s)" % sum["time"])
	_check(String(results.rows["kills"].text) == "40", "results screen shows kills")
	arena.queue_free()
	current_scene = null
	await _frames(3)

func _test_defeat_zero_actions() -> void:
	var arena := _new_arena()
	await _wait_ready(arena)
	var player: Node = arena.get("player")
	player.died.emit()
	await _frames(3)  # Results are presented a frame after the kill
	var results: AshResultsScreen = arena.get("results")
	_check(results.visible and results.title_label.text.replace(" ", "") == "DEFEAT", "player death shows DEFEAT results")
	var sum: Dictionary = arena.get("_last_summary")
	_check(sum["rank"] == "D" and sum["max_combo"] == 0 and sum["kills"] == 0 and sum["damage_taken"] == 0.0
		and sum["issen_true"] + sum["issen_deflect"] + sum["issen_chain"] == 0, "zero-action defeat reports zeros")
	_check(_results_issen(results, 0, 0, 0), "zero-action Results shows three zero counters")
	_check(RunRecords.load_records().entries(RunRecords.BOARD_LAB).size() == 1, "Lab defeat does not modify records")
	arena.queue_free()
	current_scene = null
	await _frames(3)

func _legacy_entry() -> Dictionary:
	# Valid v1 entry previously saved by a build with the chain counter defect. No migration/backfill.
	return {"rank": "D", "time": 999.0, "fighter": "ronin", "max_combo": 7, "kills": 0, "wave": 0,
		"damage_taken": 16, "issen_true": 7, "issen_deflect": 4, "issen_chain": 0}

func _seed_legacy_records() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(RunRecords.SECTION, "version", 1)
	for board: String in RunRecords.BOARDS:
		cfg.set_value(RunRecords.SECTION, board, [_legacy_entry()])
	_check(cfg.save(RECORDS_PATH) == OK, "old-format v1 fixture writes to isolated record path")

func _count_issen(summary: Dictionary, true_count: int, deflect: int, chain: int) -> bool:
	return summary.get("issen_true") == true_count and summary.get("issen_deflect") == deflect and summary.get("issen_chain") == chain

func _results_issen(results: AshResultsScreen, true_count: int, deflect: int, chain: int) -> bool:
	return results.rows["true"].text == str(true_count) and results.rows["deflect"].text == str(deflect) and results.rows["chain"].text == str(chain)

func _test_endless_chain_and_retry() -> void:
	var original_lab := RunRecords.load_records().entries(RunRecords.BOARD_LAB)
	PlaytestSession.endless = true
	var arena := _new_arena()
	await _wait_ready(arena)
	await _first_spawn_pos(arena)
	var player: Node = arena.player
	player.issen_performed.emit("true", null)
	player.issen_performed.emit("true", null)
	player.issen_chain.emit(2, "true", null)
	player.died.emit()
	await _frames(4)
	var results: AshResultsScreen = arena.results
	_check(results.visible and _count_issen(arena._last_summary, 2, 0, 1) and _results_issen(results, 2, 0, 1),
		"Endless defeat Results and summary show one continuation")
	var records := RunRecords.load_records()
	var endless := records.entries(RunRecords.BOARD_ENDLESS)
	_check(endless.size() == 2 and _count_issen(endless[0], 2, 0, 1) and endless[1] == _legacy_entry()
		and records.entries(RunRecords.BOARD_LAB) == original_lab, "Endless persisted separately without rewriting old records")
	var old := arena
	results.retry_requested.emit()
	for i in 30:
		await physics_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			break
	arena = current_scene
	var stats: AshRunStats = arena.get("stats")
	_check(arena != old and _count_issen(stats.summary(0.0, "DEFEAT"), 0, 0, 0) and not (arena.results as AshResultsScreen).visible,
		"Endless Retry creates zero live Issen counters and no stale Results")
	_check(RunRecords.load_records().entries(RunRecords.BOARD_ENDLESS) == endless, "Retry leaves the saved Endless entries alone")
	arena.queue_free()
	current_scene = null
	await _frames(3)
	PlaytestSession.endless = false

# --- restart -------------------------------------------------------------------------------------

func _test_restart_soak() -> void:
	var arena := _new_arena()
	await _wait_ready(arena)
	var first_pos: Vector3 = await _first_spawn_pos(arena)
	var baseline := root.get_child_count()
	for round in 3:
		# Dirty the run: kills, style, damage, wave progress.
		var player: Node = arena.get("player")
		player.issen_performed.emit("true", null)
		player.issen_chain.emit(2, "true", null)
		player.damaged.emit({"outcome": "hit", "damage": 3.0})
		_kill_all(arena)
		await _frames(10)
		var old := arena
		(arena.get("results") as AshResultsScreen).restart_requested.emit()
		for i in 30:
			await physics_frame
			if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
				break
		arena = current_scene
		await _frames(2)
		var tag := "restart %d" % (round + 1)
		_check(not is_instance_valid(old) or old.is_queued_for_deletion(), "%s: old arena gone" % tag)
		_check(arena != old and bool(arena.get("ready_ok")), "%s: fresh arena ready" % tag)
		_check((arena.get("grunts") as Array).is_empty() and int(arena.get("kills")) == 0 and int(arena.get("wave")) == 0, "%s: no stale enemies/kills/wave" % tag)
		var snap: Dictionary = (arena.get("style_meter") as StyleMeter).snapshot()
		var stats: AshRunStats = arena.get("stats")
		_check(snap["points"] == 0.0 and snap["combo"] == 0 and stats.issen == {"true": 0, "deflect": 0, "chain": 0} and stats.damage_taken == 0.0 and stats.kills == 0, "%s: style and stats reset" % tag)
		_check(not bool(arena.get("finished")) and not bool(arena.get("dead")) and not (arena.get("results") as AshResultsScreen).visible, "%s: not finished, results hidden" % tag)
		_check(root.get_child_count() == baseline, "%s: root child count stable (%d vs %d)" % [tag, root.get_child_count(), baseline])
		await _wait_ready(arena)
		var pos: Vector3 = await _first_spawn_pos(arena)
		_check(pos.distance_to(first_pos) < 0.5, "%s: seeded spawn position repeats (%s vs %s)" % [tag, str(pos), str(first_pos)])
	arena.queue_free()
	current_scene = null
	await _frames(3)

# --- caster fallback -----------------------------------------------------------------------------

func _test_caster_fallback() -> void:
	var arena := _new_arena("res://game/enemy/caster/__missing__.tscn")
	await _wait_ready(arena)
	var paths := {}
	await _run_to_end(arena, paths)
	_check(bool(arena.get("finished")), "run completes with the caster scene missing")
	var sum: Dictionary = arena.get("_last_summary")
	_check(sum["kills"] == 40, "casters replaced by grunts, still 40 enemies (%d)" % sum["kills"])
	var pairs: Array = (load(LAB) as AshEncounterDef).scenes.values().map(func(s: PackedScene) -> String: return s.resource_path)
	var ok := true
	for p in paths.keys():
		if p != GRUNT_PATH and not String(p).ends_with("elite.tscn") and not pairs.has(p):
			ok = false
	_check(ok and paths.has(GRUNT_PATH), "only grunt, elite and pair scenes spawned (%s)" % str(paths.keys()))
	arena.queue_free()
	current_scene = null
	await _frames(3)
