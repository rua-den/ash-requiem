extends SmokeBase
## Local best-score board: board ordering and tie-breaks, top-5 truncation, save/load round trip, corrupt-file
## fallback, run-end settlement (Training never records, Lab is VICTORY-only) and the results-screen BEST line.
##   godot --headless --path . --script res://tests/playtest/run_records_smoke.gd

const RunSettlement := preload("res://game/playtest/arena_run_settlement.gd")
const PATH := "user://iso_run_records.cfg"
const INT64_MAX := 9223372036854775807
const FLOAT_INT64_LIMIT := 9223372036854775808.0
const FLOAT_LIMIT_MARKER := "__fixture_float_int64_limit__"
const SCORE_FIELDS: PackedStringArray = ["time", "max_combo", "kills", "wave", "damage_taken", "issen_true", "issen_deflect", "issen_chain"]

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

## A board that could not be written claims no place and no NEW BEST, whether saved at once or deferred.
func _check_failed_save() -> void:
	_wipe()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	var blocked := "user://records_blocked.cfg"
	DirAccess.make_dir_recursive_absolute(blocked) # a directory cannot be written as a file
	RunRecords.config_path = blocked
	for deferred in [false, true]:
		var settlement := RunSettlement.new(null, null, null)
		settlement.defer_writes = deferred
		var victory := {"outcome": "VICTORY", "rank": "A", "time": 95.0, "kills": 20}
		settlement.add_defeat_context(victory, 3)
		settlement.flush_writes()
		var record: Dictionary = victory.get("record", {})
		_check(record.get("is_new_best") == false and int(record.get("place", -1)) == 0 and (record.get("best", {"x": 1}) as Dictionary).is_empty(),
			"a failed %s save shows no new best: %s" % ["deferred" if deferred else "direct", record])
	DirAccess.remove_absolute(blocked)
	RunRecords.config_path = PATH

func _run() -> void:
	IsolatedUserConfig.begin("run_records")
	RunRecords.config_path = PATH
	_wipe()
	_check_ordering()
	_check_truncation()
	_check_persistence()
	_check_malformed_envelopes()
	_check_malformed_rows()
	_check_summary_numbers()
	_check_settlement()
	_check_lab_revision()
	_check_failed_save()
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

func _write_boards(lab: Variant, endless: Variant, version: Variant = 1) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "version", version)
	cfg.set_value("records", "lab_revision", RunRecords.current_lab_revision())
	cfg.set_value("records", "lab", lab)
	cfg.set_value("records", "endless", endless)
	_check(cfg.save(PATH) == OK, "fixture saves both payloads with version %s" % [version])

func _boards_empty(records: RunRecords) -> bool:
	return records != null and records.lab.is_empty() and records.endless.is_empty()

func _check_malformed_envelopes() -> void:
	var lab := _lab("S", 90.125)
	var endless := _endless(7, 40, 200.0)
	_write_raw("[records]\nversion=1\nlab=[\n")
	_check(_boards_empty(RunRecords.load_records()), "a parser error leaves both boards empty")
	_write_raw("[unrelated]\nversion=1\n")
	_check(_boards_empty(RunRecords.load_records()), "a missing records section leaves both boards empty")
	_write_raw("[records]\nlab=[]\nendless=[]\n")
	_check(_boards_empty(RunRecords.load_records()), "a missing version leaves both boards empty")
	for version: Variant in ["1", true, [], 0, 1.25, NAN, INF, -INF]:
		_write_boards([lab], [endless], version)
		_check(_boards_empty(RunRecords.load_records()), "invalid version %s (%s) leaves both boards empty" % [version, type_string(typeof(version))])
	for version: Variant in [1, 1.0]:
		_write_boards([lab], [endless], version)
		var valid := RunRecords.load_records()
		_check(valid != null and valid.lab == [lab] and valid.endless == [endless],
			"a legacy numeric v1 version (%s) still loads both boards" % type_string(typeof(version)))

	_write_boards([lab], [endless], "wrong")
	_check(_boards_empty(RunRecords.load_records()), "parseable string version leaves both boards empty")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	var victory := {"outcome": "VICTORY", "rank": "A", "time": 95.125, "kills": 20, "issen_chain": 1}
	RunSettlement.new(null, null, null).add_defeat_context(victory, 3)
	var record: Dictionary = victory.get("record", {})
	_check(record.get("place") == 1 and record.get("is_new_best") == true,
		"the next qualifying Lab victory recovers from a string version")
	var rewritten := ConfigFile.new()
	var ok := rewritten.load(PATH) == OK
	var rewritten_version: Variant = rewritten.get_value("records", "version", -1) if ok else -1
	var recovered := RunRecords.load_records() if typeof(rewritten_version) == TYPE_INT and rewritten_version == 1 else null
	_check(recovered != null and recovered.lab.size() == 1 and recovered.lab[0]["rank"] == "A"
		and recovered.lab[0]["time"] == 95.125 and recovered.lab[0]["issen_chain"] == 1 and recovered.endless.is_empty(),
		"recovery writes a canonical v1 file with only the new victory and its Chain count")
	_wipe()

func _check_malformed_rows() -> void:
	var old_best := _lab("S", 90.125, 21)
	old_best["issen_chain"] = 2
	var old_tie := old_best.duplicate()
	old_tie["fighter"] = "kagari"
	var lower := _lab("B", 95.0)
	var endless := _endless(8, 49, 210.0)
	endless["issen_chain"] = 3
	var wrong_type := _lab("SS", 1.0)
	wrong_type["kills"] = "lots"
	_write_boards([lower, wrong_type, old_best, 12, old_tie], [endless])
	var repaired := RunRecords.load_records()
	_check(repaired != null and repaired.lab == [old_best, old_tie, lower] and repaired.endless == [endless],
		"malformed Lab neighbors are skipped; rank, stable ties, Chain and Endless survive")

	var bad_endless := _endless(99, 99, 300.0)
	bad_endless.erase("issen_chain")
	var earlier := _endless(7, 53, 460.0)
	_write_boards([old_best], [earlier, bad_endless, endless])
	repaired = RunRecords.load_records()
	_check(repaired != null and repaired.lab == [old_best] and repaired.endless == [endless, earlier],
		"a malformed Endless row does not affect valid neighbors or Lab")
	_write_boards("not a board", [endless])
	repaired = RunRecords.load_records()
	_check(repaired != null and repaired.lab.is_empty() and repaired.endless == [endless], "mistyped Lab board preserves Endless")
	_write_boards([old_best], 5)
	repaired = RunRecords.load_records()
	_check(repaired != null and repaired.lab == [old_best] and repaired.endless.is_empty(), "mistyped Endless board preserves Lab")
	_write_boards(null, [endless])
	repaired = RunRecords.load_records()
	_check(repaired != null and repaired.lab.is_empty() and repaired.endless == [endless], "missing Lab board preserves Endless")

	for field in SCORE_FIELDS:
		for number: float in [NAN, INF, -INF, FLOAT_INT64_LIMIT]:
			var invalid := _lab("SS", 1.0)
			invalid[field] = FLOAT_LIMIT_MARKER if number == FLOAT_INT64_LIMIT else number
			_write_boards([lower, invalid, old_best], [endless])
			if number == FLOAT_INT64_LIMIT:
				# The variant writer abbreviates 2^63 in a dictionary to a smaller double. Supply the exact literal.
				var encoded := FileAccess.get_file_as_string(PATH)
				_write_raw(encoded.replace(var_to_str(FLOAT_LIMIT_MARKER), "9223372036854775808.0"))
				var parsed := ConfigFile.new()
				_check(parsed.load(PATH) == OK and typeof(parsed.get_value("records", "lab")[1][field]) == TYPE_FLOAT
					and parsed.get_value("records", "lab")[1][field] == FLOAT_INT64_LIMIT, "fixture preserves exact 2^63 for %s" % field)
			repaired = RunRecords.load_records()
			_check(repaired != null and repaired.lab == [old_best, lower] and repaired.endless == [endless],
				"persisted %s=%s is skipped without losing either good board" % [field, number])

	var exact_int := _lab("A", 92.0)
	exact_int["kills"] = INT64_MAX
	var legacy_float := _lab("A", 93.0)
	legacy_float["time"] = 93.12549
	legacy_float["damage_taken"] = 12.9
	var expected_legacy := legacy_float.duplicate()
	expected_legacy["time"] = 93.125
	expected_legacy["damage_taken"] = 12
	_write_boards([legacy_float, exact_int], [endless])
	repaired = RunRecords.load_records()
	_check(repaired != null and repaired.lab == [exact_int, expected_legacy] and repaired.endless == [endless],
		"v1 retains exact typed integers, millisecond snapping and truncation of finite legacy count floats")
	_wipe()

func _check_summary_numbers() -> void:
	for field in SCORE_FIELDS:
		for number: Variant in [NAN, INF, -INF, FLOAT_INT64_LIMIT, "12", null]:
			_check(RunRecords.entry_from_summary({field: number}, "ronin").is_empty(),
				"live %s=%s (%s) is rejected before conversion" % [field, number, type_string(typeof(number))])
	_check(RunRecords.entry_from_summary({"time": 1.0e308}, "ronin").is_empty(), "huge finite time is rejected before snapping")
	_check(RunRecords.entry_from_summary({"time": INT64_MAX}, "ronin").is_empty(), "time converting to 2^63 is not display-safe")
	var near_limit := 9223372036854774784.0
	var exact := RunRecords.entry_from_summary({"time": near_limit, "kills": INT64_MAX}, "ronin")
	_check(exact.get("time") == near_limit and exact.get("kills") == INT64_MAX,
		"live signed int64 max counter and largest display-safe double remain valid")
	var pending: Array = []
	var bad := {"outcome": "VICTORY", "time": NAN}
	_check(RunRecords.settle("lab", bad, "ronin", pending).is_empty() and pending.is_empty()
		and not FileAccess.file_exists(PATH), "invalid summary queues no write and creates no file")
	_check(RunRecords.entry_from_summary({"rank": []}, "ronin").is_empty(), "malformed live rank is rejected")
	_check(not RunRecords.qualifies("lab", {"outcome": []}), "malformed live outcome does not qualify")
	var defaults := _endless(0, 0, 0.0)
	defaults["rank"] = "D"
	defaults["max_combo"] = 0
	_check(RunRecords.entry_from_summary({}, "ronin") == defaults, "missing live values still use the normal defaults")
	var live := RunRecords.entry_from_summary({"rank": &"S", "time": 90.12549, "damage_taken": 12.6}, "ronin")
	_check(not live.is_empty() and live["rank"] == "S" and live["time"] == 90.125 and live["damage_taken"] == 13
		and RunRecords.qualifies("lab", {"outcome": &"VICTORY"}), "valid live time, rounding and string names are preserved")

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

## A file from the short Lab (no revision) loses its Lab board and keeps Endless; the first long-Lab run starts fresh.
func _check_lab_revision() -> void:
	_wipe()
	var revision := RunRecords.current_lab_revision()
	_check(revision == 2, "the long Lab is on records revision 2")
	var old_lab := _lab("SS", 40.0, 30)
	var endless: Array[Dictionary] = [_endless(7, 40, 200.0), _endless(5, 30, 150.5)]  # typed, as the game wrote it
	var cfg := ConfigFile.new()
	cfg.set_value("records", "version", 1)
	cfg.set_value("records", "lab", [old_lab])
	cfg.set_value("records", "endless", endless)
	cfg.save(PATH)
	var old_text := FileAccess.get_file_as_string(PATH)
	var endless_text := old_text.substr(old_text.find("endless="))
	var loaded := RunRecords.load_records()
	_check(loaded.lab.is_empty() and loaded.endless == endless, "the old Lab board is not loaded, Endless is")
	_check(FileAccess.get_file_as_string(PATH) == old_text, "reading an old file writes nothing")

	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	var settlement := RunSettlement.new(null, null, null)
	var lost := {"outcome": "DEFEAT", "rank": "S", "time": 100.0}
	settlement.add_defeat_context(lost, 2)
	_check((lost["record"]["best"] as Dictionary).is_empty() and FileAccess.get_file_as_string(PATH) == old_text,
		"a defeat shows no old best and leaves the file alone")
	var won := {"outcome": "VICTORY", "rank": "B", "time": 240.0, "max_combo": 9, "kills": 40}
	settlement.add_defeat_context(won, 3)
	var rec: Dictionary = won["record"]
	_check(int(rec["place"]) == 1 and bool(rec["is_new_best"]) and (rec["best_before"] as Dictionary).is_empty(),
		"the first long-Lab clear is a new best over the dropped SS: %s" % str(rec))
	var text := FileAccess.get_file_as_string(PATH)
	_check(text.substr(text.find("endless=")) == endless_text, "Endless rows are byte for byte unchanged")
	loaded = RunRecords.load_records()
	_check(loaded.lab.size() == 1 and float(loaded.lab[0]["time"]) == 240.0 and loaded.endless == endless,
		"only the new clear is on the Lab board")
	_check(text.contains("lab_revision=%d" % revision) and not text.contains('"time": 40.0'), "the old row is gone from disk")

	var lab := load(RunRecords.LAB_ENCOUNTER_PATH) as AshEncounterDef
	lab.records_revision = revision + 1
	_check(RunRecords.load_records().lab.is_empty() and RunRecords.load_records().endless == endless,
		"raising the number starts another fresh Lab board")
	lab.records_revision = revision - 1
	var newer := RunRecords.load_records()
	_check(newer.lab.is_empty() and newer.endless == endless, "a board from a newer build reads as empty")
	newer.submit("lab", _lab("C", 500.0))
	newer.save()
	lab.records_revision = revision
	_check(RunRecords.load_records().lab == loaded.lab, "saving on an older build keeps the newer Lab board")
	_write_raw('[records]\nversion=1\nlab_revision="two"\nlab=[]\nendless=[]\n')
	_check(_boards_empty(RunRecords.load_records()), "a mistyped revision loads safely")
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
