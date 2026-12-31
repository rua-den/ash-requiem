extends "res://tests/playtest/support/issen_mash_battery.gd"

# P5-F07 mash/passive battery: twin blades. See the core script.


func _weapons() -> Array[StringName]:
	return [&"twin_blades"]


## The two attack mashes offer few cues per sample here (lunges and the light push carry the fight around the arena),
## so they run extra seeds and must still reach the three cues that the per-seed guard of the other weapons asks of
## three seeds.
func _patterns(_weapon: StringName) -> Array:
	return PATTERNS.map(func(spec: Array) -> Array:
		if spec[0] == "attack_mash":
			return [spec[0], SEEDS + ([1, 2, 3, 4, 5, 6] as Array[int])]
		return [spec[0], SEEDS + ([71, 83, 101] as Array[int])] if spec[0] == "all_mash" else spec)


## A mashing twin blade bot lunges as far as the attacks are authored and can spend a whole sample away from the
## enemies (all_mash and attack_mash differ per seed), so the guard against an empty sample is per pattern.
func _pools_cues() -> bool:
	return true


func _tag() -> String:
	return "ISSEN_MASH_TWIN_SMOKE"
