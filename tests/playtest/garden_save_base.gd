extends SmokeBase
## Shared by the garden_save_* smokes: throwaway save files, a real completed Veyr save whose
## bytes must never change, and drivers for the Garden run.

const Run := preload("res://game/campaign/garden/logic/run.gd")
const Veyr := preload("res://game/campaign/veyr/logic/run.gd")

var _save_path: String
var _veyr_path: String
var _veyr_sha: String

func _setup(tag: String) -> void:
	var stem := "user://iso_%s_%d" % [tag, OS.get_process_id()]
	_save_path = stem + "_garden.cfg"
	_veyr_path = stem + "_veyr.cfg"
	_wipe()
	_complete_veyr(_veyr_path)
	_veyr_sha = FileAccess.get_sha256(_veyr_path)
	_check(Run.DATA.validate().is_empty(), "Garden encounter table passes validation: " + Run.DATA.validate())

## Removes every file of this smoke, staged and set-aside copies included.
func _wipe() -> void:
	var prefix := _save_path.get_file().trim_suffix("_garden.cfg")
	for file_name: String in DirAccess.get_files_at("user://"):
		if file_name.begins_with(prefix):
			DirAccess.remove_absolute("user://" + file_name)

func _veyr_untouched(label: String) -> void:
	_check(FileAccess.get_sha256(_veyr_path) == _veyr_sha, "Veyr save bytes unchanged after " + label)

func _open(path: String = _save_path) -> Run:
	var run: Run = Run.new(path)
	run.load_save()
	return run

## Closes the game and reopens it: the loaded state must equal the live one.
func _reopen(run: Run, label: String) -> Run:
	var loaded: Run = Run.new(_save_path)
	_check(loaded.load_save() == OK, "reload after " + label)
	_check(loaded._snapshot() == run._snapshot(), "same state after reopening at " + label)
	_check(loaded.local_checkpoint() == run.local_checkpoint(), "same checkpoint after " + label)
	_veyr_untouched(label)
	return loaded

## Clears a group in wave order and returns the last death result.
func _clear(run: Run, group_id: String) -> Dictionary:
	var result: Dictionary = {}
	if not run.activate(group_id):
		_check(false, "%s activates in run order" % group_id)
		return result
	for actor: Dictionary in run.actors(group_id):
		_check(run.register_spawn(actor["id"], run.active_attempt), "%s registers" % actor["id"])
		result = run.record_death(actor["id"], run.active_attempt)
		_check(result["accepted"], "%s commits" % actor["id"])
	_check(run.cleared_groups.has(group_id), "%s is cleared" % group_id)
	return result

func _clear_all(run: Run, group_ids: Array) -> void:
	for id: String in group_ids:
		_clear(run, id)

func _store_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _complete_veyr(path: String) -> void:
	var veyr: Veyr = Veyr.new(path)
	veyr.complete_opening()
	_veyr_clear(veyr, ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b"])
	veyr.operate_court_winch()
	_veyr_clear(veyr, ["04c"])
	veyr.change_map(2)
	_veyr_clear(veyr, ["05a", "05b"])
	veyr.stop_machine()
	_veyr_clear(veyr, ["05c", "05d", "05e"])
	veyr.open_red_door()
	_veyr_clear(veyr, ["06"])
	_check(veyr.chapter_complete and veyr.has_entitlement(Veyr.SEAL_I), "fixture Veyr save holds Seal I")

func _veyr_clear(veyr: Veyr, group_ids: Array) -> void:
	for group_id: String in group_ids:
		veyr.activate(group_id)
		for actor: Dictionary in veyr.actors(group_id):
			veyr.register_spawn(actor["id"], veyr.active_attempt)
			veyr.record_death(actor["id"], veyr.active_attempt)
