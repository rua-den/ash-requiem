extends Resource
## How hard one campaign boss presses. Ticks are simulation ticks (60/s).
@export var damage_scale: float = 1.15
## The rest between the end of one attack and the next, rolled per attack.
@export var rest_ticks := Vector2i(42, 66)
@export var recovery_seconds: float = 1.25
## Bragor only: the opening on his last plate.
@export var last_recovery_seconds: float = 1.0
## A held swing: how often, and how long the weapon hangs before it falls. Never shortens a windup.
@export_range(0.0, 1.0) var hold_chance: float = 0.35
@export var hold_ticks := Vector2i(24, 36)
## A second attack out of the recovery, for the bosses that have one.
@export_range(0.0, 1.0) var follow_chance: float = 0.0
@export var follow_beat_seconds: float = 0.3
@export var follow_reach: float = 5.5
## The tower archer only: the wait before her first arrow.
@export var first_shot_ticks := Vector2i(39, 57)
