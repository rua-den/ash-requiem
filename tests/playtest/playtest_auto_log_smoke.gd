extends SceneTree

const SELF := "res://tests/playtest/playtest_auto_log_smoke.gd"
const ABRUPT_CHILD := "auto-log-abrupt-child"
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
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true

	var ordinary := PlaytestLogger.new()
	root.add_child(ordinary)
	_check(not PlaytestLogger.wants_repo_log() and ordinary.repo_log_path.is_empty()
		and FileAccess.file_exists(ordinary.log_path), "regular headless/script runs only write private raw logs")
	ordinary.queue_free()
	await _frames(2)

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
	logger._write({"event": "sample", "payload": {
		"local": "opened C:\\Users\\PrivateTester\\file", "log_path": "D:\\temp\\file",
		"nested": ["/home/private-user/file", "retained"], "physical_keycode": 32,
		"label": StringName("C:/VariantPrivateName/file"), "node": NodePath("root/VariantPrivateNode"),
		"packed": PackedStringArray(["retained-packed", "/tmp/VariantPrivatePacked"]),
		"object": RefCounted.new(),
	}})
	logger._write({"event": "future_user_event", "private": "DO_NOT_SHARE"})
	logger._write({"event": "key", "key": "NON_GAME_PHYSICAL_KEY", "action": "", "down": true})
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
	await _check_abrupt_stop(fixture, checkout)
	_check(FileAccess.get_file_as_string(first_path) == stopped_first and DirAccess.get_files_at(repo_dir).size() == 3,
		"stopped child does not overwrite the prior two session files")

	var short_read := PlaytestLogger.new()
	root.add_child(short_read)
	_check(short_read._repo_file != null and short_read.repo_log_error.is_empty(), "independent header readback confirms initial logging")
	short_read._repo_expected_bytes += 1 # Model a flush that reported no error but left fewer bytes visible.
	short_read._repo_verify_at_ms = 0
	short_read._write({"event": "aerial", "kind": "jump"})
	short_read._file.flush()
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
