extends RefCounted
## One Campaign-only config. A complete sibling file is flushed before publication. Godot replaces
## a file on Windows by deleting it and then renaming, so a missing save with a whole staged sibling
## is an interrupted publication: it is read from there and put back. Until a newer whole copy is in
## place that sibling is never opened for writing or removed. A save that exists always wins.

const DEFAULT_PATH := "user://veyr_r03.cfg"
const SCHEMA := 1
const REVISION := "Veyr R03"
const SECTION := "campaign"

var _path: String
var _staging_path: String
## Used when the newest whole copy already sits at _staging_path.
var _spare_path: String

func _init(path: String) -> void:
	_path = path
	if not path.is_empty():
		var stem: String = "%s.%d.%d" % [path, OS.get_process_id(), get_instance_id()]
		_staging_path = stem + ".pending"
		_spare_path = stem + ".spare.pending"

func read() -> Dictionary:
	if _path.is_empty():
		return {"error": ERR_FILE_NOT_FOUND}
	if FileAccess.file_exists(_path):
		return _read_file(_path)
	var source: String = _newest(_staged_files())
	if source.is_empty():
		return {"error": ERR_FILE_NOT_FOUND}
	var record: Dictionary = _read_file(source)
	# Best effort: if the copy cannot be moved back yet, it stays and is read again next time.
	_publish(source)
	return record

## Renames the copy read() would use, keeping it. Only for a save the run has refused.
func set_aside() -> Error:
	var source: String = _path if FileAccess.file_exists(_path) else _newest(_staged_files())
	if source.is_empty():
		return ERR_FILE_NOT_FOUND
	return DirAccess.rename_absolute(source, "%s.unreadable-%d-%d" % [source, Time.get_unix_time_from_system(), Time.get_ticks_usec()])

func _staged_files() -> PackedStringArray:
	var found := PackedStringArray()
	var folder: String = _path.get_base_dir()
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.begins_with(_path.get_file() + ".") and file_name.ends_with(".pending"):
			found.append(folder.path_join(file_name))
	return found

## The whole copy written last, or "". The save carries no serial, so modification time decides.
func _newest(candidates: PackedStringArray) -> String:
	var newest: String = ""
	var newest_time: int = -1
	for candidate: String in candidates:
		var time: int = FileAccess.get_modified_time(candidate)
		if time > newest_time and _read_file(candidate)["error"] == OK:
			newest = candidate
			newest_time = time
	return newest

func _read_file(source: String) -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	var error: Error = cfg.load(source)
	if error != OK:
		return {"error": error}
	# Types first: comparing a String with an int is a script error.
	var schema: Variant = cfg.get_value(SECTION, "schema", 0)
	var revision: Variant = cfg.get_value(SECTION, "revision", "")
	if typeof(schema) != TYPE_INT or typeof(revision) != TYPE_STRING or schema != SCHEMA or revision != REVISION:
		return {"error": ERR_FILE_UNRECOGNIZED}
	var state: Variant = cfg.get_value(SECTION, "state", {})
	if not (state is Dictionary) or state.is_empty():
		return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "state": state}

func write(state: Dictionary, require_publication: bool = false) -> Error:
	if _path.is_empty():
		return OK
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(SECTION, "schema", SCHEMA)
	cfg.set_value(SECTION, "revision", REVISION)
	cfg.set_value(SECTION, "state", state)
	var text: String = cfg.encode_to_text()
	var older: PackedStringArray = _staged_files()
	var newest: String = _newest(older)
	var target: String = _spare_path if newest == _staging_path else _staging_path
	if require_publication:
		target = _staging_path.trim_suffix(".pending") + ".unpublished"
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
	if require_publication:
		if error == OK:
			return _publish_strict(target, older)
		DirAccess.remove_absolute(target)
		return error
	var staged: bool = error == OK
	var published: bool = FileAccess.file_exists(_path)
	if staged:
		error = _publish(target)
	# With no save left, a whole new copy stays if it takes over from the save or from an older copy.
	var keep: bool = staged and not FileAccess.file_exists(_path) and (published or not newest.is_empty())
	if error == OK or keep:
		for old: String in older:
			if old != target:
				DirAccess.remove_absolute(old)
	else:
		DirAccess.remove_absolute(target)
	return error

## A failed New Game+ selection can recover only the old save. On Windows a
## failed replace can delete the destination, so retain a verified rollback copy.
func _publish_strict(target: String, older: PackedStringArray) -> Error:
	var rollback: String = _staging_path.trim_suffix(".pending") + ".rollback.pending"
	if FileAccess.file_exists(_path):
		var error: Error = DirAccess.copy_absolute(_path, rollback)
		if error == OK and FileAccess.get_file_as_string(rollback) != FileAccess.get_file_as_string(_path):
			error = ERR_FILE_CANT_WRITE
		if error != OK:
			if FileAccess.file_exists(rollback):
				DirAccess.remove_absolute(rollback)
			DirAccess.remove_absolute(target)
			return error
		for old: String in older:
			if old != rollback:
				DirAccess.remove_absolute(old)
		older = PackedStringArray([rollback])
	var error: Error = _publish(target)
	if error == OK:
		for old: String in older:
			DirAccess.remove_absolute(old)
	else:
		DirAccess.remove_absolute(target)
		if FileAccess.file_exists(_path) and FileAccess.file_exists(rollback):
			DirAccess.remove_absolute(rollback)
	return error

## Separate so a smoke can fail it: Godot's rename can remove the old save and then fail.
func _publish(staged: String) -> Error:
	return DirAccess.rename_absolute(staged, _path)
