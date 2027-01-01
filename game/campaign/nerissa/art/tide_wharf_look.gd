extends RefCounted
## The tide wharf's scenery in the lake's own stone and palette: a timber pier over the water, the quay that becomes the
## black shore, wrecked boats outside both and the levee posts at the last gate. Presentation only: the leg owns the
## floor, walls, gates and winches. Nothing here rises above the walls' height on the camera (+X) side of the path.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Lake := preload("res://game/campaign/nerissa/art/lake_look.gd")
const Wharf := preload("res://game/campaign/nerissa/leg/tide_wharf.gd")
const PLANKS: Array[Color] = [Color("#5d5048"), Color("#51463f"), Color("#665a50"), Color("#48403b")]
const TIMBER := Color("#433a36")
const HULL := Color("#4f433b")
const HULL_LIP := Color("#7a6650")
const ROPE := Color("#9a8c6c")
const SAIL := Color("#8f9394")

static func dress(road: Node3D) -> void:
	var art := Node3D.new()
	art.name = "TideWharfDressing"
	road.add_child(art)
	var noise := FastNoiseLite.new()
	noise.seed = 506
	noise.frequency = 0.17
	noise.fractal_octaves = 2
	var grain := ImageTexture.create_from_image(noise.get_seamless_image(256, 256))
	_surfaces(road, grain)
	var batch := Batch.new()
	_pier(batch)
	_quay(batch)
	_levee(batch, art)
	_wrecks(batch)
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.roughness = 0.88
	var masonry := ShaderMaterial.new()
	masonry.shader = Lake.MASONRY
	masonry.set_shader_parameter("grain_map", grain)
	var shale := ShaderMaterial.new()
	shale.shader = Lake.SHALE
	shale.set_shader_parameter("grain", grain)
	shale.set_shader_parameter("dry_stone", true)
	batch.commit(art, {&"floor": wood, &"winch": wood, &"stone": masonry, &"base": shale})

## The leg's editor-box meshes give way to planks and coping; its floor on the quay wears the shore's own shale.
static func _surfaces(road: Node3D, grain: Texture2D) -> void:
	var shore := ShaderMaterial.new()
	shore.shader = Lake.SHALE
	shore.set_shader_parameter("grain", grain)
	for body: Node in road.get_children():
		if not body is StaticBody3D:
			continue
		for child: Node in body.get_children():
			if not child is MeshInstance3D:
				continue
			if String(body.name) == "Floor1":
				(child as MeshInstance3D).material_override = shore
			elif String(body.name) == "Floor0" or String(body.name).begins_with("Wall"):
				(child as MeshInstance3D).hide()

static func _pier(batch: Batch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5251
	var pier := Wharf.PIER
	var count := int(pier.size.y / 0.5)
	for i: int in count:
		var z := pier.position.y + (i + 0.5) * 0.5
		batch.box(&"floor", Vector3(rng.randf_range(-0.05, 0.05), -0.07, z), Vector3(pier.size.x + 0.5, 0.14, 0.45),
			PLANKS[rng.randi() % PLANKS.size()])
	for x: float in [-2.7, 0.0, 2.7]:
		batch.box(&"floor", Vector3(x, -0.25, pier.get_center().y), Vector3(0.3, 0.22, pier.size.y), TIMBER)
	# Pilings and a sagging rope rail on both sides; the planks end where the walls stand.
	for side: float in [-1.0, 1.0]:
		var x := side * 3.72
		for n: int in 9:
			var z := 42.6 + n * 2.8
			batch.limb(&"winch", Vector3(x, -1.2, z), Vector3(x, 0.92 + rng.randf_range(-0.06, 0.1), z), 0.2, 0.16, TIMBER, 7)
			batch.box(&"floor", Vector3(x, 0.72, z), Vector3(0.44, 0.1, 0.44), ROPE.darkened(0.2))
			if n < 8:
				var mid := Vector3(x, 0.52, z + 1.4)
				batch.limb(&"floor", Vector3(x, 0.72, z), mid, 0.05, 0.05, ROPE, 5)
				batch.limb(&"floor", mid, Vector3(x, 0.72, z + 2.8), 0.05, 0.05, ROPE, 5)
	# The landing's torn end: posts and one raised plank stack behind the start.
	for n: int in 6:
		var x := -3.4 + n * 1.36
		batch.limb(&"winch", Vector3(x, -1.2, 65.3), Vector3(x, 0.55 + 0.35 * float(n % 3), 65.3), 0.2, 0.15, TIMBER, 7)
	batch.box(&"floor", Vector3(0, 0.34, 65.25), Vector3(7.4, 0.16, 0.18), PLANKS[1])

static func _quay(batch: Batch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5252
	# Broken coping stones along the quay's water edges, including the shoulders either side of the pier's mouth.
	for side: float in [-1.0, 1.0]:
		for n: int in 24:
			var z := 5.9 + n * 1.52
			batch.box(&"stone", Vector3(side * 8.2, 0.14 + rng.randf_range(-0.03, 0.03), z), Vector3(0.46, 0.34, 1.4),
				Lake.SILL.darkened(rng.randf() * 0.18), rng.randf_range(-0.03, 0.03))
			if n % 3 == 0:
				batch.box(&"stone", Vector3(side * 8.55, -0.32, z), Vector3(0.9, 0.5, 2.6), Lake.BASALT)
		for n: int in 4:
			batch.box(&"stone", Vector3(side * (4.3 + n * 1.2), 0.14, 42.2), Vector3(1.12, 0.34, 0.46),
				Lake.SILL.darkened(rng.randf() * 0.18))
		for z: float in [11.0, 23.5, 35.0, 40.5]:
			_bollard(batch, Vector3(side * 7.62, 0, z))
		# Pier heads mark where each stretch is barred.
		for z: float in [Wharf.PIER_GATE_Z, Wharf.QUAY_GATE_Z]:
			var x := side * (3.85 if z == Wharf.PIER_GATE_Z else 8.45)
			batch.box(&"stone", Vector3(x, 0.4, z), Vector3(0.62, 1.8, 0.62), Lake.SILL)
			batch.box(&"stone", Vector3(x, 1.38, z), Vector3(0.84, 0.18, 0.84), Lake.PALE.darkened(0.2))
	# Cargo left on the far bank, outside the wall.
	for at: Vector3 in [Vector3(-9.2, 0.0, 39.2), Vector3(-9.3, 0.0, 20.0), Vector3(-9.15, 0.0, 12.2)]:
		batch.box(&"stone", at + Vector3(-0.2, -0.55, 0), Vector3(2.1, 0.7, 3.4), Lake.BASALT)
		batch.box(&"floor", at + Vector3(0, 0.15, -0.6), Vector3(0.9, 0.72, 0.9), PLANKS[2], 0.2)
		batch.box(&"floor", at + Vector3(0.1, 0.06, 0.55), Vector3(0.7, 0.55, 0.8), PLANKS[0], -0.3)
		batch.box(&"floor", at + Vector3(0, 0.67, -0.55), Vector3(0.62, 0.34, 0.62), PLANKS[3], 0.55)
	# Worn drag marks lead from each winch toward the water it hauls from.
	for at: Vector3 in Wharf.WINCHES:
		var inward := -signf(at.x)
		for n: int in 5:
			batch.box(&"floor", at + Vector3(inward * (0.9 + n * 0.34), 0.006, -0.5), Vector3(0.22, 0.012, 0.09), Lake.MOSS)
			batch.box(&"floor", at + Vector3(inward * (0.9 + n * 0.34), 0.006, 0.5), Vector3(0.22, 0.012, 0.09), Lake.MOSS)

static func _bollard(batch: Batch, at: Vector3) -> void:
	batch.limb(&"winch", at, at + Vector3(0, 0.46, 0), 0.19, 0.15, Color("#3f4650"), 8)
	batch.box(&"winch", at + Vector3(0, 0.5, 0), Vector3(0.42, 0.12, 0.42), Color("#525b66"))
	batch.box(&"floor", at + Vector3(0, 0.22, 0), Vector3(0.44, 0.1, 0.44), ROPE)

static func _levee(batch: Batch, art: Node3D) -> void:
	var z := Wharf.LEVEE_GATE_Z
	for side: float in [-1.0, 1.0]:
		var x := side * 8.75
		batch.module(&"stone", Lake.PIER, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.72, 1.0)), Vector3(x, -0.35, z)),
			Lake._tint)
		# The dyke runs out into the water on both sides of the gate.
		for n: int in 4:
			batch.box(&"stone", Vector3(side * (10.0 + n * 1.5), -0.3 - n * 0.14, z - 0.1 * n), Vector3(1.6, 1.1, 1.5 - n * 0.2),
				Lake.BASALT.lerp(Lake.SILL, float(n % 2)), side * 0.08 * n)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * 7.6, 2.2, z + 0.6)
		lamp.light_color = Color("#e8c58a")
		lamp.light_energy = 1.2
		lamp.omni_range = 6.5
		lamp.shadow_enabled = false
		art.add_child(lamp)
		batch.box(&"winch", Vector3(side * 8.3, 1.65, z + 0.42), Vector3(0.24, 0.34, 0.24), Color("#d9b77c"))

## Boats the lake kept: two beside the pier, two beyond the quay.
static func _wrecks(batch: Batch) -> void:
	_boat(batch, Vector3(-6.6, -0.42, 57.0), 0.45, 0.10, true)
	_boat(batch, Vector3(6.4, -0.62, 49.5), -0.7, -0.16, false)
	_boat(batch, Vector3(-11.0, -0.5, 30.0), 0.2, 0.14, true)
	_boat(batch, Vector3(11.4, -0.66, 17.0), -0.35, -0.12, false)
	for spec: Vector3 in [Vector3(-6.0, 0, 46.0), Vector3(6.8, 0, 62.0), Vector3(-10.5, 0, 48.0), Vector3(10.8, 0, 36.0),
			Vector3(-12.0, 0, 16.0), Vector3(10.2, 0, 55.0)]:
		batch.limb(&"winch", Vector3(spec.x, -1.3, spec.z), Vector3(spec.x + 0.18, 0.12, spec.z - 0.1), 0.17, 0.12, TIMBER, 6)
		batch.limb(&"winch", Vector3(spec.x + 0.6, -1.3, spec.z + 0.4), Vector3(spec.x + 0.5, -0.2, spec.z + 0.4),
			0.14, 0.1, TIMBER, 6)

static func _boat(batch: Batch, at: Vector3, yaw: float, roll: float, masted: bool) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
	var put := func(bin: StringName, local: Vector3, size: Vector3, tint: Color, turn: float) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		batch.add(bin, mesh.get_mesh_arrays(), Transform3D(basis, at) * Transform3D(Basis(Vector3.UP, turn), local), tint)
	put.call(&"winch", Vector3(0, -0.1, 0), Vector3(1.5, 0.22, 3.6), HULL.darkened(0.3), 0.0)
	for side: float in [-1.0, 1.0]:
		put.call(&"winch", Vector3(side * 0.88, 0.22, 0), Vector3(0.16, 0.6, 3.5), HULL, 0.0)
		put.call(&"floor", Vector3(side * 0.9, 0.55, 0), Vector3(0.2, 0.08, 3.6), HULL_LIP, 0.0)
		put.call(&"winch", Vector3(side * 0.46, 0.22, -2.2), Vector3(0.16, 0.6, 1.3), HULL, side * 0.72)
	put.call(&"winch", Vector3(0, 0.22, 1.78), Vector3(1.7, 0.6, 0.16), HULL, 0.0)
	for z: float in [-0.7, 0.8]:
		put.call(&"floor", Vector3(0, 0.36, z), Vector3(1.6, 0.08, 0.32), PLANKS[2], 0.0)
	if masted:
		var transform := Transform3D(basis, at)
		var foot := transform * Vector3(0, 0, -0.2)
		var head := transform * Vector3(0.25, 3.0, -0.35)
		batch.limb(&"winch", foot, head, 0.13, 0.07, TIMBER, 6)
		put.call(&"winch", Vector3(0.18, 2.3, -0.3), Vector3(1.8, 0.1, 0.1), TIMBER, 0.0)
		put.call(&"floor", Vector3(-0.22, 1.85, -0.3), Vector3(0.82, 0.86, 0.05), SAIL, 0.0)
		put.call(&"floor", Vector3(0.48, 2.02, -0.3), Vector3(0.48, 0.5, 0.05), SAIL.darkened(0.15), 0.0)
