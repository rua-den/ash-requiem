class_name AshWindTrailTuning
extends Resource
## Tuning for the dodge / dash wind streaks (presentation only).

## Wind streaks following the body during a dodge or dash; heights and sides are matched by index.
@export_range(1, 8) var trail_count := 4
## Height above the feet of each streak, metres.
@export var heights := PackedFloat32Array([0.4, 0.9, 1.3, 0.7])
## Sideways offset of each streak from the body centre, metres (negative = left of the movement).
@export var sides := PackedFloat32Array([0.5, -0.45, 0.1, -0.12])
## Per-streak multipliers on width and lifetime so the tails differ in thickness and length.
@export var width_scales := PackedFloat32Array([1.0, 0.7, 1.15, 0.8])
@export var lifetime_scales := PackedFloat32Array([1.0, 0.75, 1.15, 0.9])
## Each streak is stacked from layers (outer haze, body, bright core) so its edge feathers without a custom shader.
## Width multiplier and opacity multiplier per layer, outermost first.
@export var layer_widths := PackedFloat32Array([2.8, 2.0, 1.3, 0.7, 0.3])
@export var layer_alphas := PackedFloat32Array([0.07, 0.12, 0.2, 0.32, 0.7])
## Seconds a streak segment lives; this is the visible length of the wind tail.
@export var lifetime := 0.4
## Streak width at its thickest, metres.
@export var width := 0.16
## Pale wind tint and peak opacity.
@export var tint := Color(0.86, 0.93, 1.0)
@export_range(0.0, 1.0) var alpha := 0.5
