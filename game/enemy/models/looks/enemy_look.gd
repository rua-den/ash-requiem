class_name AshEnemyLook
extends Resource
## One appearance of an enemy kind (body, props, colours, size). Presentation only: health, hitboxes,
## timing and attacks belong to the enemy and are the same for every look.

@export var model: PackedScene
@export var main_hand: PackedScene
@export var off_hand: PackedScene
## Multiplies the body's palette texture.
@export var tint := Color.WHITE
## Greys the palette texture before `tint`, where the texture's own hue would fight the colour.
@export_range(0.0, 1.0) var desaturation := 0.0
@export var eye_color := Color(1.0, 0.35, 0.1, 1)
@export var model_scale := 1.2
## Body meshes to leave off, by name suffix ("Hood", "Cape", "Hat").
@export var hidden_parts := PackedStringArray()
## Another KayKit figure to take parts from (same skeleton): each named mesh is mounted on the bone it hangs on
## there, and recoloured on its own.
@export var parts_from: PackedScene
@export var borrowed_parts := PackedStringArray()
@export var borrowed_tint := Color.WHITE
@export_range(0.0, 1.0) var borrowed_desaturation := 1.0
## Size of a borrowed hand prop about its grip, to keep a weapon as long as the attack it shows.
@export var borrowed_weapon_scale := 1.0
