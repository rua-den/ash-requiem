extends RefCounted
## Continuous exposed bedrock around the existing reservoir mesh. The wet
## edge tucks under water and rises outside the traversable decks.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const DISTANCES: Array[float] = [-2.4, -0.85, 1.25, 3.9, 8.2, 17.0, 34.0]
const HEIGHTS: Array[float] = [-0.37, 0.05, 0.28, 0.53, 0.40, -0.34, -2.9]
const STRATA: Array[Color] = [
	Color("354848"), Color("46594f"), Color("545d51"),
	Color("424a43"), Color("4a514b"), Color("3c4744"),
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
	var shade := StandardMaterial3D.new()
	shade.vertex_color_use_as_albedo = true
	shade.vertex_color_is_srgb = true
	shade.albedo_color = Color("89918f")
	shade.roughness = 0.96
	shade.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	var bank := MeshInstance3D.new()
	bank.name = "AqueductFarBanks"
	bank.mesh = surface.commit()
	bank.material_override = shade
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bank)
	_outcrops(bank, basin, rng, shade)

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
		var count: int = 8 if edge % 2 == 0 else 13
		for i: int in count:
			var t: float = float(i) / count
			var point: Vector2 = corners[edge].lerp(corners[(edge + 1) % corners.size()], t)
			var wobble: float = sin(t * PI) * rng.randf_range(-0.77, 0.63)
			point += outward[edge] * wobble
			var height: float = HEIGHTS[layer] + rng.randf_range(-0.15, 0.15)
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

static func _outcrops(bank: Node3D, basin: AABB, rng: RandomNumberGenerator, shade: Material) -> void:
	var batch := Batch.new()
	# Broken shale on the far bank, spaced out so the aqueduct arches remain
	# the foreground landmarks. Keep the reservoir's north and south mouths open.
	for offset: Vector2 in [Vector2(-5.3, 7.7), Vector2(-3.1, 15.2), Vector2(-7.9, 25.8),
			Vector2(-4.2, 33.5), Vector2(-7.2, 48.4), Vector2(-3.5, 54.0)]:
		var at := Vector3(basin.position.x + offset.x, basin.end.y + 0.35, basin.position.z + offset.y)
		var size := Vector3(rng.randf_range(1.2, 2.4), rng.randf_range(0.52, 1.06), rng.randf_range(1.5, 2.9))
		batch.clump(&"base", at, size, Color("49554f"), rng)
		batch.clump(&"base", at + Vector3(0.6, -0.19, 1.5), size * 0.60, Color("526055"), rng)
	batch.commit(bank, {&"base": shade})
