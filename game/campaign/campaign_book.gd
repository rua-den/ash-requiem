class_name CampaignBook
extends RefCounted
## Which campaign chapter is being played, and the calls that differ between chapters.

## Chapter II is in the game. A player sees it once the Veyr save holds Seal I.
const GARDEN_OPEN := true
const VEYR_ROUTE := "res://game/campaign/maps/campaign_map_route.gd"

## Chapter III is in the game. A player sees it once the Garden save holds Kagari's rebirth.
const MORTHIS_OPEN := true

static var chapter := VeyrChapter.ID
## Test override for a closed flag. Exported builds lack the "editor" feature, so it does nothing there.
static var test_garden_open := false
static var test_morthis_open := false

static func garden_open() -> bool:
	return GARDEN_OPEN or (test_garden_open and OS.has_feature("editor"))

## The Garden is open and the Veyr save holds Seal I. Reads only.
static func garden_available() -> bool:
	return garden_open() and GardenChapter.unlocked()

static func in_garden() -> bool:
	return chapter == GardenChapter.ID

static func morthis_open() -> bool:
	return MORTHIS_OPEN or (test_morthis_open and OS.has_feature("editor"))

static func morthis_available() -> bool:
	return morthis_open() and MorthisChapter.unlocked()

static func bragor_available() -> bool:
	return BragorChapter.unlocked()

static func in_bragor() -> bool:
	return chapter == BragorChapter.ID

static func in_morthis() -> bool:
	return chapter == MorthisChapter.ID

## The arena scene's campaign_stage decides the chapter, so a reload (Retry) stays in it.
static func chapter_for_stage(stage: int) -> StringName:
	var region := AshLateChapters.by_stage(stage)
	if region != null:
		return region.id
	match stage:
		1, 2: return VeyrChapter.ID
		3, 4: return GardenChapter.ID
		5: return MorthisChapter.ID
	return &""

static func new_route(arena: Node3D, stage: int) -> RefCounted:
	chapter = chapter_for_stage(stage)
	if chapter == &"":
		return null
	var region := AshLateChapters.by_id(chapter)
	if region != null:
		return region.adapter.call("new_route", arena, stage)
	if in_morthis():
		return MorthisChapter.new_route(arena, stage)
	if in_garden():
		return GardenChapter.new_route(arena, stage)
	return (load(VEYR_ROUTE) as GDScript).new(arena, stage)

static func destination() -> String:
	var region := AshLateChapters.by_id(chapter)
	if region != null:
		return region.adapter.call("destination")
	if in_morthis():
		return MorthisChapter.destination()
	return GardenChapter.destination() if in_garden() else VeyrChapter.destination()

## Into the loaded chapter: Veyr's opening films first when its run has not seen them.
static func start(tree: SceneTree) -> void:
	if chapter == VeyrChapter.ID and VeyrChapter.run != null and not VeyrChapter.run.opening_complete:
		tree.change_scene_to_file(PlaytestSession.CAMPAIGN_INTRO_SCENE)
	else:
		AshLoadingScreen.enter_arena(tree)

## A new run of the chapter being played; the other chapters' saves are not touched.
static func replay() -> bool:
	var region := AshLateChapters.by_id(chapter)
	if region != null:
		return region.enter(true) == OK
	if in_morthis():
		return MorthisChapter.replay() == OK
	return GardenChapter.replay() == OK if in_garden() else VeyrChapter.replay()

## Veyr Replay from a menu: the save is loaded first, so its rewards survive the new run.
static func replay_saved_veyr() -> bool:
	return VeyrChapter._replay_saved()

## Part I completion and the eight owner seals are read again when the offer is accepted.
static func new_game_plus_available() -> bool:
	var throne := ThroneChapter.peek()
	return (throne.save_error == OK and throne.has_entitlement(ThroneChapter.Run.COMPLETE)
		and ThroneChapter.unlocked())

## Completion makes the offer available. Only accepting it puts the entitlement in Veyr's save.
static func start_new_game_plus() -> bool:
	return new_game_plus_available() and VeyrChapter._replay_saved(true)

## A durable Veyr reward, including after quitting or replaying a chapter.
static func new_game_plus_active() -> bool:
	var saved := VeyrChapter.Run.new(VeyrChapter.save_path)
	return saved.load_save() == OK and saved.has_entitlement(VeyrChapter.Run.NEW_GAME_PLUS)

static func reset() -> void:
	BossRematch.leave()
	chapter = VeyrChapter.ID
	VeyrChapter.reset_opening()
	GardenChapter.reset()
	MorthisChapter.reset()
	for region: AshLateChapters.Entry in AshLateChapters.entries:
		region.adapter.call("reset")
