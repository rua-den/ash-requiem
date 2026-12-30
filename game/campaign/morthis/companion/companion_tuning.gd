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
