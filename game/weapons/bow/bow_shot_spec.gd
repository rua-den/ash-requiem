class_name BowShotSpec
extends Resource
## One bow action's projectile numbers. Looked up by action id in BowTuning; edit bow_tuning.tres, not defaults.

## Seconds into the action when the arrow(s) leave the string.
@export var fire_time_s := 0.1
@export var speed_mps := 24.0
@export var gravity_mps2 := 12.0
## Launch pitch (degrees, + up) when there is no target.
@export var pitch_deg := 3.0
## Highest pitch the auto-aim may use to reach a far target.
@export var max_aim_pitch_deg := 25.0
@export var arrows := 1
## Yaw spread between neighbouring arrows of a volley (degrees).
@export var spread_deg := 0.0
## Enemies one arrow may hit before it stops (1 = no pierce).
@export var pierce := 1
## Most arrows of one volley that may hit the same boss (0 = no limit). Ordinary enemies take them all.
@export var boss_arrow_cap := 0
@export var radius_m := 0.12
## Ticks the arrow stays stuck before it fades, then the fade length.
@export var stick_ticks := 40
@export var fade_ticks := 20
## Flight cap in ticks (arrows that never hit anything).
@export var max_flight_ticks := 150
## Light shot only: enemies closer than this get a weak bash instead of an arrow (0 = no bash).
@export var bash_range_m := 0.0
## Dash shot: backstep distance and the ticks it takes (0 = no hop).
@export var hop_distance_m := 0.0
@export var hop_ticks := 0
## Visual glow multiplier of the arrow.
@export var glow := 1.0

## Opt-in parallel rails; all older shots keep their original origin, aim and caps.
@export var parallel_offset_m := 0.0
@export var lock_parallel_cast_heading := false
## Most accepted hits per receiver across this volley (0 keeps the original behavior).
@export var volley_receiver_cap := 0
