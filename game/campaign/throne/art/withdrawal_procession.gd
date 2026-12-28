extends Node3D
## Visual state of the order. The route alone advances or restores it after the saved choice.

const Guard := preload("res://game/enemy/models/baked/guard.scn")
const DURATION: float = 1.8
const BRASS := Color("ba864d")
const CLOTH := Color("602e37")
const SHIELD_CLOTH := Color("81292d")
const WOOD := Color("5e4434")
const LINEN := Color("b4a38a")
const STEEL := Color("626976")
const FACTION: Array[Color] = [Color("75434a"), Color("536378")]

var stretcher: Node3D
var ranks: Array[Node3D] = []
var spears: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _elapsed: float = 0.0

func build() -> void:
	name = "WithdrawalProcession"
	stretcher = _node(self, "OccupiedFieldStretcher", Vector3.ZERO)
	for side: int in [-1, 1]:
		_beam(stretcher, Vector3(side * 0.37, 1.01, -1.48), Vector3(side * 0.37, 1.01, 1.48), 0.045, WOOD)
		for end: int in [-1, 1]:
			_block(stretcher, Vector3(side * 0.37, 1.01, end * 0.88), Vector3(0.11, 0.13, 0.095), LINEN)
	for z: float in [-0.78, 0.78]:
		_beam(stretcher, Vector3(-0.42, 0.99, z), Vector3(0.42, 0.99, z), 0.03, WOOD)
	_block(stretcher, Vector3(0, 1.02, 0), Vector3(0.69, 0.07, 1.82), LINEN)
	_wounded(stretcher)
	for end: int in [-1, 1]:
		_carrier(stretcher, end)
	for side: int in [-1, 1]:
		for index: int in 2:
			_rank(side, index)
	_pose(0.0)

func advance(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, DURATION)
	_pose(_elapsed / DURATION)

func finish() -> void:
	_elapsed = DURATION
	_pose(1.0)

func _pose(progress: float) -> void:
	var part: float = smoothstep(0.0, 0.56, progress)
	var walk: float = smoothstep(0.12, 0.92, progress)
	stretcher.position = Vector3(0, sin(walk * TAU * 3.0) * 0.027, lerpf(-3.4, 1.7, walk))
	for index: int in _legs.size():
		_legs[index].rotation.x = sin(walk * TAU * 3.0 + PI * (index % 2)) * 0.29
	for index: int in ranks.size():
		var side: float = -1.0 if index < 2 else 1.0
		ranks[index].position.x = side * lerpf(1.05, 1.68, part)
		spears[index].rotation.z = -side * lerpf(0.04, 1.16, part)

func _rank(side: int, index: int) -> void:
	var rank: Node3D = _node(self, "Rank", Vector3(side * 1.05, 0, -1.9 + index * 2.25))
	var guard: Node3D = Guard.instantiate() as Node3D
	rank.add_child(guard)
	guard.rotation.y = side * PI * 0.46
	var idle: AnimationPlayer = guard.find_child("AnimationPlayer", true, false) as AnimationPlayer
	idle.play("Idle")
	idle.seek(0.32, true)
	idle.pause()
	var dye: Color = FACTION[0 if side < 0 else 1]
	var sash: MeshInstance3D = _block(guard, Vector3(0, 0.88, 0.15), Vector3(0.44, 0.16, 0.075), dye)
	sash.rotation.z = 0.25
	var spear: Node3D = _node(rank, "LoweredSpear", Vector3(-side * 0.31, 0.94, 0.19))
	_beam(spear, Vector3.DOWN * 0.72, Vector3.UP * 1.20, 0.028, WOOD)
	_beam(spear, Vector3.UP * 1.13, Vector3.UP * 1.50, 0.078, STEEL, 0.0)
	_block(spear, Vector3(0, 0.92, 0), Vector3(0.11, 0.17, 0.1), dye)
	ranks.append(rank)
	spears.append(spear)

func _carrier(parent: Node3D, end: int) -> void:
	var bearer: Node3D = _node(parent, "Bearer", Vector3(0, 0, end * 1.36))
	var coat: Color = FACTION[0 if end < 0 else 1]
	_block(bearer, Vector3(0, 0.90, 0), Vector3(0.44, 0.51, 0.30), coat)
	_block(bearer, Vector3(0, 0.79, 0.025), Vector3(0.45, 0.094, 0.32), WOOD)
	_oval(bearer, Vector3(0, 1.34, 0.015), Vector3(0.23, 0.28, 0.25), Color("9c7861"))
	_oval(bearer, Vector3(0, 1.40, -0.02), Vector3(0.28, 0.20, 0.26), STEEL)
	for side: int in [-1, 1]:
		_beam(bearer, Vector3(side * 0.19, 1.11, 0), Vector3(side * 0.37, 1.0, -end * 0.08), 0.077, coat)
		_oval(bearer, Vector3(side * 0.37, 1.035, -end * 0.08), Vector3(0.12, 0.10, 0.12), Color("9c7861"))
		var leg: Node3D = _node(bearer, "BootStride", Vector3(side * 0.12, 0.68, 0))
		_beam(leg, Vector3.ZERO, Vector3(0, -0.61, 0), 0.081, Color("444352"), 0.062)
		_oval(leg, Vector3(0, -0.62, 0.07), Vector3(0.18, 0.12, 0.29), WOOD)
		_legs.append(leg)

func _wounded(parent: Node3D) -> void:
	var patient: Node3D = _node(parent, "WoundedPassenger", Vector3.ZERO)
	_oval(patient, Vector3(0, 1.125, -0.71), Vector3(0.42, 0.18, 0.36), LINEN)
	_oval(patient, Vector3(0, 1.205, -0.71), Vector3(0.25, 0.22, 0.27), Color("a78167"))
	_oval(patient, Vector3(0, 1.245, -0.76), Vector3(0.259, 0.12, 0.20), LINEN)
	_oval(patient, Vector3(0, 1.17, -0.20), Vector3(0.61, 0.23, 0.80), CLOTH)
	_oval(patient, Vector3(0, 1.13, 0.40), Vector3(0.54, 0.17, 0.91), CLOTH.darkened(0.12))
	_beam(patient, Vector3(-0.20, 1.22, -0.41), Vector3(-0.31, 1.18, -0.16), 0.065, LINEN, 0.047)
	_oval(patient, Vector3(-0.315, 1.175, -0.13), Vector3(0.10, 0.085, 0.16), Color("a78167"))
	for side: int in [-1, 1]:
		var hem: MeshInstance3D = _block(patient, Vector3(side * 0.28, 1.10, 0.22), Vector3(0.045, 0.14, 1.27), CLOTH)
		hem.rotation.z = side * 0.28
		_oval(patient, Vector3(side * 0.115, 1.115, 0.83), Vector3(0.18, 0.13, 0.23), WOOD)
	var shield: Node3D = _node(patient, "SplitBrassShield", Vector3(0.09, 1.29, 0.19))
	shield.rotation.z = -0.27
	shield.rotation.y = 0.18
	_oval(shield, Vector3.ZERO, Vector3(0.62, 0.11, 0.62), SHIELD_CLOTH)
	var rim_material: StandardMaterial3D = _material(BRASS)
	rim_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rim: MeshInstance3D = AshGardenShape.instance(AshGardenShape.band_mesh(0.275, 0.329, 60, 405), rim_material, 0.045)
	shield.add_child(rim)
	_oval(shield, Vector3(0, 0.060, 0), Vector3(0.14, 0.075, 0.14), BRASS.darkened(0.15))
	var split: MeshInstance3D = _block(shield, Vector3(0.163, 0.050, -0.125), Vector3(0.033, 0.018, 0.205), Color("28212a"))
	split.rotation.y = -0.92

func _node(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var item: Node3D = Node3D.new()
	item.name = label
	parent.add_child(item, true)
	item.position = at
	return item

func _material(tint: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.82
	return material

func _mesh(parent: Node3D, at: Vector3, mesh: Mesh, tint: Color) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(tint)
	parent.add_child(part)
	part.position = at
	return part

func _block(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _mesh(parent, at, mesh, tint)

func _oval(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	_mesh(parent, at, mesh, tint).scale = size

func _beam(parent: Node3D, from: Vector3, to: Vector3, radius: float, tint: Color, tip_radius: float = -1.0) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if tip_radius < 0.0 else tip_radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 8
	mesh.rings = 1
	_mesh(parent, (from + to) * 0.5, mesh, tint).quaternion = Quaternion(Vector3.UP, (to - from).normalized())
