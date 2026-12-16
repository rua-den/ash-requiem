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
	var tag := "playtest_export_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var fixture := ProjectSettings.globalize_path("user://".path_join(tag))
	var checkout := fixture.path_join("checkout")
	var export_dir := checkout.path_join("docs/playtests")
	var raw_dir := fixture.path_join("raw")
	PlaytestLogger.log_dir = raw_dir
	PlaytestLogger.export_checkout_override = checkout
	DirAccess.make_dir_recursive_absolute(checkout)
	DirAccess.make_dir_recursive_absolute(checkout.path_join(".git"))
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	var revision := PlaytestLogger._source_revision()
	var checkout_marker := ProjectSettings.globalize_path("res://.git")
	if FileAccess.file_exists(checkout_marker) or DirAccess.dir_exists_absolute(checkout_marker):
		_check(PlaytestLogger._is_sha(revision), "source trace is a valid checkout SHA, not a path")
	var arena := (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(35)
	var logger: PlaytestLogger = arena.get("logger")
	var menu: CanvasLayer = arena.get("pause_menu")
	_check(logger != null and menu.get("playtest_logger") == logger, "pause is bound to the current Arena logger")
	_check(logger.log_path.get_base_dir() == raw_dir and FileAccess.file_exists(logger.log_path)
		and not DirAccess.dir_exists_absolute(export_dir), "opening an arena leaves only a private raw log outside the checkout")
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	await _frames(50)
	logger._write({"event": "privacy_fixture", "payload": {"local": "opened C:\\Users\\SensitiveWindowsUser\\file", "log_path": "D:\\temp\\file", "nested": ["/home/private-test/file", "invariant"]}})
	_key(KEY_ESCAPE, true)
	for _frame in 3:
		await process_frame
	_key(KEY_ESCAPE, false)
	await process_frame
	var button: Button = menu.get("_log_button")
	_check(button != null and button.is_visible_in_tree(), "Editor runtime shows Export Playtest Log in pause")
	if button != null:
		button.pressed.emit()
	var status: Label = menu.get("_log_status")
	_check(status.text.contains("Git checkout") and not DirAccess.dir_exists_absolute(export_dir), "source without Git HEAD gets a clear error and no snapshot")
	var git_head := FileAccess.open(checkout.path_join(".git/HEAD"), FileAccess.WRITE)
	git_head.store_line("ref: refs/heads/main")
	git_head.close()
	# A file in place of the destination directory is a portable failure-control fixture, even for root.
	DirAccess.make_dir_recursive_absolute(checkout.path_join("docs"))
	var blocking_file := FileAccess.open(export_dir, FileAccess.WRITE)
	blocking_file.store_line("do not overwrite this")
	blocking_file.close()
	if button != null:
		button.pressed.emit()
	_check(status.text.contains("Cannot write docs/playtests") and FileAccess.get_file_as_string(export_dir).begins_with("do not overwrite"), "blocked folder gives an error without overwriting")
	DirAccess.remove_absolute(export_dir)
	if button != null:
		button.pressed.emit()
	var copies := DirAccess.get_files_at(export_dir)
	_check(copies.size() == 1 and copies[0].ends_with(".jsonl"), "explicit export click leaves exactly one JSONL in the checkout")
	if copies.size() == 1:
		var export_path := export_dir.path_join(copies[0])
		_check(status.text == "Saved: docs/playtests/" + copies[0], "pause status shows the Git-relative export path")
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
		_check(newer.get_base_dir() == export_dir and not newer.ends_with(copies[0]), "exporting again stays in the checkout and does not overwrite")
		var completed := DirAccess.get_files_at(export_dir)
		logger._file.store_line("{")
		_check(logger.export_snapshot().is_empty() and DirAccess.get_files_at(export_dir) == completed,
			"malformed raw row publishes neither a partial JSONL nor a temporary file")
		var next_arena := (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
		arena.queue_free()
		await _frames(3)
		root.add_child(next_arena)
		await _frames(3)
		var next_logger: PlaytestLogger = next_arena.get("logger")
		var next_menu: CanvasLayer = next_arena.get("pause_menu")
		_check(next_menu.get("playtest_logger") == next_logger, "new arena binds its own logger")
		var next_path := next_logger.export_snapshot()
		_check(next_path.get_base_dir() == export_dir and not next_path.ends_with(copies[0]) and not FileAccess.get_file_as_string(next_path).contains("privacy_fixture"), "new run exports no old rows")
		next_arena.queue_free()
	else:
		menu.resume()
		arena.queue_free()
	await _frames(3)
	for folder: String in [raw_dir, export_dir, checkout.path_join("docs"), checkout.path_join(".git"), checkout, fixture]:
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(file))
			DirAccess.remove_absolute(folder)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestLogger.export_checkout_override = ""
	IsolatedUserConfig.end()
	quit(1 if _failures > 0 else 0)
