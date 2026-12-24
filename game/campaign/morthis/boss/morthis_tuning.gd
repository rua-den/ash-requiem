class_name AshMorthisTuning
extends Resource
## Morthis' numbers (plan section 4). Ticks are 60 per second of simulation time.

@export var max_health := 720.0
@export var gate_health := 360.0
@export var kneel_ticks := 240.0
@export var gate_ticks := 90.0
## After a kneel, before new strings go up.
@export var raise_ticks := 30.0
@export var rest_ticks := 90.0
@export var rest_ticks_phase_two := 60.0
@export var cue_ticks := 12.0

@export_group("Finger lines")
@export var finger_tell_ticks := 54.0
@export var finger_damage := 14.0
@export var finger_spacing_m := 2.4
@export var finger_half_width_m := 0.6
@export var finger_length_m := 16.0

@export_group("Toll")
@export var toll_tell_ticks := 60.0
@export var toll_damage := 18.0
@export var toll_radius_m := 4.0

@export_group("Tug")
@export var tug_tell_ticks := 45.0
@export var tug_damage := 16.0

@export_group("Bounds, so that nothing can lock the fight")
## A string that has stood this long is let go.
@export var string_timeout_ticks := 2700.0
## A string asked for and never raised is forgotten.
@export var pending_timeout_ticks := 120.0
## The last knot cuts itself if nobody does.
## Longer than the route's own wait, hesitation, shot and arrow together: he lets go only if no arrow ever comes.
@export var knot_timeout_ticks := 1500.0
@export var closing_timeout_ticks := 1800.0
## Longest he waits for a puppet's swing to finish before his own.
@export var turn_wait_ticks := 300.0

@export_group("Movement")
@export var walk_speed := 1.6
@export var keep_min_m := 4.5
@export var keep_max_m := 8.5
## Half side of the floor he stays on.
@export var arena_half_m := 9.0
@export var knot_height_m := 3.2
