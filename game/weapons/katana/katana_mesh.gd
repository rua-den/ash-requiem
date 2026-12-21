class_name AshKatanaMesh
extends RefCounted
## Vesper authored blade, adapted to the existing katana grip, animated shader and trail.

const GRIP_TO_TIP := 0.95
const KASHIRA_Y := -0.14
const GUARD_Y := 0.14

static func build(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	# Only the visible mesh changes. Retain the calibrated
	# basis, actual grip pivot, canonical tip and existing game shader/flare channels.
	var packed := preload("res://game/weapons/katana/vesper.glb")
	var source := packed.instantiate()
	var authored := source.get_node("Model/Mesh") as MeshInstance3D
	var data := authored.mesh.duplicate(false) as ArrayMesh
	source.free()
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = data
	node.transform = Transform3D(AshWeaponGeo.rig_basis(), Vector3.ZERO)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in data.get_surface_count():
		var kind := StringName(data.surface_get_name(i))
		var pbr := data.surface_get_material(i) as StandardMaterial3D
		var shader := _material(kind, spec)
		shader.set_shader_parameter("albedo", pbr.albedo_color)
		shader.set_shader_parameter("roughness", pbr.roughness)
		shader.set_shader_parameter("metallic", pbr.metallic)
		node.set_surface_override_material(i, shader)
	root.add_child(node)
	var tip := Marker3D.new()
	tip.name = AshWeaponModel.TIP_NAME
	tip.position = Vector3(GRIP_TO_TIP, 0.0, 0.0)
	root.add_child(tip)
	return root

static func _material(kind: StringName, spec: Dictionary) -> ShaderMaterial:
	if kind == &"edge":
		var lit := spec.duplicate()
		lit["steel"] = (spec["steel"] as Color).lightened(0.55)
		var m := AshWeaponModel.make_material(&"steel", lit, 0.0, GRIP_TO_TIP)
		m.resource_name = "edge"
		return m
	return AshWeaponModel.make_material(kind, spec, 0.0, GRIP_TO_TIP)
