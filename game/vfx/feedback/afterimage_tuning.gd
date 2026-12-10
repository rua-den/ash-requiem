class_name AshAfterimageTuning
extends Resource
## Tuning for the dodge / dash afterimage trail (presentation only).

## Ghost copies spawned per dodge or dash.
@export_range(1, 8) var ghost_count := 4
## Sim ticks (60/s) between two ghosts while the dodge lasts.
@export var spawn_interval_ticks := 3
## Seconds a ghost takes to fade out.
@export var ghost_seconds := 0.3
## Starting opacity of a fresh ghost.
@export var start_alpha := 0.42
## Ember / ash tint of the ghosts.
@export var tint := Color(0.95, 0.4, 0.14)
## Ash particles in the smear streak.
@export var streak_amount := 16
@export var streak_seconds := 0.35
