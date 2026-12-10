class_name AshArrowVisual
extends RefCounted
## Procedural arrow model (shaft, ember tip, fletching) plus its trail. Swap this file to replace the arrow
## art; BowArrow only calls attach(). The model points down -Z (the node's forward).

const SHAFT_LENGTH := 0.8
## CC0 Quaternius arrow (nock at z 0, head at z 2.69): turned to the node's -Z and scaled to SHAFT_LENGTH.
const MODEL := "res://game/weapons/third_party/quaternius_medieval_weapons/Arrow.obj"
const MODEL_LENGTH := 2.73
const MODEL_MID := 1.325
static var _mesh: ArrayMesh
static var _materials: Dictionary = {}

## Adds the model and trail to `arrow`. Returns the model root (scaled during the fade).
static func attach(arrow: Node3D, glow := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var mesh_node := MeshInstance3D.new()
	var model := AshWeaponModel.load_mesh(MODEL)
	if model != null:
		var s := SHAFT_LENGTH / MODEL_LENGTH
		mesh_node.mesh = model
		mesh_node.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * s), Vector3(0.0, 0.0, MODEL_MID * s))
		for i in model.get_surface_count():
			var base := model.surface_get_material(i)
			mesh_node.set_surface_override_material(i, _material(&"fletch" if base != null and base.resource_name == "Red" else (&"steel" if base != null and base.resource_name.contains("Steel") else &"wood")))
	else:
		mesh_node.mesh = _arrow_mesh()
		mesh_node.material_override = _material(&"wood")
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh_node)
	var tip := MeshInstance3D.new()
	tip.mesh = _tip_mesh()
	tip.material_override = _material(&"ember")
	tip.position = Vector3(0.0, 0.0, -SHAFT_LENGTH * 0.5)
	tip.scale = Vector3.ONE * lerpf(1.0, 1.5, clampf(glow - 1.0, 0.0, 1.0))
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tip)
	arrow.add_child(root)
	var trail := AshArrowTrail.new()
	trail.name = "Trail"
	trail.glow = glow
	arrow.add_child(trail)
	trail.bind(arrow)
	return root

static func _material(kind: StringName) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind == &"ember":
		mat.albedo_color = Color(1.0, 0.55, 0.14)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.4, 0.08)
		mat.emission_energy_multiplier = 2.5
	elif kind == &"fletch":
		mat.albedo_color = Color(0.9, 0.3, 0.08)
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.25, 0.05)
		mat.emission_energy_multiplier = 0.8
	elif kind == &"steel":
		mat.albedo_color = Color(0.32, 0.34, 0.4)
	else:
		mat.albedo_color = Color(0.2, 0.13, 0.09)
	_materials[kind] = mat
	return mat

static func _tip_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.022
	var ring: Array[Vector3] = []
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		ring.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	var apex := Vector3(0.0, 0.0, -0.12)
	for i in 4:
		st.add_vertex(ring[i])
		st.add_vertex(apex)
		st.add_vertex(ring[(i + 1) % 4])
		st.add_vertex(ring[i])
		st.add_vertex(ring[(i + 1) % 4])
		st.add_vertex(Vector3.ZERO)
	return st.commit()

static func _arrow_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := SHAFT_LENGTH * 0.5
	var r := 0.012
	var corners: Array[Vector2] = [Vector2(r, r), Vector2(-r, r), Vector2(-r, -r), Vector2(r, -r)]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		st.add_vertex(Vector3(a.x, a.y, -half))
		st.add_vertex(Vector3(b.x, b.y, -half))
		st.add_vertex(Vector3(b.x, b.y, half))
		st.add_vertex(Vector3(a.x, a.y, -half))
		st.add_vertex(Vector3(b.x, b.y, half))
		st.add_vertex(Vector3(a.x, a.y, half))
	# Fletching: two crossed vanes at the tail.
	for angle in [0.0, PI * 0.5]:
		var out := Vector2(cos(angle), sin(angle)) * 0.07
		var v0 := Vector3(0.0, 0.0, half)
		var v1 := Vector3(out.x, out.y, half)
		var v2 := Vector3(out.x, out.y, half - 0.12)
		var v3 := Vector3(0.0, 0.0, half - 0.2)
		var v1n := Vector3(-out.x, -out.y, half)
		var v2n := Vector3(-out.x, -out.y, half - 0.12)
		for tri in [[v0, v1, v2], [v0, v2, v3], [v0, v2, v1], [v0, v3, v2], [v0, v1n, v2n], [v0, v2n, v3], [v0, v2n, v1n], [v0, v3, v2n]]:
			for vertex in tri:
				st.add_vertex(vertex)
	st.generate_normals()
	_mesh = st.commit()
	return _mesh
