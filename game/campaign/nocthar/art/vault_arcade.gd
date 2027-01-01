extends RefCounted
## Cutaway shell built beyond the traversal floor. Only the camera-far walls rise above the walk.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const STONE := &"stone"
const RECESS := &"base"
const BASALT := Color("262124")
const SHALE := Color("413736")
const ASHLAR := Color("64564f")
const TRIM := Color("82746c")
const SHADOW := Color("1a161b")
const LEDGER := Color("4f3737")
const METAL := Color("736452")
const OAK := Color("42302c")
const BAY_PITCH := 4.90
const BAY_WIDTH := 4.80
const BAY_HEIGHT := 5.59


static func dress(owner: Node3D) -> void:
	var arcade := Node3D.new()
	arcade.name = "VaultArcade"
	owner.add_child(arcade)
	var masonry := Batch.new()
	for bay: int in 12:
		var z := 2.0 - BAY_PITCH * bay
		var frame := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-10.19, 0, z))
		_bay(masonry, frame, bay)
		# The east buttresses reach up through the watch alcove's floor.
		if not Posts.VAULT_ALCOVE.grow(1.5).has_point(Vector2(11.4, z)):
			_buttress(masonry, z, bay)
	for bay: int in 4:
		var x := -7.35 + BAY_PITCH * bay
		_bay(masonry, Transform3D(Basis.IDENTITY, Vector3(x, 0, -54.85)), bay + 12)
	for side: float in [-1.0, 1.0]:
		for span: int in 15:
			var z := 3.0 - 4.0 * span
			# The curb leaves the mouth of the watch alcove clear.
			if side > 0.0 and z > Posts.VAULT_MOUTH.x and z < Posts.VAULT_MOUTH.y: continue
			masonry.box(STONE, Vector3(side * 8.28, 0.10, z), Vector3(0.50, 0.30, 3.97), ASHLAR.darkened(0.045 * (span % 4)))
		masonry.box(STONE, Vector3(side * 8.31, -0.18, -25.0), Vector3(0.81, 0.28, 60.0), SHALE)
		masonry.box(RECESS, Vector3(side * 8.71, -0.53, -25.0), Vector3(1.60, 0.45, 60.0), BASALT)
	# Only the apse is curbed: the other end opens onto the lamp street.
	masonry.box(STONE, Vector3(0, 0.05, -53.98), Vector3(16.82, 0.33, 0.33), SHALE)
	masonry.box(STONE, Vector3(0, 0.23, -53.98), Vector3(16.98, 0.09, 0.42), ASHLAR)
	masonry.commit(arcade, {STONE: _material(0.82), RECESS: _material(0.94)})


static func _material(roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = roughness
	return material


static func _block(batch: RefCounted, frame: Transform3D, bin: StringName, at: Vector3, size: Vector3, tint: Color) -> void:
	batch.box(bin, frame * at, size, tint, frame.basis.get_euler().y)


static func _bay(batch: RefCounted, frame: Transform3D, index: int) -> void:
	_block(batch, frame, RECESS, Vector3(0, BAY_HEIGHT * 0.5, -0.86), Vector3(BAY_PITCH, BAY_HEIGHT, 0.69), BASALT)
	_block(batch, frame, RECESS, Vector3(0, 2.33, -0.47), Vector3(3.78, 4.55, 0.16), SHADOW)
	for band: Vector3 in [Vector3(0.04, 0.25, 0.91), Vector3(0.26, 0.16, 0.75), Vector3(5.42, 0.23, 0.79), Vector3(5.64, 0.18, 0.95)]:
		_block(batch, frame, STONE, Vector3(0, band.x, -0.16), Vector3(BAY_WIDTH, band.y, band.z), ASHLAR if band.y < 0.2 else SHALE)
	for side: float in [-1.0, 1.0]:
		var x := 2.11 * side
		_block(batch, frame, STONE, Vector3(x, 2.83, -0.15), Vector3(0.52, 5.22, 0.90), SHALE)
		for base: Vector3 in [Vector3(0.40, 0.19, 0.92), Vector3(2.34, 0.15, 0.84), Vector3(5.16, 0.21, 0.94)]:
			_block(batch, frame, STONE, Vector3(x, base.x, -0.10), Vector3(0.66, base.y, base.z), ASHLAR)
		var round_at := Vector3(side * 1.73, 0.38, 0.17)
		batch.limb(STONE, frame * round_at, frame * (round_at + Vector3.UP * 2.01), 0.13, 0.11, TRIM.darkened(0.15), 8)
		for course: int in 5:
			var y := 0.65 + course * 0.88
			_block(batch, frame, STONE, Vector3(x, y, 0.306), Vector3(0.55, 0.047, 0.025), TRIM.darkened(0.25))
	_arch(batch, frame, 1.64, 2.42, 0.78, 0.29, 0.41, ASHLAR, index)
	_arch(batch, frame, 1.53, 2.42, 0.79, 0.12, 0.44, TRIM.darkened(0.16), index + 3)
	if index % 3 == 1:
		_lamp_niche(batch, frame, index)
	else:
		_folios(batch, frame, index)


static func _pointed(half_span: float, spring: float, rise: float, segment: int) -> Vector2:
	var angle := PI / 3.0 * (1.0 - absf(float(segment) / 6.0 - 1.0))
	var side := -1.0 if segment < 6 else 1.0
	return Vector2(side * half_span * (2.0 * cos(angle) - 1.0), spring + 2.0 * half_span * sin(angle) * rise)


static func _arch(batch: RefCounted, frame: Transform3D, half_span: float, spring: float, rise: float, thickness: float, front: float, tint: Color, index: int) -> void:
	for segment: int in 12:
		var corners := PackedVector3Array()
		for span: float in [half_span + thickness, half_span]:
			var left := _pointed(span, spring, rise, segment)
			var right := _pointed(span, spring, rise, segment + 1)
			left = left.lerp(right, 0.021)
			right = right.lerp(left, 0.021)
			corners.append(frame * Vector3(left.x, left.y, front))
			corners.append(frame * Vector3(right.x, right.y, front))
			corners.append(frame * Vector3(right.x, right.y, front - 0.65))
			corners.append(frame * Vector3(left.x, left.y, front - 0.65))
		batch.prism(STONE, corners, tint.lightened(0.025 * ((segment + index) % 4)))


static func _folios(batch: RefCounted, frame: Transform3D, index: int) -> void:
	# Registers and their iron wicket sit back from the jambs. They emit no light.
	for row: int in 3:
		var shelf := 0.49 + row * 0.67
		_block(batch, frame, RECESS, Vector3(0, shelf, -0.11), Vector3(2.52, 0.095, 0.66), OAK)
		for book: int in 9:
			if (index + book + row * 2) % 7 == 0:
				continue
			var height := 0.30 + 0.07 * ((book + index + row) % 4)
			var x := -1.08 + book * 0.27
			var ink := LEDGER.lerp(SHALE, 0.20 * ((book + index) % 4))
			_block(batch, frame, RECESS, Vector3(x, shelf + 0.05 + height * 0.5, -0.23), Vector3(0.19, height, 0.31), ink)
			_block(batch, frame, RECESS, Vector3(x, shelf + 0.08 + height * 0.69, -0.067), Vector3(0.13, 0.046, 0.022), METAL.darkened(0.23))
	for x: float in [-1.23, 0.0, 1.23]:
		_block(batch, frame, RECESS, Vector3(x, 1.46, 0.23), Vector3(0.075, 2.33, 0.078), METAL)
	_block(batch, frame, RECESS, Vector3(0, 2.63, 0.21), Vector3(2.51, 0.085, 0.10), METAL)
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * 0.80, 2.74, 0.13)
		var shoulder := Vector3(side * 0.48, 3.30, 0.13)
		var crown := Vector3(0, 3.61, 0.13)
		batch.limb(RECESS, frame * from, frame * shoulder, 0.068, 0.061, METAL, 5)
		batch.limb(RECESS, frame * shoulder, frame * crown, 0.061, 0.05, METAL, 5)


static func _lamp_niche(batch: RefCounted, frame: Transform3D, index: int) -> void:
	_block(batch, frame, RECESS, Vector3(0, 0.63, -0.05), Vector3(2.51, 0.62, 0.59), BASALT)
	_block(batch, frame, STONE, Vector3(0, 0.97, 0.05), Vector3(2.64, 0.13, 0.87), ASHLAR)
	for x: float in [-0.83, 0.83]:
		_block(batch, frame, STONE, Vector3(x, 1.47, -0.14), Vector3(0.27, 0.98, 0.53), SHALE)
		_block(batch, frame, STONE, Vector3(x, 1.87, -0.09), Vector3(0.34, 0.14, 0.58), ASHLAR)
	_arch(batch, frame, 0.72, 1.93, 0.63, 0.17, 0.18, ASHLAR, index)
	_block(batch, frame, RECESS, Vector3(0, 1.38, -0.35), Vector3(0.88, 0.82, 0.13), SHADOW.darkened(0.22))
	# Blind oil niches retain the bracket and soot, with no extra glass or flame.
	batch.limb(RECESS, frame * Vector3(0, 1.32, -0.38), frame * Vector3(0, 1.17, 0.15), 0.075, 0.058, METAL, 5)
	_block(batch, frame, RECESS, Vector3(0, 1.20, 0.13), Vector3(0.45, 0.07, 0.37), METAL.darkened(0.38))


static func _buttress(batch: RefCounted, z: float, index: int) -> void:
	# A lower storey on the exposed camera side supplies parallax without masking any fighter.
	var frame := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(11.37, -1.94, z))
	_block(batch, frame, RECESS, Vector3(0, -0.26, -0.63), Vector3(BAY_PITCH, 3.06, 0.47), BASALT)
	_block(batch, frame, RECESS, Vector3(0, -0.45, -0.34), Vector3(2.99, 2.07, 0.13), SHADOW)
	for x: float in [-1.86, 1.86]:
		_block(batch, frame, STONE, Vector3(x, -0.25, 0.18), Vector3(0.65, 2.97, 1.16), SHALE)
		_block(batch, frame, STONE, Vector3(x, 1.12, 0.28), Vector3(0.82, 0.20, 1.36), ASHLAR)
		_block(batch, frame, STONE, Vector3(x, 1.58, -0.29), Vector3(0.76, 0.70, 1.45), SHALE)
		_block(batch, frame, STONE, Vector3(x, 1.94, -0.45), Vector3(0.97, 0.15, 1.44), ASHLAR)
	_arch(batch, frame, 1.40, 0.18, 0.34, 0.25, 0.26, SHALE, index)
	_block(batch, frame, STONE, Vector3(0, 1.34, -0.24), Vector3(BAY_WIDTH, 0.20, 0.94), ASHLAR)
	_block(batch, frame, RECESS, Vector3(0, -1.69, -0.07), Vector3(BAY_WIDTH, 0.42, 1.18), SHALE.darkened(0.08))
	for grate: int in 5:
		var bar := Vector3(0.39 * (grate - 2), -0.59, 0.04)
		batch.limb(RECESS, frame * bar, frame * (bar + Vector3.UP * 1.16), 0.042, 0.031, METAL.darkened(0.28), 5)
