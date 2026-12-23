extends RefCounted
## The Garden's own config; the Veyr save is never touched. A complete sibling file is flushed
## before publication. Godot replaces a file on Windows by deleting it and then renaming, so a
## missing save with a whole staged sibling is an interrupted publication and is read from there.

const DEFAULT_PATH := "user://garden_r01.cfg"
const SCHEMA := 1
const REVISION := "Garden R01"
const SECTION := "garden"

var _path: String
var _staging_path: String

func _init(path: String) -> void:
	_path = path
	if not path.is_empty():
		_staging_path = "%s.%d.%d.pending" % [path, OS.get_process_id(), get_instance_id()]

## {"error", "state", "source"}; "source" is the file that was looked at, and is never modified.
func read() -> Dictionary:
	if _path.is_empty():
		return {"error": ERR_FILE_NOT_FOUND}
	if FileAccess.file_exists(_path):
		return _read_file(_path)
	var newest: Dictionary = {"error": ERR_FILE_NOT_FOUND}
	var newest_time: int = -1
	var folder: String = _path.get_base_dir()
	for file_name: String in DirAccess.get_files_at(folder):
		if not (file_name.begins_with(_path.get_file() + ".") and file_name.ends_with(".pending")):
			continue
		var candidate: String = folder.path_join(file_name)
		var record: Dictionary = _read_file(candidate)
		var time: int = FileAccess.get_modified_time(candidate)
		if record["error"] == OK and time > newest_time:
			newest = record
			newest_time = time
	return newest

func _read_file(source: String) -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	var error: Error = cfg.load(source)
	if error != OK:
		return {"error": error, "source": source}
	# Types first: comparing a String with an int is a script error.
	var schema: Variant = cfg.get_value(SECTION, "schema", 0)
	var revision: Variant = cfg.get_value(SECTION, "revision", "")
	if typeof(schema) != TYPE_INT or typeof(revision) != TYPE_STRING or schema != SCHEMA or revision != REVISION:
		return {"error": ERR_FILE_UNRECOGNIZED, "source": source}
	var state: Variant = cfg.get_value(SECTION, "state", {})
	if typeof(state) != TYPE_DICTIONARY or (state as Dictionary).is_empty():
		return {"error": ERR_FILE_CORRUPT, "source": source}
	return {"error": OK, "state": state, "source": source}

func write(state: Dictionary) -> Error:
	if _path.is_empty():
		return OK
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(SECTION, "schema", SCHEMA)
	cfg.set_value(SECTION, "revision", REVISION)
	cfg.set_value(SECTION, "state", state)
	var file: FileAccess = FileAccess.open(_staging_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_string(cfg.encode_to_text())
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if not stored and error == OK:
		error = ERR_FILE_CANT_WRITE
	var published: bool = FileAccess.file_exists(_path)
	if error == OK:
		error = DirAccess.rename_absolute(_staging_path, _path)
	# If the failed rename already removed the old save, the staged file is the only copy left.
	if error != OK and not (published and not FileAccess.file_exists(_path)):
		DirAccess.remove_absolute(_staging_path)
	return error
