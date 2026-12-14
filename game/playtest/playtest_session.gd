class_name PlaytestSession
extends RefCounted

enum Mode { PLAY, TRAINING }

const MENU_SCENE := "res://game/ui/main_menu.tscn"
const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

static var mode: int = Mode.PLAY
## PLAY runs the Combat Lab encounter unless this is set (endless waves).
static var endless := false
## Test mode: >= 0 seeds spawn positions deterministically.
static var fixed_seed := -1
## Only the first Combat Lab entry of the session receives Wave 1 coaching.
static var intro_seen := false
## Guided tutorial run: the arena runs an AshTutorialDirector instead of waves (set by the main menu, cleared by _start).
static var tutorial := false
## One-shot return from results/pause when the player asks to change loadout.
static var return_to_picker := false

static func is_training() -> bool:
	return mode == Mode.TRAINING
