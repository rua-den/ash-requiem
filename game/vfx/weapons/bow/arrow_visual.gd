class_name AshArrowVisual
extends RefCounted
## Procedural arrow model (shaft, ember tip, fletching) plus its trail. Swap this file to replace the arrow
## art; BowArrow only calls attach(). The model points down -Z (the node's forward).

const SHAFT_LENGTH := 0.8
const SHAFT_RADIUS := 0.011
const HEAD_LENGTH := 0.15
const HEAD_HALF_WIDTH := 0.036
const VANE_LENGTH := 0.2
const VANE_HEIGHT := 0.05
static var _mesh: ArrayMesh
static var _materials: Dictionary = {}

## Adds the model and trail to `arrow`. Returns the model root (scaled during the fade).
static func attach(arrow: Node3D, glow := 1.0) -> Node3D:
	var root := model_node()
	var tip := MeshInstance3D.new()
	tip.name = "Core"
	tip.mesh = _tip_mesh()
	tip.material_override = _material(&"ember")
	tip.position = Vector3(0.0, 0.0, -SHAFT_LENGTH * 0.5 + HEAD_LENGTH * 0.85)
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

## Called only after BowArrow.spawn has placed and oriented the real projectile.
## Read its original world launch once; one muzzle crescent belongs to each volley.
static func begin_launch(arrow: Node3D, show_release: bool) -> void:
	var trail: AshArrowTrail = arrow.get_node_or_null("Trail") as AshArrowTrail
	if trail != null:
		trail.begin_launch(arrow.global_position, -arrow.global_basis.z, show_release)

## The arrow body alone (steel broadhead, shaft, three fletching vanes), centred on the origin, head toward -Z.
## Wrapped in a Node3D so callers can scale it for the fade or re-orient it (the bow's nocked arrow).
static func model_node() -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "Arrow"
	mesh_node.mesh = _arrow_mesh()
	mesh_node.set_surface_override_material(0, _material(&"steel"))
	mesh_node.set_surface_override_material(1, _material(&"wood"))
	mesh_node.set_surface_override_material(2, _material(&"fletch"))
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh_node)
	return root

static func _material(kind: StringName) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind == &"ember":
		mat.albedo_color = Color(1.0, 0.55, 0.14)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.4, 0.08)
		mat.emission_energy_multiplier = 2.5
	elif kind == &"fletch":
		mat.albedo_color = Color(0.62, 0.1, 0.07)
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.2, 0.05)
		mat.emission_energy_multiplier = 0.5
	elif kind == &"steel":
		mat.albedo_color = Color(0.72, 0.74, 0.8)
	else:
		mat.albedo_color = Color(0.36, 0.27, 0.2)
	_materials[kind] = mat
	return mat

## Small glowing bipyramid set at the head's collar.
static func _tip_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.02
	var ring: Array[Vector3] = []
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		ring.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	for i in 4:
		for vertex in [ring[i], Vector3(0.0, 0.0, -0.035), ring[(i + 1) % 4], ring[i], ring[(i + 1) % 4], Vector3(0.0, 0.0, 0.035)]:
			st.add_vertex(vertex)
	return st.commit()

## Three surfaces: 0 steel broadhead, 1 shaft, 2 fletching. Head toward -Z, nock end toward +Z.
static func _arrow_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var half := SHAFT_LENGTH * 0.5
	var mesh := ArrayMesh.new()
	# Broadhead: a flat leaf (two thin faces) with a keel ridge, swept back to the socket.
	var head := SurfaceTool.new()
	head.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, 0.0, -half)
	var shoulder_z := -half + HEAD_LENGTH * 0.62
	var back_z := -half + HEAD_LENGTH
	var left := Vector3(-HEAD_HALF_WIDTH, 0.0, shoulder_z)
	var right := Vector3(HEAD_HALF_WIDTH, 0.0, shoulder_z)
	var tail_l := Vector3(-SHAFT_RADIUS, 0.0, back_z)
	var tail_r := Vector3(SHAFT_RADIUS, 0.0, back_z)
	var ridge_up := Vector3(0.0, 0.012, shoulder_z)
	var ridge_down := Vector3(0.0, -0.012, shoulder_z)
	for tri in [[tip, left, ridge_up], [tip, ridge_up, right], [tip, ridge_down, left], [tip, right, ridge_down],
			[left, tail_l, ridge_up], [ridge_up, tail_l, tail_r], [ridge_up, tail_r, right],
			[left, ridge_down, tail_l], [ridge_down, tail_r, tail_l], [ridge_down, right, tail_r]]:
		for vertex in tri:
			head.add_vertex(vertex)
	head.commit(mesh)
	# Shaft: five-sided prism.
	var shaft := SurfaceTool.new()
	shaft.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 5
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := Vector2(cos(a0), sin(a0)) * SHAFT_RADIUS
		var p1 := Vector2(cos(a1), sin(a1)) * SHAFT_RADIUS
		var z0 := -half + HEAD_LENGTH * 0.9
		for vertex in [Vector3(p0.x, p0.y, z0), Vector3(p1.x, p1.y, z0), Vector3(p1.x, p1.y, half), Vector3(p0.x, p0.y, z0), Vector3(p1.x, p1.y, half), Vector3(p0.x, p0.y, half)]:
			shaft.add_vertex(vertex)
	shaft.commit(mesh)
	# Fletching: three raked vanes around the tail.
	var vanes := SurfaceTool.new()
	vanes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var angle := TAU * float(i) / 3.0 + PI * 0.5
		var out := Vector3(cos(angle), sin(angle), 0.0)
		var root_a := Vector3(0.0, 0.0, half - VANE_LENGTH) + out * SHAFT_RADIUS
		var root_b := Vector3(0.0, 0.0, half) + out * SHAFT_RADIUS
		var rake := Vector3(0.0, 0.0, half - VANE_LENGTH * 0.12) + out * (SHAFT_RADIUS + VANE_HEIGHT)
		var front := Vector3(0.0, 0.0, half - VANE_LENGTH * 0.7) + out * (SHAFT_RADIUS + VANE_HEIGHT * 0.45)
		for tri in [[root_a, front, rake], [root_a, rake, root_b]]:
			for vertex in tri:
				vanes.add_vertex(vertex)
	vanes.commit(mesh)
	_mesh = mesh
	return _mesh
