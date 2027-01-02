class_name AshGardenKagariTuning
extends Resource
## Demon Kagari's numbers (the plan's starting values, to be measured). Edit kagari_tuning.tres. The three rules carry
## their own Resources (damage, warnings, zone times); the boss only points at the ones it uses.

@export_group("Body")
@export var max_health := 750.0
@export var walk_speed := 3.0
@export var turn_rate := 10.0
## Demon size; her human form is 1.0 without horns.
@export var demon_scale := 1.25

@export_group("Gates")
## Health at which phase 2 and phase 3 begin. Damage past a gate is dropped.
@export var gate_health := PackedFloat32Array([500.0, 250.0])
## Immune behind the warning ring, then the new phase's signature attack.
@export var gate_ticks := 75.0
@export var gate_ring_radius_m := 1.7

@export_group("Rules")
@export var low_arc: AshGardenLowArcDef
@export var arrow: AshGardenArrowDef
@export var zone: AshGardenZoneDef

@export_group("Choosing")
## Least gap between one attack being over (its arrows and zone gone) and the next.
@export var rest_ticks := 22.0
@export var arc_start_range_m := 3.6
@export var ranged_min_m := 4.5
@export var ranged_max_m := 9.0
## Longest she walks into position before attacking anyway.
@export var reposition_ticks := 120.0
## If a chosen held volley can already launch from the readable range, stop trying for the ideal stance sooner.
## The original full reposition budget remains for point-blank, distant, low-arc and Still Zone cases.
@export var held_arrow_ready_reposition_ticks := 84.0
## Half the side of her square floor: the way out of the still zone is kept inside it.
@export var arena_half_m := 12.0

@export_group("Rhythm")
## On her sweeps, bursts and arrows; the shared rule Resources keep their own numbers.
@export var damage_multiplier := 1.15
## Each recovery and rest runs this many ticks short or long.
@export var gap_jitter_ticks := 8
## A sweep or a draw may run this many ticks long; a held one adds the delay on top.
@export var windup_jitter_ticks := 8
@export var delay_chance := 0.3
@export var delay_min_ticks := 16
@export var delay_max_ticks := 30
## From the second low arc on, how often the return sweep actually comes.
@export var return_chance := 0.6
## Held arrows leave in a rolled order instead of left to right.
@export var shuffle_release := true

@export_group("P1 low arc")
@export var arc_recovery_ticks := 45.0
## True Issen answers the sweep inside this last stretch of its warning.
@export var cue_seconds := 0.2
## From the second low arc on, a return sweep may follow, aimed afresh, with this warning and this opening.
@export var return_warn_ticks := 30.0
@export var return_recovery_ticks := 56.0

@export_group("P2 held arrows")
@export var volley_draw_ticks := 54.0
@export var volley_lane_degrees := PackedFloat32Array([-14.0, 0.0, 14.0])
@export var volley_release_interval_ticks := 18.0
@export var volley_recovery_ticks := 50.0
## Where the arrows hang: this far ahead of her...
@export var hang_offset_m := 1.4
## ...and, for the outer ones, this far to the side, so three hanging arrows read as three.
@export var volley_nock_spread_m := 1.0

@export_group("Point-blank burst")
## Off: she only hops. (Not yet seen by the owner.)
@export var burst_enabled := true
## Picking an attack with Kane inside the low arc's inner radius, she first bursts all round herself, then hops. The
## same shape, strike and answers as the arc, as a full disc; its numbers are in kagari_tuning.tres.
@export var burst: AshGardenLowArcDef

@export_group("Hop out of point blank")
## Picking an attack with Kane inside the low arc's inner radius, she first hops this far from where Kane stands...
@export var hop_distance_m := 3.0
## ...in this long (she stays hittable, and nothing interrupts it)...
@export var hop_ticks := 20.0
## ...rising this high (picture only).
@export var hop_height_m := 0.9
## Degrees from "straight away from Kane", tried in this order until the landing is on the floor and the way is clear.
## Of each left and right pair the side nearer the floor's middle goes first; 180 is over Kane's head.
@export var hop_turns_degrees := PackedFloat32Array([0.0, 45.0, 90.0, 135.0, 180.0])
## Least gap between the landing and the floor's edge or a wall.
@export var hop_wall_margin_m := 0.8

@export_group("P3 still zone")
## Lanes of the zone volley, as sideways distances from the zone's centre.
@export var zone_lane_offsets_m := PackedFloat32Array([-3.2, -1.6, 0.0, 1.6, 3.2])
## Each zone arrow is nocked this share of its lane's sideways distance from her middle.
@export var zone_nock_share := 0.65
@export var zone_shot_interval_ticks := 6.0
@export var zone_recovery_ticks := 68.0
## The zone is placed so that she stays at least this far outside its rim. More than hang_offset_m, so her arrows are
## seen to fly before the rim takes them.
@export var zone_clearance_m := 2.2
## The way out first opens this far round from her line of fire (90 = straight to the side, more = toward her), then
## slides by the zone's gap_sweep_degrees.
@export var zone_gap_from_degrees := 120.0

@export_group("Story")
@export var entry_line := "You can still move in my time?"
## Said at the first and second gate.
@export var phase_lines := PackedStringArray(["Then read the arrow.", "Stay. Nothing falls here."])
@export var line_ticks := 180.0
## Entry: one arrow stops this far from Kane and hangs there for this long before she fights.
@export var entry_ticks := 150.0
@export var entry_arrow_gap_m := 1.4
