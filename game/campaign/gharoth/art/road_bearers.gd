extends Node3D
## The repaired west shoulder lets these travellers carry one of their own to safety.

const DURATION: float = 2.3
const OAK := Color("755138")
const LINEN := Color("c7bca0")
const CAPE := Color("906268")
const FACE := Color("a27d60")
const COATS: Array[Color] = [Color("526878"), Color("986845")]
var _road_known: bool = false
var _road_open: bool = false
var _elapsed: float = 0.0
var _legs: Array[Node3D] = []

func build() -> void:
	name = "RoadBearers"
	var sling: Node3D = _joint(self, "OccupiedStretcher", Vector3.ZERO)
	for side: int in [-1, 1]:
		_box(sling, Vector3(side * 0.33, 0.88, 0), Vector3(0.065, 0.07, 2.6), OAK)
	_box(sling, Vector3(0, 0.89, 0), Vector3(0.63, 0.055, 1.58), LINEN)
	_oval(sling, Vector3(0, 0.994, -0.08), Vector3(0.53, 0.21, 1.20), CAPE)
	_oval(sling, Vector3(0, 1.04, 0.57), Vector3(0.25, 0.23, 0.27), FACE)
	_oval(sling, Vector3(0.015, 1.10, 0.60), Vector3(0.25, 0.10, 0.17), LINEN)
	_oval(sling, Vector3(-0.245, 1.015, 0.13), Vector3(0.09, 0.09, 0.24), LINEN)
	for end: int in [-1, 1]:
		_carrier(end, COATS[0 if end < 0 else 1])
	hide()
	set_process(false)

func sync(repaired: bool) -> void:
	if _road_known and _road_open == repaired:
		return
	var crossing: bool = _road_known and repaired
	_road_known = true
	_road_open = repaired
	visible = repaired
	# A fresh scene with a repaired road places the travellers on the far side.
	_elapsed = 0.0 if crossing or not repaired else DURATION
	_pose()
	set_process(crossing)

func _process(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, DURATION)
	_pose()
	if _elapsed == DURATION:
		set_process(false)

func _pose() -> void:
	var progress: float = smoothstep(0.0, 1.0, _elapsed / DURATION)
	position = Vector3(-0.10, 0.047 + sin(progress * TAU * 3.0) * 0.025, lerpf(1.13, -2.65, progress))
	for index: int in _legs.size():
		_legs[index].rotation.x = sin(progress * TAU * 3.0 + PI * (index % 2)) * 0.29

func _carrier(end: int, coat: Color) -> void:
	var actor: Node3D = _joint(self, "CivilianBearer", Vector3(0, 0, end * 1.19))
	_oval(actor, Vector3(0, 0.94, 0.015), Vector3(0.44, 0.53, 0.35), coat)
	_box(actor, Vector3(0, 0.78, 0), Vector3(0.40, 0.075, 0.33), OAK)
	_oval(actor, Vector3(0, 1.29, -0.026), Vector3(0.23, 0.25, 0.24), FACE)
	_oval(actor, Vector3(0, 1.37, 0.025), Vector3(0.26, 0.17, 0.28), coat.darkened(0.20))
	for side: int in [-1, 1]:
		var sleeve: MeshInstance3D = _oval(actor, Vector3(side * 0.25, 0.99, 0), Vector3(0.15, 0.29, 0.15), coat)
		sleeve.rotation.z = side * 0.51
		_oval(actor, Vector3(side * 0.33, 0.905, -end * 0.035), Vector3(0.10, 0.095, 0.115), FACE)
		var leg: Node3D = _joint(actor, "WalkingLeg", Vector3(side * 0.113, 0.70, 0))
		_oval(leg, Vector3(0, -0.30, 0), Vector3(0.156, 0.62, 0.175), Color("51433e"))
		_oval(leg, Vector3(0, -0.63, -0.048), Vector3(0.17, 0.10, 0.26), OAK.darkened(0.24))
		_legs.append(leg)

func _joint(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var joint: Node3D = Node3D.new()
	joint.name = label
	parent.add_child(joint, true)
	joint.position = at
	return joint

func _mesh(parent: Node3D, at: Vector3, mesh: Mesh, tint: Color) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	part.mesh = mesh
	part.material_override = material
	parent.add_child(part)
	part.position = at
	return part

func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	_mesh(parent, at, mesh, tint)

func _oval(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	var part: MeshInstance3D = _mesh(parent, at, mesh, tint)
	part.scale = size
	return part
