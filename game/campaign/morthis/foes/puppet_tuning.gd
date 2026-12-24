class_name AshPuppetTuning
extends Resource
## Numbers of the strung dead (Morthis plan 2.1). Ticks are 60 per second of simulation time.

@export var slack_ticks := 150.0
## While the holder of their group stands.
@export var holder_slack_ticks := 90.0
@export var rise_health := 0.6
@export var rise_getup_seconds := 0.7
## The knot blinks for the last ticks of a fall.
@export var knot_blink_ticks := 45.0
## A slack body leaves soft aim while a standing foe is this close to Kane.
@export var slack_yield_radius_m := 4.0

@export_group("Tug")
@export var fling_speed_mps := 14.0
@export var fling_half_width_m := 0.7
@export var fling_max_m := 10.0
## Carried this far past where Kane stood when the string went taut.
@export var fling_overshoot_m := 2.0
@export var fling_cue_ticks := 15.0
