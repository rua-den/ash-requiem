class_name PlaytestSession
extends RefCounted

enum Mode { PLAY, TRAINING }

const MENU_SCENE := "res://game/ui/main_menu.tscn"
const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

static var mode: int = Mode.PLAY

static func is_training() -> bool:
	return mode == Mode.TRAINING
