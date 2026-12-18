extends Node3D
## Stand-in player for windowed look-dev of the wind trail (reports a state label only).
var label := "idle"
func get_state_label() -> String:
	return label
