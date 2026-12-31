class_name AshDirectorTuning
extends Resource
## Enemy pressure. Edit director_tuning.tres, not the script defaults. TEMPORARY values until the owner tunes them.

## Attack turns per wave, wave 1 first; the last entry holds for later waves. Arenas without waves set their own.
@export var attackers_by_wave := PackedInt32Array([1, 2])
## With two turns out, a windup may not start if its blow would land this close to one already coming.
@export var min_impact_gap_seconds := 0.45


func attackers(wave: int) -> int:
	return attackers_by_wave[clampi(wave - 1, 0, attackers_by_wave.size() - 1)]
