extends RefCounted
## Dressing for the existing west shoulder gate. World art never owns traversability.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Bearers := preload("res://game/campaign/gharoth/art/road_bearers.gd")
const OLD_OAK := Color("665043")
const SPLINTER := Color("97765b")
const OAK := Color("806347")
const OAK_EDGE := Color("9d7b57")
const IRON := Color("524747")
const WOOD_RUT := Color("65503a")
const SOIL_RUT := Color("382d24")
const BOARD_TOP := 0.041
const BOARDS: Array[float] = [-1.10, -0.66, -0.22, 0.22, 0.66, 1.10]

static func make(parent: Node3D, at: Vector3) -> Node3D:
	var repair := Node3D.new()
	repair.name = "WestShoulderRoad"
	repair.position = at
	parent.add_child(repair)
	var oak := StandardMaterial3D.new()
	oak.vertex_color_use_as_albedo = true
	oak.vertex_color_is_srgb = true
	oak.roughness = 0.94
	var iron := oak.duplicate() as StandardMaterial3D
	iron.metallic = 0.28
	iron.roughness = 0.79
	var mats: Dictionary = {&"stone": oak, &"base": oak, &"winch": iron}
	_closed(repair, mats)
	_open(repair, mats)
	_ruts(repair, mats)
	(repair.get_node("LaidPlanks") as Node3D).hide()
	(repair.get_node("RescueWheelRuts") as Node3D).hide()
	var bearers: Bearers = Bearers.new()
	repair.add_child(bearers)
	bearers.build()
	return repair

static func sync(repair: Node3D, repaired: bool, rescued: bool) -> void:
	(repair.get_node("BrokenTimbers") as Node3D).visible = not repaired
	(repair.get_node("LaidPlanks") as Node3D).visible = repaired
	(repair.get_node("RescueWheelRuts") as Node3D).visible = repaired and rescued
	(repair.get_node("RoadBearers") as Bearers).sync(repaired)

static func _closed(repair: Node3D, mats: Dictionary) -> void:
	var b := Batch.new()
	for x: float in [-1.48, 1.48]:
		_beam(b, Vector3(x, 0.03, 0.05), Vector3(x * 0.94, 0.84, -0.07), 0.24, 0.26, OLD_OAK)
		_beam(b, Vector3(x, 0.05, 0.40), Vector3(x * 0.97, 0.43, 0.04), 0.17, 0.18, OLD_OAK.darkened(0.17))
		_pin(b, Vector3(x, 0.72, 0.052), Vector3.BACK)
	_beam(b, Vector3(-1.57, 0.34, 0.11), Vector3(1.58, 0.46, -0.05), 0.22, 0.24, OLD_OAK)
	_beam(b, Vector3(-1.46, 0.75, -0.035), Vector3(0.30, 0.82, -0.12), 0.20, 0.23, OLD_OAK.lightened(0.08))
	_beam(b, Vector3(0.17, 0.44, 0.14), Vector3(1.52, 0.77, -0.08), 0.21, 0.22, OLD_OAK)
	for z: float in [-0.18, -0.11, -0.04]:
		b.limb(&"stone", Vector3(0.27, 0.80, z), Vector3(0.45, 0.81, z - 0.014), 0.035, 0.012, SPLINTER, 4)
	for x: float in [-1.43, 1.42]:
		_beam(b, Vector3(x, 0.31, 0.20), Vector3(x, 0.49, 0.17), 0.10, 0.038, IRON, &"winch")
	_commit(repair, b, "BrokenTimbers", mats)

static func _open(repair: Node3D, mats: Dictionary) -> void:
	var b := Batch.new()
	for i: int in BOARDS.size():
		var z: float = BOARDS[i]
		var w: float = 3.12 - 0.07 * (i % 3)
		var at := Vector3(0.07 if i % 2 else -0.03, BOARD_TOP - 0.048, z)
		var tint: Color = OAK.lerp(OAK_EDGE, 0.21 * (i % 3))
		_board(b, at, w, tint, 0.025 if i % 2 else -0.02)
		for grain: int in 3:
			var streak_z: float = z + 0.073 * (grain - 1)
			var start: float = -0.94 + 0.43 * grain + 0.14 * (i % 3)
			b.box(&"base", Vector3(start, BOARD_TOP + 0.0008, streak_z),
				Vector3(0.67 + 0.2 * (i % 2), 0.002, 0.011), tint.lightened(0.045))
		for x: float in [-1.26, 1.26]:
			_pin(b, Vector3(x + at.x, BOARD_TOP, z + 0.038), Vector3.UP)
	for x: float in [-1.48, 1.48]:
		for z: float in [-0.95, 0.95]:
			b.box(&"base", Vector3(x, BOARD_TOP + 0.002, z), Vector3(0.10, 0.004, 0.028), OAK.darkened(0.18))
	_commit(repair, b, "LaidPlanks", mats)

static func _ruts(repair: Node3D, mats: Dictionary) -> void:
	var b := Batch.new()
	for x: float in [-0.63, 0.63]:
		for z: float in BOARDS:
			b.box(&"base", Vector3(x + z * 0.038, BOARD_TOP + 0.004, z),
				Vector3(0.116, 0.004, 0.389), WOOD_RUT, 0.038)
		for side: float in [-1.0, 1.0]:
			for i: int in 3:
				var z: float = side * (1.44 + i * 0.30)
				b.box(&"base", Vector3(x + z * 0.038, 0.009 - 0.002 * i, z),
					Vector3(0.11 - 0.027 * i, 0.005, 0.287 - 0.036 * i), SOIL_RUT, 0.038)
	_commit(repair, b, "RescueWheelRuts", mats)

static func _board(b: Batch, at: Vector3, width: float, tint: Color, yaw: float) -> void:
	var corners := PackedVector3Array()
	for y: float in [0.048, -0.048]:
		var bevel: float = 0.031 if y > 0.0 else 0.0
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var x: float = corner.x * (width * 0.5 - bevel) - corner.y * 0.040
			corners.append(Vector3(x, y, corner.y * (0.211 - bevel * 0.40)).rotated(Vector3.UP, yaw) + at)
	b.prism(&"base", corners, tint)

static func _beam(b: Batch, from: Vector3, to: Vector3, width: float, depth: float, color: Color,
		bin: StringName = &"stone") -> void:
	var span: Vector3 = to - from
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, depth, span.length())
	var up: Vector3 = Vector3.RIGHT if absf(span.normalized().dot(Vector3.UP)) > 0.92 else Vector3.UP
	b.add(bin, mesh.surface_get_arrays(0), Transform3D(Basis.looking_at(span.normalized(), up), (from + to) * 0.5), color)

static func _pin(b: Batch, at: Vector3, normal: Vector3) -> void:
	var head := CylinderMesh.new()
	head.top_radius = 0.032
	head.bottom_radius = 0.041
	head.height = 0.017
	head.radial_segments = 6
	head.rings = 0
	var pose := Transform3D(Basis(Quaternion(Vector3.UP, normal)), at + normal * 0.005)
	b.add(&"winch", head.surface_get_arrays(0), pose, IRON)

static func _commit(repair: Node3D, b: Batch, label: String, mats: Dictionary) -> void:
	var group := Node3D.new()
	group.name = label
	repair.add_child(group)
	b.commit(group, mats)
