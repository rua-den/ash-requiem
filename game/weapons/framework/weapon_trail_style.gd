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

## Selective opt-in: Mars uses the sampled texture path; every other old ribbon stays unchanged.
@export var path_ribbon: bool = false
## Jupiter uses its real projectile wake, not a simultaneous ribbon across the held bow.
@export var suppress_swing: bool = false
@export var path_width: float = 0.4
@export var color_body: Color = Color(0.4, 0.27, 0.25)
@export var color_accent: Color = Color(0.78, 0.26, 0.07)
