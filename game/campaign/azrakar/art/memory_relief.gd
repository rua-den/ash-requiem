extends RefCounted
## Painted relief on the existing memory slab. The encounter controls its reveal.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const SLATE := Color("55474b")
const BORDER := Color("867063")
const STONE := Color("b49a85")
const SHADOW := Color("503e41")
const HORN := Color("dfc59b")
const CLOTH := Color("883c48")
const BRASS := Color("b88a55")

static func make(parent: Node3D, faces: Node3D) -> void:
	var slab := Batch.new()
	slab.box(&"stone", Vector3(0, 1.51, -0.12), Vector3(4.92, 3.04, 0.39), SLATE)
	slab.box(&"stone", Vector3(0, 0.12, 0.02), Vector3(5.12, 0.24, 0.48), BORDER.darkened(0.18))
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(2.42 * side, 0, 0.12)
		slab.limb(&"stone", edge + Vector3.UP * 0.23, edge + Vector3.UP * 2.94, 0.105, 0.077, BORDER, 5)
		var cut := Vector3(2.24 * side, 2.59, 0.084)
		slab.limb(&"stone", cut, cut + Vector3(-0.23 * side, 0.18, 0), 0.030, 0.018, SHADOW, 5)
		slab.limb(&"stone", cut, cut + Vector3(0.18 * side, -0.47, 0), 0.028, 0.009, SHADOW, 5)
	slab.limb(&"stone", Vector3(-2.44, 2.94, 0.12), Vector3(2.44, 2.94, 0.12), 0.082, 0.082, BORDER, 5)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.88
	slab.commit(parent, {&"stone": material})
	parent.add_child(faces)
	faces.name = "CarvedMemory"
	var body := Batch.new()
	_carve_tur(body)
	body.commit(faces, {&"base": material})
	for index: int in 4:
		var shield := MeshInstance3D.new()
		shield.name = "SplitVeyrShield"
		shield.mesh = _shield_face()
		shield.material_override = material
		shield.rotation.z = [-0.12, 0.13, -0.09, 0.19][index]
		faces.add_child(shield, true)
		shield.position = Vector3(-1.66 + 1.10 * index, [0.71, 0.86, 0.63, 0.77][index], 0.37 + 0.045 * (index % 2))

static func _carve_tur(b: RefCounted) -> void:
	# The standing figure is carved behind the front row. Faceted shoulders, a lowered
	# hand and long paired horns identify him without needing a separate actor or camera.
	b.limb(&"base", Vector3(-0.28, 0.45, 0.17), Vector3(-0.21, 1.41, 0.23), 0.20, 0.25, SHADOW, 5)
	b.limb(&"base", Vector3(0.30, 0.48, 0.17), Vector3(0.24, 1.42, 0.25), 0.22, 0.27, SHADOW, 5)
	b.limb(&"base", Vector3(0, 1.18, 0.21), Vector3(0, 1.85, 0.29), 0.33, 0.57, STONE.darkened(0.12), 7)
	b.limb(&"base", Vector3(-0.60, 1.75, 0.25), Vector3(0.59, 1.77, 0.25), 0.26, 0.24, STONE, 7)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.56, 1.76, 0.24)
		var elbow := Vector3(side * 0.79, 1.49, 0.22)
		var wrist := Vector3(side * 0.94, 1.26 if side > 0 else 1.42, 0.34)
		b.limb(&"base", shoulder, elbow, 0.22, 0.16, STONE.darkened(0.12), 6)
		b.limb(&"base", elbow, wrist, 0.16, 0.096, STONE, 6)
		b.limb(&"base", wrist, wrist + Vector3(side * 0.14, -0.035, 0.014), 0.102, 0.065, HORN.darkened(0.25), 5)
		var base := Vector3(side * 0.20, 2.18, 0.33)
		var crook := Vector3(side * 0.52, 2.36, 0.23)
		var crown := Vector3(side * 0.71, 2.60, 0.24)
		var tip := Vector3(side * 0.71, 2.89, 0.31)
		b.limb(&"base", base, crook, 0.17, 0.125, HORN.darkened(0.18), 7)
		b.limb(&"base", crook, crown, 0.125, 0.068, HORN, 7)
		b.limb(&"base", crown, tip, 0.068, 0.010, HORN.lightened(0.10), 7)
	b.limb(&"base", Vector3(0, 1.83, 0.37), Vector3(0, 2.24, 0.36), 0.19, 0.26, STONE, 7)
	b.box(&"base", Vector3(0, 2.096, 0.617), Vector3(0.33, 0.076, 0.032), SHADOW)
	b.limb(&"base", Vector3(0, 2.16, 0.59), Vector3(0, 2.00, 0.65), 0.052, 0.072, HORN.darkened(0.20), 5)
	b.limb(&"base", Vector3(-0.37, 1.81, 0.49), Vector3(0.24, 1.20, 0.50), 0.067, 0.070, BORDER.lightened(0.13), 5)

static func _shield_face() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in 48:
		var a := TAU * float(index) / 48.0
		var end := TAU * float(index + 1) / 48.0
		# The Veyr cohort shield opens into a deep two o'clock rim split. Widen
		# this carved opening so the same feature survives the normal camera.
		var fracture := index in [4, 5, 6]
		for ring: Vector4 in [Vector4(0.0, 0.13, 0.15, 0.09), Vector4(0.13, 0.30, 0.09, 0.06),
				Vector4(0.30, 0.49, 0.06, 0.02), Vector4(0.49, 0.57, 0.02, -0.018)]:
			if fracture and ring.x >= 0.30:
				continue
			var tone := BRASS if ring.x == 0.0 or ring.x >= 0.49 else CLOTH
			var tint := tone.darkened(0.10 * absf(sin(a * 9.0)))
			var inner := _rim(a, ring.x, ring.z)
			var outer := _rim(a, ring.y, ring.w)
			var outer_end := _rim(end, ring.y, ring.w)
			var inner_end := _rim(end, ring.x, ring.z)
			if ring.x > 0.0:
				_triangle(surface, inner, outer_end, inner_end, tint)
			_triangle(surface, inner, outer, outer_end, tint)
	return surface.commit()

static func _rim(angle: float, radius: float, depth: float) -> Vector3:
	var chipped := radius * (1.0 + 0.016 * sin(angle * 9.0))
	return Vector3(cos(angle) * chipped, sin(angle) * chipped, depth)

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for vertex: Vector3 in [a, c, b]:
		surface.set_color(tint)
		surface.set_normal(normal)
		surface.add_vertex(vertex)
