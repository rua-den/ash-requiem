extends Node
## Rides in the arena of a boss rematch: calls the win, then offers Retry or the boss list. Writes nothing.

const Dialog := preload("res://game/ui/menu_dialog.gd")
const DIALOG_WIDTH := 460.0
## Above the HUD and the pause menu, below the loading screen.
const LAYER := 60
## Time to see who fell before the choice covers the arena.
const END_DELAY_TICKS := 90

var dialog: Dialog

var _arena: Node3D
var _won := false
var _left := -1

func _init(arena: Node3D) -> void:
	_arena = arena
	name = "BossRematch"

## The arena's run ended: the boss is down (`won`) or the player is.
func finish(won: bool) -> void:
	_won = won
	_left = END_DELAY_TICKS

func _physics_process(_delta: float) -> void:
	if _left < 0:
		if not _arena.finished and BossRematch.won():
			_arena._finish("VICTORY")
	elif _left > 0:
		_left -= 1
		if _left == 0:
			_offer_choice()

func _offer_choice() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = LAYER
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	dialog = Dialog.new("boss rematch",
		"%s BEATEN" % BossRematch.boss_name(BossRematch.chapter) if _won else "YOU FELL", DIALOG_WIDTH)
	dialog.add_line("Nothing was saved or paid.")
	dialog.add_choice("RETRY", &"flame", _retry)
	dialog.add_choice("BOSS LIST", &"back", _to_list)
	dialog.cancelled.connect(_to_list)
	overlay.add_child(dialog)
	Engine.time_scale = 1.0
	get_tree().paused = true
	dialog.open()

func _retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _to_list() -> void:
	BossRematch.reopen_list = true
	get_tree().paused = false
	get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)
