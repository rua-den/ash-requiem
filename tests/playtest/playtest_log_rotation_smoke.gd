extends SmokeBase
## The private log folder keeps the newest sessions only, and each session says which difficulty it was played on.

var _dir := ""

func _run() -> void:
	IsolatedUserConfig.begin("log_rotation")
	_dir = "user://log_rotation_%d" % OS.get_process_id()
	var old := PlaytestLogger.log_dir
	PlaytestLogger.log_dir = _dir
	DirAccess.make_dir_recursive_absolute(_dir)
	_wipe()
	var keep: int = PlaytestLogger.KEEP_LOGS
	for i: int in keep + 4:
		_touch("session_2000-01-01_00-00-%02d.jsonl" % i)
	_touch("notes.txt")
	var saved := GameSettings.difficulty()
	GameSettings.set_difficulty(&"hard")

	var logger := PlaytestLogger.new()
	root.add_child(logger)
	await _frames(2)
	var path: String = logger.log_path
	logger.flush_now()
	var header: Variant = JSON.parse_string(FileAccess.get_file_as_string(path).get_slice("\n", 0))
	_check(header is Dictionary and header.get("difficulty") == "hard", "session_start records the difficulty: %s" % [header])
	var names := Array(DirAccess.get_files_at(_dir))
	var sessions := names.filter(func(name: String) -> bool: return name.begins_with("session_"))
	_check(sessions.size() == keep and path.get_file() in sessions, "%d sessions kept, the new one included (%d)" % [keep, sessions.size()])
	_check(not "session_2000-01-01_00-00-04.jsonl" in names and "session_2000-01-01_00-00-05.jsonl" in names,
		"the oldest go first")
	_check("notes.txt" in names, "other files are left alone")

	logger.queue_free()
	await _frames(2)
	GameSettings.set_difficulty(saved)
	_wipe()
	DirAccess.remove_absolute(_dir)
	PlaytestLogger.log_dir = old
	IsolatedUserConfig.end()
	_finish("playtest_log_rotation_smoke")

func _touch(name: String) -> void:
	var file := FileAccess.open(_dir.path_join(name), FileAccess.WRITE)
	file.store_string("{}\n")
	file.close()

func _wipe() -> void:
	for name: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(name))
