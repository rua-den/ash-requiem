extends Node3D
## The look of the Garden (maps 3 and 4, and the fountain court alone): floors, walls, scenery, frozen water and
## petals, light and fog. Presentation only: no collider, marker or deck changes; grey-box meshes are hidden and
## redrawn in a few merged meshes.
##
##   const Art := preload("res://game/campaign/garden/art/garden_art.gd")
##   layout.build(map)          # terrain/layout.gd (3 or 4) or terrain/fountain.gd (4)
##   Art.dress(layout, map)     # map 3 or 4
##
## The art is a child of the layout, so freeing the map frees it. The warm and cool lamps that keep Kane readable
## follow the `player` of the nearest ancestor (the arena); elsewhere call `hero.follow(body)`.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Dressing := preload("res://game/campaign/garden/art/garden_dressing.gd")
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Look := preload("res://game/campaign/garden/art/garden_look.gd")
const GROUND_SHEET := preload("res://game/campaign/surfaces/ground_sheet.png")
const FLOOR := preload("res://game/campaign/garden/art/garden_floor.gdshader")
const STONE := preload("res://game/campaign/garden/art/garden_stone.gdshader")
const GLASS := preload("res://game/campaign/garden/art/still_glass.gdshader")
const NODE_NAME := &"GardenArt"

## Floor pattern by deck name (see garden_floor.gdshader) and which look colour it takes.
const FLOORS := {
	"Road07a": [0, "ash_road"], "Road07b": [0, "ash_road"], "Sunken07c": [0, "ash_road"],
	"CartYard07d": [0, "ash_road"], "Vines07e": [0, "ash_road"], "Arch07f": [1, "garden_paving"],
	"LedgeMouth": [0, "ash_road"], "Ledge": [0, "ash_road"], "Gate07g": [1, "garden_paving"],
	"GardenPath": [1, "garden_paving"], "DipRamp": [6, "ramp"], "Descent": [6, "ramp"], "LedgeRamp": [6, "ramp"],
	"Gate08a": [2, "terrace"], "Fork08b": [2, "terrace"], "PoolLanding": [2, "terrace"], "Pool08c": [5, "terrace"],
	"Approach08d": [2, "terrace"], "ColonnadeU1": [7, "colonnade"], "ColonnadeU2": [7, "colonnade"],
	"ColonnadeU3": [7, "colonnade"], "ChannelD1": [3, "channel"], "ChannelD2": [3, "channel"],
	"RootWestNeck": [7, "colonnade"], "RootEastNeck": [7, "colonnade"],
	"ShellDrop": [3, "channel"], "ShellRise": [3, "channel"], "ChannelD3": [3, "channel"], "Shortcut": [4, "shortcut"], "FountainSteps": [4, "shortcut"],
	"FountainCourt": [5, "court"], "ColonnadeRise": [6, "ramp"], "ColonnadeFall": [6, "ramp"],
	"ChannelFall": [6, "ramp"], "ChannelRise": [6, "ramp"], "ShortcutRise": [6, "ramp"],
}

var look: Look = preload("res://game/campaign/garden/art/garden_look.tres")
var layout: Node3D
var map := 0
var batch := Batch.new()
var hero: HeroLight
var scenery: Dressing
var grain: ImageTexture
var _level := -1
var _checked := 0.0


static func dress(p_layout: Node3D, p_map: int) -> Node3D:
	assert(p_map == 3 or p_map == 4, "Unknown Garden map")
	var old: Node = p_layout.get_node_or_null(NodePath(NODE_NAME))
	if old != null:
		p_layout.remove_child(old)
		old.queue_free()
	var art: Node3D = new()
	art.name = NODE_NAME
	art.layout = p_layout
	art.map = p_map
	p_layout.add_child(art)
	art._build()
	return art


func _build() -> void:
	add_to_group(AshArenaEnvironment.LIVE_GROUP)
	grain = _grain()
	var geometry: Node3D = layout.get_node("Geometry")
	# A rebuilt layout throws its geometry away; art of the old map must not stay behind.
	geometry.tree_exiting.connect(queue_free)
	_light(geometry)
	scenery = Dressing.new(self)
	for piece: Node in geometry.get_children():
		_absorb(piece)
	scenery.build()
	batch.commit(self, _materials())
	hero = HeroLight.new()
	hero.name = "HeroLight"
	add_child(hero)
	hero.setup(look)
	AshEnvQuality.apply_aa(get_viewport())
	_apply_quality()


## The layout's Veyr sky and sun go; the node names are the ones a live Effects change looks for.
func _light(geometry: Node3D) -> void:
	for node_name: String in ["VeyrAtmosphere", "AshLight"]:
		var old: Node = geometry.get_node_or_null(node_name)
		if old != null:
			geometry.remove_child(old)
			old.free()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = look.background
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = look.ambient
	sky.ambient_light_energy = look.ambient_energy
	# Linear tonemap: the warning colours must reach the screen as they are authored.
	sky.fog_enabled = true
	sky.fog_mode = Environment.FOG_MODE_DEPTH
	sky.fog_light_color = look.fog
	sky.fog_density = look.fog_density
	sky.fog_depth_begin = look.fog_begin
	sky.fog_depth_end = look.fog_end
	sky.volumetric_fog_density = 0.008
	sky.volumetric_fog_albedo = Color(0.6, 0.64, 0.85)
	sky.volumetric_fog_emission = Color(0.015, 0.018, 0.035)
	sky.volumetric_fog_length = 46.0
	# Still air: without it the haze would shimmer from frame to frame.
	sky.volumetric_fog_temporal_reprojection_enabled = true
	sky.volumetric_fog_ambient_inject = 0.0
	var world := WorldEnvironment.new()
	world.name = "ArenaEnvironment"
	world.environment = sky
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-53, -29, 11)
	moon.light_color = look.moon
	moon.light_energy = look.moon_energy
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 49.0
	add_child(moon)


## Takes over one grey-box node: its mesh is hidden and redrawn (merged) or replaced. Bodies are left alone.
func _absorb(piece: Node) -> void:
	var mesh: MeshInstance3D = piece as MeshInstance3D
	var shape: Shape3D = null
	for child: Node in piece.get_children():
		if child is MeshInstance3D:
			mesh = child
		elif child is CollisionShape3D:
			shape = (child as CollisionShape3D).shape
	if mesh == null:
		return
	var at: Transform3D = (piece as Node3D).transform
	var piece_name := String(piece.name)
	mesh.visible = false
	if piece_name.ends_with("Water"):
		# The carved fountain and reservoir include their own fitted pools.
		return
	var floor_id: String = piece_name.get_slice("_strip_", 0)
	if FLOORS.has(floor_id):
		var floor_look: Array = FLOORS[floor_id]
		var tone: Color = look.get(floor_look[1])
		batch.add(&"floor", mesh.mesh.surface_get_arrays(0), at, Color(tone, floor_look[0] / 8.0))
	elif piece_name.begins_with("Rail"):
		if not scenery.rail(_corners(shape, at)):
			batch.add(&"stone", mesh.mesh.surface_get_arrays(0), at, look.wall)
	elif piece_name.begins_with("Prop"):
		scenery.prop(at.origin, (mesh.mesh as BoxMesh).size)
	elif piece_name.begins_with("Column"):
		scenery.column(at.origin)
	elif piece_name.begins_with("Arch") or piece_name == "FountainSpire":
		pass  # redrawn as scenery
	else:
		batch.add(&"stone", mesh.mesh.surface_get_arrays(0), at, look.wall)
		if piece_name == "SunkenBank":
			scenery.bank(at.origin, (mesh.mesh as BoxMesh).size)


## Eight corners (top four first) of a rail's collision shape, in layout space.
func _corners(shape: Shape3D, at: Transform3D) -> PackedVector3Array:
	if shape is ConvexPolygonShape3D:
		return at * (shape as ConvexPolygonShape3D).points
	var half: Vector3 = (shape as BoxShape3D).size * 0.5
	var corners := PackedVector3Array()
	for y: float in [half.y, -half.y]:
		for corner: Vector2 in [Vector2(-half.x, half.z), Vector2(half.x, half.z), Vector2(half.x, -half.z), Vector2(-half.x, -half.z)]:
			corners.append(at * Vector3(corner.x, y, corner.y))
	return corners


## Random texels for the shaders' noise. One per dressed map, so it goes when the map goes.
func _grain() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bytes := PackedByteArray()
	bytes.resize(256 * 256 * 4)
	for index: int in range(0, bytes.size(), 4):
		bytes.encode_u32(index, rng.randi())
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes))


func _materials() -> Dictionary:
	var ground := ShaderMaterial.new()
	ground.shader = FLOOR
	ground.set_shader_parameter("grain_map", grain)
	ground.set_shader_parameter("ground_sheet", GROUND_SHEET)
	ground.set_shader_parameter("garden_tint", look.garden_paving)
	ground.set_shader_parameter("moss", look.moss)
	if map == 4:
		ground.set_shader_parameter("garden_from", 100.0)
		ground.set_shader_parameter("garden_to", 90.0)
	var stone := ShaderMaterial.new()
	stone.shader = STONE
	stone.set_shader_parameter("grain_map", grain)
	var foliage := StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo = true
	foliage.vertex_color_is_srgb = true
	foliage.roughness = 1.0
	foliage.metallic_specular = 0.1
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	glass.set_shader_parameter("grain_map", grain)
	var winch := StandardMaterial3D.new()
	winch.vertex_color_use_as_albedo = true
	winch.vertex_color_is_srgb = true
	winch.roughness = 0.55
	winch.metallic = 0.25
	winch.emission_enabled = true
	winch.emission = look.winch_glow
	return {&"winch": winch, &"floor": ground, &"stone": stone, &"base": stone, &"hedge": foliage, &"foliage": foliage, &"glow": glow,
		&"glass": glass, &"bank": scenery.earth}


## Environment, moon and anti-aliasing are applied by AshArenaEnvironment.refresh_live; the rest is here.
func _apply_quality() -> void:
	_level = AshEnvQuality.level()
	var sky: Environment = (get_node("ArenaEnvironment") as WorldEnvironment).environment
	var preset := AshEnvQuality.preset()
	# No glow or ambient occlusion at any level: Veyr's maps have neither, and here they cost about 2 ms at High.
	sky.volumetric_fog_enabled = bool(preset.volumetric_fog)
	(get_node("Moonlight") as DirectionalLight3D).shadow_contact_shadows_allow = bool(preset.contact_shadows)
	scenery.apply_quality(_level)


func _process(delta: float) -> void:
	_checked += delta
	if _checked >= 0.5:
		_checked = 0.0
		if _level != AshEnvQuality.level():
			_apply_quality()
