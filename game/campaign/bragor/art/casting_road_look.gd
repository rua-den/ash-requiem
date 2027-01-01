extends RefCounted
## The casting yard's scenery in the foundry's own surfaces, modules and palette. Presentation only: the leg owns the
## floor, walls, gates and levers. Tall shapes stay beyond the far (-X) rail; the camera looks from +X,+Z.

const Foundry := preload("res://game/campaign/bragor/art/foundry_look.gd")
const Surface := preload("res://game/campaign/bragor/art/forge_surface.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")

static func dress(road: Node3D) -> void:
	var art := Node3D.new()
	art.name = "CastingRoadDressing"
	road.add_child(art)
	_pave(road)
	var batch := Batch.new()
	_ground(batch)
	_far_side(batch)
	_near_side(batch)
	_casting_floor(batch)
	_sluice(batch)
	var coals := StandardMaterial3D.new()
	coals.vertex_color_use_as_albedo = true
	coals.vertex_color_is_srgb = true
	coals.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	batch.commit(art, {&"stone": Surface.hammered(), &"glow": coals})
	for at: Vector3 in [Vector3(-9.0, 2.2, 21.0), Vector3(-9.0, 2.2, 36.0), Vector3(-9.0, 2.2, 52.0)]:
		var heat := OmniLight3D.new()
		heat.position = at
		heat.light_color = Color("#f0a060")
		heat.light_energy = 1.1
		heat.omni_range = 9.0
		heat.shadow_enabled = false
		art.add_child(heat)

static func _pave(road: Node3D) -> void:
	var paving := ShaderMaterial.new()
	paving.shader = Foundry.FLOOR
	paving.set_shader_parameter("grain_map", Surface.grain())
	for body: Node in road.get_children():
		if body is StaticBody3D and String(body.name).begins_with("Floor"):
			for child: Node in body.get_children():
				if child is MeshInstance3D:
					(child as MeshInstance3D).material_override = paving

static func _ground(batch: Batch) -> void:
	# The slag bed carries on from the foundry's own, which ends at z +18.5.
	batch.box(&"stone", Vector3(0, -1.49, 46.25), Vector3(53, 0.65, 55.5), Foundry.SLAG)
	for z: float in [9.5, 17.0, 24.5, 32.0, 39.5, 47.0, 54.5, 62.0]:
		batch.box(&"stone", Vector3(-10.35, -0.56, z), Vector3(4.40, 0.7, 7.45), Foundry.IRON)
		batch.box(&"stone", Vector3(9.15, -0.54, z), Vector3(2.0, 0.42, 7.43), Foundry.SLAG)
		for x: float in [-8.36, 8.37]:
			batch.box(&"stone", Vector3(x, 0.04, z), Vector3(0.20, 0.09, 7.36), Foundry.BANDING)
			batch.box(&"stone", Vector3(x, 0.12, z - 2.8), Vector3(0.34, 0.17, 0.23), Foundry.COLD)
	for z: float in [8.0, 12.5, 20.5, 28.0, 34.5, 42.5, 45.5, 52.0, 58.5, 63.0]:
		for x: float in [-7.75, 7.75]:
			batch.box(&"stone", Vector3(x, 0.013, z), Vector3(0.30, 0.012, 0.82), Foundry.BANDING)
			batch.box(&"stone", Vector3(x, 0.023, z + 0.22), Vector3(0.33, 0.009, 0.065), Foundry.ASH)

static func _far_side(batch: Batch) -> void:
	Foundry._module(batch, Foundry.PILLAR, Vector3(-9.4, -0.3, 5.6), 0.95)
	for z: float in [17.5, 21.0, 24.5]:
		Foundry._module(batch, Foundry.STACK, Vector3(-10.9, -0.35, z), 1.2, -PI * 0.5)
		Foundry._grate(batch, Vector3(-9.6, 0.76, z), 0.72)
	Foundry._module(batch, Foundry.BELL, Vector3(-10.7, -0.36, 31.0), 1.15)
	Foundry._module(batch, Foundry.BELL, Vector3(-12.9, -0.38, 35.0), 0.86)
	Foundry._module(batch, Foundry.BELL, Vector3(-10.5, -0.36, 38.5), 0.95)
	Foundry._hoist(batch, Vector3(-11.4, 0, 43.0))
	Foundry._module(batch, Foundry.PRESS, Vector3(-11.6, -0.4, 49.0), 1.15, PI * 0.5)
	Foundry._module(batch, Foundry.PRESS, Vector3(-11.6, -0.4, 55.0), 1.15, PI * 0.5)
	Foundry._module(batch, Foundry.ARCH, Vector3(-11.0, -0.56, 62.5), 1.2, PI * 0.5)

## Cooled stock on low runners, and rows of open moulds waiting for a pour.
static func _near_side(batch: Batch) -> void:
	var stock: Array[Color] = [Foundry.RAW_STOCK, Foundry.PRESS_STOCK, Foundry.FINISHED_STOCK, Foundry.COLD]
	var positions: Array[float] = [10.5, 31.0, 44.0, 59.0]
	for index: int in positions.size():
		for offset: float in [-0.34, 0.34]:
			batch.box(&"stone", Vector3(9.17 + offset, -0.08, positions[index]), Vector3(0.31, 0.19, 2.45), stock[index], 0.06)
	for z: float in [18.0, 20.0, 22.0, 35.0, 37.0, 52.0]:
		batch.box(&"stone", Vector3(9.15, -0.24, z), Vector3(1.35, 0.2, 1.45), Foundry.IRON)
		batch.box(&"stone", Vector3(9.15, -0.13, z), Vector3(0.75, 0.04, 1.0), Foundry.CLAMP)

## Sunken mould beds along both walls of the casting floor: flush trim and plate, nothing to trip a fight on.
static func _casting_floor(batch: Batch) -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 6:
			var at := Vector3(side * 6.4, 0.0, 27.5 + i * 2.25)
			batch.box(&"stone", at + Vector3.UP * 0.011, Vector3(2.15, 0.012, 1.75), Foundry.BANDING)
			batch.box(&"stone", at + Vector3.UP * 0.019, Vector3(1.85, 0.012, 1.45), Foundry.CLAMP)
			if i % 3 != 2:
				var cast: Color = Foundry.RAW_STOCK if i % 3 == 0 else Foundry.PRESS_STOCK
				for row: float in [-0.35, 0.35]:
					batch.box(&"stone", at + Vector3(0, 0.035, row), Vector3(1.5, 0.028, 0.42), cast)
	# The pouring runner between the beds, ending at the gate.
	batch.box(&"stone", Vector3(0, 0.01, 33.25), Vector3(0.5, 0.01, 15.5), Foundry.CLAMP)
	for i: int in 12:
		batch.box(&"stone", Vector3(0, 0.019, 26.2 + i * 1.3), Vector3(0.82, 0.01, 0.1), Foundry.BANDING)
	for x: float in [-8.15, 8.15]:
		batch.box(&"stone", Vector3(x, 0.95, 25.0), Vector3(0.52, 1.9, 0.52), Foundry.IRON)
		batch.box(&"stone", Vector3(x, 2.0, 25.0), Vector3(0.7, 0.2, 0.7), Foundry.BANDING)

## Drain grooves run from each lever to the gate it releases; the gate posts are the foundry's old back wall.
static func _sluice(batch: Batch) -> void:
	for lever: Vector3 in [Vector3(-6.2, 0, 16.0), Vector3(6.2, 0, 12.0)]:
		var x := lever.x
		batch.box(&"stone", Vector3(x, 0.01, (lever.z + 5.8) * 0.5), Vector3(0.34, 0.01, lever.z - 5.8), Foundry.CLAMP)
		batch.box(&"stone", Vector3(x * 0.5, 0.011, 5.9), Vector3(absf(x), 0.01, 0.34), Foundry.CLAMP)
		batch.box(&"stone", Vector3(x, 0.016, lever.z), Vector3(1.8, 0.012, 1.8), Foundry.BANDING)
	# The held melt, beyond the far rail: a banded trough under iron bars, not one lit slab.
	batch.box(&"stone", Vector3(-10.4, -0.08, 12.0), Vector3(2.2, 0.28, 8.5), Foundry.CLAMP)
	for i: int in 6:
		var at := 8.75 + i * 1.3
		batch.box(&"glow", Vector3(-10.4, 0.07, at), Vector3(0.9, 0.02, 0.95), Foundry.HEAT.darkened(0.3))
		batch.box(&"stone", Vector3(-10.4, 0.11, at + 0.65), Vector3(2.1, 0.1, 0.22), Foundry.IRON)
	for x: float in [-11.4, -9.4]:
		batch.box(&"stone", Vector3(x, 0.12, 12.0), Vector3(0.22, 0.16, 8.5), Foundry.BANDING)
	# Flush drain gratings where the melt would run, level with the tread.
	for at: Vector3 in [Vector3(-2.8, 0, 19.0), Vector3(2.8, 0, 19.0), Vector3(0, 0, 8.4)]:
		batch.box(&"stone", at + Vector3.UP * 0.01, Vector3(2.0, 0.012, 1.3), Foundry.BANDING)
		batch.box(&"stone", at + Vector3.UP * 0.017, Vector3(1.76, 0.012, 1.08), Foundry.CLAMP)
		for i: int in 5:
			batch.box(&"stone", at + Vector3(-0.68 + i * 0.34, 0.025, 0), Vector3(0.09, 0.012, 1.0), Foundry.IRON)
	for x: float in [-8.15, 8.15]:
		batch.box(&"stone", Vector3(x, 1.0, 5.2), Vector3(0.6, 2.0, 0.6), Foundry.IRON)
		batch.box(&"stone", Vector3(x, 2.12, 5.2), Vector3(0.8, 0.24, 0.8), Foundry.BANDING)
