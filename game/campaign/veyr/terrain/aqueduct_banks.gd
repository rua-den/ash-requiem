extends RefCounted
## Continuous exposed bedrock around the existing reservoir mesh. The wet
## edge tucks under water and rises outside the traversable decks.
const MATERIAL := preload("res://game/campaign/veyr/terrain/aqueduct_bank.gdshader")
const GROUND_SHEET := preload("res://game/campaign/surfaces/ground_sheet.png")
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const DISTANCES: Array[float] = [-4.2, -2.4, -1.3, 0.7, 4.8, 11.6, 34.0]
const HEIGHTS: Array[float] = [-0.54, -0.10, 0.01, 0.52, 0.53, 0.48, -2.9]
const STRATA: Array[Color] = [
	Color("354042"), Color("40474b"), Color("514d4e"),
	Color("44464c"), Color("4c4d50"), Color("3c4147"),
]

static func dress(parent: Node3D, water: MeshInstance3D) -> void:
	var basin: AABB = water.transform * water.get_aabb()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12037
	var rims: Array[PackedVector3Array] = []
	for layer: int in DISTANCES.size():
		rims.append(_rim(basin, layer, rng))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: int in STRATA.size():
		for i: int in rims[layer].size():
			var next: int = (i + 1) % rims[layer].size()
			var tint: Color = STRATA[layer].lerp(Color("6a655a"), rng.randf_range(0.0, 0.15))
			_face(surface, rims[layer][i], rims[layer][next], rims[layer + 1][i], tint)
			_face(surface, rims[layer][next], rims[layer + 1][next], rims[layer + 1][i], tint.darkened(0.025))
	var shade: ShaderMaterial = _material()
	var bank := MeshInstance3D.new()
	bank.name = "AqueductFarBanks"
	bank.mesh = surface.commit()
	bank.material_override = shade
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bank)
	_cliffs(bank, basin.end.y, rng, shade)

static func _rim(basin: AABB, layer: int, rng: RandomNumberGenerator) -> PackedVector3Array:
	var distance: float = DISTANCES[layer]
	var corners: Array[Vector2] = [
		Vector2(basin.position.x - distance, basin.position.z - distance),
		Vector2(basin.end.x + distance, basin.position.z - distance),
		Vector2(basin.end.x + distance, basin.end.z + distance),
		Vector2(basin.position.x - distance, basin.end.z + distance),
	]
	var outward: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	var points := PackedVector3Array()
	for edge: int in corners.size():
		var count: int = 24
		for i: int in count:
			var t: float = float(i) / count
			var point: Vector2 = corners[edge].lerp(corners[(edge + 1) % corners.size()], t)
			var broken_edge: float = sin(t * TAU * 2.4 + edge * 1.5) * 1.88 + sin(t * TAU * 6.3) * 0.74
			var wobble: float = sin(t * PI) * (broken_edge + rng.randf_range(-0.63, 0.56))
			point += outward[edge] * wobble
			var height: float = HEIGHTS[layer] + rng.randf_range(-0.14, 0.14)
			points.append(Vector3(point.x, basin.end.y + height, point.y))
	return points

static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	var front: bool = normal.y >= 0.0
	surface.set_color(tint)
	surface.set_normal(normal if front else -normal)
	surface.add_vertex(a)
	surface.add_vertex(b if front else c)
	surface.add_vertex(c if front else b)

static func _cliffs(bank: Node3D, waterline: float, rng: RandomNumberGenerator, shade: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# High basalt behind the bronze outlets and lower, ragged bars in the race.
	for site: Vector4 in [
		Vector4(-31.8, -43.0, 3.0, 5.4), Vector4(-30.8, -46.0, 3.3, 3.8),
		Vector4(-34.4, -50.0, 4.4, 5.6), Vector4(-31.8, -53.5, 3.6, 4.3),
		Vector4(-30.4, -49.6, 1.94, 1.65), Vector4(-29.2, -55.7, 1.66, 2.41),
		Vector4(-33.6, -59.0, 3.7, 4.3), Vector4(-31.7, -63.9, 4.7, 5.7),
		Vector4(-33.4, -68.8, 6.4, 6.1), Vector4(-33.5, -74.3, 5.3, 6.2),
		Vector4(-33.3, -79.1, 4.7, 4.8), Vector4(-34.7, -85.4, 4.3, 6.0),
		Vector4(-8.1, -48.8, 0.46, 1.25), Vector4(-8.6, -52.2, 0.81, 1.53),
		Vector4(-9.3, -54.1, 1.08, 1.42), Vector4(-8.6, -56.5, 0.48, 1.21),
		Vector4(-10.5, -48.2, 0.51, 1.5), Vector4(-10.7, -46.7, 0.42, 1.32),
		Vector4(-11.2, -56.4, 0.64, 0.91),
		Vector4(-8.0, -67.8, 0.78, 1.45), Vector4(-7.2, -70.1, 0.62, 1.17),
		Vector4(-5.7, -81.8, 0.45, 1.83),
		Vector4(5.5, -61.6, 2.97, 2.25), Vector4(6.9, -63.9, 3.82, 2.36),
		Vector4(7.4, -84, 3.53, 3.20), Vector4(7.7, -87.5, 2.24, 2.16),
		Vector4(25.7, -64.6, 0.96, 2.32), Vector4(27.6, -67.5, 1.81, 2.12),
		Vector4(25.3, -76.4, 0.56, 1.57), Vector4(24.5, -78.3, 1.18, 1.51),
	]:
		var at := Vector3(site.x, waterline, site.y)
		var breadth: float = site.w * 0.70
		_crag(surface, rng, at, Vector3(breadth, site.z, site.w))
		var shelf: Vector3 = at + Vector3(breadth * 0.52, 0, site.w * 0.23)
		_crag(surface, rng, shelf, Vector3(breadth * 0.85, site.z * 0.37, site.w * 0.86))
		for i: int in 4:
			var offset := Vector3(rng.randf_range(-1.03, 1.55) * breadth, 0,
				rng.randf_range(-1.4, 1.35) * site.w)
			var span: float = rng.randf_range(0.17, 0.42) * maxf(breadth, 0.7)
			_crag(surface, rng, at + offset, Vector3(span, rng.randf_range(0.11, 0.48) + minf(site.z, 3.0) * 0.17, span * 1.31))
	_rock_mesh(bank, "BrokenBasaltShelves", surface, shade)


static func weir_ravine(parent: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12976
	for side: float in [-1.0, 1.0]:
		for index: int in 19:
			# Leave the break beneath the repair unbridged. The cliff terminates
			# one course below the deck, with a wide slumped base in the pool.
			var z: float = -60.8 - index * 1.24 + rng.randf_range(-0.31, 0.31)
			if z > -74.35 and z < -70.83:
				continue
			var lip: Vector4 = Sections.sample(Sections.WEIR, z)
			var edge: float = lip.x + side * (lip.w * 0.5 - rng.randf_range(0.59, 1.04))
			var at := Vector3(edge, -2.89, z)
			var span: float = rng.randf_range(0.65, 1.20)
			var height: float = lip.y + 1.58 + rng.randf_range(-0.6, 0.17)
			_crag(surface, rng, at, Vector3(span, height, rng.randf_range(0.59, 1.20)))
			var foot: Vector3 = at + Vector3(side * rng.randf_range(0.50, 1.55), 0, rng.randf_range(-0.69, 0.78))
			_crag(surface, rng, foot, Vector3(span, height * rng.randf_range(0.16, 0.31), span * 1.17))
	# Fragments of the opposite escarpment remain below the narrow shortcut.
	for site: Vector4 in [
		Vector4(3.8, -65, 3.2, 2.0), Vector4(4.8, -67.5, 4.3, 1.8),
		Vector4(3.6, -69.5, 4.7, 1.15), Vector4(5.7, -70.2, 3.3, 1.6),
		Vector4(5.2, -72.9, 2.5, 1.38), Vector4(4.0, -75.0, 4.0, 1.53),
		Vector4(4.8, -77.1, 3.9, 1.73), Vector4(3.4, -79.6, 4.2, 2.2),
	]:
		var at := Vector3(site.x, -2.89, site.y)
		_crag(surface, rng, at, Vector3(site.w * 0.74, site.z, site.w))
		_crag(surface, rng, at + Vector3(0.64, 0, 1.01), Vector3(site.w * 0.63, site.z * 0.42, site.w))
	_rock_mesh(parent, "WeirFracturedCliffs", surface, _material())


static func _material() -> ShaderMaterial:
	var shade := ShaderMaterial.new()
	shade.shader = MATERIAL
	shade.set_shader_parameter("ground_sheet", GROUND_SHEET)
	return shade


static func _rock_mesh(parent: Node3D, label: String, surface: SurfaceTool, shade: Material) -> void:
	var rocks := MeshInstance3D.new()
	rocks.name = label
	rocks.mesh = surface.commit()
	rocks.material_override = shade
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rocks)


static func _crag(surface: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, size: Vector3) -> void:
	var rims: Array[PackedVector3Array] = []
	var offsets := PackedVector3Array()
	var turn: float = rng.randf_range(0.0, TAU)
	for i: int in 7:
		var angle: float = turn + TAU * i / 7.0 + rng.randf_range(-0.16, 0.16)
		offsets.append(Vector3(cos(angle) * size.x, rng.randf_range(-0.36, 0.30) * minf(size.y, 2.8), sin(angle) * size.z))
	# A broad toe, near-vertical wet faces and several slipped ledges taper into the crown.
	for level: Vector3 in [Vector3(-0.24, 1.31, 0.10), Vector3(0.17, 1.32, 0.05),
			Vector3(0.26, 1.05, -0.04), Vector3(0.64, 0.98, -0.09),
			Vector3(0.71, 0.74, -0.08), Vector3(0.96, 0.69, -0.20)]:
		var rim := PackedVector3Array()
		for point: Vector3 in offsets:
			var wobble: float = rng.randf_range(0.86, 1.13)
			rim.append(at + Vector3(point.x * level.y * wobble + size.x * level.z,
				level.x * size.y + point.y * (0.42 + level.x * 0.38), point.z * level.y * wobble))
		rims.append(rim)
	var pigment: Color = Color("292e37").lerp(Color("615954"), rng.randf_range(0.18, 0.76))
	for i: int in offsets.size():
		var next: int = (i + 1) % offsets.size()
		var outward := Vector3(offsets[i].x + offsets[next].x, 0, offsets[i].z + offsets[next].z)
		var tint: Color = pigment.lerp(Color("747170"), rng.randf_range(0.02, 0.29))
		for level: int in range(1, rims.size()):
			var upper: PackedVector3Array = rims[level]
			var lower: PackedVector3Array = rims[level - 1]
			var rock: Color = tint.darkened(0.22 if level % 2 == 1 else 0.04)
			_wall_face(surface, lower[i], lower[next], upper[i], outward, rock)
			_wall_face(surface, upper[i], lower[next], upper[next], outward, rock)
		var cap: PackedVector3Array = rims.back()
		_face(surface, cap[i], cap[next], at + Vector3(-size.x * 0.11, size.y, 0), tint.lightened(0.13))


static func _wall_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, tint: Color) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	var front: bool = normal.dot(outward) >= 0.0
	surface.set_normal(normal if front else -normal)
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b if front else c)
	surface.add_vertex(c if front else b)
