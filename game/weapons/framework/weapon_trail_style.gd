class_name WeaponTrailStyle
extends Resource
## Swing-ribbon look for one weapon (consumed by SwordTrail.apply_style).

@export var color_light := Color(0.72, 0.9, 1.0)
@export var color_heavy := Color(1.0, 0.52, 0.12)
@export var color_dash := Color(0.15, 0.95, 1.0)
@export var width_inner := 0.45
@export var fade_s := 0.08
## True = also draw a second ribbon between trail_base_2 / trail_tip_2 (offhand blade, other fist).
@export var secondary := false
@export var material: Material
