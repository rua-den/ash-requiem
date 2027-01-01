extends SmokeBase

# Every game script must compile. A script no focused smoke loads can otherwise ship broken (companion.gd did).
#   godot --headless --path . --script res://tests/playtest/script_parse_smoke.gd

func _run() -> void:
	_scan("res://game")
	_finish("SCRIPT_PARSE")

func _scan(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub)
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):
			continue
		var script := load(dir + "/" + file) as GDScript
		_check(script != null and script.can_instantiate(), dir + "/" + file)
