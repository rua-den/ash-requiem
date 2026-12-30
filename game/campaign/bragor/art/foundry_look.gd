extends RefCounted
## The cold approach, the working ovens, and the cooling steel. The route owns every floor, collision and prompt.
## Geometry is batched once, with tall silhouettes beyond the far rail (the combat camera looks from +X,+Z).
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Surface := preload("res://game/campaign/bragor/art/forge_surface.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const MODULE := "res://game/campaign/veyr/terrain/modules/"
const STACK := preload(MODULE + "furnace_stack.glb")
const PRESS := preload(MODULE + "trip_hammer.glb")
const BELL := preload(MODULE + "bell_mold.glb")
const ARCH := preload(MODULE + "broken_arch.glb")
const PILLAR := preload(MODULE + "ashlar_pillar.glb")
const IRON := Color("413f4b")
const STONE := Color("64606a")
const COLD := Color("92a5ac")
const BANDING := Color("8f7261")
const SLAG := Color("37333c")
const HEAT := Color("dc7542")
const FLOOR := preload("res://game/campaign/bragor/art/forged_floor.gdshader")
const CLAMP := Color("292832")
const ASH := Color("ccc3a9")
# Muted production-stage palettes: raw stock, heated press/die, cooled stock.
# Neither the stock nor the bank faces are a combat telegraph.
const RAW_STOCK := Color("67777f")
const PRESS_FACE := Color("73564a")
const PRESS_STOCK := Color("a28265")
const QUENCH_FACE := Color("435b69")
const FINISHED_STOCK := Color("a6b9c0")

static func dress(layout: Node3D) -> void:
	if layout.has_node("FoundryDressing"):
		return
	var art := Node3D.new()
	art.name = "FoundryDressing"
	layout.add_child(art)
	_light(art)
	var floor := layout.get_node_or_null("ColdIron")
	if floor != null:
		for child: Node in floor.get_children():
			if child is MeshInstance3D:
				var paving := ShaderMaterial.new()
				paving.shader = FLOOR
				paving.set_shader_parameter("grain_map", Surface.grain())
				(child as MeshInstance3D).material_override = paving
	_bank_faces(layout)
	var batch := Batch.new()
	batch.box(&"stone", Vector3(0, -1.49, -24.5), Vector3(53, 0.65, 86), SLAG)
	# Three sightlines, not a uniform row of repeated ovens.
	_module(batch, ARCH, Vector3(-10.8, -0.56, 0.8), 1.25, PI * 0.5)
	_module(batch, BELL, Vector3(-10.6, -0.36, -6.0), 1.13)
	_module(batch, BELL, Vector3(-12.8, -0.38, -9.5), 0.83)
	_module(batch, PRESS, Vector3(-11.5, -0.4, -13), 1.2, PI * 0.5)
	for z: float in [-18.6, -22.2, -26.2]:
		_module(batch, STACK, Vector3(-10.6, -0.35, z), 1.30, -PI * 0.5)
		_grate(batch, Vector3(-9.28, 0.76, z), 0.76)
	_module(batch, PRESS, Vector3(-11.5, -0.4, -34.9), 1.0, PI * 0.5)
	for side: float in [-1.0, 1.0]:
		_module(batch, PILLAR, Vector3(side * 5.8, -0.2, -56), 1.45)
	_module(batch, ARCH, Vector3(0.0, -0.58, -59.5), 2.10)
	# The boss court has a single dark bell held over an ember. No pole spans the playable floor.
	_hoist(batch, Vector3(-10.6, 0, -46))
	# Long casting benches skirt the far edge. The near edge stays low, including at minimum zoom.
	for z: float in [2.0, -5.5, -13.0, -20.5, -28.0, -35.5, -43.0, -50.5]:
		batch.box(&"stone", Vector3(-10.35, -0.56, z), Vector3(4.40, 0.7, 7.45), IRON)
		batch.box(&"stone", Vector3(9.15, -0.54, z), Vector3(2.0, 0.42, 7.43), SLAG)
		for x: float in [-8.36, 8.37]:
			batch.box(&"stone", Vector3(x, 0.04, z), Vector3(0.20, 0.09, 7.36), BANDING)
			batch.box(&"stone", Vector3(x, 0.12, z - 2.8), Vector3(0.34, 0.17, 0.23), COLD)
	# The original low stock runners stay beyond the rail. Dark raw iron,
	# warmer press stock and brighter cooled steel mark the production stages.
	var stock: Array[Color] = [RAW_STOCK, PRESS_STOCK, FINISHED_STOCK, COLD]
	var positions: Array[float] = [-4.6, -16.6, -29.4, -41.5]
	for index: int in positions.size():
		for offset: float in [-0.34, 0.34]:
			batch.box(&"stone", Vector3(9.17 + offset, -0.08, positions[index]),
				Vector3(0.31, 0.19, 2.45), stock[index], 0.06)
	# Only the two outer planks carry forge gauges. No ambient strip looks like the red sweep/attack footprints.
	for z: float in [-4.5, -9.5, -18.0, -23.2, -28.4, -38.1, -45.6, -50.7]:
		for x: float in [-7.75, 7.75]:
			batch.box(&"stone", Vector3(x, 0.013, z), Vector3(0.30, 0.012, 0.82), BANDING)
			batch.box(&"stone", Vector3(x, 0.023, z + 0.22), Vector3(0.33, 0.009, 0.065), ASH)
	_anvil(batch, Vector3(-1.6, 0, -32.4))
	_workbenches(batch)
	_cradle_stock(layout, batch)
	var surface := Surface.hammered()
	var coals := StandardMaterial3D.new()
	coals.vertex_color_use_as_albedo = true
	coals.vertex_color_is_srgb = true
	coals.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	batch.commit(art, {&"stone": surface, &"glow": coals})

## Tint the existing visible bank box, without changing its mesh or collision.
static func _bank_faces(layout: Node3D) -> void:
	for bank_name: String in ["StampBank", "QuenchBank"]:
		var bank := layout.get_node_or_null(bank_name) as Node3D
		if bank == null:
			continue
		for child: Node in bank.get_children():
			if child is MeshInstance3D:
				var material := (child as MeshInstance3D).get_active_material(0) as StandardMaterial3D
				if material != null:
					material.albedo_color = PRESS_FACE if bank_name == "StampBank" else QUENCH_FACE


static func _module(batch: Batch, scene: PackedScene, foot: Vector3, size: float, yaw := 0.0) -> void:
	batch.module(&"stone", scene, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), foot), _tint)

static func _tint(material: Material) -> Color:
	if material is StandardMaterial3D:
		# The original project's ashlar, forged iron and bronze stay distinct, with the furnace's cooler ambient.
		var original: Color = (material as StandardMaterial3D).albedo_color
		return original.lerp(COLD, 0.14)
	return STONE

static func _grate(batch: Batch, foot: Vector3, width: float) -> void:
	batch.box(&"stone", foot, Vector3(0.08, 0.92, width * 1.48), SLAG)
	for i: int in 4:
		var height: float = width * (0.8 - absf(i - 1.5) * 0.14)
		batch.box(&"glow", foot + Vector3(0.05, -0.09, (i - 1.5) * width * 0.24),
			Vector3(0.04, height, width * 0.13), HEAT)

static func _hoist(batch: Batch, at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		batch.box(&"stone", at + Vector3(0, 2.38, side * 2.16), Vector3(0.58, 5.15, 0.58), IRON)
		batch.box(&"stone", at + Vector3(0, 0.20, side * 2.16), Vector3(1.2, 0.40, 1.2), BANDING)
	batch.box(&"stone", at + Vector3.UP * 4.92, Vector3(0.68, 0.45, 5.1), STONE)
	for i: int in 5:
		var a: Vector3 = at + Vector3.UP * (4.68 - i * 0.17)
		batch.limb(&"stone", a, a + Vector3.DOWN * 0.28, 0.045 if i % 2 else 0.10, 0.055, BANDING, 6)
	batch.limb(&"stone", at + Vector3.UP * 1.7, at + Vector3.UP * 3.75, 1.12, 0.30, IRON, 16)
	batch.limb(&"stone", at + Vector3.UP * 1.6, at + Vector3.UP * 1.8, 1.18, 1.09, BANDING, 16)
	batch.box(&"stone", at + Vector3.UP * 0.28, Vector3(2.8, 0.55, 2.8), STONE)
	for z: float in [-0.6, -0.2, 0.2, 0.6]:
		batch.box(&"glow", at + Vector3(0, 0.58, z), Vector3(1.5, 0.025, 0.13), HEAT)

static func _anvil(batch: Batch, at: Vector3) -> void:
	batch.box(&"stone", at + Vector3.UP * 0.12, Vector3(1.40, 0.24, 0.98), STONE)
	batch.box(&"stone", at + Vector3.UP * 0.47, Vector3(0.75, 0.54, 0.68), IRON)
	batch.box(&"stone", at + Vector3(-0.07, 0.81, 0), Vector3(1.81, 0.26, 0.84), COLD)
	batch.limb(&"stone", at + Vector3(0.8, 0.81, 0), at + Vector3(1.36, 0.83, 0), 0.27, 0.035, COLD, 6)
	# Twin clamp bites on the steel face: one longer, one shorter. They are shape marks, not new prompts.
	for i: int in 2:
		var x := -0.32 + 0.32 * i
		batch.box(&"stone", at + Vector3(x, 0.946, 0.09), Vector3(0.09, 0.012, 0.48 - 0.14 * i), CLAMP, -0.16)

	# The tool that made both marks: the second jaw is short. Its sample has matching unequal bites.
	var tool := at + Vector3(-1.12, 0.76, -0.10)
	batch.box(&"stone", tool, Vector3(0.26, 0.20, 0.85), IRON)
	batch.box(&"stone", tool + Vector3(0.20, 0.047, -0.29), Vector3(0.46, 0.13, 0.12), COLD)
	batch.box(&"stone", tool + Vector3(0.14, 0.047, 0.29), Vector3(0.32, 0.13, 0.12), COLD)
	var billet := at + Vector3(0.44, 0.969, -0.09)
	batch.box(&"stone", billet, Vector3(0.50, 0.045, 0.62), ASH, -0.08)
	for i: int in 2:
		batch.box(&"stone", billet + Vector3(-0.13 + 0.20 * i, 0.026, 0.07),
			Vector3(0.062, 0.01, 0.28 - 0.09 * i), CLAMP, -0.16)

static func _light(art: Node3D) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("252b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c5c8d7")
	environment.ambient_light_energy = 0.61
	var world := WorldEnvironment.new()
	world.name = "FoundryAir"
	world.environment = environment
	art.add_child(world)
	var key := DirectionalLight3D.new()
	key.name = "LightFromVents"
	key.rotation_degrees = Vector3(-53, 27, 0)
	key.light_color = Color("ffd6a9")
	key.light_energy = 0.95
	key.shadow_enabled = AshEnvQuality.level() != AshEnvQuality.LOW
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 46.0
	art.add_child(key)
	HeroLight.mount(art, Color("c5d9e4"), Color("f0aa66"), Vector2(0.55, 1.08))

## The offset blocking solids are workbenches, not plain grey walls. All details stay within their footprints.
static func _workbenches(batch: Batch) -> void:
	for spec: Vector3 in [Vector3(5.3, 1.30, -13.8), Vector3(-5.3, 1.30, -28.5)]:
		var quench := spec.x < 0.0
		var face: Color = QUENCH_FACE if quench else PRESS_FACE
		var edge: Color = FINISHED_STOCK.darkened(0.30) if quench else BANDING
		var stock: Color = FINISHED_STOCK if quench else PRESS_STOCK
		batch.box(&"stone", spec + Vector3.UP * 0.022, Vector3(5.39, 0.045, 3.39), face.darkened(0.25))
		for z: float in [-1.62, 1.62]:
			batch.box(&"stone", spec + Vector3(0, 0.03, z), Vector3(5.39, 0.13, 0.15), edge)
			batch.box(&"stone", spec + Vector3(0, -0.62, z * 1.05), Vector3(5.39, 0.11, 0.10), IRON)
		for x: float in [-2.58, 2.58]:
			batch.box(&"stone", spec + Vector3(x, 0.045, 0), Vector3(0.19, 0.13, 3.36), STONE)
			for z: float in [-1.55, 0.0, 1.55]:
				batch.limb(&"stone", spec + Vector3(x,0.10,z), spec + Vector3(x,0.14,z), 0.085, 0.074, COLD, 6)
		for i: int in 8:
			batch.box(&"stone", spec + Vector3(-2.05 + i * 0.57, 0.065, 0), Vector3(0.15,0.09,2.68),
				face.lightened(0.09))
		if quench:
			batch.box(&"stone", spec + Vector3(0.22, 0.137, 0.46), Vector3(3.2,0.08,0.30), stock, -0.12)
		else:
			for z: float in [-0.60, 0.60]:
				batch.box(&"stone", spec + Vector3(-0.20, 0.18, z), Vector3(3.12,0.21,0.49), stock.darkened(0.12), -0.06)


## Dress the existing low solid stock bed, not a second box. Thin face strips
## are offset by millimetres only to prevent z-fighting. The original mesh
## and collision remain the sole hull and every decorative vertex stays
## within .01m of it. The same cold metal stock reads away from the brass.
static func _cradle_stock(layout: Node3D, batch: Batch) -> void:
	var cradle := layout.get_node_or_null("PilotBilletCradle") as StaticBody3D
	if cradle == null:
		return
	var hull: MeshInstance3D
	for child: Node in cradle.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh:
			hull = child as MeshInstance3D
			break
	if hull == null:
		return
	var material := hull.get_active_material(0) as StandardMaterial3D
	if material != null:
		material.albedo_color = IRON
		material.metallic = 0.24
		material.roughness = 0.81
	var size: Vector3 = (hull.mesh as BoxMesh).size
	var half: Vector3 = size * 0.5
	var at: Vector3 = layout.to_local(hull.global_position)
	var top: float = at.y + half.y
	var frame: Color = BANDING.darkened(0.18)
	# The underframe and dark iron face stay solid. Two pale raw billets
	# cross the muted frame, entirely on top of the existing footprint.
	for side: float in [-1.0, 1.0]:
		batch.box(&"stone", Vector3(at.x + side * (half.x - 0.12), top + 0.002, at.z),
			Vector3(0.12, 0.002, size.z - 0.16), frame)
		batch.box(&"stone", Vector3(at.x + side * half.x * 0.37, top + 0.006, at.z),
			Vector3(size.x * 0.28, 0.002, size.z * 0.83),
			COLD if side < 0.0 else FINISHED_STOCK.darkened(0.08))
	for ratio: float in [-0.39, -0.19, 0.0, 0.19, 0.39]:
		batch.box(&"stone", Vector3(at.x, top + 0.002, at.z + ratio * size.z),
			Vector3(size.x - 0.16, 0.002, 0.13), frame)
	# Inset-looking bands along the two long faces and the capped ends.
	# A tiny depth offset avoids coplanar moire without a visible ledge.
	for side: float in [-1.0, 1.0]:
		for level: float in [-0.65, 0.65]:
			var y: float = at.y + half.y * level
			batch.box(&"stone", Vector3(at.x + side * (half.x + 0.003), y, at.z),
				Vector3(0.002, 0.095, size.z - 0.10), frame)
			batch.box(&"stone", Vector3(at.x, y, at.z + side * (half.z + 0.003)),
				Vector3(size.x - 0.10, 0.095, 0.002), frame)
