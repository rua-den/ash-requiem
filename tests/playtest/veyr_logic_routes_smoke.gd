extends SmokeBase

const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Data := preload("res://game/campaign/veyr/logic/encounter_data.gd")
const R03_PATH := "res://docs/campaign/veyr-r03/encounters.json"

func _run() -> void:
	_test_design_data()
	for first: String in ["A", "B"]:
		for both: bool in [false, true]:
			for vault: bool in [false, true]:
				_test_route(first, both, vault)
	_test_abandoned_branch()
	_test_reversed_partial_branch()
	_finish("VEYR_LOGIC_ROUTES")

func _test_design_data() -> void:
	_check(Run.DATA.validate().is_empty(), "runtime encounter table passes validation")
	var design: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(R03_PATH))
	var groups: Dictionary = design["groups"]
	_check(groups.size() == Run.DATA.groups.size(), "runtime has every authored group")
	for id: String in groups:
		var authored: Array = groups[id]["actors"]
		var entries: Array[Dictionary] = Run.DATA.actor_list(id)
		_check(entries.size() == authored.size(), "%s retains its R03 roster size" % id)
		for i: int in mini(entries.size(), authored.size()):
			var entry: Dictionary = entries[i]
			var reference: Dictionary = authored[i]
			_check(entry["id"] == reference["id"] and entry["kind"] == reference["kind"]
				and _same_uv(entry["uv"], reference["uv"]), "%s retains its R03 actor and UV position" % entry["id"])
	var markers: Dictionary = design["landmarks"]
	_check(markers.size() == Run.DATA.landmarks.size(), "runtime has every authored landmark")
	for id: String in markers:
		_check(_same_uv(Run.DATA.landmarks.get(id, []), markers[id]["uv"]), "%s retains its diagram position" % id)

func _same_uv(point: Array, reference: Array) -> bool:
	return point.size() == 2 and float(point[0]) == reference[0] and float(point[1]) == reference[1]

func _test_route(first: String, both: bool, vault: bool) -> void:
	var run: Run = Run.new()
	var defeated: Dictionary[String, bool] = {}
	var route: Array[String] = Data.AQUEDUCT if first == "A" else Data.WEIR
	var other: Array[String] = Data.WEIR if first == "A" else Data.AQUEDUCT
	_check(not run.activate("01a"), "opening must finish before 01a")
	_check(run.complete_opening() and run.retry_checkpoint() == "CP0", "opening raises CP0")
	_check(not run.activate("02a") and not run.activate("B1"), "future groups stay locked")
	for id: String in Data.START:
		_clear(run, id, defeated)
	_check(run.checkpoint == "CPR", "02b raises CPR")
	_check(run.group_state("A1") == "ready" and run.group_state("B1") == "ready", "CPR opens both choices")
	_check(not run.open_bridge(true) and not run.open_bridge(false), "bridge has prerequisites from both sides")
	_check(not run.open_court_shortcut() and not run.change_map(2), "court locks shortcut and arch")
	for id: String in route:
		_check(not run.court_open(), "the court requires a complete branch")
		_clear(run, id, defeated)
		if id == "B3":
			_check(not run.activate("B4"), "B4 waits for the bridge")
			_check(run.open_bridge(false), "B3 opens the bridge winch from the Weir")
	_check(run.court_open(), "full branch opens shared court")
	_clear(run, "04a", defeated)
	_clear(run, "04b", defeated)
	_check(not run.activate("04c"), "court heavy requires the winch")
	_check(run.operate_court_winch(), "court winch operates after its guards")
	_clear(run, "04c", defeated)
	_check(run.checkpoint == "CP1" and not run.chapter_complete, "heavy awards CP1 without a chapter clear")
	_check(run.open_court_shortcut(), "shortcut latch operates from cleared court")
	if both:
		if first == "A":
			_check(not run.activate("B4", true), "reverse North Weir waits for court bridge latch")
			_check(run.open_bridge(true), "court bridge latch bypasses uncleared B3")
		other = other.duplicate()
		other.reverse()
		for id: String in other:
			_clear(run, id, defeated, true)
	_check(not run.activate("04a"), "court will not spawn twice from the opposite branch")
	_check(run.change_map(2) and run.change_map(1) and run.change_map(2), "arch travel persists progress both ways")
	_clear(run, "05a", defeated)
	_clear(run, "05b", defeated)
	_check(run.checkpoint == "CP1" and not run.activate("05c"), "forge requires machine shutdown for CPX")
	_check(run.stop_machine() and run.checkpoint == "CPX", "machine shutdown raises CPX")
	_clear(run, "05c", defeated)
	_check(not run.activate("K"), "vault waits for 05d")
	_clear(run, "05d", defeated)
	if vault:
		_check(not run.activate("K"), "player must open the optional vault")
		_check(run.open_vault(), "05d winch opens the optional vault")
		_clear(run, "K", defeated)
	_clear(run, "05e", defeated)
	_check(run.checkpoint == "CP2" and not run.chapter_complete, "05e raises CP2")
	_check(run.change_map(1) and run.retry_checkpoint() == "CP1", "Map I retry uses its own safe point")
	_check(run.checkpoint == "CP2" and run.change_map(2) and run.retry_checkpoint() == "CP2", "Map II retains CP2")
	_check(not run.activate("06"), "CP2 does not open the red door")
	_check(run.open_red_door(), "player can manually open the red door")
	_clear(run, "06", defeated)
	_check(run.chapter_complete, "only the Varkhan encounter completes the chapter")
	var expected: int = 34 + 8 * int(both) + 3 * int(vault)
	_check(defeated.size() == expected, "%s both=%s vault=%s has %d unique actors" % [first, both, vault, expected])

func _test_abandoned_branch() -> void:
	var run: Run = Run.new()
	var defeated: Dictionary[String, bool] = {}
	run.complete_opening()
	for id: String in Data.START:
		_clear(run, id, defeated)
	_check(run.activate("A1"), "Aqueduct can be entered")
	var old_attempt: int = run.active_attempt
	_check(run.register_spawn("Veyr.A1.01", old_attempt), "A1 caster is registered")
	_check(not run.activate("B1"), "north side cannot activate while A1 is live")
	_check(run.retreat() and not run.cleared_groups.has("A1"), "retreat resets A1 without a clear")
	_check(not run.record_death("Veyr.A1.01", old_attempt)["accepted"], "despawn death is ignored")
	for id: String in Data.WEIR:
		_clear(run, id, defeated)
		if id == "B3":
			run.open_bridge(false)
	_check(run.court_open() and not run.cleared_groups.has("A1"), "full Weir opens court after retreat from A1")
	_check(run.activate("04a"), "the court starts after the switch")

func _test_reversed_partial_branch() -> void:
	var run: Run = Run.new()
	var defeated: Dictionary[String, bool] = {}
	run.complete_opening()
	for id: String in Data.START + ["A1", "A2"]:
		_clear(run, id, defeated)
	for id: String in Data.WEIR:
		_clear(run, id, defeated)
		if id == "B3":
			run.open_bridge(false)
	_clear(run, "04a", defeated)
	_clear(run, "04b", defeated)
	run.operate_court_winch()
	_clear(run, "04c", defeated)
	_check(not run.activate("A3", true), "reverse must start with the first uncleared group from court")
	_clear(run, "A4", defeated, true)
	_clear(run, "A3", defeated, true)
	_check(not run.activate("A2", true) and not run.activate("A1", true), "reverse skips groups already cleared")

func _clear(run: Run, group_id: String, defeated: Dictionary[String, bool], reverse: bool = false) -> void:
	if not run.activate(group_id, reverse):
		_check(false, "%s can enter in route order" % group_id)
		return
	var group: Array[Dictionary] = run.actors(group_id)
	for index: int in group.size():
		var id: String = group[index]["id"]
		_check(not defeated.has(id), "%s only appears once" % id)
		_check(not run.record_death(id, run.active_attempt)["accepted"], "%s ignores a death before spawn" % id)
		_check(run.register_spawn(id, run.active_attempt), "%s registers its current spawn" % id)
		var result: Dictionary = run.record_death(id, run.active_attempt)
		_check(result["accepted"] and result["soul_awarded"], "%s credits the legitimate death" % id)
		_check(result["group_cleared"] == (index == group.size() - 1), "%s waits for the complete roster" % group_id)
		_check(result["boss_subdued"] == (id == Run.BOSS_ACTOR), "%s recognizes only 06's boss identity" % id)
		defeated[id] = true
	_check(run.group_state(group_id) == "cleared" and run.active_group.is_empty(), "%s is settled" % group_id)
