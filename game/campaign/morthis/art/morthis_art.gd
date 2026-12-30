extends Node3D
## The look of Morthis: wet ash paving, ivory light through dust, rows of house-shaped tombs, the great bridge, the
## well's faint fire and the bell. Presentation only: no collider, marker or deck changes; grey-box meshes are hidden
## and redrawn in a few merged meshes.
##
##   const Art := preload("res://game/campaign/morthis/art/morthis_art.gd")
##   layout.build(5)            # morthis/terrain/layout.gd
##   Art.dress(layout, 5)
##
## The art is a child of the layout, so freeing the map frees it. Dressing again replaces the old art.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Dressing := preload("res://game/campaign/morthis/art/morthis_dressing.gd")
const Relics := preload("res://game/campaign/morthis/art/morthis_relics.gd")
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Look := preload("res://game/campaign/garden/art/garden_look.gd")
const GROUND_SHEET := preload("res://game/campaign/surfaces/ground_sheet.png")
const FLOOR := preload("res://game/campaign/morthis/art/morthis_floor.gdshader")
const STONE := preload("res://game/campaign/morthis/art/morthis_opaque_stone.gdshader")
const BRIDGE_STONE := preload("res://game/campaign/morthis/art/morthis_stone.gdshader")
const METAL := preload("res://game/campaign/morthis/art/morthis_metal.gdshader")
const SHAFT := preload("res://game/campaign/morthis/art/morthis_shaft.gdshader")
const NODE_NAME := &"MorthisArt"

## Floor pattern by deck name (see morthis_floor.gdshader) and which look colour it takes.
const FLOORS := {
	"FarGate": [0, "court"], "Stair": [1, "ramp"], "StreetA": [2, "ash_road"], "StreetB": [6, "ash_road"],
	"StreetFall": [1, "ramp"], "Landing": [0, "terrace"], "WellYard": [5, "channel"], "Bridge": [3, "colonnade"],
	"BridgeFall": [1, "ramp"], "LowerA": [7, "garden_paving"], "LowerB": [2, "garden_paving"],
	"CourtFall": [1, "ramp"], "BellCourt": [4, "court"], "HandTurn": [2, "ash_road"],
	"WellDescent": [1, "ramp"], "BridgeEntry": [3, "colonnade"], "TowerTurn": [1, "ramp"],
}
## How solid the great bridge stays while it is between the camera and Kane, and how fast it changes.
const BRIDGE_THIN := 0.16
const BRIDGE_FADE_PER_S := 4.0

var look: Look = preload("res://game/campaign/morthis/art/morthis_look.tres")
var layout: Node3D
var batch := Batch.new()
## The great bridge is its own few meshes, so it alone can thin out.
var bridge_batch := Batch.new()
var bridge: Node3D
var hero: HeroLight
var scenery: Dressing
var grain: ImageTexture
## How solid the bridge is right now.
var bridge_solid := 1.0
var _bridge_material: ShaderMaterial
var _ground_material: ShaderMaterial
var _level := -1
var _checked := 0.0


static func dress(p_layout: Node3D, p_stage: int = 5) -> Node3D:
	assert(p_stage == 5, "Unknown Morthis map")
	var old: Node = p_layout.get_node_or_null(NodePath(NODE_NAME))
	if old != null:
		p_layout.remove_child(old)
		old.queue_free()
	var art: Node3D = new()
	art.name = NODE_NAME
	art.layout = p_layout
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
	var materials := _materials()
	batch.commit(self, materials)
	bridge = Node3D.new()
	bridge.name = "GreatBridge"
	add_child(bridge)
	_bridge_material = ShaderMaterial.new()
	_bridge_material.shader = BRIDGE_STONE
	_bridge_material.set_shader_parameter("grain_map", grain)
	var thinned: Dictionary = {}
	for bin: StringName in Batch.BINS:
		thinned[bin] = _bridge_material
	bridge_batch.commit(bridge, thinned)
	for mesh: MeshInstance3D in bridge.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	sky.volumetric_fog_density = 0.006
	sky.volumetric_fog_albedo = Color(0.77, 0.79, 0.83)
	sky.volumetric_fog_emission = Color(0.026, 0.027, 0.03)
	sky.volumetric_fog_length = 46.0
	sky.volumetric_fog_temporal_reprojection_enabled = true
	sky.volumetric_fog_ambient_inject = 0.0
	var world := WorldEnvironment.new()
	world.name = "ArenaEnvironment"
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Moonlight"
	sun.rotation_degrees = Vector3(-48, 28, 0)
	sun.light_color = look.moon
	sun.light_energy = look.moon_energy
	sun.shadow_enabled = true
	# One cascade: the camera is orthographic and near, and four would redraw the dead city four times.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 49.0
	add_child(sun)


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
	var site: String = piece_name.get_slice("__", 0)
	if FLOORS.has(site):
		var floor_look: Array = FLOORS[site]
		var tone: Color = look.get(floor_look[1])
		batch.add(&"floor", mesh.mesh.surface_get_arrays(0), at, Color(tone, floor_look[0] / 8.0))
	elif piece_name.begins_with("Rail"):
		scenery.rail(_corners(shape, at))
	elif piece_name.begins_with("Prop"):
		scenery.well(at.origin, (mesh.mesh as BoxMesh).size)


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
	rng.seed = 91
	var bytes := PackedByteArray()
	bytes.resize(256 * 256 * 4)
	for index: int in range(0, bytes.size(), 4):
		bytes.encode_u32(index, rng.randi())
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes))


func _materials() -> Dictionary:
	_ground_material = ShaderMaterial.new()
	var ground := _ground_material
	ground.shader = FLOOR
	ground.set_shader_parameter("ground_sheet", GROUND_SHEET)
	ground.set_shader_parameter("grain_map", grain)
	var stone := ShaderMaterial.new()
	stone.shader = STONE
	stone.set_shader_parameter("grain_map", grain)
	stone.set_shader_parameter("mourner_origin", Dressing.MOURNER_AT)
	stone.set_shader_parameter("mourner_inverse", Relics.mourner_pose(Dressing.MOURNER_AT).basis.inverse())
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
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Bronze: the bell, the plates' rings and the chain.
	var metal := ShaderMaterial.new()
	metal.shader = METAL
	metal.set_shader_parameter("grain_map", grain)
	return {&"winch": metal, &"floor": ground, &"stone": stone, &"base": stone, &"hedge": foliage,
		&"foliage": foliage, &"glow": glow, &"glass": glass}


## Environment, sun and anti-aliasing are applied by AshArenaEnvironment.refresh_live; the rest is here.
func _apply_quality() -> void:
	_level = AshEnvQuality.level()
	var sky: Environment = (get_node("ArenaEnvironment") as WorldEnvironment).environment
	var preset := AshEnvQuality.preset()
	sky.volumetric_fog_enabled = bool(preset.volumetric_fog)
	(get_node("Moonlight") as DirectionalLight3D).shadow_contact_shadows_allow = bool(preset.contact_shadows)
	scenery.apply_quality(_level)


func _process(delta: float) -> void:
	_checked += delta
	if _checked >= 0.5:
		_checked = 0.0
		if _level != AshEnvQuality.level():
			_apply_quality()
	_follow_hero(delta)


## The floor's pale patch and the bridge follow Kane.
func _follow_hero(delta: float) -> void:
	var player: Node3D = hero.body() if hero != null else null
	var foot := Vector3(0, -100, 0)
	if player != null:
		foot = layout.to_local(player.get_global_transform_interpolated().origin) \
			- Vector3.UP * AshPlayerAerial.STAND_HEIGHT
	_ground_material.set_shader_parameter("hero_foot", foot)
	_thin_bridge(delta, player != null, foot)


## True while the bridge stands between the camera and a body with its feet at `foot` (layout space).
func bridge_hides(foot: Vector3) -> bool:
	var yaw := deg_to_rad(AshCombatCamera.BASE_YAW_DEG)
	var pitch := deg_to_rad(AshCombatCamera.PITCH_DEG)
	var to_camera := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * AshCombatCamera.NOMINAL_BOOM
	for box: AABB in scenery.bridge_boxes:
		var wide: AABB = box.grow(0.8)
		for height: float in [0.2, 1.0, 1.8]:
			var from: Vector3 = foot + Vector3.UP * height
			if wide.intersects_segment(from, from + to_camera):
				return true
	return false


func _thin_bridge(delta: float, has_hero: bool, foot: Vector3) -> void:
	var target := 1.0
	if has_hero and bridge_hides(foot):
		target = BRIDGE_THIN
	bridge_solid = move_toward(bridge_solid, target, delta * BRIDGE_FADE_PER_S)
	_bridge_material.set_shader_parameter("solid", bridge_solid)
