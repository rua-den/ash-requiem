extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: katana, with the replay check. See the core script.


func _weapons() -> Array[StringName]:
	return [&"katana"]


func _checks_replay() -> bool:
	return true


func _tag() -> String:
	return "ISSEN_MASH_MATRIX_SMOKE"
