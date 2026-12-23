extends "res://tests/playtest/garden_save_base.gd"
## A failed write at every atomic step, and save files that are damaged, newer or half published.

const Store := preload("res://game/campaign/garden/logic/run_store.gd")

## Fails the next `fails` publications the way Godot's Windows rename does: the save is already
## removed when the move fails.
class FlakyStore extends Store:
	var fails: int = 0

	func _publish(staged: String) -> Error:
		if fails <= 0:
			return super(staged)
		fails -= 1
		DirAccess.remove_absolute(_path)
		return FAILED

func _run() -> void:
	_setup("garden_save_failure")
	_test_every_write()
	_test_rename_failure()
	_test_repeated_failures()
	_test_damaged_files()
	_test_truncation()
	_test_interrupted_publication()
	_wipe()
	_finish("GARDEN_SAVE_FAILURE")

## `step` returns true on success. It must fail without any trace, then succeed unchanged.
func _fails_then_retries(run: Run, label: String, step: Callable) -> void:
	var before: Dictionary = run._snapshot()
	var sha := FileAccess.get_sha256(_save_path)
	var group := run.active_group
	var wave := run.active_wave()
	_check(DirAccess.make_dir_absolute(run._store._staging_path) == OK, "block the write of " + label)
	_check(not step.call(), label + " reports the failed write")
	_check(run.save_error != OK, label + " sets save_error")
	_check(run._snapshot() == before and run.active_group == group and run.active_wave() == wave, label + " rolls memory back")
	_check(FileAccess.get_sha256(_save_path) == sha, label + " leaves the file alone")
	_check(DirAccess.remove_absolute(run._store._staging_path) == OK, "unblock " + label)
	_check(step.call() and run.save_error == OK, label + " succeeds on retry")
	_reopen(run, label)

func _death(run: Run, actor_id: String, self_burst: bool = false) -> bool:
	var result := run.record_death(actor_id, run.active_attempt, self_burst)
	_check(result["accepted"] == (result["error"] == OK), actor_id + " reports its error")
	return result["accepted"]

func _begin(run: Run, group_id: String) -> void:
	_check(run.activate(group_id), group_id + " starts")
	for actor: Dictionary in run.actors(group_id):
		run.register_spawn(actor["id"], run.active_attempt)

func _test_every_write() -> void:
	var run: Run = _open()
	_check(not FileAccess.file_exists(_save_path), "no save yet")
	_fails_then_retries(run, "the first start", run.start_new)
	_clear(run, "07a")
	_begin(run, "07b")
	_fails_then_retries(run, "a soul credit", _death.bind(run, "Garden.07b.01"))
	_death(run, "Garden.07b.02")
	_fails_then_retries(run, "a group clear", _death.bind(run, "Garden.07b.03"))
	_begin(run, "07c")
	_death(run, "Garden.07c.01")
	_fails_then_retries(run, "a checkpoint clear", _death.bind(run, "Garden.07c.02"))
	_begin(run, "07d")
	_death(run, "Garden.07d.01")
	_death(run, "Garden.07d.02")
	_fails_then_retries(run, "a clear by self burst", _death.bind(run, "Garden.07d.03", true))
	_clear(run, "N1")
	_fails_then_retries(run, "a chest", func() -> bool: return run.open_chest("T05") == "Garden.Chest.T05")
	_clear_all(run, ["07e", "07f", "07g"])
	_fails_then_retries(run, "a map change", run.change_map.bind(4))
	_clear_all(run, ["08a", "08b", "D1", "D2", "D3", "08c"])
	_fails_then_retries(run, "the winch", run.open_gate.bind("winch"))
	_clear(run, "08d")
	_begin(run, "09")
	_fails_then_retries(run, "the boss defeat", _death.bind(run, "Garden.09.01"))
	_check(run.has_entitlement(Run.SEAL_II) and run.chapter_complete and run.rebirth_pending, "the retried defeat is whole")
	_fails_then_retries(run, "the rebirth", run.finish_rebirth)
	_fails_then_retries(run, "Replay", run.start_new)
	_veyr_untouched("every injected failure")

func _test_rename_failure() -> void:
	var path := _save_path + ".dir"
	DirAccess.make_dir_absolute(path)
	var run: Run = _open(path)
	var before: Dictionary = run._snapshot()
	_check(not run.start_new() and run.save_error != OK and run._snapshot() == before, "a failed publication rolls back")
	_check(not FileAccess.file_exists(run._store._staging_path), "and leaves no staged file to be mistaken for a save")
	DirAccess.remove_absolute(path)
	_check(run.start_new(), "publication succeeds once possible")

func _flaky(run: Run) -> FlakyStore:
	var store := FlakyStore.new(_save_path)
	run._store = store
	return store

func _staged() -> Array:
	return Array(DirAccess.get_files_at("user://")).filter(func(n: String) -> bool:
		return n.begins_with(_save_path.get_file() + ".") and n.ends_with(".pending"))

## The save is gone and exactly one whole staged copy holds `expected`.
func _only_staged(expected: Dictionary, label: String) -> void:
	_check(not FileAccess.file_exists(_save_path), label + ": the save is gone")
	_check(_staged().size() == 1, "%s: one staged copy (%d)" % [label, _staged().size()])
	var record: Dictionary = Store.new(_save_path).read()
	_check(record["error"] == OK and record["state"] == expected, label + ": the newest copy is read")

## Publication fails after the old save is removed, then keeps failing.
func _test_repeated_failures() -> void:
	DirAccess.remove_absolute(_save_path)
	var run: Run = _open()
	var store := _flaky(run)
	run.start_new()
	_clear(run, "07a")
	_begin(run, "07b")
	var expected: Dictionary = run._snapshot()
	expected["soul_credits"]["Garden.07b.01"] = true
	store.fails = 2
	_check(not _death(run, "Garden.07b.01"), "the first publication fails")
	_only_staged(expected, "one failure")
	# The retry must write beside the only copy, never into it.
	_check(DirAccess.make_dir_absolute(store._spare_path) == OK, "block the retry's staged write")
	_check(not _death(run, "Garden.07b.01"), "a retry that cannot be staged fails")
	_check(store.fails == 1, "it stops at the blocked spare path, before publishing")
	_only_staged(expected, "a retry that cannot be staged")
	DirAccess.remove_absolute(store._spare_path)
	_check(not _death(run, "Garden.07b.01"), "the retry fails too")
	_only_staged(expected, "two failures")

	var reopened: Run = Run.new(_save_path)
	var blind := _flaky(reopened)
	_check(reopened.load_save() == OK and reopened._snapshot() == expected, "a new Run loads the staged copy")
	_check(DirAccess.make_dir_absolute(blind._staging_path) == OK, "block the next staged write")
	_check(not reopened.start_new() and reopened._snapshot() == expected, "a write that cannot be staged fails")
	DirAccess.remove_absolute(blind._staging_path)
	_only_staged(expected, "a staged write that fails")

	for attempt: int in 6:
		var again: Run = Run.new(_save_path)
		var flaky := _flaky(again)
		_check(again.load_save() == OK and again._snapshot() == expected, "reopening %d" % attempt)
		flaky.fails = 3
		for retry: int in 3:
			_check(not again.start_new(), "failure %d.%d" % [attempt, retry])
			_check(_staged().size() == 1, "nothing piles up (%d staged)" % _staged().size())
			_check(Store.new(_save_path).read()["error"] == OK, "a whole copy is always left")
		# Each failed Replay is now the newest attempted state.
		expected = Store.new(_save_path).read()["state"]
		_check(expected["cleared_groups"].is_empty(), "the newest copy is the last attempt")

	_check(run.record_death("Garden.07b.02", run.active_attempt)["accepted"], "a later write succeeds")
	_check(FileAccess.file_exists(_save_path) and _staged().is_empty(), "and clears the staged copies")
	_reopen(run, "repeated failures")
	DirAccess.remove_absolute(_save_path)
	_test_copy_order()

## Two whole staged copies can share a modification second: the one written later wins.
func _test_copy_order() -> void:
	var run: Run = _open()
	var store := _flaky(run)
	run.start_new()
	store.fails = 1
	_check(not run.start_new(), "a publication fails")
	var first: String = "user://" + _staged()[0]
	var older := FileAccess.get_file_as_string(first)
	var newer_state: Dictionary = Store.new(_save_path).read()["state"].duplicate(true)
	newer_state["run_id"] = "newer"
	store.fails = 1
	_check(store.write(newer_state) != OK, "the next one fails too")
	var newer := FileAccess.get_file_as_string("user://" + _staged()[0])
	for names: Array in [[".1.1.pending", ".2.2.pending"], [".2.2.pending", ".1.1.pending"]]:
		for file_name: String in _staged():
			DirAccess.remove_absolute("user://" + file_name)
		_store_text(_save_path + names[0], newer)
		_store_text(_save_path + names[1], older)
		_check(Store.new(_save_path).read()["state"]["run_id"] == "newer", "the later copy is read, %s first" % names[0])
	for file_name: String in _staged():
		DirAccess.remove_absolute("user://" + file_name)

## A save that cannot be trusted: nothing loads, nothing is written over it, and it can be set aside.
func _refused(text: String, label: String) -> void:
	_store_text(_save_path, text)
	var sha := FileAccess.get_sha256(_save_path)
	var run: Run = Run.new(_save_path)
	var before: Dictionary = run._snapshot()
	var error := run.load_save()
	_check(error != OK and error != ERR_FILE_NOT_FOUND, label + " is reported")
	_check(run._snapshot() == before, label + " changes nothing in memory")
	_check(not run.start_new() and run.save_error == error and run._snapshot() == before, label + " refuses Replay")
	_check(not Run.new(_save_path).start_new(), label + " refuses an unread Replay")
	_check(FileAccess.get_sha256(_save_path) == sha, label + " is left on disk")
	_check(run.set_aside_unreadable_save() and not FileAccess.file_exists(_save_path), label + " can be set aside")
	var kept := Array(DirAccess.get_files_at("user://")).filter(func(n: String) -> bool:
		return n.begins_with(_save_path.get_file() + ".unreadable-"))
	_check(kept.size() == 1 and FileAccess.get_sha256("user://" + kept[0]) == sha, label + " is preserved byte for byte")
	_check(run.start_new() and _open().save_error == OK, label + " then allows a new run")
	for file_name: String in kept:
		DirAccess.remove_absolute("user://" + file_name)
	DirAccess.remove_absolute(_save_path)
	_veyr_untouched(label)

func _edited(source: String, key: String, value: Variant) -> String:
	var cfg := ConfigFile.new()
	cfg.parse(source)
	var state: Dictionary = cfg.get_value("garden", "state").duplicate(true)
	state.erase(key)
	if value != null:
		state[key] = value
	cfg.set_value("garden", "state", state)
	return cfg.encode_to_text()

func _finished_save() -> String:
	DirAccess.remove_absolute(_save_path)
	var run: Run = _open()
	run.start_new()
	_clear_all(run, ["07a", "07b", "07c", "07d", "N1", "07e", "07f", "07g"])
	run.open_chest("T05")
	run.change_map(4)
	_clear_all(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	return FileAccess.get_file_as_string(_save_path)

func _test_damaged_files() -> void:
	var good := _finished_save()
	DirAccess.remove_absolute(_save_path)
	_refused("", "an empty file")
	_refused("\u0001\u0002 not a config {{{", "garbage")
	_refused("[garden]\nschema=", "a cut header")
	_refused(good.replace("schema=1", "schema=2"), "a newer schema")
	_refused(good.replace("schema=1", "schema=\"1\""), "a text schema")
	_refused(good.replace("revision=\"Garden R01\"", "revision=1"), "a numeric revision")
	_refused(good.replace("Garden R01", "Garden R02"), "another revision")
	_refused("[garden]\nschema=1\nrevision=\"Garden R01\"\n", "a missing state")
	_refused("[garden]\nschema=1\nrevision=\"Garden R01\"\nstate=[1, 2]\n", "a state that is no dictionary")
	_store_text(_save_path, _edited(good, "run_id", "edited"))
	_check(_open().save_error == OK, "control: a re-encoded save with a valid edit still loads")
	var bad: Array = [
		["run_id", null], ["run_id", ""], ["map", "4"], ["map", 7], ["chapter_complete", 1], ["rebirth_pending", "yes"],
		["kagari_reborn", null], ["gates", {}], ["gates", {"winch": "open"}], ["cleared_groups", []],
		["cleared_groups", {1: true}], ["cleared_groups", {"Z9": true}], ["cleared_groups", {"07a": false}],
		["cleared_groups", {"09": true}], ["soul_credits", {"Veyr.06.01": true}], ["opened_chests", {"T01": true}],
		["opened_chests", {"T06": true}], ["entitlements", {}], ["entitlements", {"Veyr.Seal.I": true}],
		["chapter_complete", false], ["rebirth_pending", false], ["companion_pending", true],
		["gates", {"winch": true, "bridge": true}],
	]
	for edit: Array in bad:
		_refused(_edited(good, edit[0], edit[1]), "state %s=%s" % [edit[0], edit[1]])

## A prefix of a full save (every 7th, and each of the last 40) is refused or, when only trailing
## blanks are gone, identical.
func _test_truncation() -> void:
	var good := _finished_save()
	var whole: Dictionary = _open()._snapshot()
	var accepted := 0
	for length: int in range(0, good.length() - 40, 7) + range(good.length() - 40, good.length()):
		_store_text(_save_path, good.left(length))
		var run: Run = Run.new(_save_path)
		if run.load_save() == OK:
			accepted += 1
			_check(run._snapshot() == whole, "a %d byte prefix loads only the full state" % length)
	_check(accepted <= 3, "truncated saves are refused (%d loaded)" % accepted)
	DirAccess.remove_absolute(_save_path)

## Quitting between Godot's delete and rename leaves only the staged file.
func _test_interrupted_publication() -> void:
	DirAccess.remove_absolute(_save_path)
	var run: Run = _open()
	run.start_new()
	_clear(run, "07a")
	var staged := _save_path + ".1.1.pending"
	DirAccess.rename_absolute(_save_path, staged)
	_store_text(_save_path + ".2.2.pending", "[garden]\nschema=1\nrevision=\"Garden R01\"\nstate={")
	var loaded := _reopen(run, "an interrupted publication")
	_check(FileAccess.file_exists(staged) and not FileAccess.file_exists(_save_path), "recovery only reads")
	_clear(loaded, "07b")
	_check(FileAccess.file_exists(_save_path), "the next write publishes again")
	_reopen(loaded, "after recovery")
	DirAccess.remove_absolute(_save_path)
	DirAccess.remove_absolute(staged)
	_check(_open().save_error == ERR_FILE_NOT_FOUND, "a torn staged file alone is no save")
