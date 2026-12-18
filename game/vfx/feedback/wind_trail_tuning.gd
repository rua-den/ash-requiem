class_name AshWindTrailTuning
extends Resource
## Tuning for the dodge / dash wind streaks (presentation only).

## Wind streaks following the body during a dodge or dash; heights and sides are matched by index.
@export_range(1, 6) var trail_count := 3
## Height above the feet of each streak, metres.
@export var heights := PackedFloat32Array([0.4, 0.95, 1.5])
## Sideways offset of each streak from the body centre, metres (negative = left of the movement).
@export var sides := PackedFloat32Array([0.28, -0.22, 0.2])
## Seconds a streak segment lives; this is the visible length of the wind tail.
@export var lifetime := 0.26
## Streak width at its thickest, metres.
@export var width := 0.11
## Pale wind tint and peak opacity.
@export var tint := Color(0.86, 0.93, 1.0)
@export_range(0.0, 1.0) var alpha := 0.5
