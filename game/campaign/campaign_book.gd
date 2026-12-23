class_name CampaignBook
extends RefCounted
## Which campaign chapter is being played, and the calls that differ between chapters.

## Lane G10 switches this on. Off, the game has Veyr only.
const GARDEN_OPEN := false
const VEYR_ROUTE := "res://game/campaign/maps/campaign_map_route.gd"

static var chapter := VeyrChapter.ID
## Smokes set this to open the Garden. Exported builds lack the "editor" feature, so it cannot open a shipped game.
static var test_garden_open := false

static func garden_open() -> bool:
	return GARDEN_OPEN or (test_garden_open and OS.has_feature("editor"))

## The Garden is open and the Veyr save holds Seal I. Reads only, and nothing while the Garden is closed.
static func garden_available() -> bool:
	return garden_open() and GardenChapter.unlocked()

static func in_garden() -> bool:
	return chapter == GardenChapter.ID

## The arena scene's campaign_stage decides the chapter, so a reload (Retry) stays in it.
static func chapter_for_stage(stage: int) -> StringName:
	return GardenChapter.ID if stage >= GardenChapter.Run.FIRST_MAP else VeyrChapter.ID

static func new_route(arena: Node3D, stage: int) -> RefCounted:
	chapter = chapter_for_stage(stage)
	if in_garden():
		return GardenChapter.new_route(arena, stage)
	return (load(VEYR_ROUTE) as GDScript).new(arena, stage)

static func destination() -> String:
	return GardenChapter.destination() if in_garden() else VeyrChapter.destination()

## Into the loaded chapter: Veyr's opening films first when its run has not seen them.
static func start(tree: SceneTree) -> void:
	if not in_garden() and VeyrChapter.run != null and not VeyrChapter.run.opening_complete:
		tree.change_scene_to_file(PlaytestSession.CAMPAIGN_INTRO_SCENE)
	else:
		AshLoadingScreen.enter_arena(tree)

## A new run of the chapter being played; the other chapter's save is not touched.
static func replay() -> bool:
	return GardenChapter.replay() == OK if in_garden() else VeyrChapter.replay()

## Veyr Replay from a menu: the save is loaded first, so its rewards survive the new run.
static func replay_saved_veyr() -> bool:
	VeyrChapter.reset_opening()
	var saved := VeyrChapter.Run.new(VeyrChapter.save_path)
	if saved.load_save() not in [OK, ERR_FILE_NOT_FOUND]:
		return false
	VeyrChapter.run = saved
	return VeyrChapter.replay()

static func reset() -> void:
	chapter = VeyrChapter.ID
	VeyrChapter.reset_opening()
	GardenChapter.reset()
