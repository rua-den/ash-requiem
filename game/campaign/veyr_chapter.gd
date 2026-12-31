class_name VeyrChapter
extends RefCounted
## Campaign alone owns this save. No arena nodes survive a map change.
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const MAP_TWO_SCENE := "res://game/campaign/maps/map_two.tscn"
static var save_path := Run.DEFAULT_SAVE_PATH
static var run: Run
static var arrival := ""

const MAP_ONE_SCENE := "res://game/campaign/maps/map_one.tscn"
const ID := &"veyr_01"
const FIGHTER_ID := &"ronin"
const SKIN_ID := &"kane_r4_graphite"
static var _opening_totals: Dictionary = {}

static func destination() -> String:
	return MAP_TWO_SCENE if run != null and run.current_map == 2 else MAP_ONE_SCENE

## T04 is a return visit with Kagari. Read the validated, committed Garden slot only.
## A scene preview and a pending rebirth cannot grant the companion.
static func saved_run() -> Run:
	var garden: GardenChapter.Run = GardenChapter.peek()
	var available: bool = garden.save_error == OK and garden.kagari_reborn and not garden.rebirth_pending \
		and garden.has_entitlement(GardenChapter.Run.SEAL_II)
	return Run.new(save_path, available)

static func resume() -> bool:
	reset_opening()
	run = saved_run()
	var error := run.load_save()
	if error != OK and error != ERR_FILE_NOT_FOUND:
		run = null
		return false
	if error == ERR_FILE_NOT_FOUND or run.outro_seen:
		return replay()
	return true

static func replay() -> bool:
	if run == null:
		return _replay_saved()
	if not run.start_new():
		return false
	_opening_totals.clear()
	arrival = ""
	return true

static func _replay_saved(new_game_plus: bool = false) -> bool:
	var saved := saved_run()
	var error := saved.load_save()
	if error != OK and (new_game_plus or error != ERR_FILE_NOT_FOUND):
		return false
	if not saved.start_new(new_game_plus):
		return false
	reset_opening()
	run = saved
	return true

## A save that exists and cannot be read or understood. Reads only.
static func unreadable() -> bool:
	return Run.new(save_path).load_save() not in [OK, ERR_FILE_NOT_FOUND]

## Only on the player's explicit choice: renames an unreadable save so a new run can start.
static func set_aside_unreadable_save() -> bool:
	reset_opening()
	return Run.new(save_path).set_aside_unreadable_save()

static func for_map(stage: int) -> Run:
	# F6 never overwrites a real save. Map II can be previewed independently.
	if run == null or run.current_map != stage:
		run = Run.new()
		run.complete_opening()
		if stage == 2:
			run.current_map = 2
			run.cleared_groups["04c"] = true
			run.checkpoint = "CP1"
	return run

static func reset_opening() -> void:
	run = null
	arrival = ""
	_opening_totals = {}

static func record_opening(summary: Dictionary) -> void:
	_opening_totals = summary.duplicate(true)

## A failed Map II attempt isn't banked: Retry starts only Map II's counters from zero.
static func include_opening(summary: Dictionary) -> void:
	if _opening_totals.is_empty():
		return
	for key in ["kills", "hits_taken", "issen_true", "issen_deflect", "issen_chain"]:
		summary[key] = int(summary.get(key, 0)) + int(_opening_totals.get(key, 0))
	for key in ["damage_taken", "time"]:
		summary[key] = float(summary.get(key, 0.0)) + float(_opening_totals.get(key, 0.0))
	summary["max_combo"] = maxi(int(summary.get("max_combo", 0)), int(_opening_totals.get("max_combo", 0)))
	var ranks := StyleConfig.new().rank_names
	if ranks.find(String(_opening_totals.get("rank", "D"))) > ranks.find(String(summary.get("rank", "D"))):
		summary["rank"] = _opening_totals["rank"]

## Kane wears his current armor until the player has entered New Game+.
static func skin() -> SkinDef:
	if CampaignBook.new_game_plus_active():
		return SkinRegistry.resolve(CharacterRegistry.get_def(FIGHTER_ID))
	return SkinRegistry.get_skin(SKIN_ID)

## Vesper only, for the boss test rooms; campaign arenas use AshStoryArsenal.loadout().
static func loadout() -> WeaponLoadout:
	# Use the production Vesper definition and rig, not a chapter-only clone or rename.
	return WeaponRegistry.build_loadout([WeaponRegistry.DEFAULT_ID])
