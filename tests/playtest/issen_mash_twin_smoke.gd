extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: twin blades. See the core script.


func _weapons() -> Array[StringName]:
	return [&"twin_blades"]


## A mashing twin blade bot lunges as far as the attacks are authored and can spend a whole sample away from the
## enemies (all_mash and attack_mash differ per seed), so the guard against an empty sample is per pattern.
func _pools_cues() -> bool:
	return true


func _tag() -> String:
	return "ISSEN_MASH_TWIN_SMOKE"
