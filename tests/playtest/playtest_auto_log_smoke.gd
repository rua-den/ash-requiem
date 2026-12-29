extends SceneTree

const SELF := "res://tests/playtest/playtest_auto_log_smoke.gd"
const ABRUPT_CHILD := "auto-log-abrupt-child"
var _failures := 0

class Console extends Logger:
	var lines: Array[String] = []
	func _log_message(message: String, _error: bool) -> void:
		lines.append(message)

## The arena fields the logger reads, so run events can be driven without playing a fight.
class StubGrunt extends Node3D:
	var stable_id := 1

class StubArena extends Node:
	var player: Node
	var grunts: Array = []
	var wave := 0
	var kills := 0
	var elapsed := 0.0
	var training := false
	var runner: AshEncounterRunner
	var souls: AshSoulDirector
	var style_meter := StyleMeter.new()

func _named(rows: Array[Dictionary], event: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in rows:
		if row.get("event") == event:
			found.append(row)
	return found

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	if not ok:
		_failures += 1

func _frames(count: int) -> void:
	for _i in count:
		await physics_frame

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

## Rows are batched: write the live logger's buffer out before reading. The periodic flush itself is proven by
## the hard-stopped child, which never calls this.
func _flush_live() -> void:
	if PlaytestLogger._live != null and is_instance_valid(PlaytestLogger._live):
		PlaytestLogger._live.flush_now(false)

func _rows(path: String) -> Array[Dictionary]:
	_flush_live()
	var data: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		while file.get_position() < file.get_length():
			var parsed: Variant = JSON.parse_string(file.get_line())
			if parsed is Dictionary:
				data.append(parsed)
	return data

func _samples(path: String) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []
	for row: Dictionary in _rows(path):
		if row.get("event") == "sample" and row.has("fps"):
			samples.append(row)
	return samples

func _perf_snapshots(path: String) -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = []
	for sample: Dictionary in _samples(path):
		if sample.has("perf_config"):
			snapshots.append(sample["perf_config"])
	return snapshots

func _check_perf_config(path: String) -> void:
	await _frames(125)
	var samples := _samples(path)
	var initial: Dictionary = samples[0].get("perf_config", {}) if not samples.is_empty() else {}
	_check(samples.size() >= 2 and not initial.is_empty() and _perf_snapshots(path).size() == 1,
		"existing FPS samples carry first config and omit identical repeats")
	_check(int(initial.get("max_fps", -1)) == 60 and int(initial.get("effects_level", -1)) == 1
		and is_equal_approx(float(initial.get("viewport_scale_3d", -1.0)), 1.0)
		and initial.get("viewport_scaling_3d_mode_requested") == "bilinear", "initial snapshot reports applied runtime options")
	var display_keys: Array[String] = ["renderer_method", "renderer_driver", "window_client_px", "viewport_texture_px", "vsync_mode", "render_px"]
	var rendered := DisplayServer.get_name() != "headless"
	if rendered:
		var client := DisplayServer.window_get_size()
		var viewport_texture := Vector2i(root.get_texture().get_size())
		# Godot JSON numbers parse as floats; Array equality requires matching element types.
		_check(initial.get("window_client_px") == [float(client.x), float(client.y)]
			and initial.get("viewport_texture_px") == [float(viewport_texture.x), float(viewport_texture.y)]
			and initial.get("renderer_method") == RenderingServer.get_current_rendering_method()
			and initial.get("renderer_driver") == RenderingServer.get_current_rendering_driver_name()
			and int(initial.get("vsync_mode", -1)) == DisplayServer.window_get_vsync_mode()
			and initial.get("render_px") == [float(client.x), float(client.y)],
			"rendered snapshot matches actual backend, client, output texture and runtime VSync")
		_check(initial.size() == 11, "rendered snapshot has only allowlisted performance fields")
	else:
		_check(initial.size() == 5 and display_keys.all(
			func(k: String) -> bool: return not initial.has(k)), "headless snapshot omits all six display-only values")

	GameSettings.set_display({"max_fps": 30, "vsync": false, "render_scale": 0.85}, false)
	await _frames(65)
	_check(_perf_snapshots(path).size() == 1, "saved-but-unapplied display options do not create a snapshot")
	GameSettings.apply_display()
	GameSettings.set_effects_level(2)
	await _frames(125)
	var changed := _perf_snapshots(path)
	var latest: Dictionary = changed.back() if not changed.is_empty() else {}
	_check(changed.size() == 2 and latest.get("scale_auto", true) == false and int(latest.get("max_fps", -1)) == 30 and int(latest.get("effects_level", -1)) == 2
		and is_equal_approx(float(latest.get("viewport_scale_3d", -1.0)), 0.85)
		and latest.get("viewport_scaling_3d_mode_requested") == "fsr1", "applied display and FX changes emit one updated sample")
	if rendered:
		var before := DisplayServer.window_get_size()
		var at_85 := GameSettings.render_size(before, 0.85)
		_check(latest.get("render_px") == [float(at_85.x), float(at_85.y)], "85% reports 85% of the window as the 3D pixels")
		_check(int(latest.get("vsync_mode", -1)) == DisplayServer.window_get_vsync_mode(),
			"updated runtime VSync follows backend readback, not the requested value")
		root.size = before - Vector2i(96, 32)
		await _frames(125)
		var resized := DisplayServer.window_get_size()
		var texture_size := Vector2i(root.get_texture().get_size())
		var resized_rows := _perf_snapshots(path)
		var after: Dictionary = resized_rows.back() if not resized_rows.is_empty() else {}
		var resized_3d := GameSettings.render_size(resized, 0.85)
		_check(resized != before and resized_rows.size() == 3
			and after.get("render_px") == [float(resized_3d.x), float(resized_3d.y)]
			and after.get("window_client_px") == [float(resized.x), float(resized.y)]
			and after.get("viewport_texture_px") == [float(texture_size.x), float(texture_size.y)],
			"actual window resize emits new client and output texture dimensions only once")

func _kill_ids(rows: Array[Dictionary]) -> Array[int]:
	var ids: Array[int] = []
	for row: Dictionary in rows:
		if row.get("event") == "grunt_killed":
			ids.append(int(row.get("id", -1)))
	return ids

func _footer_kills(rows: Array[Dictionary]) -> int:
	for row: Dictionary in rows:
		if row.get("event") == "session_end":
			var summary: Dictionary = row.get("summary", {})
			return int(summary.get("kills", -1))
	return -1

func _exercise_kills(arena: Node, repo_path: String) -> Array[int]:
	var at := Vector3(6.0, 0.0, 0.0)
	var first := arena.spawn_enemy(&"grunt", at) as AshGrunt
	var first_id := first.stable_id
	await _frames(2) # Seed the logger's live HP snapshot without driving its poll directly.
	first.receiver.apply_damage({"damage": 4.0, "style_event": "light"})
	await _frames(2)
	var hit_logged := false
	for row: Dictionary in _rows(repo_path):
		if row.get("event") == "hit_dealt" and int(row.get("grunt", -1)) == first_id:
			hit_logged = hit_logged or is_equal_approx(float(row.get("damage", -1.0)), 4.0)
	_check(hit_logged, "nonlethal live HP polling still records hit and damage")
	first.receiver.apply_damage({"damage": 2.0, "style_event": "light"})
	first.receiver.apply_damage({"damage": 3.0, "style_event": "heavy"})
	await _frames(2)
	var merged := _hits_on(repo_path, first_id)
	_check(merged.size() == 3 and is_equal_approx(float(merged[1].get("damage", 0.0)), 2.0)
		and merged[1].get("move") == "light" and is_equal_approx(float(merged[2].get("damage", 0.0)), 3.0)
		and merged[2].get("move") == "heavy", "two hits on one tick are two rows: %s" % [merged])
	first.receiver.apply_damage({"damage": first.receiver.health, "style_event": "heavy"})
	await _frames(2)
	var active: Array = arena.get("grunts")
	_check(first.is_dead() and not active.has(first) and int(arena.get("kills")) == 1,
		"lethal HitReceiver result is erased by arena death before its next live HP poll")
	_check(first.receiver.apply_damage({"damage": 1.0}).is_empty(), "dead receiver cannot be killed twice")
	var death_frames := ceili(first.tuning.death_seconds * Engine.physics_ticks_per_second) + 3
	await _frames(death_frames)
	var second := arena.spawn_enemy(&"grunt", at) as AshGrunt
	var second_id := second.stable_id
	_check(second == first and second_id != first_id and second.receiver.is_alive(),
		"the actual enemy pool reuses the actor with a new stable ID and fresh health")
	second.receiver.apply_damage({"damage": second.receiver.health, "style_event": "heavy"})
	await _frames(2)
	_check(second.is_dead() and int(arena.get("kills")) == 2, "second life can die before even its first HP poll")

	for id: int in [first_id, second_id]:
		var blows := _hits_on(repo_path, id)
		var last: Dictionary = blows.back() if not blows.is_empty() else {}
		_check(is_zero_approx(float(last.get("hp_after", -1.0))) and last.get("lethal") == true
			and last.get("move") == "heavy", "killing blow on %d is logged: %s" % [id, last])

	var despawned := arena.spawn_enemy(&"grunt", at) as AshGrunt
	arena.despawn_enemy(despawned)
	var fallen := arena.spawn_enemy(&"grunt", at) as AshGrunt
	fallen.global_position.y = -10.0
	await _frames(2)
	var stats: AshRunStats = arena.get("stats")
	_check(not active.has(fallen) and int(arena.get("enemy_falls")) == 1 and int(arena.get("kills")) == 2 and stats.kills == 2,
		"living despawn and an out-of-bounds fall do not add an arena or results kill")
	var logger: PlaytestLogger = arena.get("logger")
	_check(logger._grunt_hp.size() <= active.size() and logger._grunt_states.size() <= active.size(),
		"per-enemy entries are pruned: hp=%d states=%d live=%d" % [logger._grunt_hp.size(), logger._grunt_states.size(), active.size()])
	var expected: Array[int] = [first_id, second_id]
	var actual := _kill_ids(_rows(repo_path))
	_check(actual == expected, "live sanitized repo log has each authoritative kill once: expected %s, got %s" % [expected, actual])
	return expected

func _hits_on(path: String, id: int) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for row: Dictionary in _named(_rows(path), "hit_dealt"):
		if int(row.get("grunt", -1)) == id:
			hits.append(row)
	return hits

func _check_run_events(checkout: String) -> void:
	var arena := StubArena.new()
	arena.souls = AshSoulDirector.new()
	var def := AshEncounterDef.new()
	arena.runner = AshEncounterRunner.new(def)
	var logger := PlaytestLogger.new(arena)
	root.add_child(arena)
	arena.add_child(logger)
	var path := checkout.path_join(logger.repo_log_path)
	await _frames(2)
	arena.wave = 1
	arena.grunts = [StubGrunt.new()]
	arena.add_child(arena.grunts[0])
	await _frames(2)
	arena.souls.absorb_started.emit()
	arena.souls.absorbed.emit(2, 6.0)
	arena.souls.absorb_lost.emit("hit")
	while arena.style_meter.rank_index == 0:
		arena.style_meter.record(&"issen_true")
		arena.style_meter.record(&"perfect_guard")
	await _frames(2)
	arena.elapsed = 12.5
	arena.runner.wave_cleared.emit(0)
	var rows := _rows(path)
	_check(_named(rows, "absorb_start").size() == 1, "absorb start is logged")
	var soul := _named(rows, "soul_absorbed")
	_check(soul.size() == 1 and int(soul[0].get("souls", 0)) == 2 and is_equal_approx(float(soul[0].get("heal", 0)), 6.0), "soul reward is logged")
	var lost := _named(rows, "absorb_lost")
	_check(lost.size() == 1 and lost[0].get("reason") == "hit", "interrupted absorb is logged with its reason")
	var rank := _named(rows, "style_rank")
	_check(rank.size() == 1 and rank[0].get("from") == "D" and rank[0].get("to") == arena.style_meter.rank_name(), "style rank change is logged: %s" % [rank])
	var cleared := _named(rows, "wave_clear")
	_check(cleared.size() == 1 and int(cleared[0].get("wave", 0)) == 1 and is_equal_approx(float(cleared[0].get("seconds", 0)), 12.5), "encounter wave clear time is logged: %s" % [cleared])
	# Endless has no runner: the wave is clear when its last enemy leaves.
	arena.runner = null
	arena.wave = 2
	arena.elapsed = 20.0
	await _frames(2)
	arena.elapsed = 27.0
	(arena.grunts.pop_back() as Node).queue_free()
	await _frames(3)
	cleared = _named(_rows(path), "wave_clear")
	_check(cleared.size() == 2 and int(cleared[1].get("wave", 0)) == 2 and is_equal_approx(float(cleared[1].get("seconds", 0)), 7.0), "endless wave clear time is logged once: %s" % [cleared])
	arena.souls.free()
	arena.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(path)

func _erase_fixture(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for child: String in DirAccess.get_directories_at(path):
		_erase_fixture(path.path_join(child))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

## Child writes a gameplay-shaped row then waits for the parent to kill it without _exit_tree.
func _abrupt_child(fixture: String) -> void:
	PlaytestLogger.log_dir = fixture.path_join("raw_child")
	PlaytestLogger.repo_checkout_fixture = fixture.path_join("checkout")
	var logger := PlaytestLogger.new()
	root.add_child(logger)
	if logger.repo_log_path.is_empty():
		quit(2)
		return
	logger._write({"event": "aerial", "kind": "jump", "weapon": "katana"})
	# No explicit flush: the parent is only signaled once the periodic batch made the row visible on disk.
	var repo_path := PlaytestLogger.repo_checkout_fixture.path_join(logger.repo_log_path)
	var deadline := Time.get_ticks_msec() + 8000
	while not FileAccess.get_file_as_string(repo_path).contains("\"jump\"") and Time.get_ticks_msec() < deadline:
		await process_frame
		OS.delay_msec(5)
	var marker := FileAccess.open(fixture.path_join("child_ready"), FileAccess.WRITE)
	marker.store_line(logger.repo_log_path)
	marker.close()

func _check_abrupt_stop(fixture: String, checkout: String) -> void:
	var args := PackedStringArray(["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
		"--script", SELF, "--", ABRUPT_CHILD, fixture])
	var pid := OS.create_process(OS.get_executable_path(), args)
	_check(pid > 0, "started separate Godot process for stop regression")
	if pid <= 0:
		return
	var marker := fixture.path_join("child_ready")
	var deadline := Time.get_ticks_msec() + 12000
	while not FileAccess.file_exists(marker) and OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		await process_frame
		OS.delay_msec(5)
	# File exists before its created buffer is closed. Wait for its complete single-line pointer.
	while FileAccess.file_exists(marker) and FileAccess.get_file_as_string(marker).strip_edges().is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
		OS.delay_msec(5)
	var relative_path := FileAccess.get_file_as_string(marker).strip_edges() if FileAccess.file_exists(marker) else ""
	# Successful OS.kill terminates the owned process; Godot on Unix may reap it in this call.
	# A subsequent is_process_running check on that non-child falsely logs an engine error.
	var killed := OS.is_process_running(pid) and OS.kill(pid) == OK
	_check(killed, "hard stopped a live Godot child, no graceful callback")
	if not relative_path.begins_with("docs/playtests/"):
		_check(false, "child signaled successful auto logging")
		return
	var rows := _rows(checkout.path_join(relative_path))
	_check(rows.size() == 2 and rows[0].get("event") == "session_start"
		and rows[1].get("event") == "aerial" and rows[1].get("kind") == "jump",
		"header and latest event survive a hard stop without a session_end row")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == ABRUPT_CHILD:
		_abrupt_child(args[1])
		return
	var tag := "playtest_auto_log_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var fixture := ProjectSettings.globalize_path("user://".path_join(tag))
	var checkout := fixture.path_join("checkout")
	var repo_dir := checkout.path_join("docs/playtests")
	IsolatedUserConfig.begin(tag)
	PlaytestLogger.log_dir = fixture.path_join("raw")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720",
		"max_fps": 60, "vsync": true, "render_scale": 1.0})
	GameSettings.set_effects_level(1)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true

	var console := Console.new()
	OS.add_logger(console)
	PlaytestLogger.log_dir = "user://%s/raw" % tag
	var ordinary := PlaytestLogger.new()
	root.add_child(ordinary)
	OS.remove_logger(console)
	var printed := "".join(PackedStringArray(console.lines))
	_check(printed.contains("PLAYTEST_LOG user://") and not printed.contains(ProjectSettings.globalize_path("user://")),
		"console names the log by its user:// path only")
	_check(not PlaytestLogger.wants_repo_log() and ordinary.repo_log_path.is_empty()
		and FileAccess.file_exists(ordinary.log_path), "regular headless/script runs only write private raw logs")
	ordinary.queue_free()
	await _frames(2)
	PlaytestLogger.log_dir = fixture.path_join("raw")

	PlaytestLogger.repo_checkout_fixture = checkout
	var no_git := PlaytestLogger.new()
	root.add_child(no_git)
	_check(no_git.repo_log_path.is_empty() and no_git.repo_log_error.contains("Git checkout")
		and not DirAccess.dir_exists_absolute(repo_dir), "missing checkout: no repo file, clear status")
	no_git.queue_free()
	await _frames(2)

	DirAccess.make_dir_recursive_absolute(checkout.path_join(".git"))
	var git_head := FileAccess.open(checkout.path_join(".git/HEAD"), FileAccess.WRITE)
	git_head.store_line("ref: refs/heads/main")
	git_head.close()
	DirAccess.make_dir_recursive_absolute(checkout.path_join("docs"))
	var blocker := FileAccess.open(repo_dir, FileAccess.WRITE)
	blocker.store_line("do not overwrite")
	blocker.close()
	var blocked := PlaytestLogger.new()
	root.add_child(blocked)
	_check(blocked.repo_log_path.is_empty() and blocked.repo_log_error.contains("Cannot write")
		and FileAccess.get_file_as_string(repo_dir).begins_with("do not overwrite")
		and FileAccess.file_exists(blocked.log_path), "unwritable destination does not prevent or overwrite raw logging")
	blocked.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(repo_dir)

	await _check_run_events(checkout)
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	await _frames(35)
	var arena: Node = current_scene
	var logger: PlaytestLogger = arena.get("logger")
	var menu: CanvasLayer = arena.get("pause_menu")
	var first_path := checkout.path_join(logger.repo_log_path)
	_check(logger.repo_log_path.begins_with("docs/playtests/") and FileAccess.file_exists(first_path)
		and DirAccess.get_files_at(repo_dir).size() == 1, "entering an arena records a repo log without an export click")
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	await _frames(50)
	var raw_path := logger.log_path
	var expected_kills := await _exercise_kills(arena, first_path)
	var player: Node = arena.get("player")
	player.dodge_denied.emit("issen_rhythm")
	player.dodge_denied.emit("no_charge")
	var refused := _named(_rows(first_path), "issen_refused")
	var denied := _named(_rows(first_path), "dodge_denied")
	_check(refused.size() == 1 and refused[0].get("reason") == "issen_rhythm" and denied.size() == 1
		and denied[0].get("reason") == "no_charge" and not logger._stats.inputs_rejected.has("dodge_issen_rhythm"),
		"a refused True Issen has its own row and is not a denied dodge: %s / %s" % [refused, denied])
	await _check_perf_config(first_path)
	logger._write({"event": "sample", "payload": {
		"local": "opened C:\\Users\\PrivateTester\\file", "log_path": "D:\\temp\\file",
		"nested": ["/home/private-user/file", "retained"], "physical_keycode": 32,
		"label": StringName("C:/VariantPrivateName/file"), "node": NodePath("root/VariantPrivateNode"),
		"packed": PackedStringArray(["retained-packed", "/tmp/VariantPrivatePacked"]),
		"object": RefCounted.new(),
	}})
	logger._write({"event": "future_user_event", "private": "DO_NOT_SHARE"})
	logger._write({"event": "key", "key": "NON_GAME_PHYSICAL_KEY", "action": "", "down": true})
	_flush_live()
	var before := FileAccess.get_file_as_string(first_path)
	var rows := _rows(first_path)
	var jump := false
	var landed := false
	var mapped_jump := false
	for row in rows:
		if row.get("event", "") == "aerial":
			jump = jump or row.get("kind") == "jump"
			landed = landed or row.get("kind") == "landed"
		if row.get("event", "") == "key":
			mapped_jump = mapped_jump or row.get("action") == "jump"
	_check(jump and landed and mapped_jump, "actual jump and landing are flushed before stopping")
	_check(not before.contains("PrivateTester") and not before.contains("private-user") and not before.contains("\"log_path\"")
		and not before.contains("physical_keycode") and not before.contains("\"key\":") and not before.contains("NON_GAME_PHYSICAL_KEY")
		and not before.contains("DO_NOT_SHARE") and not before.contains("VariantPrivate")
		and before.contains("retained-packed") and before.contains("\"object\":null"),
		"no paths, physical keys, unknown events or object dumps in repo file")
	var header: Dictionary = rows.front() if not rows.is_empty() else {}
	var revision := PlaytestLogger._source_revision()
	_check(header.get("event") == "session_start" and (revision.is_empty() or header.get("source_head") == revision),
		"automatic header keeps source build provenance")
	_check(String(header.get("character", "")) != "" and String(header.get("skin", "")) != "",
		"session_start names the fighter and skin")
	PlaytestLogger.note_model_load("smoke_model", 12.34)
	var found_load := false
	for row in _rows(first_path):
		found_load = found_load or (row.get("event") == "model_load" and row.get("model") == "smoke_model" and is_equal_approx(float(row.get("load_ms", 0)), 12.3))
	_check(found_load, "model_load is written with its load time")
	_key(KEY_ESCAPE, true)
	for _frame in 3:
		await process_frame
	_key(KEY_ESCAPE, false)
	await process_frame
	var status: Label = menu.get("_log_status")
	_check(menu.is_open() and status.is_visible_in_tree() and status.text == "Recording: " + logger.repo_log_path,
		"Escape shows the recording path instead of an export action")
	menu.resume()
	arena.restart()
	await scene_changed
	await _frames(3)
	var next_logger: PlaytestLogger = current_scene.get("logger")
	var second_path := checkout.path_join(next_logger.repo_log_path)
	var stopped_first := FileAccess.get_file_as_string(first_path)
	_check(first_path != second_path and stopped_first.begins_with(before) and stopped_first.contains("session_end")
		and not FileAccess.get_file_as_string(second_path).contains("retained")
		and DirAccess.get_files_at(repo_dir).size() == 2, "actual restart keeps first session and creates one separate file")
	for path: String in [first_path, raw_path]:
		var closed_rows := _rows(path)
		var closed_kills := _kill_ids(closed_rows)
		var footer_kills := _footer_kills(closed_rows)
		_check(closed_kills == expected_kills and footer_kills == expected_kills.size(),
			"%s closed log has exact kills and footer: rows=%s footer=%d" % [
				"repo" if path == first_path else "raw", closed_kills, footer_kills])
	_check(_perf_snapshots(raw_path) == _perf_snapshots(first_path),
		"sanitized and raw FPS samples have the same allowlisted options")
	await _frames(125)
	var restarted_samples := _samples(second_path)
	var restarted_perf := _perf_snapshots(second_path)
	_check(restarted_samples.size() >= 2 and restarted_samples[0].has("perf_config") and restarted_perf.size() == 1
		and int(restarted_perf[0].get("max_fps", -1)) == 30 and int(restarted_perf[0].get("effects_level", -1)) == 2,
		"restart writes a fresh first snapshot using current options, then omits repeats")
	await _check_abrupt_stop(fixture, checkout)
	_check(FileAccess.get_file_as_string(first_path) == stopped_first and DirAccess.get_files_at(repo_dir).size() == 3,
		"stopped child does not overwrite the prior two session files")

	var short_read := PlaytestLogger.new()
	root.add_child(short_read)
	_check(short_read._repo_file != null and short_read.repo_log_error.is_empty(), "independent header readback confirms initial logging")
	short_read._repo_expected_bytes += 1 # Model a flush that reported no error but left fewer bytes visible.
	short_read._write({"event": "aerial", "kind": "jump"})
	short_read._write({"event": "pause"}) # a flush that verifies
	_check(short_read._repo_file == null and short_read.repo_log_error.contains("could not be verified")
		and FileAccess.get_file_as_string(short_read.log_path).contains("jump"),
		"short readback disables only the repo sink and keeps the private log running")
	short_read.queue_free()
	current_scene.queue_free()
	await _frames(3)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestLogger.repo_checkout_fixture = ""
	_erase_fixture(fixture)
	IsolatedUserConfig.end()
	quit(1 if _failures > 0 else 0)
