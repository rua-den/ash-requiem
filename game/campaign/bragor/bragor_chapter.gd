class_name BragorChapter
extends RefCounted

const Run := preload("res://game/campaign/bragor/logic/run.gd")
const ID := &"bragor_01"
const MAP := "res://game/campaign/bragor/route/foundry.tscn"
const ENDING := "res://game/campaign/bragor/ending/ending.tscn"
const ROUTE := "res://game/campaign/bragor/route/foundry_route.gd"
static var save_path := Run.DEFAULT_SAVE_PATH
static var run: Run

static func unlocked() -> bool:
	var previous := MorthisChapter.peek()
	if previous.save_error != OK or not previous.has_entitlement(MorthisChapter.Run.SEAL_III):
		return false
	# Only III can prove its first ending; a file for a later stage cannot grant access.
	return previous.has_entitlement(MorthisChapter.Run.ENDING_ACK) \
		or (not previous.ending_pending and not previous.has_entitlement(MorthisChapter.Run.ENDING_DEFERRED))

static func peek() -> Run:
	var saved := Run.new(save_path)
	saved.load_save()
	return saved

static func reset() -> void:
	run = null

static func destination() -> String:
	return ENDING if run != null and run.ending_pending else MAP

static func resume() -> Error:
	if not unlocked():
		return ERR_UNAUTHORIZED
	run = peek()
	if run.save_error not in [OK, ERR_FILE_NOT_FOUND]:
		return run.save_error
	if run.save_error == ERR_FILE_NOT_FOUND or (run.chapter_complete and not run.ending_pending):
		return replay()
	return OK

static func replay() -> Error:
	if not unlocked():
		return ERR_UNAUTHORIZED
	run = peek()
	return OK if run.start_new() else run.save_error

static func for_map() -> Run:
	if run == null:
		run = Run.new() # F6 is memory-only, not an unlock or a real save.
	return run

static func set_aside_unreadable_save() -> bool:
	reset()
	return peek().set_aside_unreadable_save()

static func new_route(arena: Node3D, stage: int) -> RefCounted:
	return (load(ROUTE) as GDScript).new(arena, stage)
