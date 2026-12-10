class_name AshSoulTuning
extends Resource
## Tuning for souls and manual absorption (P5-F06). All durations are sim ticks (60/s).

## Soul value by enemy kind.
@export var grunt_value := 1
@export var elite_value := 3
## How long a dropped soul waits before it fades.
@export var lifetime_ticks := 480
## Souls past this count drop the oldest first (cleanup bound).
@export var max_live_souls := 12
## Short wind-up after the press. The player is rooted only for this long; a hit during it cancels the absorb.
@export var absorb_startup_ticks := 18
## Speed of a soul pulled toward the player, in m/s. Farther souls take proportionally longer to arrive.
@export var soul_flight_speed := 11.0
## Shortest flight so even a soul at the player's feet visibly travels (ticks).
@export var min_flight_ticks := 14
## Sideways bow of the flight path as a fraction of the distance (0 = straight line).
@export var flight_curve := 0.35
## Health restored per soul value, credited when the soul arrives.
@export var heal_per_value := 6.0
## Hard cap on health restored by one absorb (all souls pulled by one press together).
@export var max_heal_per_absorb := 15.0
