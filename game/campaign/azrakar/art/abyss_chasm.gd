extends RefCounted
## The suspended road's cut faces, terraces and fossil bed. Only the old road is playable.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const STONE := &"stone"
## The far end of the slope road above the abyss road (z +5), where the cliff face closes the map.
const HEAD_Z := 65.0
const DEEP := &"base"
const RIM := Color("615b54")
const BASALT := Color("46474a")
const SEAM := Color("725a51")
const SHALE := Color("53535b")
const FOSSIL := Color("9a8267")
const LOWER := Color("53505d")
const DROP := Color("27252e")
const RIM_BEDS: Array[Color] = [RIM, BASALT, SEAM, BASALT, DROP]


static func dress(parent: Node3D, surface: Material) -> void:
	var strata := Node3D.new()
	strata.name = "ChasmStrata"
	parent.add_child(strata)
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 773
	var rim_rng := RandomNumberGenerator.new()
	rim_rng.seed = 908
	for side: float in [-1.0, 1.0]:
		var frame := Transform3D(Basis.IDENTITY, Vector3(side * 8.0, 0, 5.0))
		_rim(batch, frame, side, 60.0, 27, rim_rng)
		_terraces(batch, side, rng)
		_fossil_bed(batch, side, rng)
	var cap := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-8.0, 0, HEAD_Z))
	_rim(batch, cap, 1.0, 16.0, 10, rim_rng)
	# The slope road has its own generators, so the abyss road below keeps its shape.
	var slope_rng := RandomNumberGenerator.new()
	slope_rng.seed = 411
	for side: float in [-1.0, 1.0]:
		_rim(batch, Transform3D(Basis.IDENTITY, Vector3(side * 8.0, 0, HEAD_Z)), side, HEAD_Z - 5.0, 27, slope_rng)
		_terraces(batch, side, slope_rng, HEAD_Z - 5.0)
		_fossil_bed(batch, side, slope_rng, HEAD_Z - 5.0)
	batch.commit(strata, {STONE: surface, DEEP: surface})


static func _rim(batch: RefCounted, frame: Transform3D, side: float, length: float, chips: int, rng: RandomNumberGenerator) -> void:
	# Each strip shares its profile with the next, so the broken strata flow across the cliff face.
	var previous := _profile(side, 0.0, rng)
	var nominal_step := length / chips
	for chip: int in range(1, chips + 1):
		var z := -nominal_step * chip
		if chip < chips:
			z += rng.randf_range(-0.41, 0.41) * nominal_step
		var here := _profile(side, z, rng)
		# Rock hidden by the held post is still built, into a batch nobody commits, so the rest keeps its shape.
		var at_z: float = (frame * here[0]).z
		var into: RefCounted = Batch.new() if side < 0.0 and frame.basis == Basis.IDENTITY and _under_shelf(at_z, nominal_step) else batch
		for band: int in RIM_BEDS.size():
			var quad := PackedVector3Array([previous[band], previous[band + 1], here[band + 1], here[band]])
			if side < 0.0:
				quad.reverse()
			var base := quad.duplicate()
			for point: int in base.size():
				base[point] += Vector3(-side * 0.16, -0.12, 0)
			quad.append_array(base)
			var tint := RIM_BEDS[band].lerp(SHALE, rng.randf_range(0.02, 0.20))
			into.prism(DEEP, frame * quad, tint)
		if rng.randf() < 0.38:
			var at: Vector3 = frame * here[2]
			var size := Vector3(rng.randf_range(0.26, 0.57), rng.randf_range(0.30, 0.73), rng.randf_range(0.28, 0.83))
			into.clump(DEEP, at, size, BASALT.lightened(0.10), rng)
		previous = here


static func _under_shelf(z: float, reach: float) -> bool:
	return z - reach < Plan.SHELF.end.y and z + reach > Plan.SHELF.position.y


static func _profile(side: float, z: float, rng: RandomNumberGenerator) -> PackedVector3Array:
	var top := rng.randf_range(0.33, 1.68)
	return PackedVector3Array([
		Vector3(0, 0.03, z),
		Vector3(side * top, rng.randf_range(-0.33, 0.18), z + rng.randf_range(-0.18, 0.18)),
		Vector3(side * (top + rng.randf_range(-0.13, 0.11)), rng.randf_range(-0.93, -0.55), z + rng.randf_range(-0.25, 0.25)),
		Vector3(side * (top + rng.randf_range(-0.22, 0.23)), rng.randf_range(-1.08, -0.96), z),
		Vector3(side * (top + rng.randf_range(-0.16, 0.48)), rng.randf_range(-4.10, -3.15), z + rng.randf_range(-0.41, 0.41)),
		Vector3(side * (top - 0.43), -7.75, z),
	])


static func _terraces(batch: RefCounted, side: float, rng: RandomNumberGenerator, from := 0.0) -> void:
	for span: int in (11 if from > 0.0 else 12):
		var z := from + 8.0 - span * 5.7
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


static func _fossil_bed(batch: RefCounted, side: float, rng: RandomNumberGenerator, from := 0.0) -> void:
	for row: int in (11 if from > 0.0 else 12):
		var z := from + 4.35 - row * 5.27 + rng.randf_range(-0.75, 0.51)
		var inner := Vector3(side * rng.randf_range(11.1, 12.9), -3.16, z)
		var height := rng.randf_range(4.2, 6.9) if side < 0.0 else rng.randf_range(1.79, 3.0)
		var flesh := FOSSIL.lerp(SHALE, rng.randf_range(0.38, 0.61))
		var into: RefCounted = Batch.new() if side < 0.0 and _under_shelf(z, 1.6) else batch
		_column(into, STONE, inner, height, rng.randf_range(0.7, 1.13), -side * 0.89, flesh, rng)
		if row % 3 == 1:
			var fallen := inner + Vector3(side * 1.67, 0.16, -2.33)
			into.clump(DEEP, fallen, Vector3(1.8, 0.56, 1.51), SEAM, rng)
			for rib: int in 3:
				var foot := fallen + Vector3(side * (-0.7 + rib * 0.71), 0.13, -0.67)
				_fossil_rib(into, foot, side, rng.randf_range(1.0, 1.84), flesh)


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


static func _cut(batch: RefCounted, bin: StringName, side: float, widths: Vector4, limits: Vector4, tint: Color) -> void:
	# Each band is sheared independently so that the rock reads as a fractured mass.
	# Pairwise min/max keep the face winding correct on both banks.
	var corners := PackedVector3Array()
	for ring: Vector3 in [Vector3(widths.x, widths.y, limits.x), Vector3(widths.z, widths.w, limits.y)]:
		var low := minf(ring.x * side, ring.y * side)
		var high := maxf(ring.x * side, ring.y * side)
		corners.append(Vector3(low, ring.z, limits.z))
		corners.append(Vector3(high, ring.z - 0.13, limits.z - 0.26))
		corners.append(Vector3(high, ring.z + 0.11, limits.w + 0.10))
		corners.append(Vector3(low, ring.z, limits.w))
	batch.prism(bin, corners, tint)
