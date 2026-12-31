extends RefCounted
## The masonry and the live shutter circuit share the stage without adding collision or tells.

const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Arcade := preload("res://game/campaign/nocthar/art/vault_arcade.gd")
const SURFACE := preload("res://game/campaign/nocthar/art/vault_slate.gdshader")
const STONE := &"stone"
const SHALE := Color("463c3a")
const ASHLAR := Color("6b5e58")
const TRIM := Color("87756a")
const BRONZE := Color("83705b")
const NAME := "VaultOfAsh"
const LAMPS := "shutter_driven_lights"
const LAMP_ENERGY := 2.12
const PAVING_POOLS := 5


static func dress(layout: Node3D) -> void:
	if layout.has_node(NAME):
		return
	var art := Node3D.new()
	art.name = NAME
	layout.add_child(art)
	var paving := _paving()
	var b := Batch.new()
	for item: Node in layout.get_children():
		if item is StaticBody3D:
			_dress_body(b, item as StaticBody3D, paving)
	if "optional_note" in layout:
		var note := layout.get("optional_note") as Node3D
		if note != null:
			_lectern(b, note)
	var balcony := Vector3(6.48, 0, -22.0)
	b.box(STONE, balcony + Vector3.UP * 0.68, Vector3(0.18, 0.11, 3.32), BRONZE)
	for z: float in [-1.48, -0.74, 0.0, 0.74, 1.48]:
		var foot := balcony + Vector3(0, 0.06, z)
		b.limb(STONE, foot, foot + Vector3.UP * 0.57, 0.094, 0.063, ASHLAR, 6)
		b.box(STONE, foot + Vector3.UP * 0.05, Vector3(0.22, 0.19, 0.21), SHALE)
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	stone.roughness = 0.89
	b.commit(art, {STONE: stone})
	Arcade.dress(art)
	_make_lighting(art, layout, paving)
	light(layout, 1.0)


static func _paving() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 702
	noise.frequency = 0.21
	noise.fractal_octaves = 3
	var grain := ImageTexture.create_from_image(noise.get_seamless_image(128, 128))
	var paving := ShaderMaterial.new()
	paving.shader = SURFACE
	paving.set_shader_parameter("grit", grain)
	return paving


static func _dress_body(b: RefCounted, body: StaticBody3D, paving: ShaderMaterial) -> void:
	var label := String(body.name)
	var is_pier := label.begins_with("Pier")
	if is_pier:
		_column(b, Vector3(body.position.x, 0, body.position.z))
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			var mesh := child as MeshInstance3D
			if is_pier or label in ["Side1", "Side1Far", "Side-1", "Rear", "Apse"]:
				mesh.hide()
			elif label == "Slate":
				mesh.material_override = paving


static func _lectern(b: RefCounted, note: Node3D) -> void:
	for child: Node in note.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).hide()
	var at := note.position
	b.box(STONE, at + Vector3.UP * 0.08, Vector3(1.13, 0.16, 0.85), SHALE)
	b.box(STONE, at + Vector3.UP * 0.22, Vector3(0.93, 0.13, 0.68), ASHLAR)
	b.box(STONE, at + Vector3.UP * 0.55, Vector3(0.68, 0.58, 0.48), SHALE)
	for x: float in [-0.31, 0.31]:
		b.limb(STONE, at + Vector3(x, 0.21, 0.23), at + Vector3(x, 0.92, 0.18), 0.066, 0.047, BRONZE, 6)
	var desk := Transform3D(Basis(Vector3.RIGHT, 0.31), at + Vector3.UP * 0.99)
	_desk_piece(b, desk, Vector3.ZERO, Vector3(1.07, 0.17, 0.79), SHALE)
	_desk_piece(b, desk, Vector3(0, 0.10, 0.325), Vector3(1.07, 0.09, 0.08), BRONZE)
	_desk_piece(b, desk, Vector3(0.03, 0.091, -0.03), Vector3(0.70, 0.033, 0.48), Color("c6af8c"))
	_desk_piece(b, desk, Vector3(0.04, 0.108, -0.12), Vector3(0.61, 0.015, 0.28), Color("dbc8a5"))
	for z: float in [-0.15, -0.064, 0.025]:
		_desk_piece(b, desk, Vector3(0.00, 0.119, z), Vector3(0.42, 0.007, 0.022), Color("9b846e"))


static func _desk_piece(b: RefCounted, frame: Transform3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var half := size * 0.5
	var corners := PackedVector3Array()
	for y: float in [half.y, -half.y]:
		for corner: Vector2 in [Vector2(-half.x, half.z), Vector2(half.x, half.z), Vector2(half.x, -half.z), Vector2(-half.x, -half.z)]:
			corners.append(frame * (at + Vector3(corner.x, y, corner.y)))
	b.prism(STONE, corners, tint)


static func _make_lighting(art: Node3D, layout: Node3D, paving: ShaderMaterial) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("201b20")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c7b9b0")
	var air := WorldEnvironment.new()
	air.environment = env
	art.add_child(air)
	art.set_meta(&"air", env)
	var sky := DirectionalLight3D.new()
	sky.rotation_degrees = Vector3(-37, -27, 0)
	sky.light_color = Color("c8d2e5")
	sky.light_energy = 0.80
	sky.shadow_enabled = AshEnvQuality.level() != AshEnvQuality.LOW
	sky.directional_shadow_max_distance = 42
	sky.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	art.add_child(sky)
	HeroLight.mount(art, Color("d8e0f7"), Color("d4ab8e"), Vector2(0.78, 0.73))
	var sources: Array[OmniLight3D] = []
	var anchors := PackedVector2Array()
	anchors.resize(PAVING_POOLS)
	if "shutters" in layout:
		for pane: MeshInstance3D in layout.get("shutters"):
			var flame := OmniLight3D.new()
			flame.name = "ShutterLight"
			flame.position = art.to_local(pane.global_position) + Vector3.UP * 0.15
			flame.light_color = Color("efba7f")
			flame.omni_range = 7.70
			flame.omni_attenuation = 1.20
			flame.light_specular = 0.18
			flame.shadow_enabled = false
			art.add_child(flame, true)
			if sources.size() < anchors.size():
				anchors[sources.size()] = Vector2(flame.global_position.x, flame.global_position.z)
			sources.append(flame)
	art.set_meta(LAMPS, sources)
	art.set_meta(&"paving", paving)
	paving.set_shader_parameter(&"shutter_anchors", anchors)
	paving.set_shader_parameter(&"shutter_count", mini(sources.size(), anchors.size()))


static func light(layout: Node3D, fraction: float) -> void:
	var art := layout.get_node_or_null(NAME)
	if art == null or not art.has_meta(LAMPS):
		return
	var gain := clampf(fraction, 0.0, 1.0)
	var air := art.get_meta(&"air") as Environment
	air.ambient_light_energy = lerpf(0.53, 0.66, gain)
	var paving := art.get_meta(&"paving") as ShaderMaterial
	paving.set_shader_parameter(&"shutter_gain", gain)
	for lamp: OmniLight3D in art.get_meta(LAMPS):
		lamp.light_energy = LAMP_ENERGY * gain


static func _column(b: RefCounted, at: Vector3) -> void:
	# The decorative shaft, foot and crown sit inside the original pier footprint.
	for molding: Vector3 in [Vector3(0.07, 0.14, 1.0), Vector3(0.19, 0.11, 0.91), Vector3(0.33, 0.17, 0.81), Vector3(2.48, 0.15, 0.81), Vector3(2.63, 0.14, 0.90), Vector3(2.75, 0.10, 1.0)]:
		var tint := BRONZE if molding.y <= 0.11 else ASHLAR
		b.box(STONE, at + Vector3.UP * molding.x, Vector3(0.70 * molding.z, molding.y, 0.85 * molding.z), tint)
	b.box(STONE, at + Vector3.UP * 1.41, Vector3(0.36, 2.12, 0.52), SHALE)
	for sign_x: float in [-1.0, 1.0]:
		for sign_z: float in [-1.0, 1.0]:
			var foot := at + Vector3(0.176 * sign_x, 0.38, 0.257 * sign_z)
			b.limb(STONE, foot, foot + Vector3.UP * 2.04, 0.105, 0.081, ASHLAR, 8)
			for y: float in [0.85, 1.38, 1.91]:
				b.box(STONE, Vector3(foot.x, y, foot.z), Vector3(0.154, 0.046, 0.154), TRIM.darkened(0.21))
	for y: float in [0.46, 2.31]:
		b.box(STONE, at + Vector3.UP * y, Vector3(0.57, 0.085, 0.73), TRIM)
