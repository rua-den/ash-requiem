extends RefCounted
## The Garden's own config; the Veyr save is never touched. A complete sibling file is flushed
## before publication. Godot replaces a file on Windows by deleting it and then renaming, so a
## missing save with a whole staged sibling is an interrupted publication and is read from there.
## Until a newer whole copy is in place that sibling is never opened for writing or removed.

const DEFAULT_PATH := "user://garden_r01.cfg"
const SCHEMA := 1
const REVISION := "Garden R01"
const SECTION := "garden"

var _path: String
var _section: String
var _revision: String
var _staging_path: String
## Used when the newest whole copy already sits at _staging_path.
var _spare_path: String

## Another chapter passes its own section and revision; the defaults are the Garden's.
func _init(path: String, section: String = SECTION, revision: String = REVISION) -> void:
	_path = path
	_section = section
	_revision = revision
	if not path.is_empty():
		var stem: String = "%s.%d.%d" % [path, OS.get_process_id(), get_instance_id()]
		_staging_path = stem + ".pending"
		_spare_path = stem + ".spare.pending"

## {"error", "state", "source"}; "source" is the file that was looked at, and is never modified.
func read() -> Dictionary:
	if _path.is_empty():
		return {"error": ERR_FILE_NOT_FOUND}
	if FileAccess.file_exists(_path):
		return _read_file(_path)
	return _newest(_staged_files())

func _staged_files() -> PackedStringArray:
	var found := PackedStringArray()
	var folder: String = _path.get_base_dir()
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.begins_with(_path.get_file() + ".") and file_name.ends_with(".pending"):
			found.append(folder.path_join(file_name))
	return found

## The whole copy written last: by serial, since modification times have one-second steps.
func _newest(candidates: PackedStringArray) -> Dictionary:
	var newest: Dictionary = {"error": ERR_FILE_NOT_FOUND}
	var newest_order: Array = [-1, -1]
	for candidate: String in candidates:
		var record: Dictionary = _read_file(candidate)
		var order: Array = [record.get("serial", 0), FileAccess.get_modified_time(candidate)]
		if record["error"] == OK and order > newest_order:
			newest = record
			newest_order = order
	return newest

func _read_file(source: String) -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	var error: Error = cfg.load(source)
	if error != OK:
		return {"error": error, "source": source}
	# Types first: comparing a String with an int is a script error.
	var schema: Variant = cfg.get_value(_section, "schema", 0)
	var revision: Variant = cfg.get_value(_section, "revision", "")
	if typeof(schema) != TYPE_INT or typeof(revision) != TYPE_STRING or schema != SCHEMA or revision != _revision:
		return {"error": ERR_FILE_UNRECOGNIZED, "source": source}
	var state: Variant = cfg.get_value(_section, "state", {})
	if typeof(state) != TYPE_DICTIONARY or (state as Dictionary).is_empty():
		return {"error": ERR_FILE_CORRUPT, "source": source}
	var serial: Variant = cfg.get_value(_section, "serial", 0)
	return {"error": OK, "state": state, "source": source, "serial": serial if typeof(serial) == TYPE_INT else 0}

func write(state: Dictionary) -> Error:
	if _path.is_empty():
		return OK
	var older: PackedStringArray = _staged_files()
	var newest: Dictionary = _newest(older)
	var target: String = _spare_path if newest.get("source", "") == _staging_path else _staging_path
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(_section, "schema", SCHEMA)
	cfg.set_value(_section, "revision", _revision)
	cfg.set_value(_section, "serial", newest.get("serial", 0) + 1)
	cfg.set_value(_section, "state", state)
	var text: String = cfg.encode_to_text()
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_string(text)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	# Read back: a failed flush is not always reported, and older copies are removed on this word.
	if error == OK and (not stored or FileAccess.get_file_as_string(target) != text):
		error = ERR_FILE_CANT_WRITE
	var staged: bool = error == OK
	var published: bool = FileAccess.file_exists(_path)
	if staged:
		error = _publish(target)
	# With no save left, a whole new copy stays if it takes over from the save or from an older copy.
	var keep: bool = staged and not FileAccess.file_exists(_path) and (published or newest["error"] == OK)
	if error == OK or keep:
		for old: String in older:
			if old != target:
				DirAccess.remove_absolute(old)
	else:
		DirAccess.remove_absolute(target)
	return error

## Separate so a smoke can fail it: Godot's rename can remove the old save and then fail.
func _publish(staged: String) -> Error:
	return DirAccess.rename_absolute(staged, _path)
