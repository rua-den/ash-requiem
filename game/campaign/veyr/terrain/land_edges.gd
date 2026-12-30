extends RefCounted
## Fractured bedrock and abandoned road equipment on the three dry Veyr decks.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const WORKS := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const SHALE := Color("4e4b48")
const GRAYWACKE := Color("77716a")
const SLAG := Color("514945")
const RUST := Color("78513c")
const TIMBER := Color("493729")
const IRON := Color("61544b")
const ROCK := &"base"
const HARDWARE := &"stone"
const CAST_IRON := &"winch"
const COURT_GEAR_CENTER := Vector3(-9.32, 11.56, -91.4)
const COURT_GEAR_RADIUS := 2.43


static func ashfield(parent: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 22731
	_shoulder(batch, Sections.FIELD, -1, [10.6, 5.8, 1.2, -4.5, -10.3], SHALE, rng)
	_shoulder(batch, Sections.FIELD, 1, [8.9, 4.9, 1.5, -5.0, -10.2], GRAYWACKE, rng)
	# The cart has shed a wheel, an axle and the boards behind it.
	var cart: Vector4 = Sections.sample(Sections.FIELD, -8.0)
	var axle := Vector3(cart.x + 4.8, cart.y, cart.z)
	var wagon := Transform3D(Basis(Vector3.UP, 0.27) * Basis(Vector3.FORWARD, -0.12), axle)
	_wagon(batch, wagon, rng)
	for i: int in 7:
		var z: float = axle.z + 0.65 + i * 0.56
		var row: Vector4 = Sections.sample(Sections.FIELD, z)
		var at := Vector3(row.x + rng.randf_range(3.22, 4.67), row.y + 0.040, z)
		batch.box(HARDWARE, at, Vector3(rng.randf_range(0.12, 0.23), 0.12, rng.randf_range(0.53, 1.2)),
			TIMBER.lerp(RUST, rng.randf_range(0.0, 0.42)), rng.randf_range(-1.90, 1.90))
	var hub := axle + Vector3(-0.17, 0.28, 2.06)
	var frame := Basis(Vector3.UP, -0.48) * Basis(Vector3.RIGHT, 1.22)
	_wheel(batch, Transform3D(frame, hub), 0.61, 0.11, rng)
	batch.limb(HARDWARE, hub - Vector3(0.14, 0.21, 0.72), hub + Vector3(0.36, 0.15, 0.59), 0.091, 0.071, TIMBER)
	var burnt_shoring: Vector3 = _edge(Sections.FIELD, 1.0, -5.3) + Vector3(0.08, -0.12, 0.0)
	_splintered_balk(batch, burnt_shoring, burnt_shoring + Vector3(-0.83, 0.46, 1.76), 0.15, rng)
	_splintered_balk(batch, burnt_shoring + Vector3(-0.18, 0.05, -0.71),
		burnt_shoring + Vector3(0.48, 1.01, 0.15), 0.19, rng)
	_commit(parent, "BrokenRoadShoulders", batch)


static func foundry(parent: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 71208
	_shoulder(batch, Sections.FORGE, -1, [8.4, 2.9, -2.2, -8.5, -13.6, -19.0, -23.0, -28.7, -34.0], SLAG, rng)
	_shoulder(batch, Sections.FORGE, 1, [9.1, 3.8, -1.3, -5.4, -12.8, -17.8, -22.4, -30.2, -36.2], SLAG, rng)
	for side: float in [-1.0, 1.0]:
		for z: float in [-8.8, -11.8, -16.6, -19.7, -23.5]:
			var row: Vector4 = Sections.sample(Sections.FORGE, z)
			var edge := Vector3(row.x + side * (row.w * 0.5 + 0.7), row.y, z)
			# Layered cheeks on the drop edge; these darken the cut behind the lighter coping.
			_slab(batch, edge + Vector3(side * 0.54, -1.76, 0.22), Vector3(1.94, 2.52, 2.08),
				SLAG.darkened(0.21), rng)
			_slab(batch, edge + Vector3(side * 0.61, -2.67, -0.15), Vector3(2.20, 1.65, 2.27),
				SHALE.darkened(0.14), rng)
			var seat: Vector3 = edge + Vector3(side * 0.07, 0.08, 0.0)
			batch.box(HARDWARE, seat, Vector3(0.48, 0.35, 0.58), IRON, rng.randf_range(-0.2, 0.2))
			batch.limb(HARDWARE, seat, seat + Vector3(side * 0.46, -0.83, -0.14), 0.123, 0.098, RUST, 4)
			if z < -9.0:
				var cheek: Vector3 = edge + Vector3(-side * 0.49, -0.075, -0.43)
				_slab(batch, cheek, Vector3(0.87, 0.32, 1.57), SLAG.lerp(RUST, 0.24), rng)
				batch.box(HARDWARE, edge + Vector3(-side * 0.29, -0.12, 0.13),
					Vector3(1.15, 0.19, 0.24), RUST.darkened(0.16), rng.randf_range(-0.24, 0.24))
	_commit(parent, "BrokenFoundryAprons", batch)


static func banner_court(parent: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4321
	_shoulder(batch, Sections.COURT, -1, [-85.9, -90.0, -94.5, -98.8, -103.4, -106.1], SHALE, rng)
	_shoulder(batch, Sections.COURT, 1, [-85.8, -89.2, -93.0, -97.4, -102.5, -105.2], GRAYWACKE, rng)
	# A crushed old coping runs into the embankment beyond the standards. Only
	# the broken near rim survives, with the dark side of each block exposed.
	for side: float in [-1.0, 1.0]:
		for z: float in [-90.7, -92.6, -94.7, -96.1, -98.0, -99.6, -101.8, -103.7]:
			var edge: Vector3 = _edge(Sections.COURT, side, z)
			var at: Vector3 = edge + Vector3(-side * 0.17, -0.06, rng.randf_range(-0.22, 0.16))
			var size := Vector3(rng.randf_range(0.75, 1.14), rng.randf_range(0.26, 0.52),
				rng.randf_range(1.05, 1.74))
			_slab(batch, at, size, SHALE.lerp(GRAYWACKE, rng.randf_range(0.20, 0.74)), rng)
			for chip: int in 5:
				var gutter: Vector3 = at + Vector3(-side * rng.randf_range(0.43, 0.95), 0.06,
					rng.randf_range(-0.71, 0.69))
				_slab(batch, gutter, Vector3(0.44, 0.19, 0.53) * rng.randf_range(0.44, 1.11),
					GRAYWACKE.darkened(rng.randf_range(0.09, 0.31)), rng)
	# Broken ashlar surfaces emerge where siege traffic scraped the clay away.
	for site: Vector2 in [Vector2(4.25, -99.2), Vector2(6.95, -96.8), Vector2(-5.83, -91.3),
			Vector2(4.13, -89.1), Vector2(-5.28, -97.75)]:
		for i: int in 9:
			var at := Vector3(site.x + rng.randf_range(-0.85, 0.79), 11.984,
				site.y + rng.randf_range(-1.58, 1.52))
			var scale: float = rng.randf_range(0.31, 1.13)
			_slab(batch, at, Vector3(0.86, 0.105, 1.08) * scale,
				SHALE.lerp(GRAYWACKE, rng.randf_range(0.29, 0.85)), rng)
	# The near barricade slopes away from the court, with a gap where the deck broke.
	for bay: Vector3 in [Vector3(1, -88.7, 4.2), Vector3(1, -96.6, 3.1), Vector3(-1, -93.4, 3.6)]:
		var near: Vector3 = _edge(Sections.COURT, bay.x, bay.y) + Vector3(bay.x * 0.86, -0.21, 0)
		var far: Vector3 = _edge(Sections.COURT, bay.x, bay.y - bay.z) + Vector3(bay.x * 0.89, -0.45, 0)
		for lift: float in [0.36, 0.79]:
			var a: Vector3 = near + Vector3(bay.x * lift * 0.34, lift, 0)
			var b: Vector3 = far + Vector3(bay.x * lift * 0.48, lift * 0.81, 0)
			batch.limb(HARDWARE, a, b, 0.14, 0.095, TIMBER, 4)
		for i: int in 5:
			var foot: Vector3 = near.lerp(far, (i + 0.12) / 4.45)
			var tip: Vector3 = foot + Vector3(bay.x * rng.randf_range(0.32, 0.74),
				rng.randf_range(0.86, 1.81), rng.randf_range(-0.28, 0.20))
			batch.limb(HARDWARE, foot, tip, 0.119, 0.067, TIMBER.lightened(rng.randf_range(0.0, 0.19)), 4)
			batch.limb(HARDWARE, tip, tip.lerp(foot, -0.12), 0.067, 0.008, TIMBER, 4)
			var brace: Vector3 = foot + Vector3(bay.x * 0.77, -0.24, 0.47)
			batch.limb(HARDWARE, foot.lerp(tip, 0.43), brace, 0.083, 0.065, IRON, 4)
	_commit(parent, "SplinteredCourtShoulder", batch)
	_court_wreckage(parent)


static func _court_wreckage(parent: Node3D) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 84921
	# The collapse buried the lower teeth in the clay. The tilted face looks inward.
	var face := Basis(Vector3.UP, 0.83) * Basis(Vector3.RIGHT, -0.19)
	var gear := Transform3D(face, COURT_GEAR_CENTER)
	_drive_gear(batch, gear, COURT_GEAR_RADIUS, 0.51, 16, rng)
	for i: int in 8:
		var spill: Vector3 = gear.origin + Vector3(rng.randf_range(-1.44, 1.04), 0.40,
			rng.randf_range(-2.12, 2.24))
		_slab(batch, spill, Vector3(0.81, rng.randf_range(0.18, 0.62), 0.96),
			SLAG.lerp(GRAYWACKE, rng.randf_range(0.0, 0.51)), rng)
	# The axle and dragged frame cross the margin in different directions.
	var axle: Vector3 = gear.origin + Vector3(0.57, 0.39, 1.15)
	batch.limb(CAST_IRON, gear.origin - face.z * 0.61, axle, 0.24, 0.22, IRON, 10)
	_splintered_balk(batch, Vector3(-10.81, 12.47, -89.8), Vector3(-8.12, 12.08, -90.2), 0.42, rng)
	_splintered_balk(batch, Vector3(-10.23, 12.28, -93.95), Vector3(-7.76, 12.02, -93.15), 0.31, rng)
	_splintered_balk(batch, Vector3(10.56, 12.51, -100.8), Vector3(8.34, 12.08, -97.55), 0.46, rng)
	_splintered_balk(batch, Vector3(10.82, 12.44, -99.94), Vector3(9.01, 12.03, -97.82), 0.36, rng)
	# A second gear broke loose and came to rest on its web near the near-side drop.
	var loose_gear := Transform3D(Basis(Vector3.UP, -0.45) * Basis(Vector3.RIGHT, -1.29),
		Vector3(8.93, 11.96, -92.9))
	_drive_gear(batch, loose_gear, 1.34, 0.23, 12, rng)
	_splintered_balk(batch, Vector3(9.69, 12.37, -91.9), Vector3(6.94, 12.05, -90.43), 0.25, rng)
	for i: int in 8:
		var start := Vector3(7.45 + rng.randf_range(0.0, 1.8), 12.04, -92.33 + rng.randf_range(-1.49, 2.63))
		var end: Vector3 = start + Vector3(rng.randf_range(-0.35, 0.48), 0.03, rng.randf_range(0.21, 0.94))
		_splintered_balk(batch, start, end, rng.randf_range(0.035, 0.091), rng)
	_commit(parent, "BuriedCourtMachinery", batch)


static func _drive_gear(batch: Batch, frame: Transform3D, radius: float, depth: float,
		teeth: int, rng: RandomNumberGenerator) -> void:
	var pitch: float = TAU / teeth
	for i: int in teeth:
		var angle: float = i * pitch
		var tarnish: Color = IRON.lerp(RUST, rng.randf_range(0.24, 0.87))
		_gear_segment(batch, frame, Vector2(radius * 0.71, radius), Vector2(angle, angle + pitch),
			depth, tarnish)
		_gear_segment(batch, frame.translated_local(Vector3(0, 0, depth * 0.51)),
			Vector2(radius * 0.83, radius * 0.985), Vector2(angle, angle + pitch),
			depth * 0.16, tarnish.lightened(0.24))
		_gear_segment(batch, frame, Vector2(radius * 0.94, radius * 1.19),
			Vector2(angle + pitch * 0.18, angle + pitch * 0.70), depth * 1.20, RUST.lightened(0.15))
		if i % 2 == 0:
			var spoke_angle: float = angle + pitch * 0.5
			_gear_segment(batch, frame, Vector2(radius * 0.19, radius * 0.75),
				Vector2(spoke_angle - 0.074, spoke_angle + 0.074), depth * 0.89, tarnish.darkened(0.13))
		_gear_segment(batch, frame, Vector2(radius * 0.12, radius * 0.30), Vector2(angle, angle + pitch),
			depth * 1.45, tarnish)


static func _gear_segment(batch: Batch, frame: Transform3D, radii: Vector2, arc: Vector2,
		depth: float, tint: Color) -> void:
	var corners := PackedVector3Array()
	for z: float in [depth * 0.5, -depth * 0.5]:
		for rim: Vector2 in [Vector2(radii.y, arc.x), Vector2(radii.y, arc.y),
				Vector2(radii.x, arc.y), Vector2(radii.x, arc.x)]:
			corners.append(frame * Vector3(cos(rim.y) * rim.x, sin(rim.y) * rim.x, z))
	batch.prism(CAST_IRON, corners, tint)


static func _splintered_balk(batch: Batch, start: Vector3, end: Vector3, width: float,
		rng: RandomNumberGenerator) -> void:
	var along: Vector3 = (end - start).normalized()
	var across: Vector3 = Vector3.UP.cross(along).normalized() * width
	var rise: Vector3 = along.cross(across) * 0.72
	var center: Vector3 = start.lerp(end, 0.50)
	var half: Vector3 = (end - start) * 0.50
	_balk_prism(batch, center, across, rise, half, TIMBER.lightened(0.16))
	for slat: int in 3:
		var side: float = (slat - 1.0) * 0.58
		var split: Vector3 = end - along * width * 0.30 + across * side
		var tip: Vector3 = end + along * width * rng.randf_range(0.36, 1.44) + across * side * 1.24
		tip += rise * rng.randf_range(-0.35, 0.73)
		batch.limb(HARDWARE, split, tip, width * 0.29, width * 0.042,
			TIMBER.lerp(Color("886b4e"), rng.randf_range(0.42, 0.82)), 4)
	if width > 0.17:
		var cuff: Vector3 = start.lerp(end, 0.30)
		_balk_prism(batch, cuff, across * 1.09, rise * 1.13, along * width * 0.26, IRON.lerp(RUST, 0.29))
		for side: float in [-0.59, 0.59]:
			batch.box(HARDWARE, cuff + rise * 1.23 + across * side, Vector3.ONE * width * 0.22,
				RUST.lightened(0.19), 0.27)


static func _balk_prism(batch: Batch, center: Vector3, across: Vector3, rise: Vector3,
		half: Vector3, tint: Color) -> void:
	var corners := PackedVector3Array()
	for y: float in [1.0, -1.0]:
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(center + rise * y + across * corner.x + half * corner.y)
	batch.prism(HARDWARE, corners, tint)


static func _edge(rows: Array[Vector4], side: float, z: float) -> Vector3:
	var row: Vector4 = Sections.sample(rows, z)
	return Vector3(row.x + side * row.w * 0.5, row.y, z)


static func _shoulder(batch: Batch, rows: Array[Vector4], side: float, breaks: Array[float],
		tint: Color, rng: RandomNumberGenerator) -> void:
	for z: float in breaks:
		var edge: Vector3 = _edge(rows, side, z)
		# Cantilevered faces project past the coping; the ledges inside are nearly flush.
		_slab(batch, edge + Vector3(side * 0.42, -0.43, 0.0), Vector3(1.59, 1.07, 2.20), tint, rng)
		_slab(batch, edge + Vector3(side * 0.93, -1.07, 0.63), Vector3(1.90, 1.34, 2.47),
			tint.darkened(0.15), rng)
		for i: int in 9:
			var chip_z: float = clampf(z + rng.randf_range(-1.36, 1.36), rows[-1].z, rows[0].z)
			var chip_edge: Vector3 = _edge(rows, side, chip_z)
			var distance: float = rng.randf_range(0.31, 1.29) * (0.37 + 0.60 * i / 8.0)
			var scale: float = rng.randf_range(0.54, 1.26) * (1.0 - i * 0.058)
			var chip := chip_edge + Vector3(-side * distance, -0.012, 0)
			var size := Vector3(0.75, 0.13, 0.93) * scale
			_slab(batch, chip, size, tint.lerp(GRAYWACKE, rng.randf_range(0.17, 0.61)), rng)


static func _slab(batch: Batch, at: Vector3, size: Vector3, tint: Color,
		rng: RandomNumberGenerator) -> void:
	# Three staggered profiles form a chipped cap over a fractured face.
	var rings := PackedVector3Array()
	var turn: float = rng.randf_range(0.0, TAU)
	for i: int in 6:
		var angle: float = turn + TAU * i / 6.0 + rng.randf_range(-0.16, 0.16)
		var radial := Vector3(cos(angle) * size.x, 0.0, sin(angle) * size.z) * rng.randf_range(0.41, 0.66)
		rings.append(at + radial * 0.78 + Vector3.UP * size.y * rng.randf_range(0.33, 0.49))
		rings.append(at + radial + Vector3.UP * size.y * rng.randf_range(-0.23, 0.18))
		rings.append(at + radial * rng.randf_range(0.72, 1.04) - Vector3.UP * size.y * 0.58)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var peak: Vector3 = at + Vector3(size.x * 0.06, size.y * 0.50, -size.z * 0.07)
	for i: int in 6:
		var j: int = ((i + 1) % 6) * 3
		var k: int = i * 3
		_triangle(vertices, normals, peak, rings[j], rings[k])
		for course: int in 2:
			_triangle(vertices, normals, rings[k + course], rings[j + course], rings[j + course + 1])
			_triangle(vertices, normals, rings[k + course], rings[j + course + 1], rings[k + course + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	batch.add(ROCK, arrays, Transform3D.IDENTITY, tint.lerp(tint.darkened(0.22), rng.randf()))


static func _triangle(vertices: PackedVector3Array, normals: PackedVector3Array,
		a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	vertices.append_array(PackedVector3Array([a, c, b]))
	normals.append_array(PackedVector3Array([normal, normal, normal]))


static func _wagon(batch: Batch, frame: Transform3D, rng: RandomNumberGenerator) -> void:
	for i: int in 6:
		var x: float = -0.83 + i * 0.33
		var back: float = rng.randf_range(0.53, 1.08)
		var tint: Color = TIMBER.lightened(rng.randf_range(0.05, 0.31))
		batch.limb(HARDWARE, frame * Vector3(x, 0.35, -0.97), frame * Vector3(x, 0.40, back),
			0.145, 0.11, tint, 4)
	# The iron banding picks up edge wear at the joints and beneath the hung wheel.
	batch.limb(CAST_IRON, frame * Vector3(-1.21, 0.49, 0.26), frame * Vector3(1.16, 0.49, 0.26),
		0.092, 0.086, IRON.darkened(0.20), 8)
	for side: float in [-1.0, 1.0]:
		var reach: float = 0.34 if side < 0.0 else 0.87
		for height: float in [0.49, 0.76, 1.01]:
			var a: Vector3 = frame * Vector3(side * 0.98, height, -1.02)
			var b: Vector3 = frame * Vector3(side * 0.95, height - (height - 0.48) * 0.23, reach)
			batch.limb(HARDWARE, a, b, 0.097, 0.078, TIMBER.lightened(height * 0.19), 4)
		for z: float in [-0.91, 0.31]:
			batch.limb(HARDWARE, frame * Vector3(side * 1.01, 0.30, z),
				frame * Vector3(side * 0.99, 1.10, z + 0.11), 0.087, 0.072, TIMBER, 4)
			for y: float in [0.53, 0.88]:
				var joint: Vector3 = frame * Vector3(side * 1.05, y, z + 0.07)
				var stud: Vector3 = joint + frame.basis.x * side * 0.11
				batch.limb(CAST_IRON, joint, stud, 0.045, 0.036, IRON.lightened(0.26), 6)
		var brace: Vector3 = frame * Vector3(side * 0.65, 0.31, -0.91)
		var shaft: Vector3 = frame * Vector3(side * 0.54, 0.13, -1.71)
		batch.limb(HARDWARE, brace, shaft, 0.110, 0.065, TIMBER, 4)
	var wheel_frame := frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.99, 0.53, 0.26))
	_wheel(batch, wheel_frame, 0.53, 0.086, rng)


static func _wheel(batch: Batch, frame: Transform3D, radius: float, throat: float,
		rng: RandomNumberGenerator) -> void:
	var hub: Vector3 = frame.origin
	batch.limb(HARDWARE, frame * Vector3(0, 0, -0.16), frame * Vector3(0, 0, 0.14), 0.12, 0.10, IRON)
	for i: int in 12:
		if i in [3, 4]:
			continue
		var angle: float = TAU * i / 12.0
		var finish: float = angle + TAU / 12.0
		var a: Vector3 = frame * Vector3(cos(angle) * radius, sin(angle) * radius, 0)
		var b: Vector3 = frame * Vector3(cos(finish) * radius, sin(finish) * radius, 0)
		batch.limb(HARDWARE, a, b, throat, throat * 0.92, TIMBER.lightened(rng.randf_range(0.0, 0.23)), 4)
		batch.limb(CAST_IRON, a + frame.basis.z * 0.09, b + frame.basis.z * 0.09,
			0.043, 0.039, IRON.lightened(0.18), 4)
		if i % 2 == 0:
			batch.limb(HARDWARE, hub, a, 0.045, 0.062, TIMBER, 4)


static func _commit(parent: Node3D, label: String, batch: Batch) -> void:
	var group := Node3D.new()
	group.name = label
	parent.add_child(group)
	var mineral := ShaderMaterial.new()
	mineral.shader = WORKS
	mineral.set_shader_parameter("oxide", 0.19)
	var timber := ShaderMaterial.new()
	timber.shader = WORKS
	timber.set_shader_parameter("oxide", 0.26)
	timber.set_shader_parameter("timber", 0.67)
	var iron := ShaderMaterial.new()
	iron.shader = WORKS
	iron.set_shader_parameter("oxide", 0.78)
	batch.commit(group, {ROCK: mineral, HARDWARE: timber, CAST_IRON: iron})
