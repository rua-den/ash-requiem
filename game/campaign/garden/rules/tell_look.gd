class_name AshGardenTellLook
extends Resource
## The Garden's three warning colours, in one place for the rules, the boss and the art lane. Edit tell_look.tres.
## Solid red = damage; thin red rim with a bright inner edge = edge of stilled time; yellow gap = the way out.

@export var damage := Color(0.9, 0.04, 0.06)
@export var warn_fill_alpha_from := 0.22
@export var warn_fill_alpha_to := 0.55
@export var strike_fill_alpha := 0.92
## Solid red border along the edge of a sweep, a burst and an arrow lane, drawn inward from the hit edge.
@export var outline_width_m := 0.13
## The bright hairline on the hit edge itself, over that border, so the shape reads without colour. Kept far thinner
## than the time rim and bright on the outside, not the inside, so the two are never confused.
@export var hazard_rim := Color(1.0, 0.9, 0.88)
@export var hazard_rim_width_m := 0.055
@export var rim_red := Color(0.95, 0.07, 0.09)
@export var rim_red_width_m := 0.09
@export var rim_bright := Color(1.0, 0.95, 0.86)
@export var rim_bright_width_m := 0.14
@export var zone_tint := Color(0.72, 0.8, 0.95, 0.07)
## Form the zone as dashes, then let its broken edge fade without flickering.
@export var zone_quiet_rim: bool = false
@export var exit_gap := Color(1.0, 0.8, 0.05)
@export var lane_alpha := 0.34
@export var lane_alpha_live := 0.6
