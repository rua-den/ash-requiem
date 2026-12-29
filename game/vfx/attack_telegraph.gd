class_name AshAttackTelegraph
extends Node3D
## Compatibility node for enemy scenes that set attack presentation state.

var unblockable := false
var mark_height := 3.4


func _ready() -> void:
	hide()


func set_progress(_progress: float, _cue: bool, _armor := false) -> void:
	hide()


func set_strike() -> void:
	hide()
