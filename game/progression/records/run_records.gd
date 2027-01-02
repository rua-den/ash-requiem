class_name RunRecords
extends RefCounted
## Persistent LOCAL best-score board. Two boards, top BOARD_SIZE entries each:
##   "lab"     the 3-wave Combat Lab encounter, VICTORY runs only; style rank, then faster clear, then max combo.
##   "endless" endless mode; wave reached, then kills, then longer survival.
## Entries hold only plain numbers/strings from the run summary (no timestamps), so ordering is deterministic and
## equal runs keep their earlier place. Stored as a versioned ConfigFile at `config_path` (settable; tests redirect
## it). An unusable file or version loads as empty boards. In v1, invalid boards and rows are skipped independently.
## The Lab board carries the encounter's `records_revision` (`lab_revision`, missing = 1): an older board is not loaded,
## so the next save replaces it; a newer one (written by a later build) reads as empty and is saved back untouched.
## Separate from skill progression.

const VERSION := 1
const SECTION := "records"
const DEFAULT_PATH := "user://records.cfg"
const REVISION_KEY := "lab_revision"
const LAB_ENCOUNTER_PATH := "res://game/playtest/encounter/combat_lab.tres"

const BOARD_LAB := "lab"
const BOARD_ENDLESS := "endless"
const BOARDS: PackedStringArray = [BOARD_LAB, BOARD_ENDLESS]
const BOARD_SIZE := 5
## Style ranks from worst to best (matches StyleConfig.rank_names).
const RANK_ORDER: PackedStringArray = ["D", "C", "B", "A", "S", "SS"]
## Clear/survival times are kept to the millisecond so a saved entry compares exactly like the live one.
const TIME_STEP := 0.001
## The first double outside the nonnegative signed int64 range (also used when displaying time as seconds).
const INT64_LIMIT_FLOAT := 9223372036854775808.0
const INT_FIELDS: PackedStringArray = ["max_combo", "kills", "wave", "damage_taken", "issen_true", "issen_deflect", "issen_chain"]

static var config_path := DEFAULT_PATH

var lab: Array[Dictionary] = []
var endless: Array[Dictionary] = []
## {revision, rows} of a Lab board newer than this build, carried through `save` as read.
var _newer_lab: Dictionary = {}

## The records revision of the Lab as it is authored now.
static func current_lab_revision() -> int:
	return (load(LAB_ENCOUNTER_PATH) as AshEncounterDef).records_revision

## The entries of `board`, best first (live array; empty for an unknown board).
func entries(board: String) -> Array[Dictionary]:
	if board == BOARD_LAB:
		return lab
	if board == BOARD_ENDLESS:
		return endless
	return []

## The top entry of `board` (a copy), or {} when the board is empty.
func best(board: String) -> Dictionary:
	var list := entries(board)
	return (list[0] as Dictionary).duplicate() if not list.is_empty() else {}

static func rank_index(rank: String) -> int:
	return RANK_ORDER.find(rank)

## Whether a run with `summary` may enter `board` at all (Lab: a cleared run only; Endless: any run).
static func qualifies(board: String, summary: Dictionary) -> bool:
	if board == BOARD_LAB:
		var outcome: Variant = summary.get("outcome", "")
		return (typeof(outcome) == TYPE_STRING or typeof(outcome) == TYPE_STRING_NAME) and String(outcome) == "VICTORY"
	return board == BOARD_ENDLESS

## The stored entry of a run summary, or {} when a supplied rank or score is unusable.
static func entry_from_summary(summary: Dictionary, fighter: String) -> Dictionary:
	var rank: Variant = summary.get("rank", "D")
	if typeof(rank) == TYPE_STRING_NAME:
		rank = String(rank)
	var raw := {"rank": rank, "time": summary.get("time", 0.0), "fighter": fighter}
	for field in INT_FIELDS:
		raw[field] = summary.get(field, 0)
	return _normalize(raw, true)

## True when entry `a` ranks strictly above `b` on `board` (equal entries are not better: the older one keeps its place).
static func is_better(board: String, a: Dictionary, b: Dictionary) -> bool:
	if board == BOARD_ENDLESS:
		for field in ["wave", "kills"]:
			if int(a[field]) != int(b[field]):
				return int(a[field]) > int(b[field])
		return float(a["time"]) > float(b["time"])
	var rank_a := rank_index(String(a["rank"]))
	var rank_b := rank_index(String(b["rank"]))
	if rank_a != rank_b:
		return rank_a > rank_b
	if float(a["time"]) != float(b["time"]):
		return float(a["time"]) < float(b["time"])
	return int(a["max_combo"]) > int(b["max_combo"])

## Inserts `entry` into `board`, keeps the top BOARD_SIZE and returns the record block for the results screen:
## {board, place (1-based, 0 when it did not make the board), is_new_best, best_before ({} if none), best}.
func submit(board: String, entry: Dictionary) -> Dictionary:
	var list := entries(board)
	if not BOARDS.has(board) or entry.is_empty():
		return {}
	var before := best(board)
	var at := list.size()
	for i in list.size():
		if is_better(board, entry, list[i]):
			at = i
			break
	list.insert(at, entry.duplicate())
	while list.size() > BOARD_SIZE:
		list.pop_back()
	var place := at + 1 if at < BOARD_SIZE else 0
	return {"board": board, "place": place, "is_new_best": place == 1, "best_before": before, "best": best(board)}

## Run-end step: loads the saved boards, enters the run if it qualifies, saves, and returns the record block.
## A run that does not qualify (Lab defeat) is left off the board; the block then carries the standing best.
## A Lab authored by a newer build is deliberately protected. There is no placement and no write to that board.
## With `pending` the file write is appended there as a Callable (the caller runs it later) instead of running now.
static func settle(board: String, summary: Dictionary, fighter: String, pending: Variant = null) -> Dictionary:
	var records := load_records()
	if not qualifies(board, summary) or (board == BOARD_LAB and not records._newer_lab.is_empty()):
		var standing := records.best(board)
		return {"board": board, "place": 0, "is_new_best": false, "best_before": standing, "best": standing}
	var record := records.submit(board, entry_from_summary(summary, fighter))
	if record.is_empty():
		return {}
	var target := config_path
	var commit := func() -> void:
		var error := records.save(target)
		if error != OK:
			# An unsaved run holds no place: the block falls back to the standing best.
			record["save_failed"] = true
			record["place"] = 0
			record["is_new_best"] = false
			record["best"] = record["best_before"]
			push_warning("Could not save the run records (error %d)." % error)
	if pending is Array:
		(pending as Array).append(commit)
	else:
		commit.call()
	return record

## One-line description of an entry for the results screen.
static func describe(board: String, entry: Dictionary) -> String:
	if entry.is_empty():
		return ""
	if board == BOARD_ENDLESS:
		return "WAVE %d  %d KILLS" % [int(entry["wave"]), int(entry["kills"])]
	var t := float(entry["time"])
	return "%s  %02d:%02d" % [String(entry["rank"]), int(t) / 60, int(t) % 60]

func save(path: String = "") -> int:
	var target := path if path != "" else config_path
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, REVISION_KEY, _newer_lab.get("revision", current_lab_revision()))
	cfg.set_value(SECTION, BOARD_LAB, _newer_lab.get("rows", lab))
	cfg.set_value(SECTION, BOARD_ENDLESS, endless)
	_keep_dropped_boards(target)
	return UserConfig.save(cfg, target)

## A file of another version, or with a Lab board from an older revision, loads with boards missing. It is copied
## aside before this save replaces it.
static func _keep_dropped_boards(path: String) -> void:
	var old := ConfigFile.new()
	if UserConfig.is_blocked(path) or old.load(path) != OK:
		return
	var version: Variant = old.get_value(SECTION, "version", -1)
	var revision: Variant = old.get_value(SECTION, REVISION_KEY, 1)
	var current: bool = (version is int or version is float) and version == VERSION
	var older: bool = (revision is int or revision is float) and revision < current_lab_revision()
	if not current or older:
		UserConfig.back_up(path)

## An unusable envelope gives empty boards; inside v1, keep all valid rows of either board.
static func load_records(path: String = "") -> RunRecords:
	var records := RunRecords.new()
	var cfg := ConfigFile.new()
	if cfg.load(path if path != "" else config_path) != OK:
		return records
	if not cfg.has_section(SECTION):
		return records
	var version: Variant = cfg.get_value(SECTION, "version", -1)
	# Float 1.0 also compared equal in v1; don't coerce other types to the version number.
	if (typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT) or version != VERSION:
		return records
	var revision: Variant = cfg.get_value(SECTION, REVISION_KEY, 1)
	var numeric := typeof(revision) == TYPE_INT or typeof(revision) == TYPE_FLOAT
	var lab_current: bool = numeric and revision == current_lab_revision()
	if numeric and revision > current_lab_revision():
		records._newer_lab = {"revision": revision, "rows": cfg.get_value(SECTION, BOARD_LAB, [])}
	for board in BOARDS:
		if board == BOARD_LAB and not lab_current:
			continue
		var raw: Variant = cfg.get_value(SECTION, board, false)
		if typeof(raw) != TYPE_ARRAY:
			continue
		for item: Variant in (raw as Array):
			var entry := _normalize(item)
			if not entry.is_empty():
				records.submit(board, entry)
	return records

static func _score_fits_int64(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return int(value) >= 0
	if typeof(value) == TYPE_FLOAT:
		return is_finite(float(value)) and float(value) >= 0.0 and float(value) < INT64_LIMIT_FLOAT
	return false

## The canonical entry for `raw`, or {} when a field is missing, mistyped or out of range.
static func _normalize(raw: Variant, round_counts: bool = false) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var src := raw as Dictionary
	var rank: Variant = src.get("rank", null)
	var fighter: Variant = src.get("fighter", null)
	var time: Variant = src.get("time", null)
	if typeof(rank) != TYPE_STRING or rank_index(String(rank)) < 0 or typeof(fighter) != TYPE_STRING:
		return {}
	if not _score_fits_int64(time) or float(time) >= INT64_LIMIT_FLOAT:
		return {}
	var snapped_time := snappedf(float(time), TIME_STEP)
	if not _score_fits_int64(snapped_time):
		return {}
	var entry := {"rank": rank, "time": snapped_time, "fighter": fighter}
	for field in INT_FIELDS:
		var value: Variant = src.get(field, null)
		if not _score_fits_int64(value):
			return {}
		# Live summaries round fractions; saved v1 rows keep their original truncation.
		if round_counts and typeof(value) == TYPE_FLOAT:
			value = roundf(float(value))
			if not _score_fits_int64(value):
				return {}
		entry[field] = int(value)
	return entry
