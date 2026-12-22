extends "res://tests/playtest/encounter_clear_weapons_smoke.gd"

## The rest of encounter_clear_weapons_smoke (chain whip and bow).


func _weapons() -> Array[StringName]:
	return [&"chain_whip", &"bow"]
