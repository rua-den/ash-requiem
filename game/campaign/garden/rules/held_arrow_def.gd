class_name AshGardenArrowDef
extends Resource
## "Tên treo": an arrow that can hang in the air. While it hangs it is harmless, keeps its heading and its remaining
## flight, blinks for `blink_ticks` and flies on. It is never re-aimed.

@export var speed_mps := 14.0
## Total flight distance. Only flying uses it up.
@export var range_m := 12.0
## Hit when Kane's centre comes this close to the flight path; the drawn lane is exactly this wide on each side.
@export var hit_radius_m := 0.45
@export var height_m := 1.1
@export var damage := 12.0
@export var hang_ticks := 60.0
@export var blink_ticks := 45.0
@export var blink_period_ticks := 10.0
