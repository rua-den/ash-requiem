class_name AshCompanionTuning
extends Resource
## Kagari the companion (Morthis plan 2.2 and 2.3). Ticks are 60 per second of simulation time. Edit companion_tuning.tres.

@export_group("Still")
## The zone's own numbers: radius, warning, active time, the elite slow (enemy_speed_scale) and its look.
@export var zone: AshGardenZoneDef
@export var recharge_ticks := 1500.0
## The selected enemy takes the zone when it is this close to Kane; otherwise it opens ahead of him.
@export var select_range_m := 12.0
@export var ahead_m := 3.0
## Bodies and floors further than this above or below the zone are not in it.
@export var height_band_m := 1.6

@export_group("Pull")
@export var pull_range_m := 9.0
## The pulled body lands this far from the zone's centre.
@export var pull_stop_m := 0.5

@export_group("Offering")
## Ticks to keep holding absorb past the wind-up; the route hands this to the souls.
@export var offer_ticks := 18
## Recharge ticks one soul value takes off.
@export var offer_value_ticks := 300.0

@export_group("Own bow (late chapters, PROVISIONAL)")
## Off: she only shoots what a route asks her to.
@export var bow_enabled := true
@export var bow_damage := 6.0
@export var bow_period_ticks := 150.0
@export var bow_range_m := 10.0
## Health her arrow always leaves on a body.
@export var bow_min_health := 1.0
## Gap between the arrows of one Bond volley.
@export var bow_volley_ticks := 8.0

@export_group("Struck (late chapters, PROVISIONAL)")
@export var interrupt_enabled := true
@export var interrupt_ticks := 45.0
## After recovering she cannot be broken off again for this long.
@export var interrupt_grace_ticks := 90.0
## A Still that is still forming breaks, with no recharge owed.
@export var interrupt_breaks_still := true

@export_group("Bond (late chapters, PROVISIONAL)")
@export var bond_enabled := true
## Chapters finished after Morthis needed for tier 1, 2 and 3.
@export var bond_thresholds := PackedInt32Array([1, 3, 5])
## From this tier the Still recharge is multiplied by the scale (1 = no change).
@export var bond_recharge_tier := 1
@export var bond_recharge_scale := 0.85
## From this tier the open zone lasts this many ticks longer (0 = no change).
@export var bond_still_tier := 2
@export var bond_still_extra_ticks := 60.0
## From this tier one draw looses this many arrows (1 = no change).
@export var bond_arrow_tier := 3
@export var bond_arrows := 2

@export_group("Arrow")
@export var arrow_speed_mps := 24.0
@export var arrow_min_ticks := 14.0

@export_group("Following")
@export var follow_distance_m := 2.6
@export var run_speed_mps := 6.6
@export var walk_speed_mps := 2.2
## Start jogging when outside this gap to her destination. Slow to a walk once clearly inside it.
@export var jog_start_m := 1.8
@export var jog_stop_m := 1.5
## Time constant for correcting the gap when jogging at Kane's pace.
@export_range(0.01, 2.0) var jog_catchup_seconds := 0.35
## Least gap to a living enemy where she chooses to stand.
@export var enemy_clearance_m := 1.4
## Further behind than this she is simply set beside him again.
@export var leash_m := 13.0
