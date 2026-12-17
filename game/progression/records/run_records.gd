class_name RunRecords
extends RefCounted
## Persistent LOCAL best-score board. Two boards, top BOARD_SIZE entries each:
##   "lab"     the 3-wave Combat Lab encounter, VICTORY runs only; style rank, then faster clear, then max combo.
##   "endless" endless mode; wave reached, then kills, then longer survival.
## Entries hold only plain numbers/strings from the run summary (no timestamps), so ordering is deterministic and
## equal runs keep their earlier place. Stored as a versioned ConfigFile at `config_path` (settable; tests redirect
## it). A missing, corrupt, wrong-version or malformed file loads as empty boards. Independent of SkillTreeFlags.

const VERSION := 1
const SECTION := "records"
const DEFAULT_PATH := "user://records.cfg"

const BOARD_LAB := "lab"
const BOARD_ENDLESS := "endless"
const BOARDS: PackedStringArray = [BOARD_LAB, BOARD_ENDLESS]
const BOARD_SIZE := 5
## Style ranks from worst to best (matches StyleConfig.rank_names).
const RANK_ORDER: PackedStringArray = ["D", "C", "B", "A", "S", "SS"]
## Clear/survival times are kept to the millisecond so a saved entry compares exactly like the live one.
const TIME_STEP := 0.001
const INT_FIELDS: PackedStringArray = ["max_combo", "kills", "wave", "damage_taken", "issen_true", "issen_deflect", "issen_chain"]

static var config_path := DEFAULT_PATH

var lab: Array[Dictionary] = []
var endless: Array[Dictionary] = []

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
		return String(summary.get("outcome", "")) == "VICTORY"
	return board == BOARD_ENDLESS

## The stored entry of a run summary, or {} when the summary has no usable rank.
static func entry_from_summary(summary: Dictionary, fighter: String) -> Dictionary:
	var raw := {"rank": String(summary.get("rank", "D")), "time": float(summary.get("time", 0.0)),
		"fighter": fighter}
	for field in INT_FIELDS:
		raw[field] = int(round(float(summary.get(field, 0))))
	return _normalize(raw)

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
## With `pending` the file write is appended there as a Callable (the caller runs it later) instead of running now.
static func settle(board: String, summary: Dictionary, fighter: String, pending: Variant = null) -> Dictionary:
	var records := load_records()
	if not qualifies(board, summary):
		var standing := records.best(board)
		return {"board": board, "place": 0, "is_new_best": false, "best_before": standing, "best": standing}
	var record := records.submit(board, entry_from_summary(summary, fighter))
	if record.is_empty():
		return {}
	if pending is Array:
		var target := config_path
		(pending as Array).append(func() -> void: records.save(target))
	else:
		records.save()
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
	cfg.set_value(SECTION, BOARD_LAB, lab)
	cfg.set_value(SECTION, BOARD_ENDLESS, endless)
	return UserConfig.save(cfg, target)

## Never fails: anything unreadable or malformed yields empty boards.
static func load_records(path: String = "") -> RunRecords:
	var records := RunRecords.new()
	var cfg := ConfigFile.new()
	if cfg.load(path if path != "" else config_path) != OK:
		return records
	if not cfg.has_section(SECTION) or cfg.get_value(SECTION, "version", -1) != VERSION:
		return records
	var loaded := RunRecords.new()
	for board in BOARDS:
		var raw: Variant = cfg.get_value(SECTION, board, null)
		if typeof(raw) != TYPE_ARRAY:
			return records
		for item: Variant in (raw as Array):
			var entry := _normalize(item)
			if entry.is_empty():
				return records
			loaded.submit(board, entry)
	return loaded

## The canonical entry for `raw`, or {} when a field is missing, mistyped or out of range.
static func _normalize(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var src := raw as Dictionary
	var rank: Variant = src.get("rank", null)
	var fighter: Variant = src.get("fighter", null)
	var time: Variant = src.get("time", null)
	if typeof(rank) != TYPE_STRING or rank_index(String(rank)) < 0 or typeof(fighter) != TYPE_STRING:
		return {}
	if (typeof(time) != TYPE_FLOAT and typeof(time) != TYPE_INT) or float(time) < 0.0:
		return {}
	var entry := {"rank": rank, "time": snappedf(float(time), TIME_STEP), "fighter": fighter}
	for field in INT_FIELDS:
		var value: Variant = src.get(field, null)
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			return {}
		if value < 0:
			return {}
		entry[field] = int(value)
	return entry
