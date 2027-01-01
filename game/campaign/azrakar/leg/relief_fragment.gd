extends Node3D
## A fallen piece of the Veyr relief: lies flat until raised, then stands with its split shield showing.
## Presentation only; required_leg.gd owns whether it was raised.

const Memory := preload("res://game/campaign/azrakar/art/memory_relief.gd")
const SLATE := Color("#55474b")
const BORDER := Color("#b49a85")
const GLOW := Color("#b88f58")
const RAISE_S := 0.35
const FLAT := -1.42
const UPRIGHT := -0.22

var _slab: Node3D
var _mark: MeshInstance3D
var _raised := false

static func make(parent: Node3D, at: Vector3, yaw: float) -> Node3D:
	var piece := (load("res://game/campaign/azrakar/leg/relief_fragment.gd") as GDScript).new() as Node3D
	piece.name = "ReliefFragment"
	piece.position = at
	parent.add_child(piece)
	piece.call("_build", yaw)
	return piece

func _build(yaw: float) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var solid := BoxShape3D.new()
	solid.size = Vector3(1.8, 1.0, 0.45)
	var shape := CollisionShape3D.new()
	shape.shape = solid
	shape.position.y = 0.5
	body.add_child(shape)
	# The socket stays put; the slab hinges on its lower edge.
	_box(self, Vector3(0, 0.07, 0.05), Vector3(2.1, 0.14, 0.7), SLATE.darkened(0.25))
	_slab = Node3D.new()
	_slab.position.y = 0.16
	add_child(_slab)
	var face := Node3D.new()
	face.rotation.y = yaw
	_slab.add_child(face)
	_box(face, Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 0.24), SLATE)
	for edge: Array in [[Vector3(0, 1.52, 0.02), Vector3(1.75, 0.12, 0.32)], [Vector3(-0.83, 0.75, 0.02), Vector3(0.11, 1.5, 0.3)],
			[Vector3(0.83, 0.55, 0.02), Vector3(0.11, 1.1, 0.3)]]:
		_box(face, edge[0], edge[1], BORDER.darkened(0.2))
	var shield := MeshInstance3D.new()
	shield.mesh = Memory.shield_face()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.88
	shield.material_override = material
	shield.position = Vector3(0, 0.75, 0.16)
	shield.scale = Vector3.ONE * 1.15
	face.add_child(shield)
	# A low amber seam on the socket, so the piece can be found among the rubble; it goes out once raised.
	_mark = _box(self, Vector3(0, 0.16, 0.43), Vector3(1.7, 0.04, 0.09), GLOW)
	var lit := _mark.material_override as StandardMaterial3D
	lit.emission_enabled = true
	lit.emission = GLOW
	lit.emission_energy_multiplier = 0.45
	set_used(false)

func set_used(on: bool) -> void:
	_mark.visible = not on
	var angle := UPRIGHT if on else FLAT
	if on and not _raised and is_inside_tree():
		create_tween().tween_property(_slab, "rotation:x", angle, RAISE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_slab.rotation.x = angle
	_raised = on

func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.88
	part.material_override = material
	part.position = at
	parent.add_child(part)
	return part
