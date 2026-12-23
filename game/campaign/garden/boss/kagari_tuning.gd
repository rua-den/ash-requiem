class_name AshGardenKagariTuning
extends Resource
## Demon Kagari's numbers (the plan's starting values, to be measured). Edit kagari_tuning.tres. The three rules carry
## their own Resources; the boss only points at the ones it uses.

@export_group("Body")
@export var max_health := 600.0
@export var walk_speed := 3.0
@export var turn_rate := 10.0
## Demon size; her human form is 1.0 without horns.
@export var demon_scale := 1.25

@export_group("Rules")
@export var low_arc: AshGardenLowArcDef
@export var arrow: AshGardenArrowDef
@export var zone: AshGardenZoneDef

@export_group("Choosing")
## Least gap between one attack being over (its arrows and zone gone) and the next.
@export var rest_ticks := 30.0
@export var arc_start_range_m := 3.6
@export var ranged_min_m := 4.5
@export var ranged_max_m := 9.0
## Longest she walks into position before attacking anyway.
@export var reposition_ticks := 120.0

@export_group("P1 low arc")
@export var arc_recovery_ticks := 60.0
## True Issen answers the sweep inside this last stretch of its warning.
@export var cue_seconds := 0.2

@export_group("P2 held arrows")
@export var volley_draw_ticks := 54.0
@export var volley_lane_degrees := PackedFloat32Array([-14.0, 0.0, 14.0])
@export var volley_release_interval_ticks := 18.0
@export var volley_recovery_ticks := 66.0
## Where the arrows hang: this far ahead of her along each lane.
@export var hang_offset_m := 1.2

@export_group("P3 still zone")
## Lanes of the zone volley, as sideways distances from the zone's centre.
@export var zone_lane_offsets_m := PackedFloat32Array([-2.8, -1.4, 0.0, 1.4, 2.8])
@export var zone_shot_interval_ticks := 6.0
@export var zone_recovery_ticks := 90.0
## The zone is placed so that she stays at least this far outside its rim. More than hang_offset_m, so her arrows are
## seen to fly before the rim takes them.
@export var zone_clearance_m := 2.2
