extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: twin blades. See the core script.


func _weapons() -> Array[StringName]:
	return [&"twin_blades"]


func _tag() -> String:
	return "ISSEN_MASH_TWIN_SMOKE"
