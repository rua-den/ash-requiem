extends RefCounted
## The springing and culvert faces look east from the inaccessible water bank.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const MATERIAL := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const STONE := Color("414b48")
const DRESSED := Color("595751")
const FOOTING := Color("363f3d")
const RECESS := Color("303b3b")
const OXIDE := Color("765540")
const VERDIGRIS := Color("46625a")
const ARCH_SILT := Color("47564a")
const ARCH_STONES := 11

static func dress(parent: Node3D) -> void:
	var bank := Node3D.new()
	bank.name = "AqueductWaterworks"
	parent.add_child(bank)
	_intake(bank)
	_retaining_gallery(bank)
	_tailrace(bank)

static func _intake(bank: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 891
	_footing(batch, rng, 0.0, 9.2)
	_arch(batch, rng, -2.21, 1.53, 2.08, Vector2i(0, 11))
	_arch(batch, rng, 1.80, 1.66, 2.17, Vector2i(0, 7))
	_buttress(batch, rng, -4.20, 4)
	_buttress(batch, rng, -0.16, 5)
	_buttress(batch, rng, 4.05, 3)
	_spandrel(batch, rng, -2.21, 1.53, 2.08)
	_header(batch, rng, -2.2, 3.8, 4.34)
	_drain(batch, -2.17, 3.01)
	_rubble(batch, rng, 3.2)
	_finish(bank, batch, "IntakeArcade", Vector3(-24.8, -4.38, -44.0))

static func _retaining_gallery(bank: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1939
	_footing(batch, rng, -0.14, 8.8)
	_arch(batch, rng, -0.49, 1.74, 2.16, Vector2i(0, 11))
	_buttress(batch, rng, -3.55, 3)
	_buttress(batch, rng, 2.05, 5)
	_spandrel(batch, rng, -0.49, 1.74, 2.16)
	_header(batch, rng, -0.77, 4.50, 4.52)
	_drain(batch, -0.62, 3.08)
	for i: int in 4:
		_block(batch, rng, Vector3(-0.32 + i * 0.13, 1.66 + i * 0.32, 3.12 - i * 0.09),
			Vector3(1.80 - i * 0.26, 0.31, 2.20 - i * 0.48), FOOTING, -0.12)
	_rubble(batch, rng, 2.95)
	_finish(bank, batch, "RetainingGallery", Vector3(-26.2, -4.28, -53.0))

static func _tailrace(bank: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1129
	_footing(batch, rng, 0.22, 7.7)
	_arch(batch, rng, 1.36, 1.02, 1.99, Vector2i(0, 11))
	_arch(batch, rng, -1.64, 1.38, 2.14, Vector2i(4, 11))
	_buttress(batch, rng, -3.28, 3)
	_buttress(batch, rng, -0.17, 4)
	_buttress(batch, rng, 3.12, 2)
	_drain(batch, 1.36, 2.84)
	_rubble(batch, rng, -2.74)
	_finish(bank, batch, "SluiceTailrace", Vector3(-27.5, -4.45, -77.0))

static func _footing(batch: Batch, rng: RandomNumberGenerator, z: float, length: float) -> void:
	for course: int in 3:
		var span: float = length - course * 0.34
		var segments: int = 7 - course % 2
		for i: int in segments:
			var seam: float = span / segments
			var at := Vector3(-0.52 - course * 0.22, 0.30 + course * 0.47, z + (i + 0.5) * seam - span * 0.5)
			_block(batch, rng, at, Vector3(3.0 - course * 0.32, 0.46, seam - 0.045), FOOTING)
	# Mineral-stained cap stones straddle the reservoir surface.
	var cap_size: float = (length - 0.54) / 6.0
	for i: int in 6:
		_block(batch, rng, Vector3(-0.57, 1.63 + rng.randf_range(-0.07, 0.10), z + (i - 2.5) * cap_size),
			Vector3(2.82, 0.45, cap_size - 0.037), ARCH_SILT)

static func _arch(batch: Batch, rng: RandomNumberGenerator, z: float, radius: float, spring: float, stones: Vector2i) -> void:
	# The back wall is set behind the voussoirs, with shallow stone courses
	# visible through the opening. Missing crown stones expose the broken lip.
	for i: int in 5:
		var height: float = 1.40 + float(i) * 0.43
		var width: float = radius * (2.0 if height < spring else 1.65 - float(i - 2) * 0.31)
		_block(batch, rng, Vector3(-1.14, height, z), Vector3(0.36, 0.415, width), RECESS)
	for side: int in [-1, 1]:
		for course: int in 3:
			var y: float = lerpf(1.17, spring, (course + 0.5) / 3.0)
			_block(batch, rng, Vector3(0.08, y, z + side * (radius + 0.26)),
				Vector3(1.42, (spring - 1.17) / 3.0 - 0.022, 0.55), STONE)
		_block(batch, rng, Vector3(0.20, spring, z + side * (radius + 0.24)),
			Vector3(1.66, 0.18, 0.64), DRESSED)
	for i: int in range(stones.x, stones.y):
		var start: float = PI * i / ARCH_STONES + 0.007
		var end: float = PI * (i + 1) / ARCH_STONES - 0.007
		var outer: float = radius + (0.49 if i == 5 else 0.36) + rng.randf_range(-0.05, 0.055)
		_voussoir(batch, z, spring, start, end, radius, outer, 0.82 if i == 5 else 0.66,
			_tint(DRESSED if i == 5 else STONE, rng))

static func _voussoir(batch: Batch, z: float, spring: float, start: float, end: float,
		inner: float, outer: float, front: float, color: Color) -> void:
	var corners := PackedVector3Array()
	for x: float in [front, -0.93]:
		corners.append(_arc_point(x, z, spring, outer, start))
		corners.append(_arc_point(x, z, spring, inner, start))
		corners.append(_arc_point(x, z, spring, inner, end))
		corners.append(_arc_point(x, z, spring, outer, end))
	batch.prism(&"stone", corners, color)

static func _arc_point(x: float, z: float, spring: float, radius: float, angle: float) -> Vector3:
	return Vector3(x, spring + sin(angle) * radius, z + cos(angle) * radius)

static func _buttress(batch: Batch, rng: RandomNumberGenerator, z: float, courses: int) -> void:
	for i: int in courses:
		var depth: float = 2.28 - i * 0.21
		_block(batch, rng, Vector3(0.28 - i * 0.11, 1.40 + i * 0.52, z + 0.026 * i),
			Vector3(depth, 0.49, 0.98 - i * 0.075), FOOTING if i == 0 else STONE)
	_block(batch, rng, Vector3(-0.17, 1.4 + courses * 0.52, z + 0.10),
		Vector3(1.57, 0.36, 0.82), DRESSED, 0.065)

static func _spandrel(batch: Batch, rng: RandomNumberGenerator, z: float, radius: float, spring: float) -> void:
	var wall_top: float = spring + radius + 0.49
	for row: int in 4:
		var y: float = wall_top - (row + 0.34) * 0.29
		for i: int in 8:
			var offset: float = (i - 3.5 + 0.47 * (row % 2)) * 0.49
			if offset * offset + (y - spring - 0.13) ** 2 <= (radius + 0.05) ** 2:
				continue
			_block(batch, rng, Vector3(-0.42, y, z + offset), Vector3(1.40, 0.275, 0.47), STONE)

static func _header(batch: Batch, rng: RandomNumberGenerator, z: float, span: float, y: float) -> void:
	for i: int in 4:
		var length: float = span / 4.0
		_block(batch, rng, Vector3(-0.40 + i * 0.039, y + rng.randf_range(-0.06, 0.09), z + length * (i - 1.5)),
			Vector3(1.85, 0.27, length - 0.04), DRESSED, rng.randf_range(-0.05, 0.05))

static func _drain(batch: Batch, z: float, y: float) -> void:
	var center := Vector3(-0.20, y, z)
	var brass := Color("aa7950")
	# The end of the culvert is hollow. The backplate closes the throat behind the spill.
	batch.limb(&"winch", center + Vector3.LEFT * 0.95, center + Vector3.RIGHT * 0.40, 0.78, 0.73, OXIDE, 14)
	batch.box(&"stone", center + Vector3(0.41, -0.83, 0), Vector3(2.16, 0.22, 1.39), FOOTING)
	_pipe_ring(batch, center, 0.36, 1.84, 0.60, 0.75, OXIDE)
	_pipe_ring(batch, center, 1.66, 1.90, 0.58, 0.86, brass)
	_pipe_ring(batch, center, 1.88, 1.96, 0.57, 0.77, OXIDE.darkened(0.21))
	for collar: float in [0.34, 0.99]:
		_pipe_ring(batch, center, collar - 0.08, collar + 0.08, 0.72, 0.82, OXIDE.lerp(brass, 0.31))
	for i: int in 7:
		var angle: float = TAU * i / 7.0
		var bolt := center + Vector3(1.961, cos(angle) * 0.715, sin(angle) * 0.715)
		batch.box(&"winch", bolt, Vector3(0.073, 0.113, 0.113), brass.lightened(0.14))

static func _pipe_ring(batch: Batch, center: Vector3, back: float, front: float,
		inner: float, outer: float, color: Color) -> void:
	for i: int in 14:
		var a: float = TAU * i / 14.0
		var b: float = TAU * (i + 1) / 14.0
		var corners := PackedVector3Array()
		for depth: float in [front, back]:
			for rim: Vector2 in [Vector2(outer, a), Vector2(outer, b), Vector2(inner, b), Vector2(inner, a)]:
				corners.append(center + Vector3(depth, cos(rim.y) * rim.x, sin(rim.y) * rim.x))
		batch.prism(&"winch", corners, color.darkened(0.18 + 0.13 * sin(a * 4.0)))

static func _rubble(batch: Batch, rng: RandomNumberGenerator, z: float) -> void:
	for i: int in 7:
		var at := Vector3(rng.randf_range(-0.66, 1.28), rng.randf_range(1.49, 1.76), z + rng.randf_range(-1.24, 1.46))
		var size := Vector3(rng.randf_range(0.38, 0.79), rng.randf_range(0.2, 0.39), rng.randf_range(0.32, 0.67))
		_block(batch, rng, at, size, FOOTING, rng.randf_range(-0.58, 0.52))

static func _block(batch: Batch, rng: RandomNumberGenerator, at: Vector3, size: Vector3, color: Color,
		yaw: float = 0.0) -> void:
	var half: Vector3 = size * 0.5
	var corners := PackedVector3Array()
	# Tapered faces catch light along the worn stone edges.
	for side: float in [1.0, -1.0]:
		var taper: float = 0.86 if side > 0.0 else 1.0
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(Vector3(corner.x * half.x * taper, side * half.y, corner.y * half.z * taper)
				.rotated(Vector3.UP, yaw) + at)
	batch.prism(&"stone", corners, _tint(color, rng))

static func _tint(color: Color, rng: RandomNumberGenerator) -> Color:
	return color.lerp(Color("a69a81"), rng.randf_range(0.0, 0.17)).darkened(rng.randf_range(0.0, 0.11))

static func _finish(bank: Node3D, batch: Batch, label: String, at: Vector3) -> void:
	var group := Node3D.new()
	group.name = label
	group.position = at
	bank.add_child(group)
	var stone := ShaderMaterial.new()
	stone.shader = MATERIAL
	stone.set_shader_parameter("damp", 0.88)
	var metal := stone.duplicate() as ShaderMaterial
	metal.set_shader_parameter("oxide", 0.47)
	batch.commit(group, {&"stone": stone, &"winch": metal})


static func cover(parent: Node3D, label: String, at: Vector3, height_scale := 1.0) -> Node3D:
	var body: StaticBody3D = parent.get_node(label)
	(body.get_child(0) as MeshInstance3D).hide()
	return pier(parent, label + "Basalt", at, Vector3(1, height_scale, 1), label == "A4Cover")


static func pier(parent: Node3D, label: String, at: Vector3, size: Vector3, ghostable: bool = false) -> Node3D:
	var remnant := Node3D.new()
	remnant.name = label
	remnant.position = at
	remnant.scale = size
	parent.add_child(remnant)
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2319 + label.hash()
	var bed := Color("30383e")
	var stone := Color("49565d")
	var oxides := Color("806347")
	_cover_stratum(batch, rng, Vector3(0, 0.18, 0), Vector3(1.40, 0.44, 1.38), bed, -0.10)
	# Broad broken courses and a slumped warm cap mark the cover against the wet road.
	_cover_stratum(batch, rng, Vector3(-0.11, 0.54, 0.02), Vector3(1.33, 0.44, 1.24), stone, 0.12)
	_cover_stratum(batch, rng, Vector3(0.04, 0.93, 0.01), Vector3(1.36, 0.39, 1.18), stone.darkened(0.24), 0.24)
	_cover_stratum(batch, rng, Vector3(0.04, 1.26, -0.02), Vector3(1.13, 0.44, 1.08), stone, 0.10)
	_cover_stratum(batch, rng, Vector3(-0.16, 1.63, 0.03), Vector3(0.86, 0.43, 1.03), stone.lerp(oxides, 0.33), 0.41)
	_cover_stratum(batch, rng, Vector3(-0.10, 1.96, -0.11), Vector3(0.77, 0.46, 0.74), stone.lerp(oxides, 0.47), 0.37)
	_cover_stratum(batch, rng, Vector3(0.24, 1.60, 0.29), Vector3(0.57, 0.27, 0.49), oxides, -0.14)
	for i: int in 9:
		var angle: float = TAU * i / 9.0
		var skid := Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(0.57, 0.79)
		batch.clump(&"stone", skid + Vector3.UP * 0.02, Vector3(0.21, 0.09, 0.18), stone, rng)
	# A4 needs a ghostable material when it passes in front of the player.
	var material: Material
	if ghostable:
		var fade_stone := StandardMaterial3D.new()
		fade_stone.vertex_color_use_as_albedo = true
		fade_stone.vertex_color_is_srgb = true
		fade_stone.roughness = 0.94
		material = fade_stone
	else:
		var damp_stone := ShaderMaterial.new()
		damp_stone.shader = MATERIAL
		damp_stone.set_shader_parameter("damp", 0.53)
		material = damp_stone
	batch.commit(remnant, {&"stone": material})
	return remnant


static func _cover_stratum(batch: Batch, rng: RandomNumberGenerator, at: Vector3, size: Vector3,
		tint: Color, yaw: float) -> void:
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	var centre := PackedVector3Array()
	for index: int in 8:
		var angle: float = TAU * (index + 0.5) / 8.0
		var point := Vector3(cos(angle), 0, sin(angle)) * size * rng.randf_range(0.44, 0.66)
		point = point.rotated(Vector3.UP, yaw)
		point.y = (point.x * 0.12 + point.z * -0.08) + rng.randf_range(-0.045, 0.045)
		upper.append(at + point * 0.74 + Vector3.UP * size.y * 0.53)
		centre.append(at + point + Vector3.UP * size.y * 0.22)
		lower.append(at + point * 0.88 - Vector3.UP * size.y * 0.48)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var top: Vector3 = at + Vector3.UP * size.y * 0.49
	for index: int in 8:
		var next: int = (index + 1) % 8
		_cover_face(vertices, normals, top, upper[index], upper[next])
		_cover_face(vertices, normals, upper[index], centre[index], centre[next])
		_cover_face(vertices, normals, upper[index], centre[next], upper[next])
		_cover_face(vertices, normals, centre[index], lower[index], lower[next])
		_cover_face(vertices, normals, centre[index], lower[next], centre[next])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	batch.add(&"stone", arrays, Transform3D.IDENTITY, tint)


static func _cover_face(vertices: PackedVector3Array, normals: PackedVector3Array,
		a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	vertices.append_array(PackedVector3Array([a, b, c]))
	normals.append_array(PackedVector3Array([normal, normal, normal]))
