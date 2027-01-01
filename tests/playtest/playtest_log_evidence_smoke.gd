extends SceneTree

## Playtest log evidence fields and write batching: session kind, enemy kind, soul drop/expiry/refusal, run end,
## hitch context, and that rows reach the repo file in batches with verification only at start, pause and end.

var _failures := 0

class StubCollector extends Node:
	var collector_tick := 0
	var pressed := 0
	func consume_edge(_action: StringName, _edge: String, _from: int, _to: int) -> Dictionary:
		if pressed <= 0:
			return {}
		pressed -= 1
		return {"tick": collector_tick}
	func get_held(_action: StringName) -> bool:
		return false
	func get_direction() -> Vector2:
		return Vector2.ZERO

class StubPlayer extends Node3D:
	var collector: StubCollector
	var action_runner: Variant = null
	var health := 100.0
	var max_health := 100.0
	var absorbing := false
	var state := "idle"
	func is_dead() -> bool:
		return false
	func get_state_label() -> String:
		return state

## Negative boundary fixture only: the real authored signals are exercised by skill_telemetry_smoke.
class StubSkillSource extends Node:
	signal skill_denied(index: int, reason: String)
	func get_feedback_state() -> Dictionary:
		return {"weapon_id": "katana"}

class StubArena extends Node3D:
	var player: Node
	var grunts: Array = []
	var wave := 0
	var kills := 3
	var elapsed := 42.5
	var training := false
	var finished := false
	var _last_summary: Dictionary = {}
	var runner: AshEncounterRunner
	var souls: AshSoulDirector
	var style_meter := StyleMeter.new()
	var stats := AshRunStats.new()

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	if not ok:
		_failures += 1

func _frames(count: int) -> void:
	for _i in count:
		await physics_frame

func _disk(path: String) -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			data.append(parsed)
	return data

func _named(path: String, event: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in _disk(path):
		if row.get("event") == event:
			found.append(row)
			print("ROW ", JSON.stringify(row))
	return found

func _erase(path: String) -> void:
	for child: String in DirAccess.get_directories_at(path):
		_erase(path.path_join(child))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

func _check_session_kinds(checkout: String) -> void:
	var cases := [
		[PlaytestSession.Mode.PLAY, false, false, "lab"], [PlaytestSession.Mode.PLAY, true, false, "endless"],
		[PlaytestSession.Mode.TRAINING, false, false, "training"], [PlaytestSession.Mode.TRAINING, false, true, "tutorial"],
		[PlaytestSession.Mode.LAB, false, false, "combat_lab"], [PlaytestSession.Mode.CAMPAIGN, false, false, "campaign"],
	]
	for case: Array in cases:
		PlaytestSession.mode = case[0]
		PlaytestSession.endless = case[1]
		PlaytestSession.tutorial = case[2]
		var logger := PlaytestLogger.new()
		root.add_child(logger)
		var path := checkout.path_join(logger.repo_log_path)
		var header := _named(path, "session_start")
		_check(header.size() == 1 and header[0].get("session_kind") == case[3] and header[0].has("mode"),
			"session_start says %s" % case[3])
		logger.queue_free()
		await _frames(2)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false

## Read the actual JSONL sinks: these are the only authored fields beyond the clock.
func _check_corruption(checkout: String) -> void:
	var logger := PlaytestLogger.new()
	var reasons := ["arena_start", "death", "chapter_win"]
	var levels := [0, 5, 0]
	var raw_before := DirAccess.get_files_at(PlaytestLogger.log_dir)
	var repo_dir := checkout.path_join(PlaytestLogger.REPO_LOG_DIR)
	var repo_before := DirAccess.get_files_at(repo_dir)
	logger.log_corruption(4, "death")
	_check(logger.log_path.is_empty() and logger.repo_log_path.is_empty()
		and DirAccess.get_files_at(PlaytestLogger.log_dir) == raw_before and DirAccess.get_files_at(repo_dir) == repo_before,
		"a detached logger creates no file")
	root.add_child(logger)
	for i: int in reasons.size():
		logger.log_corruption(levels[i], reasons[i])
	logger.log_corruption(5, "not/an/authored/reason")
	logger.flush_now()
	for path: String in [logger.log_path, checkout.path_join(logger.repo_log_path)]:
		var rows := _named(path, "corruption")
		var valid := rows.size() == reasons.size()
		for i: int in mini(rows.size(), reasons.size()):
			var row := rows[i]
			valid = valid and row.get("reason") == reasons[i] and row.get("level") == levels[i] \
				and row.size() == 5 and row.has("t") and row.has("tick")
		_check(valid, "only the three ordered Corruption rows, with numeric level and authored reason")
	logger.queue_free()
	await _frames(2)

## A future reason or malformed skill index must not become published telemetry or a rejection counter.
func _check_invalid_skill_denials(checkout: String) -> void:
	var source := StubSkillSource.new()
	root.add_child(source)
	var logger := PlaytestLogger.new()
	root.add_child(logger)
	logger.bind_player(source)
	source.skill_denied.emit(-1, "locked")
	source.skill_denied.emit(2, "cooldown")
	source.skill_denied.emit(0, "unapproved/reason")
	source.skill_denied.emit(1, "busy")
	logger.flush_now()
	for path: String in [logger.log_path, checkout.path_join(logger.repo_log_path)]:
		_check(_named(path, "skill_denied").is_empty(), "invalid slot/reason writes no diagnostic row")
	_check((logger._stats.inputs_rejected as Dictionary).is_empty(), "invalid denials do not affect summary")
	logger.queue_free()
	source.queue_free()
	await _frames(2)

func _check_run(checkout: String) -> void:
	var arena := StubArena.new()
	var player := StubPlayer.new()
	var motor := Node3D.new()
	motor.name = "Motor"
	player.add_child(motor)
	player.collector = StubCollector.new()
	player.add_child(player.collector)
	arena.add_child(player)
	arena.player = player
	arena.souls = AshSoulDirector.new()
	arena.souls.bind_player(player)
	var logger := PlaytestLogger.new(arena)
	root.add_child(arena)
	arena.add_child(logger)
	arena.add_child(arena.souls)
	var path := checkout.path_join(logger.repo_log_path)
	await _frames(2)

	# Batching: an ordinary row stays in memory until the interval or a flush event.
	logger._flush_at_ms = Time.get_ticks_msec() + 60000
	logger._write({"event": "aerial", "kind": "jump"})
	_check(_named(path, "aerial").is_empty(), "an ordinary row is not written per event")
	logger._write({"event": "player_died", "wave": 0, "kills": 0})
	_check(_named(path, "aerial").size() == 1 and _named(path, "player_died").size() == 1, "death writes the batch")
	logger._flush_at_ms = Time.get_ticks_msec() + 60000
	logger._write({"event": "aerial", "kind": "jump"})
	paused = true
	for _i in 3:
		await process_frame
	_check(_named(path, "pause").size() == 1 and _named(path, "aerial").size() == 2, "pause writes the batch")
	paused = false
	logger._flush_at_ms = 0
	await process_frame
	await process_frame
	_check(_named(path, "resume").size() == 1 and logger.repo_log_error.is_empty(), "the interval writes the batch")

	for scene: String in ["res://game/enemy/grunt.tscn", "res://game/enemy/elite.tscn"]:
		var enemy: Node = (load(scene) as PackedScene).instantiate()
		enemy.set("stable_id", 900 + arena.get_child_count())
		arena.add_child(enemy)
		logger.bind_enemy(enemy)
		enemy.queue_free()
	logger.flush_now(false)
	var spawns := _named(path, "grunt_spawn")
	_check(spawns.size() == 2 and spawns[0].get("kind") == "grunt" and spawns[1].get("kind") == "elite", "enemy kind is logged")
	var caster: Script = load("res://game/enemy/caster/caster.gd")
	var assassin: Script = load("res://game/enemy/assassin/assassin.gd")
	for script: Script in [caster, assassin]:
		var node := Node3D.new()
		node.set_script(script)
		_check(PlaytestLogger._enemy_kind(node) == script.resource_path.get_file().get_basename(), "kind of %s" % PlaytestLogger._enemy_kind(node))
		node.free()

	# Refusals: no soul, busy; repeats within a second are counted, not written.
	var press := func() -> void:
		player.collector.pressed = 1
		await _frames(2)
	await press.call()
	await press.call()
	await press.call()
	player.state = "attack:light"
	await press.call()
	player.state = "idle"
	await _frames(70)
	await press.call()
	logger.flush_now(false)
	var refused := _named(path, "absorb_refused")
	_check(refused.size() == 3 and refused[0].get("reason") == "no_soul" and refused[1].get("reason") == "busy"
		and refused[2].get("reason") == "no_soul" and int(refused[2].get("suppressed", -1)) == 2,
		"refused absorbs carry a reason and repeats are limited")
	_check(int(logger._stats.absorb_refused["no_soul"]) == 4, "the summary counts every refusal")

	var enemy := StubEnemy.new()
	arena.add_child(enemy)
	arena.souls.on_enemy_died(enemy)
	logger.flush_now(false)
	var dropped := _named(path, "soul_dropped")
	_check(dropped.size() == 1 and int(dropped[0].get("enemy", 0)) == 7 and int(dropped[0].get("live", 0)) == 1, "soul drop is logged")
	arena.souls.rules.souls[0]["expire_tick"] = arena.souls.tick + 1
	await _frames(3)
	logger.flush_now(false)
	var expired := _named(path, "soul_expired")
	_check(expired.size() == 1 and expired[0].get("cause") == "timeout" and int(expired[0].get("live", -1)) == 0, "soul expiry is logged once")
	for i in arena.souls.rules.tuning.max_live_souls + 1:
		arena.souls.on_enemy_died(enemy)
	logger.flush_now(false)
	expired = _named(path, "soul_expired")
	_check(expired.size() == 2 and expired[1].get("cause") == "cap", "eviction at the cap is logged")

	# A press during the wind-up is "absorbing".
	await press.call()
	await press.call()
	logger.flush_now(false)
	refused = _named(path, "absorb_refused")
	_check(refused.back().get("reason") == "absorbing", "press while absorbing is refused with that reason")

	logger._log_hitch(0.08)
	logger.flush_now(false)
	var hitch := _named(path, "hitch")
	_check(hitch.size() == 1 and ["physics_ticks", "prev_physics_ticks", "logger_ms", "proc_ms", "phys_ms", "draws", "pipelines_new"].all(
		func(k: String) -> bool: return hitch[0].has(k)) and (hitch[0]["pipelines_new"] as Dictionary).size() == 5,
		"hitch row carries frame context")

	while arena.style_meter.rank_index == 0:
		arena.style_meter.record(&"issen_true")
		arena.style_meter.record(&"perfect_guard")
	await _frames(2)
	var peak := arena.style_meter.points
	arena.style_meter.record(&"damage_taken")
	arena.finished = true
	arena._last_summary = {"outcome": "VICTORY"}
	await _frames(3)
	_check(_named(path, "run_end").is_empty(), "run_end waits for the settlement")
	arena._last_summary["economy"] = {"cinders": {"total": 12}, "mastery": {"edge": {"xp": 5}}}
	await _frames(2)
	var ends := _named(path, "run_end") # written by run_end itself, no flush here
	_check(ends.size() == 1 and ends[0].get("result") == "VICTORY" and ends[0].get("peak_rank") != "D"
		and float(ends[0].get("peak_points", 0.0)) >= snappedf(peak, 0.1) - 0.1 and float(ends[0]["points"]) < float(ends[0]["peak_points"])
		and int(ends[0]["rewards"]["cinders"]["total"]) == 12, "run_end has result, final and peak style, rewards")
	arena.queue_free()
	await _frames(2)
	_check(_named(path, "run_end").size() == 1 and _named(path, "session_end").size() == 1, "one run_end, then session_end")

class StubEnemy extends Node3D:
	var stable_id := 7

func _run() -> void:
	var tag := "playtest_log_evidence_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var fixture := ProjectSettings.globalize_path("user://".path_join(tag))
	var checkout := fixture.path_join("checkout")
	IsolatedUserConfig.begin(tag)
	DirAccess.make_dir_recursive_absolute(checkout.path_join(".git"))
	var head := FileAccess.open(checkout.path_join(".git/HEAD"), FileAccess.WRITE)
	head.store_line("ref: refs/heads/main")
	head.close()
	PlaytestLogger.log_dir = fixture.path_join("raw")
	PlaytestLogger.repo_checkout_fixture = checkout
	await _check_session_kinds(checkout)
	await _check_corruption(checkout)
	await _check_invalid_skill_denials(checkout)
	await _check_run(checkout)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestLogger.repo_checkout_fixture = ""
	_erase(fixture)
	IsolatedUserConfig.end()
	quit(1 if _failures > 0 else 0)
