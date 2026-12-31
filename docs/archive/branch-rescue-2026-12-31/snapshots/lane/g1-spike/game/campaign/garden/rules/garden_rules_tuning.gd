class_name AshGardenRulesTuning
extends Resource
## Numbers of the three Garden rules (docs/campaign/garden-r01/PLAN.md). Ticks are 1/60 s of scaled time.

@export_group("Whip arc")
## A target whose feet are higher than this above the arc has jumped it.
@export var arc_jump_height := 0.45

@export_group("Hung shot")
@export var flash_ticks := 45.0
@export var blink_ticks := 6.0
@export var hit_radius := 0.45
@export var lane_length := 12.0
@export var pool_size := 12

@export_group("Still field")
@export var field_radius := 5.0
@export var warn_ticks := 48.0
@export var active_ticks := 180.0
@export var crack_ticks := 45.0
## Speed of an ordinary enemy inside the field.
@export var enemy_speed_scale := 0.5
## Half width of the gold exit drawn in the rim.
@export var gap_half_degrees := 22.0

@export_group("Colours")
## Solid red is damage.
@export var danger_color := Color("#E0242C")
@export var strike_color := Color("#FFE3B0")
## A thin red outline with a bright inner edge is the edge of stopped time, a gold break is the way out.
@export var rim_color := Color("#F0303C")
@export var rim_inner_color := Color("#F5F1E8")
@export var gap_color := Color("#FFC23C")
