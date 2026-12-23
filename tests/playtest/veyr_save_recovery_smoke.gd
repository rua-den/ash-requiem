extends SmokeBase
## A failed publication never costs the only Veyr save. Uses its own throwaway files.

const Store := preload("res://game/campaign/veyr/logic/run_store.gd")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Garden := preload("res://game/campaign/garden/logic/run.gd")

## Fails the next `fails` publications. With `removes` it does it the way Godot's Windows rename
## does: the save is already gone when the move fails.
class FlakyStore extends Store:
	var fails: int = 0
	var removes: bool = true

	func _publish(staged: String) -> Error:
		if fails <= 0:
			return super(staged)
		fails -= 1
		if removes:
			DirAccess.remove_absolute(_path)
		return FAILED

var _path: String

func _run() -> void:
	_path = "user://iso_veyr_recovery_%d.cfg" % OS.get_process_id()
	_wipe()
	_test_failed_publication()
	_test_first_write()
	_test_staged_never_beats_the_save()
	_test_half_written_without_save()
	_test_readers()
	_wipe()
	_finish("VEYR_SAVE_RECOVERY")

func _wipe() -> void:
	for file_name: String in DirAccess.get_files_at("user://"):
		if file_name.begins_with(_path.get_file()):
			DirAccess.remove_absolute("user://" + file_name)

func _files() -> int:
	var count := 0
	for file_name: String in DirAccess.get_files_at("user://"):
		count += int(file_name.begins_with(_path.get_file()))
	return count

func _read_n(store: Store) -> int:
	var record: Dictionary = store.read()
	return record["state"]["n"] if record["error"] == OK else -1

func _store_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _test_failed_publication() -> void:
	var store := FlakyStore.new(_path)
	_check(store.write({"n": 1}) == OK, "a normal write")
	_check(_files() == 1, "leaves only the save under its normal name")
	store.fails = 1
	store.removes = false
	_check(store.write({"n": 2}) != OK and _read_n(store) == 1 and _files() == 1, "save untouched: old save stays, staged copy dropped")
	store.fails = 3
	store.removes = true
	_check(store.write({"n": 3}) != OK and not FileAccess.file_exists(_path), "save removed: write reports the failure")
	_check(_read_n(store) == 3 and not FileAccess.file_exists(_path), "read falls back while it cannot be put back")
	_check(store.write({"n": 4}) != OK and _files() == 1, "a second failure keeps one copy, the newer")
	_check(_read_n(Store.new(_path)) == 4, "the next launch reads it")
	_check(FileAccess.file_exists(_path) and _files() == 1, "and puts it back under the normal name")
	_wipe()

func _test_first_write() -> void:
	var store := FlakyStore.new(_path)
	store.fails = 1
	_check(store.write({"n": 1}) != OK and _files() == 0, "a failed first write leaves no save behind")

func _test_staged_never_beats_the_save() -> void:
	var store := Store.new(_path)
	store.write({"n": 1})
	var sha := FileAccess.get_sha256(_path)
	DirAccess.copy_absolute(_path, _path + ".1.1.pending")
	_store_text(_path + ".1.1.pending", FileAccess.get_file_as_string(_path).replace("1\n}", "9\n}"))
	_store_text(_path + ".2.2.pending", "[campaign]\nstate={")
	_check(_read_n(store) == 1 and FileAccess.get_sha256(_path) == sha, "a stale or half copy loses to a good save")
	_check(store.write({"n": 2}) == OK and _files() == 1, "the next good write clears the leftovers")
	_wipe()

func _test_half_written_without_save() -> void:
	_store_text(_path + ".2.2.pending", "[campaign]\nschema=1\nrevision=\"Veyr R03\"\nstate={")
	var store := Store.new(_path)
	_check(store.read()["error"] == ERR_FILE_NOT_FOUND and not FileAccess.file_exists(_path), "a half copy is not a save")
	_wipe()

## A real completed save that exists only as a staged copy.
func _test_readers() -> void:
	var run := Run.new(_path)
	var state: Dictionary = run._snapshot()
	state.merge({"opening_films": 2, "checkpoint": "CP2", "map": 2, "chapter_complete": true, "outro_seen": true,
		"cleared_groups": {"02b": true, "04c": true, "05e": true, "06": true},
		"entitlements": {Run.SEAL_I: true}}, true)
	_check(Store.new(_path).write(state) == OK, "write a completed chapter")
	var bytes := FileAccess.get_file_as_bytes(_path)
	DirAccess.rename_absolute(_path, _path + ".3.3.pending")
	_check(Garden.unlocked(_path), "the Garden stays unlocked")
	_check(FileAccess.get_file_as_bytes(_path) == bytes, "recovered byte for byte")
	DirAccess.rename_absolute(_path, _path + ".3.3.pending")
	var loaded := Run.new(_path)
	_check(loaded.load_save() == OK and loaded.outro_seen, "menu and chapter load it")
	_wipe()
