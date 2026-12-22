extends RefCounted
## One Campaign-only config. A complete sibling file is flushed before publication;
## an interrupted write leaves the last committed file available to the next launch.

const DEFAULT_PATH := "user://veyr_r03.cfg"
const SCHEMA := 1
const REVISION := "Veyr R03"
const SECTION := "campaign"

var _path: String
var _staging_path: String

func _init(path: String) -> void:
	_path = path
	if not path.is_empty():
		_staging_path = "%s.%d.%d.pending" % [path, OS.get_process_id(), get_instance_id()]

func read() -> Dictionary:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return {"error": ERR_FILE_NOT_FOUND}
	var cfg: ConfigFile = ConfigFile.new()
	var error: Error = cfg.load(_path)
	if error != OK:
		return {"error": error}
	if cfg.get_value(SECTION, "schema", 0) != SCHEMA or cfg.get_value(SECTION, "revision", "") != REVISION:
		return {"error": ERR_FILE_UNRECOGNIZED}
	var state: Variant = cfg.get_value(SECTION, "state", {})
	if not (state is Dictionary) or state.is_empty():
		return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "state": state}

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
	if error == OK:
		error = DirAccess.rename_absolute(_staging_path, _path)
	if error != OK:
		DirAccess.remove_absolute(_staging_path)
	return error
