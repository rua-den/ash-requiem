class_name WeaponTrailStyle
extends Resource
## Swing-trail look for one weapon (consumed by SwordTrail.apply_style). The defaults are the katana's.

## BLADE: the ribbon sweeps between trail_base and trail_tip. STRIKE: thin wakes behind fast limbs (trail_tip and the
## rig's trail_extra points). LASH: a tapering ribbon along the path of trail_tip. NONE: no swing trail (ranged).
enum Mode { BLADE, STRIKE, LASH, NONE }

@export var mode := Mode.BLADE
## Leading-edge colour per swing role (finishers use the heavy one).
@export var color_light := Color(0.93, 0.92, 0.88)
@export var color_heavy := Color(1.0, 0.89, 0.66)
@export var color_dash := Color(0.86, 0.91, 0.96)
## Mid-value body of the ribbon; its soft side always falls off into dark ash.
@export var color_body := Color(0.46, 0.5, 0.58)
## Ember on the erosion front of heavy and finisher strokes.
@export var color_accent := Color(0.88, 0.38, 0.1)
## BLADE: share of the blade cut from the hilt side (the ribbon covers the rest).
@export var width_inner := 0.3
## BLADE: the ribbon's outer edge as a multiple of the hilt-to-tip length (short blades reach past their tip so the
## arc still reads from the combat camera).
@export var reach := 1.1
## Seconds a heavy stroke lingers; light strokes live a shorter part of it.
@export var fade_s := 0.19
## STRIKE / LASH ribbon width in metres for a light stroke.
@export var path_width := 0.2
## STRIKE: metres the wake reaches back behind the limb, so a short jab still draws a readable streak.
@export var path_reach := 0.0
## True = also draw a second ribbon between trail_base_2 / trail_tip_2 (offhand blade), in the secondary colours.
@export var secondary := false
@export var color_secondary_body := Color(0.45, 0.62, 0.78)
@export var color_secondary_accent := Color(0.4, 0.72, 0.95)
## Optional replacement material (unused by the shipped weapons; the warmup list reads it).
@export var material: Material
