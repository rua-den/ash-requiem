extends Node3D
## A floor lever for a leg's interaction point: a solid plinth, a handle that throws over and a lamp that lights.
## Presentation only; required_leg.gd owns whether it was pulled.

const THROW := 0.62

var _arm: Node3D
var _lamp: StandardMaterial3D
var _lit: Color

static func make(parent: Node3D, at: Vector3, title: String, iron: Color, brass: Color, lit: Color) -> Node3D:
	var lever := (load("res://game/campaign/legs/lever.gd") as GDScript).new() as Node3D
	lever.name = "Lever"
	lever.position = at
	parent.add_child(lever)
	lever.call("_build", title, iron, brass, lit)
	return lever

func _build(title: String, iron: Color, brass: Color, lit: Color) -> void:
	_lit = lit
	var body := StaticBody3D.new()
	add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 1.0, 0.8)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.5
	body.add_child(shape)
	_part(self, Vector3(0, 0.16, 0), Vector3(1.1, 0.32, 1.1), iron)
	_part(self, Vector3(0, 0.55, 0), Vector3(0.62, 0.5, 0.62), iron.lightened(0.08))
	for side: float in [-0.2, 0.2]:
		_part(self, Vector3(0, 0.92, side), Vector3(0.22, 0.34, 0.1), brass.darkened(0.25))
	_arm = Node3D.new()
	_arm.position.y = 0.92
	add_child(_arm)
	_part(_arm, Vector3(0, 0.6, 0), Vector3(0.12, 1.2, 0.12), brass)
	_part(_arm, Vector3(0, 1.24, 0), Vector3(0.3, 0.24, 0.3), brass.lightened(0.2))
	var lamp := _part(self, Vector3(0.33, 0.94, 0.33), Vector3(0.17, 0.17, 0.17), iron.darkened(0.3))
	_lamp = lamp.material_override as StandardMaterial3D
	var label := Label3D.new()
	label.text = title
	label.position = Vector3(0, 2.7, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.008
	label.outline_size = 9
	label.modulate = brass.lightened(0.45)
	add_child(label)
	set_used(false)

func set_used(on: bool) -> void:
	_arm.rotation.z = -THROW if on else THROW
	_lamp.emission_enabled = on
	_lamp.emission = _lit
	_lamp.emission_energy_multiplier = 2.0
	_lamp.albedo_color = _lit if on else Color("#1d1a1f")

func _part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.35
	material.roughness = 0.7
	shown.material_override = material
	shown.position = at
	parent.add_child(shown)
	return shown
