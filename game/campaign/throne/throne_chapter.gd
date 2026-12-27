class_name ThroneChapter
extends RefCounted
const Run:=preload("res://game/campaign/throne/logic/run.gd")
const Gate:=preload("res://game/campaign/throne/logic/seal_gate.gd")
const ID:=&"throne_01"
const MAP:="res://game/campaign/throne/route/throne.tscn"
const ENDING:="res://game/campaign/throne/end/aftermath.tscn"
const ROUTE:="res://game/campaign/throne/route/throne_route.gd"
static var save_path:=Run.DEFAULT_SAVE_PATH
static var run:Run
static func unlocked()->bool: return Gate.inspect().ready()
static func peek()->Run:
	var saved:=Run.new(save_path)
	saved.load_save()
	return saved
static func reset()->void: run=null
static func destination()->String:
	if run!=null and run.chapter_complete: return PlaytestSession.MENU_SCENE
	return ENDING if run!=null and run.ending_pending else MAP
static func resume()->Error:
	if not unlocked(): return ERR_UNAUTHORIZED
	run=peek()
	if run.save_error not in [OK,ERR_FILE_NOT_FOUND]: return run.save_error
	if run.save_error==ERR_FILE_NOT_FOUND: return replay()
	return OK
static func replay()->Error:
	if not unlocked(): return ERR_UNAUTHORIZED
	run=peek()
	if run.save_error not in [OK,ERR_FILE_NOT_FOUND]: return run.save_error
	# A first crown suspended before the order and a pending first epilogue
	# resume where the player left them; replay is never a silent write over either.
	if run.rooms in [3,4] and not run.part_i_complete: return OK
	return OK if run.start_new() else run.save_error
static func for_map()->Run:
	if run==null: run=Run.new() # F6 = memory only, still subject to the eight real owners.
	return run
static func set_aside_unreadable_save()->bool:
	reset()
	return peek().set_aside_unreadable_save()
static func new_route(arena:Node3D,stage:int)->RefCounted: return (load(ROUTE) as GDScript).new(arena,stage)
