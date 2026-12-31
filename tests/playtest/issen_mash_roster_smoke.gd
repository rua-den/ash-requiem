extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: gauntlets. See the core script.


func _weapons() -> Array[StringName]:
	return [&"gauntlets"]


## Held presses now all fire, so a mashing gauntlet bot can be carried away from the enemies for a whole sample
## (all_mash seed 11). The guard against an empty sample is per pattern, as for the twin blades.
func _pools_cues() -> bool:
	return true


func _tag() -> String:
	return "ISSEN_MASH_ROSTER_SMOKE"
