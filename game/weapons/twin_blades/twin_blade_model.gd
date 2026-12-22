class_name TwinBladeModel
extends RefCounted
## Runtime variant of the approved Ember & Rime V5/E. Two immutable PBR
## meshes share the packed scene's original textures. Never instance a phantom
## copy of both swords in a hand, and never tint away the authored patina.

const SOURCE := preload("res://game/weapons/twin_blades/ember_rime_v5.glb")
static var _blades: Dictionary = {}

static func build(spec: Dictionary) -> Node3D:
	if _blades.is_empty():
		var pair := SOURCE.instantiate()
		for part: MeshInstance3D in pair.find_children("*", "MeshInstance3D", true, false):
			_blades[part.name] = part.mesh
		pair.free()
	var root := Node3D.new()
	root.name = "Model"
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = _blades[spec["part"]] as Mesh
	# Local +X = physical tip and +Y = cutting edge (mesh +X), no mirrored normals.
	var left: bool = spec["part"] == &"Rime"
	# Mirrored roll, not mirrored geometry: the silver cutting edge faces out of each hand.
	node.basis = Basis(Vector3.UP if left else Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD if left else Vector3.BACK)
	root.add_child(node)
	var tip := Marker3D.new()
	tip.name = AshWeaponModel.TIP_NAME
	tip.position = Vector3(float(spec["length"]), 0.0, 0.0)
	root.add_child(tip)
	return root
