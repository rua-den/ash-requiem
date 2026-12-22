extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: katana Dodge-cadence sweep. See the core script.

const SWEEP: Array = [
	["dodge_12", [11, 29]], ["dodge_18", [11, 29]], ["dodge_32", [11, 29]], ["dodge_40", [11, 29]],
	["dodge_60", [11, 29]],
]


func _weapons() -> Array[StringName]:
	return [&"katana"]


func _patterns(_weapon: StringName) -> Array:
	return SWEEP


func _tag() -> String:
	return "ISSEN_MASH_CADENCE_SMOKE"
