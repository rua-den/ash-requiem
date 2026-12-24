class_name MorthisChapter
extends RefCounted
## Chapter III's counterpart of GardenChapter: its run, arrival and destination. Writes only morthis_r01.cfg;
## the Garden save is read for the unlock and never touched. No arena nodes survive a map change.

const Run := preload("res://game/campaign/morthis/logic/run.gd")
const ID := &"morthis_01"
## The map scene is a playtest_arena instance with campaign_stage 5.
const MAP_FIVE_SCENE := "res://game/campaign/morthis/route/map_five.tscn"
## Extends campaign_route.gd; _init(arena, stage).
const ROUTE_SCRIPT := "res://game/campaign/morthis/route/morthis_route.gd"

static var save_path := Run.DEFAULT_SAVE_PATH
static var run: Run
## Layout marker the next map places Kane on; "" means the run's local checkpoint.
static var arrival := ""
## The B03 scene. A run waiting on its ending goes there instead of to its map;
## the scene calls run.finish_ending() when watched or skipped.
static var ending_scene := "res://game/campaign/morthis/ending/ending.tscn"
## Variables so a smoke can stand in for scenes and a route that are not built yet.
static var map_scenes: Dictionary[int, String] = {5: MAP_FIVE_SCENE}
static var route_script := ROUTE_SCRIPT

## Kagari reborn in the Garden save. Reads only.
static func unlocked() -> bool:
	return Run.unlocked(GardenChapter.save_path)

static func destination() -> String:
	if run == null:
		return map_scenes[Run.FIRST_MAP]
	if run.ending_pending and not ending_scene.is_empty():
		return ending_scene
	return map_scenes[run.current_map]

static func new_route(arena: Node3D, stage: int) -> RefCounted:
	return (load(route_script) as GDScript).new(arena, stage)

## A look at the save for a menu: never writes. The load result is in save_error.
static func peek() -> Run:
	var seen := Run.new(save_path)
	seen.load_save()
	return seen

## Continue. No save yet, or a finished chapter with nothing pending, starts a new run. On any error
## nothing is played; calling again reads the file again.
static func resume() -> Error:
	reset()
	var loaded := Run.new(save_path)
	var error := loaded.load_save()
	if error != OK and error != ERR_FILE_NOT_FOUND:
		return error
	run = loaded
	if error == ERR_FILE_NOT_FOUND or (run.chapter_complete and not run.ending_pending):
		return replay()
	return OK

## Replay. A run that last failed is read again first, so earned rewards are never written over.
static func replay() -> Error:
	arrival = ""
	if run == null or run.save_error not in [OK, ERR_FILE_NOT_FOUND]:
		run = Run.new(save_path)
	return OK if run.start_new() else run.save_error

## Only on the player's explicit choice: renames an unreadable save so a new run can start.
static func set_aside_unreadable_save() -> bool:
	reset()
	return peek().set_aside_unreadable_save()

## F6 on the map scene: a run in memory only, never a real save.
static func for_map(stage: int) -> Run:
	if run == null or run.current_map != stage:
		run = Run.new()
		run.current_map = stage
		if Run.DATA.map_entry.has(stage):
			run.cleared_groups[Run.DATA.map_entry[stage]] = true
	return run

static func reset() -> void:
	run = null
	arrival = ""
