class_name AshGardenLowArcDef
extends Resource
## "Vệt cung": a low fan-shaped sweep on the ground. Stepping inside `inner_radius_m`, leaving `outer_radius_m`,
## jumping, dodging or guarding answers it; a step back or aside does not.

@export var inner_radius_m := 1.4
@export var outer_radius_m := 4.8
@export var angle_degrees := 150.0
@export var damage := 16.0
@export var warn_ticks := 48.0
## Feet this far above the floor clear the sweep.
@export var clear_height_m := 0.3
## The spent shape stays drawn this long (presentation only).
@export var linger_ticks := 12.0
## The name a hit from it carries (damage reports and listeners).
@export var attack_tag := "garden_low_arc"
