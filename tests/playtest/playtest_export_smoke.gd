extends SceneTree

var _failures := 0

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

func _rows(path: String) -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		while file.get_position() < file.get_length():
			var parsed: Variant = JSON.parse_string(file.get_line())
			if parsed is Dictionary:
				data.append(parsed)
	return data

func _run() -> void:
	IsolatedUserConfig.begin("playtest_export_smoke")
	var fixture := "user://playtest_export_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	PlaytestLogger.log_dir = fixture.path_join("logs")
	PlaytestLogger.export_dir = fixture.path_join("exports")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	var revision := PlaytestLogger._source_revision()
	var checkout_marker := ProjectSettings.globalize_path("res://.git")
	if FileAccess.file_exists(checkout_marker) or DirAccess.dir_exists_absolute(checkout_marker):
		_check(PlaytestLogger._is_sha(revision), "source trace is a valid checkout SHA, not a path")
	var arena := (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(35)
	var logger: PlaytestLogger = arena.get("logger")
	var menu: CanvasLayer = arena.get("pause_menu")
	_check(logger != null and menu.get("playtest_logger") == logger, "pause is bound to the current Arena logger")
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	await _frames(50)
	logger._write({"event": "privacy_fixture", "payload": {"local": "opened C:\\Users\\SensitiveWindowsUser\\file", "log_path": "D:\\temp\\file", "nested": ["/home/private-test/file", "invariant"]}})
	menu.open()
	var button: Button = menu.get("_log_button")
	_check(button != null and button.is_visible_in_tree(), "Editor runtime shows Export Playtest Log in pause")
	if button != null:
		button.pressed.emit()
	var copies := DirAccess.get_files_at(PlaytestLogger.export_dir)
	_check(copies.size() == 1, "export click writes exactly one JSONL snapshot")
	if copies.size() == 1:
		var export_path := PlaytestLogger.export_dir.path_join(copies[0])
		var before := FileAccess.get_file_as_string(export_path)
		var rows := _rows(export_path)
		var jump := false
		var landed := false
		var mapped_jump := false
		var keys_redacted := true
		for row in rows:
			if row.get("event", "") == "key":
				mapped_jump = mapped_jump or row.get("action") == "jump"
				keys_redacted = keys_redacted and not row.has("key") and not String(row.get("action", "")).is_empty()
			if row.get("event", "") == "aerial":
				jump = jump or row.get("kind") == "jump"
				landed = landed or (row.get("kind") == "landed" and float(row.get("fall_speed_mps", 0.0)) > 0.0)
		_check(jump and landed, "real jump input and landing are recorded inside the same session")
		_check(mapped_jump and keys_redacted, "mapped action is retained without physical key disclosure")
		_check(not before.contains("SensitiveWindowsUser") and not before.contains("private-test") and not before.contains("\"log_path\"") and before.contains("invariant"), "export removes absolute paths and leaves ordinary telemetry")
		_check(not rows.is_empty() and rows.front().get("event") == "session_start" and rows.back().get("event") == "session_snapshot", "snapshot has one original header and a snapshot footer")
		menu.resume()
		await _frames(3)
		_check(FileAccess.get_file_as_string(export_path) == before, "resuming play does not mutate already-exported file")
		var newer := logger.export_snapshot()
		_check(not newer.is_empty() and not newer.ends_with(copies[0]), "exporting again does not overwrite")
		var next_arena := (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
		arena.queue_free()
		await _frames(3)
		root.add_child(next_arena)
		await _frames(3)
		var next_logger: PlaytestLogger = next_arena.get("logger")
		var next_menu: CanvasLayer = next_arena.get("pause_menu")
		_check(next_menu.get("playtest_logger") == next_logger, "new arena binds its own logger")
		var next_path := next_logger.export_snapshot()
		_check(not next_path.is_empty() and not next_path.ends_with(copies[0]) and not FileAccess.get_file_as_string(next_path).contains("privacy_fixture"), "new run exports no old rows")
		next_arena.queue_free()
	else:
		menu.resume()
		arena.queue_free()
	await _frames(3)
	for folder: String in [PlaytestLogger.log_dir, PlaytestLogger.export_dir]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(fixture)
	IsolatedUserConfig.end()
	quit(1 if _failures > 0 else 0)
