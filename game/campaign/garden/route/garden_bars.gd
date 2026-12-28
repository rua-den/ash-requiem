extends StaticBody3D
## One barred opening: the collision and the drawn bars share one state. Fight doors and the Garden's lasting
## bars are both this. It blocks on the world layer, so shots and True Issen sight stop at it too.

const WALL_M := 9.0
const BAR_GAP_M := 0.5
const ASH_ROAD_BRONZE := preload("res://game/campaign/garden/art/ash_road_crossbar.tres")

var closed: bool:
	get:
		return collision_layer != 0

static var _iron: StandardMaterial3D
static var _bronze: StandardMaterial3D

## `at` is the middle of the opening at floor height; `height` is how tall the bars are drawn.
static func make(parent: Node3D, label: String, at: Vector3, width: float, height: float) -> StaticBody3D:
	var bars := (load("res://game/campaign/garden/route/garden_bars.gd") as GDScript).new() as StaticBody3D
	bars.name = label
	bars.position = at
	bars.collision_mask = 0
	parent.add_child(bars)
	bars.call("_build", width, height)
	return bars

func set_closed(on: bool) -> void:
	visible = on
	collision_layer = 1 if on else 0

func _build(width: float, height: float) -> void:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_color = Color("#433b40")
		_iron.metallic = 0.5
		_bronze = StandardMaterial3D.new()
		_bronze.albedo_color = Color("#da9456")
		_bronze.emission_enabled = true
		_bronze.emission = Color("#844225")
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, WALL_M, 0.24)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = WALL_M * 0.5 - 1.0
	add_child(collision)
	var count := ceili(width / BAR_GAP_M)
	for i in count + 1:
		var x := lerpf(-width * 0.5, width * 0.5, float(i) / count)
		_beam(Vector3(x, height * 0.5, 0.0), Vector3(0.07, height, 0.09), _iron)
	var crossbar: Material = ASH_ROAD_BRONZE if name == &"FightDoor_07a" else _bronze
	for level: float in [0.28, height]:
		_beam(Vector3(0.0, level, 0.0), Vector3(width, 0.09, 0.13), crossbar)

func _beam(at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	add_child(part)
