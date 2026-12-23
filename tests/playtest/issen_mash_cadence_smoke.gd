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


## A blind rhythm only gets its first two presses before the Dodge rhythm rule applies, so the rapid and
## medium cadences are capped per cell. dodge_60 is outside the rule's window and stays an observation.
func _check_totals(totals: Dictionary) -> void:
	for key: String in totals:
		var limit: int = {"katana dodge_12": 0, "katana dodge_18": 0, "katana dodge_32": 2, "katana dodge_40": 2}.get(key, -1)
		if limit >= 0:
			_check(int(totals[key]["true"]) <= limit, "%s: at most %d True Issen from a blind rhythm (got %d)" % [key, limit, totals[key]["true"]])


func _tag() -> String:
	return "ISSEN_MASH_CADENCE_SMOKE"
