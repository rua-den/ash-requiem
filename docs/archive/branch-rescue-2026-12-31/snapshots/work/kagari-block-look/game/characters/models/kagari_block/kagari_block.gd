extends SuperheroCharacterModel
## Rigid pieces follow the existing fighter rig and hand mounts. Dimensions are
## authored in the female rig's rest space so the blocks have no skin weights.

const ROUNDED_BLOCK := preload("res://game/env/block_corner/rounded_block_mesh.gd")

const CLOAK := Color("#72264a")
const HOOD := Color("#984765")
const HEM := Color("#582642")
const CLOTH := Color("#35334a")
const METAL := Color("#aaa8ba")
const LEATHER := Color("#4c3746")
const SKIN := Color("#d8b2a9")
const HAIR := Color("#353043")
const EYES := Color("#a1556b")

var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _attachments: Dictionary[String, BoneAttachment3D] = {}

func _apply_materials(_node: Node) -> void:
	# The imported body is just an animation rig for this skin.
	for child in skeleton.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).hide()

func _apply_armor() -> void:
	if skeleton == null:
		return
	armor = Node3D.new()
	armor.name = "BlockCostume"
	armor.set_meta("variant", armor_variant)
	skeleton.add_child(armor)

	_box("Head", "Hood", Vector3(0, 1.657, -0.034), Vector3(0.332, 0.329, 0.295), HOOD, 0.037)
	_box("Head", "HoodCrest", Vector3(0, 1.835, -0.066), Vector3(0.258, 0.055, 0.235), HOOD, 0.017)
	_box("Head", "HoodBack", Vector3(0, 1.675, -0.187), Vector3(0.27, 0.283, 0.055), HEM)
	_box("Head", "Face", Vector3(0, 1.613, 0.116), Vector3(0.233, 0.183, 0.025), SKIN)
	_box("Head", "Fringe", Vector3(-0.016, 1.697, 0.135), Vector3(0.207, 0.047, 0.02), HAIR)
	_box("Head", "FringeLock", Vector3(-0.092, 1.649, 0.137), Vector3(0.057, 0.067, 0.023), HAIR)
	_box("Head", "EyeLeft", Vector3(0.053, 1.634, 0.135), Vector3(0.047, 0.023, 0.014), EYES)
	_box("Head", "EyeRight", Vector3(-0.052, 1.634, 0.135), Vector3(0.047, 0.023, 0.014), EYES)
	_box("neck_01", "Cowl", Vector3(0, 1.477, -0.016), Vector3(0.265, 0.10, 0.228), HEM)

	_box("spine_03", "Chest", Vector3(0, 1.28, 0), Vector3(0.358, 0.377, 0.229), CLOTH)
	_box("spine_03", "Mantle", Vector3(0, 1.407, -0.021), Vector3(0.381, 0.105, 0.268), CLOAK, 0.024)
	_box("spine_03", "Clasp", Vector3(0.075, 1.402, 0.117), Vector3(0.074, 0.074, 0.024), METAL)
	_box("spine_03", "CloakUpper", Vector3(0, 1.257, -0.17), Vector3(0.362, 0.323, 0.072), CLOAK)
	_box("spine_03", "CloakSeam", Vector3(-0.128, 1.257, -0.21), Vector3(0.031, 0.318, 0.017), HOOD)
	_box("pelvis", "CloakLower", Vector3(0, 0.967, -0.212), Vector3(0.322, 0.295, 0.07), HEM, 0.016, Basis.from_euler(Vector3(-0.11, 0.0, -0.06)))
	_box("pelvis", "Waist", Vector3(0, 1.044, -0.014), Vector3(0.294, 0.175, 0.205), CLOTH)
	_box("pelvis", "Belt", Vector3(0, 1.004, -0.006), Vector3(0.322, 0.065, 0.234), LEATHER)
	_box("pelvis", "Buckle", Vector3(0.01, 1.004, 0.117), Vector3(0.081, 0.071, 0.023), METAL)
	_box("pelvis", "Tabard", Vector3(0.045, 0.883, 0.094), Vector3(0.153, 0.194, 0.033), CLOAK, 0.009, Basis.from_euler(Vector3(0.08, 0.0, -0.08)))

	for side: String in ["_l", "_r"]:
		var sign: float = 1.0 if side == "_l" else -1.0
		_box("upperarm" + side, "Sleeve", Vector3(sign * 0.274, 1.418, -0.054), Vector3(0.278, 0.13, 0.14), CLOTH, 0.018)
		_box("upperarm" + side, "Shoulder", Vector3(sign * 0.222, 1.452, -0.055), Vector3(0.145, 0.128, 0.175), CLOAK, 0.026)
		_box("lowerarm" + side, "Bracer", Vector3(sign * 0.515, 1.417, -0.057), Vector3(0.259, 0.117, 0.13), LEATHER)
		_box("lowerarm" + side, "Cuff", Vector3(sign * 0.602, 1.416, -0.056), Vector3(0.053, 0.135, 0.148), METAL)
		_box("hand" + side, "Glove", Vector3(sign * 0.681, 1.418, -0.051), Vector3(0.114, 0.103, 0.109), LEATHER)
		_box("thigh" + side, "Trousers", Vector3(sign * 0.113, 0.734, -0.04), Vector3(0.176, 0.458, 0.173), CLOTH, 0.022)
		_box("calf" + side, "BootShaft", Vector3(sign * 0.112, 0.304, -0.054), Vector3(0.154, 0.466, 0.158), LEATHER)
		_box("calf" + side, "BootTrim", Vector3(sign * 0.112, 0.469, -0.046), Vector3(0.167, 0.05, 0.187), METAL)
		_box("foot" + side, "Boot", Vector3(sign * 0.112, 0.066, -0.005), Vector3(0.175, 0.135, 0.259), LEATHER, 0.023)
		_box("foot" + side, "Sole", Vector3(sign * 0.112, 0.009, 0.002), Vector3(0.181, 0.032, 0.263), CLOTH)

func _box(bone_name: String, piece_name: String, center: Vector3, size: Vector3, color: Color, radius: float = 0.012,
		rest_basis: Basis = Basis.IDENTITY) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	if bone == -1:
		push_error("Block Kagari is missing bone %s" % bone_name)
		return
	if not _attachments.has(bone_name):
		var attachment := BoneAttachment3D.new()
		attachment.name = bone_name
		attachment.bone_name = bone_name
		attachment.use_external_skeleton = true
		attachment.external_skeleton = NodePath("../..")
		armor.add_child(attachment)
		_attachments[bone_name] = attachment
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.87
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.09
		_materials[color] = material
	var mesh: ArrayMesh = ROUNDED_BLOCK.build(size, radius)
	var piece := MeshInstance3D.new()
	piece.name = piece_name
	piece.mesh = mesh
	piece.material_override = _materials[color]
	piece.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * Transform3D(rest_basis, center)
	_attachments[bone_name].add_child(piece)
