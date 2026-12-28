extends RefCounted
## The suspended road's cut faces, terraces and fossil bed. Only the old road is playable.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const STONE := &"stone"
const DEEP := &"base"
const RIM := Color("6c655d")
const BASALT := Color("46474a")
const SEAM := Color("725a51")
const SHALE := Color("53535b")
const FOSSIL := Color("9a8267")
const LOWER := Color("53505d")
const DROP := Color("27252e")


static func dress(parent: Node3D, surface: Material) -> void:
	var strata := Node3D.new()
	strata.name = "ChasmStrata"
	parent.add_child(strata)
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 773
	for side: float in [-1.0, 1.0]:
		_rim(batch, side, rng)
		_terraces(batch, side, rng)
		_fossil_bed(batch, side, rng)
	_rear_face(batch, rng)
	batch.commit(strata, {STONE: surface, DEEP: surface})


static func _rim(batch: RefCounted, side: float, rng: RandomNumberGenerator) -> void:
	for span: int in 19:
		var z := 5.00 - span * 3.19
		var end := z - 3.23
		var foot := 8.6 + rng.randf_range(0.15, 0.58)
		var shoulder := 9.0 + rng.randf_range(0.0, 0.45)
		var undertow := -3.15 + rng.randf_range(-0.51, 0.36)
		_cut(batch, STONE, side, Vector4(8.00, shoulder, 7.75, foot), Vector4(0.20, -0.27, z, end), RIM.lerp(SHALE, rng.randf_range(0.11, 0.38)))
		_cut(batch, STONE, side, Vector4(7.79, foot + 0.14, 7.62, shoulder - 0.25), Vector4(-0.27, -0.87, z, end), SEAM)
		_cut(batch, STONE, side, Vector4(7.62, shoulder - 0.25, 7.50, foot + 0.78), Vector4(-0.87, undertow, z, end), BASALT.lerp(SHALE, rng.randf_range(0.05, 0.32)))
		_cut(batch, DEEP, side, Vector4(7.49, foot + 0.76, 7.00, foot + 0.02), Vector4(undertow, undertow - 4.1, z, end), DROP)
		if span % 2 == 0:
			var face := Vector3(side * (8.71 + rng.randf_range(0.02, 0.18)), -0.29, z - 1.20)
			batch.clump(STONE, face, Vector3(0.6, 0.44, 1.22), RIM.darkened(0.17), rng)
			batch.clump(STONE, face + Vector3(side * 0.30, -1.90, -0.68), Vector3(0.55, 1.53, 0.78), BASALT, rng)


static func _terraces(batch: RefCounted, side: float, rng: RandomNumberGenerator) -> void:
	for span: int in 12:
		var z := 8.0 - span * 5.7
		var inner := rng.randf_range(10.2, 12.7)
		var shelf := inner + rng.randf_range(1.2, 4.5)
		var height := rng.randf_range(-3.15, -1.60)
		_cut(batch, DEEP, side, Vector4(inner, shelf, inner + 0.62, shelf + 0.55), Vector4(height, height - 2.4, z, z - 5.03), SHALE)
		_cut(batch, DEEP, side, Vector4(inner + 0.62, shelf + 0.55, inner - 0.90, shelf + 1.1), Vector4(height - 2.4, -9.60, z, z - 5.03), LOWER.darkened(0.30))
		var ridge_top := Vector3(side * (shelf + rng.randf_range(3.8, 7.9)), rng.randf_range(-9.1, -5.0), z - 2.3)
		batch.clump(DEEP, ridge_top, Vector3(5.68, 2.51, 4.51), LOWER, rng)
		if span % 3 != 0:
			var crown := ridge_top + Vector3(side * 2.3, 0.84, 1.35)
			_column(batch, DEEP, crown - Vector3.UP * 8.70, rng.randf_range(9.0, 13.6), rng.randf_range(0.81, 1.68), -side * 1.14, LOWER, rng)


static func _fossil_bed(batch: RefCounted, side: float, rng: RandomNumberGenerator) -> void:
	for row: int in 12:
		var z := 4.35 - row * 5.27 + rng.randf_range(-0.75, 0.51)
		var inner := Vector3(side * rng.randf_range(11.1, 12.9), -3.16, z)
		var height := rng.randf_range(4.2, 6.9) if side < 0.0 else rng.randf_range(1.79, 3.0)
		var flesh := FOSSIL.lerp(SHALE, rng.randf_range(0.38, 0.61))
		_column(batch, STONE, inner, height, rng.randf_range(0.7, 1.13), -side * 0.89, flesh, rng)
		if row % 3 == 1:
			var fallen := inner + Vector3(side * 1.67, 0.16, -2.33)
			batch.clump(DEEP, fallen, Vector3(1.8, 0.56, 1.51), SEAM, rng)
			for rib: int in 3:
				var foot := fallen + Vector3(side * (-0.7 + rib * 0.71), 0.13, -0.67)
				_fossil_rib(batch, foot, side, rng.randf_range(1.0, 1.84), flesh)


static func _fossil_rib(batch: RefCounted, foot: Vector3, side: float, height: float, tint: Color) -> void:
	var previous := foot
	for segment: int in 5:
		var u := float(segment + 1) / 5.0
		var next := foot + Vector3(side * (1.0 - cos(u * 1.61)) * 0.71, sin(u * 1.61) * height, -0.84 * u * u)
		batch.limb(DEEP, previous, next, 0.20 - 0.10 * u, 0.15 - 0.10 * u, tint, 6)
		previous = next


static func _column(batch: RefCounted, bin: StringName, foot: Vector3, height: float, width: float, lean: float, tint: Color, rng: RandomNumberGenerator) -> void:
	var last := foot
	var radius := width * 1.22
	for segment: int in 4:
		var u := float(segment + 1) * 0.25
		var point := foot + Vector3(lean * u * u, height * u, 0.28 * sin(u * 3.1))
		var taper := width * (1.0 - 0.36 * u)
		batch.limb(bin, last, point, radius, taper, tint.lightened(0.045 * segment), 6)
		if segment % 2 == 1:
			batch.limb(bin, point - Vector3.UP * 0.30, point - Vector3.UP * 0.17, taper * 1.11, taper * 1.10, SEAM.lerp(tint, 0.35), 6)
		radius = taper
		last = point
	batch.clump(bin, last - Vector3.UP * 0.12, Vector3(radius, 0.24, radius), tint, rng)


static func _rear_face(batch: RefCounted, rng: RandomNumberGenerator) -> void:
	for step: int in 7:
		var x := -8.0 + step * 2.37
		var depth := rng.randf_range(1.3, 2.7)
		var frame := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, 0, 4.99))
		_cut(batch, STONE, 1.0, Vector4(0, depth, -0.16, depth + 0.68), Vector4(0.17, -0.49, 0.06, -2.37), RIM, frame)
		_cut(batch, STONE, 1.0, Vector4(-0.16, depth + 0.68, -0.17, depth + 0.47), Vector4(-0.49, -1.24, 0.06, -2.37), SEAM, frame)
		_cut(batch, DEEP, 1.0, Vector4(-0.17, depth + 0.47, -0.47, depth + 0.81), Vector4(-1.24, -7.07, 0.06, -2.37), BASALT, frame)


static func _cut(batch: RefCounted, bin: StringName, side: float, widths: Vector4, limits: Vector4, tint: Color, frame := Transform3D.IDENTITY) -> void:
	# Each band is sheared independently so that the rock reads as a fractured mass.
	# Pairwise min/max keep the face winding correct on both banks.
	var corners := PackedVector3Array()
	for ring: Vector3 in [Vector3(widths.x, widths.y, limits.x), Vector3(widths.z, widths.w, limits.y)]:
		var low := minf(ring.x * side, ring.y * side)
		var high := maxf(ring.x * side, ring.y * side)
		corners.append(frame * Vector3(low, ring.z, limits.z))
		corners.append(frame * Vector3(high, ring.z - 0.13, limits.z - 0.26))
		corners.append(frame * Vector3(high, ring.z + 0.11, limits.w + 0.10))
		corners.append(frame * Vector3(low, ring.z, limits.w))
	batch.prism(bin, corners, tint)
