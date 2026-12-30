extends BoneAttachment3D
## The two well leaners wear the same cloth when Morthis raises them.

const CLOTH := preload("res://game/characters/models/quaternius_armor/armor_kit.gdshader")
const SPINE := &"spine_03"

static func dress(body: AshPuppetGrunt, pair_index: int) -> void:
	var skeleton: Skeleton3D = body.model.skeleton if body.model != null else null
	if skeleton == null or skeleton.find_bone(SPINE) < 0:
		return
	var garment := new()
	garment.name = "WellGarment"
	garment.bone_name = SPINE
	skeleton.add_child(garment)
	if pair_index == 0:
		garment._shoulder_mantle()
	else:
		garment._diagonal_wrap()
	body.died.connect(garment._remove.unbind(1))
	body.visibility_changed.connect(garment._on_body_visibility.bind(body))

func _shoulder_mantle() -> void:
	var material := _cloth(Color("#b5a888"))
	var mantle := CylinderMesh.new()
	mantle.top_radius = 0.13
	mantle.bottom_radius = 0.34
	mantle.height = 0.24
	mantle.radial_segments = 16
	mantle.rings = 1
	mantle.cap_top = false
	mantle.cap_bottom = false
	var hem := _piece(mantle, material, Vector3(0, 0.10, -0.01))
	hem.scale.z = 0.74

func _diagonal_wrap() -> void:
	var material := _cloth(Color("#89626a"))
	var roll := TorusMesh.new()
	roll.inner_radius = 0.15
	roll.outer_radius = 0.30
	roll.rings = 20
	roll.ring_segments = 10
	var wrap := _piece(roll, material, Vector3(-0.02, 0.07, 0))
	wrap.rotation.z = -0.57
	wrap.scale = Vector3(1.0, 0.82, 0.94)
	var tail := PrismMesh.new()
	tail.size = Vector3(0.25, 0.45, 0.035)
	tail.left_to_right = 0.28
	var fold := _piece(tail, material, Vector3(0.14, -0.09, -0.20))
	fold.rotate_z(PI - 0.24)

func _piece(mesh: PrimitiveMesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	add_child(part)
	return part

func _cloth(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CLOTH
	material.set_shader_parameter(&"kind", 1)
	material.set_shader_parameter(&"base_color", color)
	material.set_shader_parameter(&"trim_color", color.darkened(0.13))
	material.set_shader_parameter(&"wear_color", color.lightened(0.12))
	material.set_shader_parameter(&"rim_color", Color.BLACK)
	material.set_shader_parameter(&"rim_strength", 0.0)
	return material

func _on_body_visibility(body: Node3D) -> void:
	if not body.visible:
		_remove()

func _remove() -> void:
	hide()
	queue_free()
