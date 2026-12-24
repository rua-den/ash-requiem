class_name AshGardenZoneDef
extends Resource
## "Vùng tĩnh": a circle of stilled time. The rim shows first, then holds projectiles that reach it and slows ordinary
## enemies inside, then cracks and lets everything go. It never slows or holds Kane.

@export var radius_m := 5.0
@export var warn_ticks := 48.0
@export var active_ticks := 180.0
## Held projectiles blink for the whole crack and fly when it ends.
@export var crack_ticks := 45.0
@export var enemy_speed_scale := 0.5
## Most projectiles held at once; one more is snuffed at the rim. Two for ordinary fights: at most two shots come back.
@export var max_held := 2
## Width of the yellow way out, 0 for none. The boss aims no lane through it.
@export var gap_degrees := 0.0
## The way out slides this far round the rim from the first warning to the crack, 0 for a fixed one. Positive is
## clockwise seen from above; the spawner may mirror it.
@export var gap_sweep_degrees := 0.0
## On: held shots are removed when the crack starts and never fly on (a companion's zone). Off for the Garden.
@export var drop_held_at_crack := false
## The rim's colours and widths; null wears the Garden's warning look.
@export var look: AshGardenTellLook
