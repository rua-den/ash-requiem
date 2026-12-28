
extends RefCounted
## The roof terraces are visible across the court's drop and have no physics objects.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Masonry := preload("res://game/campaign/throne/art/quarter_masonry.gdshader")
const STONE := Color("827781")
const CORNICE := Color("a89a87")
const INDIGO := Color("515d70")
const SLATE := Color("5d5869")
const VERDIGRIS := Color("536963")
const RECESS := Color("33343f")
const FOUNDATION := Color("57535f")


static func build(parent: Node3D) -> void:
	var city := Node3D.new()
	city.name = "AshCityTerraces"
	parent.add_child(city)
	var b := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 138023
	b.box(&"base", Vector3(0, -36, -26), Vector3(170, 4, 130), Color("494959"))
	for side: float in [-1.0, 1.0]:
		for tier: int in 3:
			var inner: float = (10.7 if side < 0 else 9.86) + tier * 5.25
			var top: float = (-3.6 if side < 0 else -5.14) - tier * 4.7
			var base: float = top - 6.0
			for block: int in 15:
				var z: float = 6.8 - block * 4.6
				var x: float = side * (inner + rng.randf_range(-0.12, 0.5))
				var at := Vector3(x, top + rng.randf_range(-0.65, 0.22), z)
				_terrace(b, Vector3(x + side * 1.1, base, z), top - base, rng.randf())
				if side == -1.0 and tier == 0 and block in [7, 8, 9]:
					continue
				var card: float = rng.randf_range(0.0, 1.0)
				var dimensions := Vector3(rng.randf_range(1.85, 3.3), rng.randf_range(1.65, 3.5),
					rng.randf_range(1.8, 3.8))
				if tier == 0 and side > 0:
					dimensions.y *= 0.66
				var roof: Color = INDIGO if card < 0.38 else (SLATE if card < 0.77 else VERDIGRIS)
				_house(b, at, dimensions, rng.randf_range(0.57, 1.19), roof, side)
				if block % 3 == 0:
					var annex: Vector3 = at + Vector3(side * 2.2, -0.64, 1.02)
					_house(b, annex, dimensions * 0.58, 0.66, SLATE, side)
	# The old civic hall rises on the far bank and leaves the center of the duel open.
	_hall(b, Vector3(-11.45, -8.23, -30.15))
	_viaduct(b)
	var masonry := ShaderMaterial.new()
	masonry.shader = Masonry
	b.commit(city, {&"base": masonry, &"stone": masonry})



static func _viaduct(b: RefCounted) -> void:
	# Below the near rail the court stands on masonry piers, with air between the arches.
	for index: int in 13:
		var z: float = 4.4 - index * 4.55
		var base := Vector3(8.4, -3.46, z)
		b.box(&"base", base, Vector3(0.72, 6.68, 0.63), FOUNDATION)
		b.box(&"base", base + Vector3.UP * 1.84, Vector3(0.92, 0.22, 0.8), CORNICE.darkened(0.24))
		b.box(&"base", base + Vector3(0, 3.36, -2.25), Vector3(0.74, 0.26, 4.57), STONE)
		var spring: Vector3 = base + Vector3(0, 1.82, -2.27)
		for side: float in [-1.0, 1.0]:
			var lower: Vector3 = spring + Vector3.BACK * side * 2.08
			for segment: int in range(1, 7):
				var t: float = segment / 6.0
				var upper: Vector3 = spring + Vector3(0, 1.35 * sin(t * PI * 0.5), side * 2.08 * (1.0 - t))
				b.limb(&"base", lower, upper, 0.21, 0.22, STONE, 4)
				lower = upper

static func _terrace(b: RefCounted, at: Vector3, height: float, age: float) -> void:
	var dye: Color = FOUNDATION.lightened(0.14 * age)
	b.box(&"base", at + Vector3.UP * height * 0.46, Vector3(5.6, height, 4.61), dye)
	b.box(&"base", at + Vector3.UP * (height - 0.28), Vector3(5.88, 0.18, 4.64), STONE)
	b.box(&"base", at + Vector3.UP * (height - 1.62), Vector3(5.71, 0.16, 4.63), dye.lightened(0.19))
	for offset: float in [-2.16, 2.16]:
		var foot: Vector3 = at + Vector3(0, height * 0.5, offset)
		b.box(&"base", foot, Vector3(6.08, height, 0.42), dye.lightened(0.10))


static func _house(b: RefCounted, at: Vector3, dim: Vector3, pitch: float, roof: Color,
		side: float) -> void:
	var eave: Vector3 = at + Vector3.UP * dim.y
	var wall: Color = STONE.lerp(FOUNDATION, clampf(-at.y / 28.0, 0.05, 0.63))
	b.box(&"base", at + Vector3.UP * dim.y * 0.48, dim, wall)
	b.box(&"base", eave - Vector3.UP * 0.1, Vector3(dim.x + 0.18, 0.22, dim.z + 0.20), CORNICE.darkened(0.27))
	_roof(b, &"base", eave, Vector2(dim.x, dim.z) * 0.55, pitch, roof)
	var chimney: Vector3 = eave + Vector3(side * dim.x * 0.3, 0.41 + pitch * 0.33, dim.z * 0.25)
	b.box(&"base", chimney, Vector3(0.31, 1.08, 0.32), wall.darkened(0.13))
	b.box(&"base", chimney + Vector3.UP * 0.52, Vector3(0.39, 0.12, 0.42), CORNICE.darkened(0.25))
	for f: float in [-0.24, 0.24]:
		var sill: Vector3 = eave + Vector3(-side * dim.x * 0.506, -0.61, dim.z * f)
		b.box(&"base", sill, Vector3(0.042, 0.52, 0.24), RECESS)
		b.box(&"base", sill + Vector3.DOWN * 0.28, Vector3(0.12, 0.063, 0.33), CORNICE.darkened(0.35))
		b.box(&"base", eave + Vector3(dim.x * f, -0.68, dim.z * 0.509), Vector3(0.28, 0.48, 0.068), RECESS)


static func _roof(b: RefCounted, bin: StringName, at: Vector3, span: Vector2, pitch: float,
		color: Color) -> void:
	var x: float = span.x
	var z: float = span.y
	var points := PackedVector3Array([
		Vector3(-x * 0.82, pitch, 0.025), Vector3(x * 0.82, pitch, 0.025),
		Vector3(x * 0.82, pitch, -0.025), Vector3(-x * 0.82, pitch, -0.025),
		Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z)])
	for i: int in points.size():
		points[i] += at
	b.prism(bin, points, color)
	b.box(bin, at + Vector3.UP * pitch, Vector3(1.76 * x, 0.085, 0.12), color.lightened(0.21))


static func _hall(b: RefCounted, at: Vector3) -> void:
	# Two flying buttresses and a copper ridge make the near silhouette legible from the duel.
	b.box(&"stone", at + Vector3(0, 1.15, 0), Vector3(4.2, 2.3, 10.5), FOUNDATION)
	b.box(&"stone", at + Vector3(0, 2.83, 0), Vector3(3.75, 1.25, 9.9), STONE)
	b.box(&"stone", at + Vector3(-0.72, 4.27, 0), Vector3(2.25, 2.45, 9.15), STONE.darkened(0.08))
	_roof(b, &"stone", at + Vector3(-0.72, 5.48, 0), Vector2(1.25, 4.72), 1.42, VERDIGRIS)
	_bell_tower(b, at + Vector3(-1.18, 0, 2.67), 6.2)
	_bell_tower(b, at + Vector3(-1.2, 0, -2.95), 7.25)
	for z: float in [-3.85, -0.78, 2.8]:
		var buttress: Vector3 = at + Vector3(2.25, 0, z)
		b.box(&"stone", buttress + Vector3.UP * 1.28, Vector3(0.8, 2.56, 0.76), STONE)
		b.box(&"stone", buttress + Vector3.UP * 2.47, Vector3(0.96, 0.25, 0.9), CORNICE)
		b.limb(&"stone", buttress + Vector3.UP * 2.51, at + Vector3(0.29, 4.76, z),
			0.27, 0.19, STONE, 4)
		b.limb(&"stone", buttress + Vector3.UP * 2.83, at + Vector3(0.24, 5.05, z),
			0.048, 0.061, CORNICE, 4)
		b.limb(&"stone", buttress + Vector3.UP * 2.58, buttress + Vector3.UP * 3.63,
			0.27, 0.025, SLATE, 4)
	for z: float in [-2.35, 0.61, 1.6]:
		var lancet: Vector3 = at + Vector3(0.438, 4.31, z)
		b.box(&"stone", lancet - Vector3.UP * 0.06, Vector3(0.06, 1.48, 0.43), RECESS)
		_arch(b, lancet + Vector3.UP * 0.31, 0.30, 0.48, CORNICE)
		b.box(&"stone", lancet + Vector3.DOWN * 0.84, Vector3(0.17, 0.085, 0.57), CORNICE.darkened(0.12))


static func _bell_tower(b: RefCounted, at: Vector3, height: float) -> void:
	b.box(&"stone", at + Vector3.UP * height * 0.5, Vector3(2.18, height, 2.3), STONE)
	for y: float in [2.4, 4.25, height - 0.35, height + 1.0]:
		b.box(&"stone", at + Vector3.UP * y, Vector3(2.31, 0.18, 2.44), CORNICE)
	for x: float in [-0.86, 0.86]:
		for z: float in [-0.87, 0.87]:
			b.box(&"stone", at + Vector3(x, height + 0.55, z), Vector3(0.33, 1.18, 0.35), STONE)
	var roof: Vector3 = at + Vector3.UP * (height + 1.05)
	var corners := PackedVector3Array()
	for level: Vector2 in [Vector2(0.04, 2.54), Vector2(1.20, 0.0)]:
		for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(roof + Vector3(p.x * level.x, level.y, p.y * level.x))
	b.prism(&"stone", corners, VERDIGRIS)
	b.limb(&"stone", at + Vector3.UP * (height + 3.54), at + Vector3.UP * (height + 4.02),
		0.069, 0.028, CORNICE.darkened(0.18), 5)
	for z: float in [-0.5, 0.5]:
		var p: Vector3 = at + Vector3(1.102, height - 1.15, z)
		b.box(&"stone", p + Vector3.DOWN * 0.16, Vector3(0.055, 0.92, 0.26), RECESS)
		_arch(b, p + Vector3.UP * 0.17, 0.21, 0.41, CORNICE)


static func _arch(b: RefCounted, at: Vector3, radius: float, rise: float, dye: Color) -> void:
	for side: float in [-1, 1]:
		var prev: Vector3 = at + Vector3.BACK * side * radius
		for index: int in range(1, 6):
			var t: float = index / 5.0
			var next: Vector3 = at + Vector3(0, t * rise, side * radius * (1.0 - t * t))
			b.limb(&"stone", prev, next, 0.052, 0.046, dye, 5)
			prev = next
