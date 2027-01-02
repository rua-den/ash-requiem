extends Node
## R02-05: keeps a campaign chapter's Style Rank. The arena adds one per map. Each map holds the best rank reached on it
## in the current run of its chapter, so Retry, death and a cold Continue can only replace that value, never add to it.
## Winning the chapter turns the map ranks into its rank and keeps the best one. It reads the run and the run stats,
## writes its own file and pays the chapter achievement reward for that best rank into the skill profile, which holds
## what was already paid: replay, reload, retry or a lost style file cannot pay it twice.

## The Garden's store is the campaign's versioned, staged config writer.
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const RULES := preload("res://game/style/chapter/chapter_style_rules.tres")
const DEFAULT_SAVE_PATH := "user://chapter_style_r01.cfg"
const SECTION := "chapter_style"
const REVISION := "Chapter Style R01"

static var save_path := DEFAULT_SAVE_PATH
## chapter -> Cinders paid during its current run, for the screen that ends it. Display only, not saved.
static var _paid_now: Dictionary = {}

var _chapter: String
var _stage: int
## The chapter's own run state; read only.
var _run: RefCounted
var _stats: AshRunStats
var _settled := false
## Amount actually paid by this settlement (not the running display total).
var settled_cinders := 0

func _init(chapter: StringName, stage: int, run: RefCounted, stats: AshRunStats) -> void:
	_chapter = String(chapter)
	_stage = stage
	_run = run
	_stats = stats

## A chapter run with nothing cleared is a new one: the map ranks of the run before it are dropped.
func _ready() -> void:
	if _preview():
		return
	var groups: Variant = _run.get("cleared_groups")
	var rooms: Variant = _run.get("rooms")
	if not ((groups is Dictionary and (groups as Dictionary).is_empty()) or (rooms is int and rooms == 0)):
		return
	_paid_now.erase(_chapter)
	var state := read_state()
	if (state.maps as Dictionary).erase(_chapter):
		_write(state)

func _exit_tree() -> void:
	if not _settled:
		record()

## At Results. Adds `summary["chapter_style"]` = {rank, best, is_new_best, cinders, reward_unsaved} to a won chapter;
## `cinders` is the reward paid during this chapter run. Afterwards this arena records nothing more: Replay resets the
## run before the arena leaves.
func settle(summary: Dictionary) -> void:
	if String(summary.get("outcome", "")) != "VICTORY":
		return
	var result := record()
	_settled = true
	if not result.is_empty():
		summary["chapter_style"] = result

## Stores this map's rank and, once the chapter is won, its best and any reward still owed for it. Safe to repeat.
## Returns the won chapter's result (see `settle`), else {}.
func record() -> Dictionary:
	if _preview():
		return {}
	var state := read_state()
	var before := state.duplicate(true)
	var maps: Dictionary = state.maps.get(_chapter, {})
	if _stats.max_combo > 0:  # a map left without a single scoring event has no rank
		maps[_stage] = maxi(int(maps.get(_stage, 0)), _stats.best_rank_index)
		state.maps[_chapter] = maps
	var result := {}
	# The finale is completed by its epilogue, after the arena is gone: its pending ending already counts as won.
	if not maps.is_empty() and (_run.get("chapter_complete") == true or _run.get("ending_pending") == true):
		var names := StyleConfig.new().rank_names
		var rank: int = RULES.aggregate(maps.values())
		var standing := int(state.best.get(_chapter, -1))
		state.best[_chapter] = maxi(standing, rank)
		result = {"rank": names[rank], "best": names[maxi(standing, rank)], "is_new_best": rank > standing}
	var write_error := _write(state) if state != before else OK
	if write_error != OK and not result.is_empty():
		result["style_unsaved"] = true
		result["is_new_best"] = false
		result["best"] = StyleConfig.new().rank_names[int(before.best[_chapter])] if before.best.has(_chapter) else "—"
	if not result.is_empty():
		_pay(int(state.best[_chapter]), result)
	return result

func _pay(best: int, result: Dictionary) -> void:
	var paid := SkillRuntime.current_profile().pay_chapter_reward(_chapter, RULES.cinder_reward(best))
	settled_cinders = maxi(paid, 0)
	if paid > 0:
		_paid_now[_chapter] = int(_paid_now.get(_chapter, 0)) + paid
	result["cinders"] = int(_paid_now.get(_chapter, 0))
	result["reward_unsaved"] = paid < 0

## A map previewed with F6 plays a run held in memory only (its store has no file), so it keeps no record either.
func _preview() -> bool:
	var store: Variant = _run.get("_store")
	return store is Object and String(store.get("_path")).is_empty()

## {rank, best, cinders} of a won chapter's current run (letters, and the reward paid during it), or {} with nothing
## recorded. For a chapter that ends without Results.
static func standing(chapter: StringName) -> Dictionary:
	var state := read_state()
	var maps: Dictionary = state.maps.get(String(chapter), {})
	var best := int(state.best.get(String(chapter), -1))
	if maps.is_empty() or best < 0:
		return {}
	var names := StyleConfig.new().rank_names
	return {"rank": names[RULES.aggregate(maps.values())], "best": names[best],
		"cinders": int(_paid_now.get(String(chapter), 0))}

## {"best": {chapter: rank index}, "maps": {chapter: {stage: rank index}}}. A missing, unreadable or malformed file
## reads as empty.
static func read_state() -> Dictionary:
	var empty := {"best": {}, "maps": {}}
	var record_read: Dictionary = Store.new(save_path, SECTION, REVISION).read()
	if record_read.error != OK:
		return empty
	var state: Dictionary = record_read.state
	if not (state.get("best") is Dictionary and state.get("maps") is Dictionary) or not _ranks(state.best, TYPE_STRING):
		return empty
	for chapter: Variant in state.maps:
		if not (chapter is String and state.maps[chapter] is Dictionary and _ranks(state.maps[chapter], TYPE_INT)):
			return empty
	return {"best": state.best, "maps": state.maps}

static func _ranks(values: Dictionary, key_type: int) -> bool:
	var count := StyleConfig.new().rank_names.size()
	for key: Variant in values:
		if typeof(key) != key_type or not (values[key] is int) or values[key] < 0 or values[key] >= count:
			return false
	return true

static func _write(state: Dictionary) -> Error:
	var store := Store.new(save_path, SECTION, REVISION)
	# A file this build cannot read (another revision, damaged) read as empty above: keep it before replacing it.
	if FileAccess.file_exists(save_path) and store.read().error != OK:
		UserConfig.back_up(save_path)
	var error: Error = store.write(state)
	if error != OK:
		push_warning("Could not save the chapter Style rank (error %d)." % error)
	return error
