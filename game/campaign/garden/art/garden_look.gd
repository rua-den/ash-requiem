extends Resource
## Every colour and light number of the Garden's dressing. Edit garden_look.tres.
## The three warning colours belong to rules/tell_look.tres: floors stay cool, mid-dark and unsaturated under them,
## and nothing here is a saturated red or yellow.

@export_group("Floors")
@export var ash_road := Color("615e66")
@export var garden_paving := Color("545f63")
@export var terrace := Color("5b5c69")
@export var colonnade := Color("605d6b")
@export var channel := Color("4f5f66")
@export var shortcut := Color("615a62")
@export var court := Color("565866")
@export var ramp := Color("504e57")

@export_group("Stone and earth")
@export var wall := Color("6d6877")
@export var coping := Color("7a7586")
@export var skirt := Color("393746")
@export var timber := Color("4a3a3e")
@export var iron := Color("39373f")
@export var soil := Color("2a242b")
@export var ash_ground := Color("2c2930")
@export var garden_ground := Color("1c2628")

@export_group("Garden")
@export var hedge := Color("23343a")
@export var moss := Color("2d3d3a")
@export var bark := Color("2c2530")
@export var wine := Color("4c1630")
@export var wine_dark := Color("31102a")
@export var petal := Color("7c2a4c")
@export var lantern := Color("cfd8ff")
@export var droplet := Color(0.72, 0.85, 0.98, 0.72)
## The winch, the one worked thing on the terraces, and the little light it gives of its own.
@export var winch := Color("64a497")
@export var winch_glow := Color("0c2220")

@export_group("Light")
@export var background := Color("12131f")
@export var ambient := Color("9da8c7")
@export var ambient_energy := 0.62
@export var moon := Color("d0dff9")
@export var moon_energy := 1.2
@export var fog := Color("252f45")
@export var fog_begin := 31.0
@export var fog_end := 70.0
@export var fog_density := 0.85
@export var hero_fill := Color("e6ebff")
@export var hero_fill_energy := 0.9
@export var hero_back := Color("f5d5bd")
@export var hero_back_energy := 2.6
## A value of 1 leaves the imported plate untouched.
@export_range(0.0, 1.0) var hero_plate_metallic_cap: float = 1.0
