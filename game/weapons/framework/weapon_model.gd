class_name AshWeaponModel
extends RefCounted
## Builds the visual for one CC0 weapon mesh (game/weapons/third_party/): orients the mesh so its long axis
## runs along +X (the rig convention: grip at the rig origin, blade toward +X), scales it to a target length
## and recolours every surface to the ash / ember palette. Presentation only.
##
## spec keys: mesh (res path), grip_y / tip_y (mesh units along the mesh's Y axis), length (m, grip to tip),
## width / thick (extra cross-section multipliers, on top of girth), pitch (degrees, tilts the whole blade up about the grip), edge_dark, metallic, rim_power,
## roll (degrees about the long axis), kind_map, gem_heat, girth (width/thickness multiplier), offset (Vector3, rig space), steel / rim / heat / accent / wood (Color),
## heat_amount, rim_strength.

const STEEL := preload("res://game/vfx/weapons/weapon_steel.gdshader")
const TIP_NAME := &"Tip"

static var _mesh_cache: Dictionary = {}

## Returns a Node3D holding the oriented, scaled mesh. Its "Tip" child Marker3D sits at the blade tip.
static func build(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var mesh := load_mesh(String(spec.get("mesh", "")))
	if mesh == null:
		push_warning("AshWeaponModel: missing mesh %s" % spec.get("mesh", ""))
		return root
	var grip_y := float(spec.get("grip_y", 0.0))
	var tip_y := float(spec.get("tip_y", 1.0))
	var length := float(spec.get("length", 1.0))
	var s := length / maxf(tip_y - grip_y, 0.001)
	var roll := deg_to_rad(float(spec.get("roll", 0.0)))
	var girth := float(spec.get("girth", 1.0))
	var width := float(spec.get("width", 1.0)) * girth
	var thick := float(spec.get("thick", 1.0)) * girth
	var pitch := deg_to_rad(float(spec.get("pitch", 0.0)))
	var offset: Vector3 = spec.get("offset", Vector3.ZERO)
	# Rz(-90 deg) turns the mesh +Y onto +X; the roll then spins it about X.
	var basis := Basis(Vector3.BACK, pitch) * Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, -PI * 0.5) * Basis.from_scale(Vector3(width * s, s, thick * s))
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = mesh
	node.transform = Transform3D(basis, offset - basis * Vector3(0.0, grip_y, 0.0))
	var materials := {}
	for i in mesh.get_surface_count():
		var base := mesh.surface_get_material(i)
		var kind := kind_for(base.resource_name if base != null else "", spec)
		if not materials.has(kind):
			materials[kind] = make_material(kind, spec, grip_y, tip_y)
		node.set_surface_override_material(i, materials[kind])
	root.add_child(node)
	var tip := Marker3D.new()
	tip.name = TIP_NAME
	tip.position = offset + Vector3(cos(pitch), sin(pitch), 0.0) * length
	root.add_child(tip)
	return root

static func load_mesh(path: String) -> Mesh:
	if path == "":
		return null
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var res := load(path)
	var mesh: Mesh = null
	if res is Mesh:
		mesh = res
	elif res is PackedScene:
		var inst := (res as PackedScene).instantiate()
		var found := inst.find_children("*", "MeshInstance3D", true, false)
		if not found.is_empty():
			mesh = (found[0] as MeshInstance3D).mesh
		inst.free()
	_mesh_cache[path] = mesh
	return mesh

## spec.kind_map {"MaterialName": &"steel"} overrides the name-based guess (e.g. a red-painted blade).
static func kind_for(material_name: String, spec: Dictionary) -> StringName:
	var map: Dictionary = spec.get("kind_map", {})
	if map.has(material_name):
		return map[material_name]
	return material_kind(material_name)

static func material_kind(material_name: String) -> StringName:
	var n := material_name.to_lower()
	if n.contains("steel") or n.contains("iron") or n.contains("white") or n.contains("silver"):
		return &"steel"
	if n.contains("wood") or n.contains("leather") or n.contains("brown"):
		return &"wood"
	if n.contains("gold") or n.contains("yellow") or n.contains("brass"):
		return &"accent"
	if n.contains("red") or n.contains("orange") or n.contains("blue") or n.contains("purple") or n.contains("green"):
		return &"gem"
	return &"dark"

## One recoloured surface material. kind: steel | wood | accent | gem | dark.
static func make_material(kind: StringName, spec: Dictionary, grip_y: float, tip_y: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STEEL
	m.set_shader_parameter("energy", 1.0)
	var steel: Color = spec.get("steel", Color(0.15, 0.16, 0.2))
	var rim: Color = spec.get("rim", Color(1.0, 0.5, 0.15))
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("heat_color", spec.get("heat", rim))
	m.set_shader_parameter("rim_strength", float(spec.get("rim_strength", 0.9)))
	m.set_shader_parameter("rim_power", float(spec.get("rim_power", 2.4)))
	m.set_shader_parameter("heat_from", lerpf(grip_y, tip_y, 0.35))
	m.set_shader_parameter("heat_to", tip_y)
	match kind:
		&"steel":
			m.set_shader_parameter("albedo", steel)
			m.set_shader_parameter("edge_dark", float(spec.get("edge_dark", 0.0)))
			m.set_shader_parameter("metallic", float(spec.get("metallic", 0.55)))
			m.set_shader_parameter("heat_amount", float(spec.get("heat_amount", 0.0)))
		&"wood":
			m.set_shader_parameter("albedo", spec.get("wood", Color(0.1, 0.06, 0.045)))
			m.set_shader_parameter("metallic", 0.0)
			m.set_shader_parameter("roughness", 0.8)
			m.set_shader_parameter("rim_strength", 0.3)
		&"accent":
			m.set_shader_parameter("albedo", spec.get("accent", Color(0.36, 0.2, 0.08)))
			m.set_shader_parameter("metallic", 0.8)
			m.set_shader_parameter("rim_strength", 0.5)
		&"gem":
			m.set_shader_parameter("albedo", rim * 0.3)
			m.set_shader_parameter("heat_color", rim)
			m.set_shader_parameter("heat_amount", float(spec.get("gem_heat", 1.6)))
			m.set_shader_parameter("heat_from", -1000.0)
			m.set_shader_parameter("heat_to", 1000.0)
		_:
			m.set_shader_parameter("albedo", steel * 0.55)
			m.set_shader_parameter("metallic", 0.3)
	return m

## Scales rim + heat glow on every model material (flare on hit, issen, charge). mult 1 = authored.
static func set_energy(root: Node, mult: float) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null and mat.shader == STEEL:
				mat.set_shader_parameter("energy", mult)
