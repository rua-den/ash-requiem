extends SmokeBase
## Local best-score board: board ordering and tie-breaks, top-5 truncation, save/load round trip, corrupt-file
## fallback, run-end settlement (Training never records, Lab is VICTORY-only) and the results-screen BEST line.
##   godot --headless --path . --script res://tests/playtest/run_records_smoke.gd

const RunSettlement := preload("res://game/playtest/arena_run_settlement.gd")
const PATH := "user://iso_run_records.cfg"

func _lab(rank: String, time: float, combo: int = 10) -> Dictionary:
	return RunRecords.entry_from_summary({"outcome": "VICTORY", "rank": rank, "time": time, "max_combo": combo,
		"kills": 20, "wave": 3, "damage_taken": 12.4, "issen_true": 2, "issen_deflect": 1, "issen_chain": 0}, "ronin")

func _endless(wave: int, kills: int, time: float) -> Dictionary:
	return RunRecords.entry_from_summary({"outcome": "DEFEAT", "rank": "B", "time": time, "max_combo": 5,
		"kills": kills, "wave": wave}, "ronin")

func _wipe() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

func _write_raw(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _run() -> void:
	IsolatedUserConfig.begin("run_records")
	RunRecords.config_path = PATH
	_wipe()
	_check_ordering()
	_check_truncation()
	_check_persistence()
	_check_settlement()
	await _check_results_screen()
	_wipe()
	RunRecords.config_path = RunRecords.DEFAULT_PATH
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	IsolatedUserConfig.end()
	_finish("run_records")

func _check_ordering() -> void:
	var r := RunRecords.new()
	r.submit("lab", _lab("A", 100.0))
	r.submit("lab", _lab("S", 150.0))
	r.submit("lab", _lab("SS", 200.0))
	r.submit("lab", _lab("B", 60.0))
	var ranks: Array[String] = []
	for e in r.entries("lab"):
		ranks.append(String(e["rank"]))
	_check(ranks == ["SS", "S", "A", "B"], "lab orders by style rank first: %s" % str(ranks))
	r.submit("lab", _lab("S", 120.0))
	_check(float(r.entries("lab")[1]["time"]) == 120.0 and float(r.entries("lab")[2]["time"]) == 150.0, "lab: same rank, faster clear ranks higher")
	r.submit("lab", _lab("S", 120.0, 30))
	_check(int(r.entries("lab")[1]["max_combo"]) == 30, "lab: same rank and time, higher max combo ranks higher")
	var tie := r.submit("lab", _lab("S", 120.0, 30))
	_check(int(tie["place"]) == 3, "a fully tied run goes below the earlier one (place %d)" % int(tie["place"]))
	_check(not bool(tie["is_new_best"]), "a tie of the top spot elsewhere is not a new best")

	var e := RunRecords.new()
	e.submit("endless", _endless(5, 30, 200.0))
	e.submit("endless", _endless(7, 10, 100.0))
	e.submit("endless", _endless(5, 40, 150.0))
	e.submit("endless", _endless(5, 40, 180.0))
	var waves: Array[String] = []
	for entry in e.entries("endless"):
		waves.append("%d/%d/%d" % [int(entry["wave"]), int(entry["kills"]), int(float(entry["time"]))])
	_check(waves == ["7/10/100", "5/40/180", "5/40/150", "5/30/200"], "endless orders wave, then kills, then longer survival: %s" % str(waves))
	_check(r.entries("endless").is_empty() and e.entries("lab").is_empty(), "the boards are independent")
	_check(r.submit("nope", _lab("S", 1.0)).is_empty(), "an unknown board refuses the run")

func _check_truncation() -> void:
	var r := RunRecords.new()
	for i in 8:
		r.submit("lab", _lab("C", 100.0 + float(i)))
	_check(r.entries("lab").size() == RunRecords.BOARD_SIZE, "board keeps the top %d" % RunRecords.BOARD_SIZE)
	var worse := r.submit("lab", _lab("C", 500.0))
	_check(int(worse["place"]) == 0 and not bool(worse["is_new_best"]), "a run below the cut gets place 0")
	_check(r.entries("lab").size() == RunRecords.BOARD_SIZE and float(r.entries("lab")[4]["time"]) == 104.0, "the cut run left the board untouched")
	var better := r.submit("lab", _lab("SS", 400.0))
	_check(int(better["place"]) == 1 and bool(better["is_new_best"]), "a better run takes place 1 as a new best")
	_check(float(better["best_before"]["time"]) == 100.0 and r.entries("lab").size() == RunRecords.BOARD_SIZE, "best_before is the previous top; the last place fell off")

func _check_persistence() -> void:
	_wipe()
	var empty := RunRecords.load_records()
	_check(empty.entries("lab").is_empty() and empty.entries("endless").is_empty(), "a missing file loads empty")
	var r := RunRecords.new()
	r.submit("lab", _lab("S", 123.456, 18))
	r.submit("endless", _endless(6, 44, 301.5))
	_check(r.save() == OK and FileAccess.file_exists(PATH), "records save to the redirected path")
	var back := RunRecords.load_records()
	_check(back.entries("lab") == r.entries("lab") and back.entries("endless") == r.entries("endless"), "round trip keeps both boards exactly")
	_check(is_equal_approx(float(back.entries("lab")[0]["time"]), 123.456) and String(back.entries("lab")[0]["fighter"]) == "ronin", "entry fields survive the round trip")
	_write_raw("this is [not a config")
	_check(RunRecords.load_records().entries("lab").is_empty(), "a corrupt file loads empty")
	_write_raw("[records]\nversion=99\nlab=[]\nendless=[]\n")
	_check(RunRecords.load_records().entries("lab").is_empty(), "a wrong version loads empty")
	_write_raw("[records]\nversion=1\nlab=[{\"rank\": \"SS\", \"time\": \"fast\"}]\nendless=[]\n")
	_check(RunRecords.load_records().entries("lab").is_empty(), "a malformed entry loads empty")
	_write_raw("[records]\nversion=1\nlab=5\nendless=[]\n")
	_check(RunRecords.load_records().entries("endless").is_empty(), "a malformed board loads empty")
	_wipe()

func _check_settlement() -> void:
	_wipe()
	var settlement := RunSettlement.new(null, null, null)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.endless = false
	var summary := {"outcome": "VICTORY", "rank": "S", "time": 90.0, "max_combo": 12, "kills": 20}
	settlement.add_defeat_context(summary, 3)
	_check(not summary.has("record") and not FileAccess.file_exists(PATH), "Training never records")

	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var lost := {"outcome": "DEFEAT", "rank": "SS", "time": 30.0, "max_combo": 40, "kills": 5}
	settlement.add_defeat_context(lost, 2)
	_check(int(lost["record"]["place"]) == 0 and not bool(lost["record"]["is_new_best"]), "a Lab defeat does not qualify")
	_check(not FileAccess.file_exists(PATH) and RunRecords.load_records().entries("lab").is_empty(), "a Lab defeat leaves the file alone")

	settlement.add_defeat_context(summary, 3)
	var rec: Dictionary = summary["record"]
	_check(String(rec["board"]) == "lab" and int(rec["place"]) == 1 and bool(rec["is_new_best"]) and (rec["best_before"] as Dictionary).is_empty(),
		"the first Lab victory is a new best: %s" % str(rec))
	var worse := {"outcome": "VICTORY", "rank": "A", "time": 80.0, "max_combo": 30, "kills": 20}
	settlement.add_defeat_context(worse, 3)
	_check(int(worse["record"]["place"]) == 2 and not bool(worse["record"]["is_new_best"]) and String(worse["record"]["best_before"]["rank"]) == "S", "a lower rank places below the best")
	_check(RunRecords.load_records().entries("lab").size() == 2, "both victories were saved")

	PlaytestSession.endless = true
	var run := {"outcome": "DEFEAT", "rank": "C", "time": 70.0, "max_combo": 4, "kills": 12}
	settlement.add_defeat_context(run, 4)
	_check(String(run["record"]["board"]) == "endless" and bool(run["record"]["is_new_best"]), "an endless defeat enters the endless board")
	_check(RunRecords.load_records().entries("lab").size() == 2 and RunRecords.load_records().entries("endless").size() == 1, "the boards stay separate on disk")

	# Deferred writes: same record block at once, the file only changes on flush_writes() (kill frame stays I/O free).
	var lab_before := RunRecords.load_records().entries("lab").size()
	var late := RunSettlement.new(null, null, null)
	late.defer_writes = true
	PlaytestSession.endless = false
	var later := {"outcome": "VICTORY", "rank": "B", "time": 99.0, "max_combo": 8, "kills": 20}
	late.add_defeat_context(later, 3)
	_check(later.has("record") and int(later["record"]["place"]) == 3, "deferred settle still returns the record block: %s" % str(later.get("record")))
	_check(RunRecords.load_records().entries("lab").size() == lab_before, "deferred settle writes nothing until flushed")
	late.flush_writes()
	_check(RunRecords.load_records().entries("lab").size() == lab_before + 1, "flush_writes saves the queued record")
	late.flush_writes()
	_check(RunRecords.load_records().entries("lab").size() == lab_before + 1, "a second flush is a no-op")
	PlaytestSession.endless = true
	var cleanup := RunRecords.load_records()
	cleanup.lab.pop_back()
	cleanup.save()

	# Endless left from Pause: recorded on the Endless board only, nothing else changes.
	var live := RunSettlement.new(AshRunStats.new(), StyleMeter.new(StyleConfig.new()), MasteryTracker.new())
	live.record_abandoned(129.0, 10)
	var endless := RunRecords.load_records().entries("endless")
	_check(endless.size() == 2 and int(endless[0]["wave"]) == 10, "an abandoned Endless run enters the board: %s" % str(endless))
	PlaytestSession.endless = false
	live.record_abandoned(50.0, 3)
	_check(RunRecords.load_records().entries("lab").size() == 2 and RunRecords.load_records().entries("endless").size() == 2, "outside Endless nothing is recorded")
	_wipe()

func _check_results_screen() -> void:
	var results := AshResultsScreen.new()
	root.add_child(results)
	results.show_results({"outcome": "VICTORY", "time": 3.0})
	_check(not results.best_row.visible, "no record, no BEST line")
	var base := {"outcome": "VICTORY", "time": 83.0, "rank": "S"}
	var best := {"rank": "S", "time": 83.0, "kills": 1, "wave": 3}
	results.show_results(base.merged({"record": {"board": "lab", "place": 1, "is_new_best": true, "best_before": {}, "best": best}}))
	_check(results.best_row.visible and results.best_label.text == "S  01:23", "BEST shows rank and clear time: %s" % results.best_label.text)
	_check(results.new_best_label.visible and results.new_best_label.text == "NEW BEST", "NEW BEST tag shown on a record")
	var old := {"rank": "SS", "time": 70.0, "kills": 1, "wave": 3}
	results.show_results(base.merged({"record": {"board": "lab", "place": 2, "is_new_best": false, "best_before": old, "best": old}}))
	_check(results.best_row.visible and results.best_label.text == "SS  01:10" and not results.new_best_label.visible, "a non-record shows the standing best without the tag")
	var endless_best := {"rank": "B", "time": 99.0, "kills": 31, "wave": 6}
	results.show_results({"outcome": "DEFEAT", "time": 50.0, "record": {"board": "endless", "place": 1, "is_new_best": true, "best_before": {}, "best": endless_best}})
	_check(results.best_label.text == "WAVE 6  31 KILLS" and results.new_best_label.visible, "endless BEST shows wave and kills: %s" % results.best_label.text)
	results.show_results({"outcome": "VICTORY", "time": 3.0})
	_check(not results.best_row.visible and not results.new_best_label.visible, "the BEST line clears again without a record")
	var wave_row: Control = results.tile_of("wave")
	_check(wave_row.get_index() == wave_row.get_parent().get_child_count() - 1, "victory stat order is unchanged")
	results.queue_free()
	await _frames(2)
