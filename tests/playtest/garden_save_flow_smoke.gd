extends "res://tests/playtest/garden_save_base.gd"
## Both branches to the rebirth with a close-and-reopen at every milestone, waves, self burst,
## Replay, and the Veyr unlock rule.

const MAP_THREE: Array[String] = ["07a", "07b", "07c", "07d", "07e", "07f", "07g"]
const BRANCHES: Dictionary = {"U": ["U1", "U2", "U3"], "D": ["D1", "D2", "D3"]}

func _run() -> void:
	_setup("garden_save_flow")
	_test_unlock()
	_test_table()
	_test_waves_and_self_burst()
	for first: String in BRANCHES:
		_test_route(first)
	_wipe()
	_finish("GARDEN_SAVE_FLOW")

func _test_unlock() -> void:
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

func _test_table() -> void:
	var expected: Dictionary = {
		"07a": "P", "07b": "GP/G", "07c": "X/G", "07d": "AG/X", "N1": "CP", "07e": "R", "07f": "RG/G",
		"07g": "PR/GX", "08a": "C", "08b": "CG/G", "U1": "CR", "U2": "PC/G", "U3": "AC/G", "D1": "RG",
		"D2": "XG/G", "D3": "RA/G", "08c": "RC/G", "08d": "PR/CG", "09": "K",
	}
	var found: Dictionary = {}
	for id: String in Run.DATA.groups:
		found[id] = "/".join(Run.DATA.groups[id]["waves"].map(func(w: Array) -> String: return "".join(w)))
	_check(found == expected, "groups match the plan's two map tables")
	var zones := Run.DATA.groups.keys().filter(func(id: String) -> bool: return Run.DATA.groups[id].get("zone", false))
	_check(zones == ["08a", "08b", "U2", "U3", "D2", "08c", "08d"], "time fields run where the plan says")
	_check(Run.DATA.actor_list("07b")[2] == {"id": "Garden.07b.03", "kind": "G", "wave": 2}, "actor IDs number through waves")

func _test_waves_and_self_burst() -> void:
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

func _test_route(first: String) -> void:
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
