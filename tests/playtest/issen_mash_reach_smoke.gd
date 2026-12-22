extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: chain whip. See the core script.


func _weapons() -> Array[StringName]:
	return [&"chain_whip"]


func _tag() -> String:
	return "ISSEN_MASH_REACH_SMOKE"
