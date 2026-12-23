extends "res://tests/playtest/garden_save_base.gd"
## Garden saves, flow and failures, in one process: one engine start instead of two.

func _run() -> void:
	_flow_run()
	_failure_run()
	_finish("GARDEN_SAVE")


## Both branches to the rebirth with a close-and-reopen at every milestone, waves, self burst, Replay, and the Veyr unlock rule.
func _flow_run() -> void:
	_setup("garden_save_flow")
	_flow_test_unlock()
	_flow_test_table()
	_flow_test_waves_and_self_burst()
	for first: String in BRANCHES:
		_flow_test_route(first)
	_wipe()


## A failed write at every atomic step, and save files that are damaged, newer or half published.
func _failure_run() -> void:
	_setup("garden_save_failure")
	_failure_test_every_write()
	_failure_test_rename_failure()
	_failure_test_repeated_failures()
	_failure_test_damaged_files()
	_failure_test_truncation()
	_failure_test_interrupted_publication()
	_wipe()


# ==== flow ==================================================================

const MAP_THREE: Array[String] = ["07a", "07b", "07c", "07d", "07e", "07f", "07g"]
const BRANCHES: Dictionary = {"U": ["U1", "U2", "U3"], "D": ["D1", "D2", "D3"]}

func _flow_test_unlock() -> void:
	_check(Run.unlocked(_veyr_path), "a completed Veyr save opens the Garden before its outro is seen")
	_veyr_untouched("the unlock check")
	var other := _veyr_path + ".other"
	_check(not Run.unlocked(other) and not FileAccess.file_exists(other), "no Veyr save keeps it closed and creates none")
	var veyr: Veyr = Veyr.new(other)
	veyr.complete_opening()
	_check(not Run.unlocked(other), "a Veyr run without Seal I keeps it closed")
	DirAccess.copy_absolute(_veyr_path, other)
	veyr = Veyr.new(other)
	veyr.load_save()
	_check(veyr.start_new() and not veyr.chapter_complete and Run.unlocked(other), "Seal I survives a Veyr Replay")
	var whole := FileAccess.get_file_as_string(_veyr_path)
	for bad: String in ["", "[campaign\nschema=", whole.left(whole.length() / 2), whole.replace("schema=1", "schema=2"),
			whole.replace("schema=1", "schema=\"1\""), whole.replace("revision=\"Veyr R03\"", "revision=3"),
			"[campaign]\nschema=1\nrevision=\"Veyr R03\"\nstate={\"entitlements\": 4}\n",
			"[campaign]\nschema=1\nrevision=\"Veyr R03\"\nstate={\"entitlements\": {\"Veyr.Seal.I\": \"yes\"}}\n"]:
		_store_text(other, bad)
		var sha := FileAccess.get_sha256(other)
		_check(not Run.unlocked(other), "an unreadable Veyr save keeps it closed")
		_check(FileAccess.get_sha256(other) == sha, "the unreadable Veyr save is left as it was")
	_veyr_untouched("the unlock cases")

func _flow_test_table() -> void:
	var expected: Dictionary = {
		"07a": "P", "07b": "GP/G", "07c": "X/G", "07d": "AG/X", "N1": "CP", "07e": "R", "07f": "RG/G",
		"07g": "PR/GX", "08a": "C", "08b": "CG/G", "U1": "CR", "U2": "PC/G", "U3": "AG/C", "D1": "G/R",
		"D2": "XG/G", "D3": "RA/G", "08c": "RC/G", "08d": "PR/CG", "09": "K",
	}
	var found: Dictionary = {}
	for id: String in Run.DATA.groups:
		found[id] = "/".join(Run.DATA.groups[id]["waves"].map(func(w: Array) -> String: return "".join(w)))
	_check(found == expected, "groups match the plan's two map tables")
	var zones := Run.DATA.groups.keys().filter(func(id: String) -> bool: return Run.DATA.groups[id].get("zone", false))
	_check(zones == ["08a", "08b", "U2", "U3", "D2", "08c", "08d"], "time fields run where the plan says")
	_check(Run.DATA.actor_list("07b")[2] == {"id": "Garden.07b.03", "kind": "G", "wave": 2}, "actor IDs number through waves")

func _flow_test_waves_and_self_burst() -> void:
	DirAccess.remove_absolute(_save_path)
	var run: Run = _open()
	_check(run.start_new(), "a new Garden run saves")
	_clear_all(run, ["07a"])
	_check(run.activate("07b"), "07b starts")
	for actor: Dictionary in run.actors("07b"):
		run.register_spawn(actor["id"], run.active_attempt)
	_check(run.active_wave() == 1, "wave one first")
	_check(run.record_death("Garden.07b.01", run.active_attempt)["next_wave"] == 0, "wave one still standing")
	_check(run.record_death("Garden.07b.02", run.active_attempt)["next_wave"] == 2, "wave one down calls wave two")
	_check(run.record_death("Garden.07b.03", run.active_attempt)["group_cleared"], "07b clears")
	_check(run.active_wave() == 0, "no wave without a group")

	_check(run.activate("07c"), "07c starts")
	for actor: Dictionary in run.actors("07c"):
		run.register_spawn(actor["id"], run.active_attempt)
	var sha := FileAccess.get_sha256(_save_path)
	var result := run.record_death("Garden.07c.01", run.active_attempt, true)
	_check(result["accepted"] and not result["soul_awarded"] and result["next_wave"] == 2, "a self burst counts as down")
	_check(FileAccess.get_sha256(_save_path) == sha, "a self burst mid-group writes nothing")
	_check(not run.record_death("Garden.07c.01", run.active_attempt)["accepted"], "it cannot die twice")
	_check(run.record_death("Garden.07c.02", run.active_attempt)["group_cleared"], "the group opens")
	run = _reopen(run, "07c with a self burst")
	_check(not run.has_soul_credit("Garden.07c.01") and run.has_soul_credit("Garden.07c.02"), "its soul stays unclaimed")

	_check(run.activate("07d"), "07d starts")
	for actor: Dictionary in run.actors("07d"):
		run.register_spawn(actor["id"], run.active_attempt)
	run.record_death("Garden.07d.01", run.active_attempt)
	run.record_death("Garden.07d.02", run.active_attempt)
	result = run.record_death("Garden.07d.03", run.active_attempt, true)
	_check(result["group_cleared"] and not result["soul_awarded"], "a self burst can be the last one down")
	_reopen(run, "07d ending on a self burst")

func _flow_test_route(first: String) -> void:
	DirAccess.remove_absolute(_save_path)
	var other: String = "D" if first == "U" else "U"
	var run: Run = _open()
	_check(run.save_error == ERR_FILE_NOT_FOUND, "first entry has no Garden save")
	_check(run.start_new(), "the Garden starts")
	run = _reopen(run, "a new run")
	_check(run.current_map == 3 and run.local_checkpoint() == "M3_ENTRY", "it starts at the map 3 entry")
	_check(not run.activate("07b") and not run.activate("08a") and not run.change_map(4), "later content is locked")

	_check(run.activate("07a"), "07a starts")
	var old_attempt: int = run.active_attempt
	_check(run.register_spawn("Garden.07a.01", old_attempt), "07a spawns")
	_check(run.retry_checkpoint() == "M3_ENTRY" and run.group_state("07a") == "ready", "retry resets the fight")
	run.activate("07a")
	run.register_spawn("Garden.07a.01", run.active_attempt)
	_check(not run.record_death("Garden.07a.01", old_attempt)["accepted"], "a death from the old attempt is stale")
	run.retreat()

	for id: String in MAP_THREE:
		_clear(run, id)
		run = _reopen(run, id)
		if id == "07c":
			_check(run.local_checkpoint() == "M3_07C", "checkpoint after 07c")
		if id == "07d":
			_check(run.group_state("07e") == "ready" and run.group_state("N1") == "ready", "N1 is beside the main road")
			_check(not run.can_open_chest("T05"), "T05 waits for N1")
			if first == "U":
				_clear(run, "N1")
				_check(run.open_chest("T05") == "Garden.Chest.T05", "T05 pays once")
				_check(run.open_chest("T05").is_empty(), "an opened chest stays opened")
				run = _reopen(run, "T05")
	_check(run.local_checkpoint() == "M3_07G", "checkpoint after 07g")
	_check(run.change_map(4), "map 4 opens after 07g")
	run = _reopen(run, "arriving on map 4")
	_check(run.local_checkpoint() == "M4_ENTRY", "map 4 entry checkpoint")
	_check(run.change_map(3) and run.local_checkpoint() == "M3_07G" and run.change_map(4), "both maps stay reachable")

	_clear(run, "08a")
	_check(not run.activate("U1") and not run.activate("D1"), "the fork waits for 08b")
	_clear(run, "08b")
	run = _reopen(run, "the fork")
	_check(run.local_checkpoint() == "M4_FORK", "fork checkpoint")
	_check(run.group_state("U1") == "ready" and run.group_state("D1") == "ready", "both branches open")
	_check(not run.activate("08c") and not run.open_gate("winch"), "pool and winch wait for a branch")
	for id: String in BRANCHES[first]:
		_clear(run, id)
		run = _reopen(run, id)
	_check(run.local_checkpoint() == "M4_POOL", "pool checkpoint at the end of branch " + first)
	_clear(run, "08c")
	_check(run.open_gate("winch") and run.gate_open("winch"), "the winch opens the shortcut")
	run = _reopen(run, "the winch")
	if first == "D":
		_check(run.open_chest("T06") == "Garden.Chest.T06", "T06 is in the channel")
		run = _reopen(run, "T06")
	else:
		_check(not run.can_open_chest("T06"), "T06 waits for the channel")
		for id: String in BRANCHES[other]:
			_clear(run, id)
		run = _reopen(run, "the second branch")
	_clear(run, "08d")
	run = _reopen(run, "08d")
	_check(run.local_checkpoint() == "M4_STEPS", "fountain steps checkpoint")
	_check(not run.finish_rebirth(), "no rebirth before the boss")

	_check(run.activate("09") and run.retry_checkpoint() == "M4_STEPS", "boss retry returns to the steps")
	var result := _clear(run, "09")
	_check(result["boss_subdued"] and result["seal_awarded"], "Kagari yields Seal II")
	run = _reopen(run, "the boss")
	_check(run.has_entitlement(Run.SEAL_II) and run.chapter_complete and run.rebirth_pending, "boss write holds all three")
	_check(not run.kagari_reborn and not run.companion_pending, "rebirth not yet settled")
	_check(run.group_state("09") == "cleared" and not run.activate("09"), "quitting here replays only the rebirth")
	_check(run.finish_rebirth(), "watching or skipping settles the rebirth")
	run = _reopen(run, "the rebirth")
	_check(not run.rebirth_pending and run.kagari_reborn and run.companion_pending, "rebirth write holds all three")
	_check(run.finish_rebirth(), "a second finish is harmless")

	_check(run.start_new(), "Replay starts over")
	run = _reopen(run, "Replay")
	_check(run.cleared_groups.is_empty() and run.opened_chests.is_empty() and run.current_map == 3
		and not run.chapter_complete and not run.gate_open("winch") and not run.has_soul_credit("Garden.07a.01"), "Replay resets the run")
	_check(run.has_entitlement(Run.SEAL_II) and run.kagari_reborn and run.companion_pending, "Replay keeps what was earned")
	var blind: Run = Run.new(_save_path)
	_check(blind.start_new() and blind.has_entitlement(Run.SEAL_II) and blind.kagari_reborn, "Replay without Continue keeps it too")
	_check(Run.unlocked(_veyr_path), "the Garden stays open")
	_veyr_untouched("the whole " + first + " route")


# ==== failure ===============================================================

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

## `step` returns true on success. It must fail without any trace, then succeed unchanged.
func _failure_fails_then_retries(run: Run, label: String, step: Callable) -> void:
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

func _failure_death(run: Run, actor_id: String, self_burst: bool = false) -> bool:
	var result := run.record_death(actor_id, run.active_attempt, self_burst)
	_check(result["accepted"] == (result["error"] == OK), actor_id + " reports its error")
	return result["accepted"]

func _failure_begin(run: Run, group_id: String) -> void:
	_check(run.activate(group_id), group_id + " starts")
	for actor: Dictionary in run.actors(group_id):
		run.register_spawn(actor["id"], run.active_attempt)

func _failure_test_every_write() -> void:
	var run: Run = _open()
	_check(not FileAccess.file_exists(_save_path), "no save yet")
	_failure_fails_then_retries(run, "the first start", run.start_new)
	_clear(run, "07a")
	_failure_begin(run, "07b")
	_failure_fails_then_retries(run, "a soul credit", _failure_death.bind(run, "Garden.07b.01"))
	_failure_death(run, "Garden.07b.02")
	_failure_fails_then_retries(run, "a group clear", _failure_death.bind(run, "Garden.07b.03"))
	_failure_begin(run, "07c")
	_failure_death(run, "Garden.07c.01")
	_failure_fails_then_retries(run, "a checkpoint clear", _failure_death.bind(run, "Garden.07c.02"))
	_failure_begin(run, "07d")
	_failure_death(run, "Garden.07d.01")
	_failure_death(run, "Garden.07d.02")
	_failure_fails_then_retries(run, "a clear by self burst", _failure_death.bind(run, "Garden.07d.03", true))
	_clear(run, "N1")
	_failure_fails_then_retries(run, "a chest", func() -> bool: return run.open_chest("T05") == "Garden.Chest.T05")
	_clear_all(run, ["07e", "07f", "07g"])
	_failure_fails_then_retries(run, "a map change", run.change_map.bind(4))
	_clear_all(run, ["08a", "08b", "D1", "D2", "D3", "08c"])
	_failure_fails_then_retries(run, "the winch", run.open_gate.bind("winch"))
	_clear(run, "08d")
	_failure_begin(run, "09")
	_failure_fails_then_retries(run, "the boss defeat", _failure_death.bind(run, "Garden.09.01"))
	_check(run.has_entitlement(Run.SEAL_II) and run.chapter_complete and run.rebirth_pending, "the retried defeat is whole")
	_failure_fails_then_retries(run, "the rebirth", run.finish_rebirth)
	_failure_fails_then_retries(run, "Replay", run.start_new)
	_veyr_untouched("every injected failure")

func _failure_test_rename_failure() -> void:
	var path := _save_path + ".dir"
	DirAccess.make_dir_absolute(path)
	var run: Run = _open(path)
	var before: Dictionary = run._snapshot()
	_check(not run.start_new() and run.save_error != OK and run._snapshot() == before, "a failed publication rolls back")
	_check(not FileAccess.file_exists(run._store._staging_path), "and leaves no staged file to be mistaken for a save")
	DirAccess.remove_absolute(path)
	_check(run.start_new(), "publication succeeds once possible")

func _failure_flaky(run: Run) -> FlakyStore:
	var store := FlakyStore.new(_save_path)
	run._store = store
	return store

func _failure_staged() -> Array:
	return Array(DirAccess.get_files_at("user://")).filter(func(n: String) -> bool:
		return n.begins_with(_save_path.get_file() + ".") and n.ends_with(".pending"))

## The save is gone and exactly one whole staged copy holds `expected`.
func _failure_only_staged(expected: Dictionary, label: String) -> void:
	_check(not FileAccess.file_exists(_save_path), label + ": the save is gone")
	_check(_failure_staged().size() == 1, "%s: one staged copy (%d)" % [label, _failure_staged().size()])
	var record: Dictionary = Store.new(_save_path).read()
	_check(record["error"] == OK and record["state"] == expected, label + ": the newest copy is read")

## Publication fails after the old save is removed, then keeps failing.
func _failure_test_repeated_failures() -> void:
	DirAccess.remove_absolute(_save_path)
	var run: Run = _open()
	var store := _failure_flaky(run)
	run.start_new()
	_clear(run, "07a")
	_failure_begin(run, "07b")
	var expected: Dictionary = run._snapshot()
	expected["soul_credits"]["Garden.07b.01"] = true
	store.fails = 2
	_check(not _failure_death(run, "Garden.07b.01"), "the first publication fails")
	_failure_only_staged(expected, "one failure")
	# The retry must write beside the only copy, never into it.
	_check(DirAccess.make_dir_absolute(store._spare_path) == OK, "block the retry's staged write")
	_check(not _failure_death(run, "Garden.07b.01"), "a retry that cannot be staged fails")
	_check(store.fails == 1, "it stops at the blocked spare path, before publishing")
	_failure_only_staged(expected, "a retry that cannot be staged")
	DirAccess.remove_absolute(store._spare_path)
	_check(not _failure_death(run, "Garden.07b.01"), "the retry fails too")
	_failure_only_staged(expected, "two failures")

	var reopened: Run = Run.new(_save_path)
	var blind := _failure_flaky(reopened)
	_check(reopened.load_save() == OK and reopened._snapshot() == expected, "a new Run loads the staged copy")
	_check(DirAccess.make_dir_absolute(blind._staging_path) == OK, "block the next staged write")
	_check(not reopened.start_new() and reopened._snapshot() == expected, "a write that cannot be staged fails")
	DirAccess.remove_absolute(blind._staging_path)
	_failure_only_staged(expected, "a staged write that fails")

	for attempt: int in 6:
		var again: Run = Run.new(_save_path)
		var flaky := _failure_flaky(again)
		_check(again.load_save() == OK and again._snapshot() == expected, "reopening %d" % attempt)
		flaky.fails = 3
		for retry: int in 3:
			_check(not again.start_new(), "failure %d.%d" % [attempt, retry])
			_check(_failure_staged().size() == 1, "nothing piles up (%d staged)" % _failure_staged().size())
			_check(Store.new(_save_path).read()["error"] == OK, "a whole copy is always left")
		# Each failed Replay is now the newest attempted state.
		expected = Store.new(_save_path).read()["state"]
		_check(expected["cleared_groups"].is_empty(), "the newest copy is the last attempt")

	_check(run.record_death("Garden.07b.02", run.active_attempt)["accepted"], "a later write succeeds")
	_check(FileAccess.file_exists(_save_path) and _failure_staged().is_empty(), "and clears the staged copies")
	_reopen(run, "repeated failures")
	DirAccess.remove_absolute(_save_path)
	_failure_test_copy_order()

## Two whole staged copies can share a modification second: the one written later wins.
func _failure_test_copy_order() -> void:
	var run: Run = _open()
	var store := _failure_flaky(run)
	run.start_new()
	store.fails = 1
	_check(not run.start_new(), "a publication fails")
	var first: String = "user://" + _failure_staged()[0]
	var older := FileAccess.get_file_as_string(first)
	var newer_state: Dictionary = Store.new(_save_path).read()["state"].duplicate(true)
	newer_state["run_id"] = "newer"
	store.fails = 1
	_check(store.write(newer_state) != OK, "the next one fails too")
	var newer := FileAccess.get_file_as_string("user://" + _failure_staged()[0])
	for names: Array in [[".1.1.pending", ".2.2.pending"], [".2.2.pending", ".1.1.pending"]]:
		for file_name: String in _failure_staged():
			DirAccess.remove_absolute("user://" + file_name)
		_store_text(_save_path + names[0], newer)
		_store_text(_save_path + names[1], older)
		_check(Store.new(_save_path).read()["state"]["run_id"] == "newer", "the later copy is read, %s first" % names[0])
	for file_name: String in _failure_staged():
		DirAccess.remove_absolute("user://" + file_name)

## A save that cannot be trusted: nothing loads, nothing is written over it, and it can be set aside.
func _failure_refused(text: String, label: String) -> void:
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

func _failure_edited(source: String, key: String, value: Variant) -> String:
	var cfg := ConfigFile.new()
	cfg.parse(source)
	var state: Dictionary = cfg.get_value("garden", "state").duplicate(true)
	state.erase(key)
	if value != null:
		state[key] = value
	cfg.set_value("garden", "state", state)
	return cfg.encode_to_text()

func _failure_finished_save() -> String:
	DirAccess.remove_absolute(_save_path)
	var run: Run = _open()
	run.start_new()
	_clear_all(run, ["07a", "07b", "07c", "07d", "N1", "07e", "07f", "07g"])
	run.open_chest("T05")
	run.change_map(4)
	_clear_all(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	return FileAccess.get_file_as_string(_save_path)

func _failure_test_damaged_files() -> void:
	var good := _failure_finished_save()
	DirAccess.remove_absolute(_save_path)
	_failure_refused("", "an empty file")
	_failure_refused("\u0001\u0002 not a config {{{", "garbage")
	_failure_refused("[garden]\nschema=", "a cut header")
	_failure_refused(good.replace("schema=1", "schema=2"), "a newer schema")
	_failure_refused(good.replace("schema=1", "schema=\"1\""), "a text schema")
	_failure_refused(good.replace("revision=\"Garden R01\"", "revision=1"), "a numeric revision")
	_failure_refused(good.replace("Garden R01", "Garden R02"), "another revision")
	_failure_refused("[garden]\nschema=1\nrevision=\"Garden R01\"\n", "a missing state")
	_failure_refused("[garden]\nschema=1\nrevision=\"Garden R01\"\nstate=[1, 2]\n", "a state that is no dictionary")
	_store_text(_save_path, _failure_edited(good, "run_id", "edited"))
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
		_failure_refused(_failure_edited(good, edit[0], edit[1]), "state %s=%s" % [edit[0], edit[1]])

## A prefix of a full save (every 7th, and each of the last 40) is refused or, when only trailing
## blanks are gone, identical.
func _failure_test_truncation() -> void:
	var good := _failure_finished_save()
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
func _failure_test_interrupted_publication() -> void:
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
