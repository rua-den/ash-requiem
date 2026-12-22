extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: gauntlets. See the core script.


func _weapons() -> Array[StringName]:
	return [&"gauntlets"]


func _tag() -> String:
	return "ISSEN_MASH_ROSTER_SMOKE"
