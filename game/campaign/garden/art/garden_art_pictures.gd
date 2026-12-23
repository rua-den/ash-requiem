extends SceneTree
## Review pictures of the dressed Garden at the gameplay camera. Needs a real window:
##   godot --path . --script res://game/campaign/garden/art/garden_art_pictures.gd -- <output_dir> [name ...]
## With names, only shots whose file name contains one of them are saved. Every shot also gets a greyscale copy
## in <output_dir>/grey.

const Layout := preload("res://game/campaign/garden/terrain/layout.gd")
const Fountain := preload("res://game/campaign/garden/terrain/fountain.gd")
const Art := preload("res://game/campaign/garden/art/garden_art.gd")
const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CHAINBEARER := preload("res://game/enemy/chainbearer/chainbearer.tscn")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_body.tscn")
const ARC := preload("res://game/campaign/garden/rules/low_arc_chainbearer.tres")
const ARC_BOSS := preload("res://game/campaign/garden/rules/low_arc_boss.tres")
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
const ZONE := preload("res://game/campaign/garden/rules/still_zone.tres")
const ZONE_BOSS := preload("res://game/campaign/garden/rules/still_zone_boss.tres")
const STEP := 1.0 / 60.0
const FLOORS := {3: ["07a", "07b", "07c", "07d", "N1", "07e", "07f", "07g"],
	4: ["08a", "08b", "U1", "U2", "U3", "D1", "D2", "D3", "08c", "08d", "09"]}
## One floor per material gets the three warnings.
const RULES := ["07d", "07g", "08b", "U2", "D2", "08c", "09"]
const BEFORE_AFTER := ["07d", "D2", "09"]

var _out := ""
var _only: PackedStringArray
var _view: SubViewport
var _layout: Node3D
var _art: Node3D
var _player: Node3D
var _camera: AshCombatCamera
var _extras: Node3D
var _failures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://.agent-work/previews/garden-g8")
	_only = args.slice(1)
	DirAccess.make_dir_recursive_absolute(_out.path_join("grey"))
	_run.call_deferred()


func _run() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = Vector2i(1920, 1080)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	for map: int in FLOORS:
		var floors: Array = FLOORS[map]
		if floors.any(func(id: String) -> bool: return _wanted(id) or _wanted(id + "_rules")):
			await _open(map, false, true)
			for id: String in floors:
				if _wanted(id) or _wanted(id + "_rules"):
					await _floor_shot(map, id)
			await _close()
		if _wanted("map%d_overview" % map):
			await _overview(map)
	for id: String in BEFORE_AFTER:
		var map: int = 3 if FLOORS[3].has(id) else 4
		for dressed: bool in [false, true]:
			var file: String = "%s_%s" % ["after" if dressed else "before", id]
			if not _wanted(file):
				continue
			await _open(map, false, dressed)
			await _place(id)
			await _shot(file)
			await _close()
	await _court()
	quit(_failures)


func _wanted(file: String) -> bool:
	if _only.is_empty():
		return true
	for part: String in _only:
		if file.contains(part):
			return true
	return false


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _open(map: int, court_alone: bool, dressed: bool) -> void:
	_layout = Fountain.new() if court_alone else Layout.new()
	_view.add_child(_layout)
	_layout.build(map)
	_art = Art.dress(_layout, map) if dressed else null
	_player = PLAYER.instantiate()
	_view.add_child(_player)
	CharacterRegistry.apply_to(_player, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	_player.motor.collision_mask |= Layout.PLAYER_FENCE_LAYER
	if _art != null:
		_art.hero.follow(_player.motor)
	_camera = CAMERA.instantiate()
	_view.add_child(_camera)
	_camera.camera.size = AshCombatCamera.ZOOM_DEFAULT
	_camera.set_process(false)
	_extras = Node3D.new()
	_view.add_child(_extras)
	await _frames(3)


func _close() -> void:
	for node: Node in [_layout, _player, _camera, _extras]:
		node.queue_free()
	await _frames(3)


func _clear_extras() -> void:
	_extras.queue_free()
	_extras = Node3D.new()
	_view.add_child(_extras)
	await _frames(2)


func _middle(id: String) -> Vector3:
	var box: AABB = _layout.area(id)
	var spawn: Vector3 = _layout.point("Garden.%s.01" % id)
	var at: Vector3 = box.position + box.size * 0.5
	at.z = clampf(spawn.z + 3.0, box.position.z + 3.0, box.end.z - 3.0)
	return at


func _stand_player(at: Vector3, facing: Vector3) -> void:
	_player.motor.global_position = at + Vector3.UP * 0.92
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = facing.normalized()
	_player.motor.reset_physics_interpolation()
	_camera.bind_anchors(_player.motor, null, at.y)
	# The camera glides between poses; a picture needs it there at once.
	_camera.teleport_to_floor(at.y)


func _enemy(scene: PackedScene, at: Vector3, toward: Vector3, stable_id: int) -> Node3D:
	var enemy: Node3D = scene.instantiate()
	enemy.call("setup", _player, null, stable_id, 0.0)
	# The campaign tells every enemy how high its floor is.
	enemy.set_meta(&"veyr_ground", at.y)
	_extras.add_child(enemy)
	enemy.global_position = at
	enemy.rotation.y = AshGardenShape.yaw_of(toward - at)
	enemy.set("practice_dummy", true)
	enemy.reset_physics_interpolation()
	return enemy


## Kane, a grunt and a Chainbearer on the floor of group `id`.
func _place(id: String) -> void:
	await _clear_extras()
	var kane: Vector3 = _middle(id)
	_stand_player(kane, Vector3(0.6, 0, -1))
	_enemy(GRUNT, kane + Vector3(2.4, 0, -2.0), kane, 41)
	_enemy(CHAINBEARER, kane + Vector3(-2.5, 0, -1.2), kane, 42)
	await _frames(30)


func _floor_shot(map: int, id: String) -> void:
	await _place(id)
	await _shot(id)
	if RULES.has(id) and _wanted(id + "_rules"):
		var kane: Vector3 = _middle(id)
		var arc := AshGardenLowArc.spawn(_extras, ARC, kane + Vector3(-2.5, 0, -1.2), Vector3(2.5, 0, 1.2), _player)
		arc.auto_step = false
		arc.step(ARC.warn_ticks * 0.7 / 60.0)
		# The boss's zone in the court: it has the way out.
		await _warnings(kane, kane + Vector3(3.6, 0, 1.0), kane + Vector3(-6.5, 0, -3.0), ZONE_BOSS if id == "09" else ZONE)
		await _shot(id + "_rules")
		arc.cancel()


## A still zone on the right with arrows hung on its rim, and one arrow still flying with its lane.
func _warnings(kane: Vector3, center: Vector3, archer: Vector3, def: AshGardenZoneDef = ZONE) -> void:
	var zone := AshGardenStillZone.spawn(_extras, def, center, Vector3(-0.4, 0, 1))
	zone.auto_step = false
	zone.step(def.warn_ticks / 60.0 + STEP)
	await _frames(2)
	for spread: float in [-0.35, 0.1]:
		var from: Vector3 = archer + Vector3.UP * ARROW.height_m
		var toward := AshGardenShape.flat_dir(center - archer).rotated(Vector3.UP, spread)
		var arrow := AshGardenArrow.spawn(_extras, ARROW, from, toward, _player)
		arrow.auto_step = false
		for tick: int in 80:
			if arrow.is_held() or arrow.state == AshGardenArrow.State.GONE:
				break
			arrow.step(STEP)
	var flying := AshGardenArrow.spawn(_extras, ARROW, kane + Vector3(-5.0, ARROW.height_m, 3.6), Vector3(1, 0, -0.25), _player)
	flying.auto_step = false
	flying.step(STEP * 6.0)


func _human(at: Vector3, facing: Vector3, demon: bool) -> void:
	var holder := Node3D.new()
	_extras.add_child(holder)
	holder.global_position = at
	holder.rotation.y = AshGardenShape.yaw_of(facing)
	var body := KAGARI.instantiate() as AshGardenKagariBody
	body.position.y = 0.9
	holder.add_child(body)
	body.set_demon(demon, 1.25)
	body.present(&"idle", 0.0)


## Both Kagaris in the court (inside map 4), and the court loaded alone.
func _court() -> void:
	if _wanted("court_kagari") or _wanted("court_boss"):
		await _open(4, false, true)
		var kane := Vector3(0.0, 5.0, -137.0)
		_stand_player(kane, Vector3(0, 0, -1))
		await _frames(20)
		_human(kane + Vector3(-3.4, 0, -2.4), Vector3(3.4, 0, 2.4), true)
		_human(kane + Vector3(2.6, 0, -3.2), Vector3(-2.6, 0, 3.2), false)
		await _frames(40)
		await _shot("court_kagari")
		var arc := AshGardenLowArc.spawn(_extras, ARC_BOSS, kane + Vector3(-3.4, 0, -2.4), Vector3(3.4, 0, 2.4), _player)
		arc.auto_step = false
		arc.step(ARC_BOSS.warn_ticks * 0.75 / 60.0)
		await _warnings(kane, kane + Vector3(4.2, 0, 1.4), kane + Vector3(-7.0, 0, -4.5), ZONE_BOSS)
		await _shot("court_boss")
		await _close()
	for file: String in ["court_alone_south", "court_alone_north"]:
		if not _wanted(file):
			continue
		await _open(4, true, true)
		var at := Vector3(0.0, 5.0, -129.0 if file.ends_with("south") else -145.0)
		_stand_player(at, Vector3(0, 0, -1))
		_enemy(GRUNT, at + Vector3(3.0, 0, -1.0), at, 41)
		await _frames(30)
		await _shot(file)
		await _close()


## The whole map, north up, seen from above and a little south. Fog and shadow range are opened up for this view only.
func _overview(map: int) -> void:
	await _open(map, false, true)
	_player.hide()
	_camera.camera.current = false
	var low := -16.5 if map == 4 else -8.0
	var high := 14.5 if map == 4 else 20.5
	var south := 3.0
	var north := -150.0 if map == 4 else -127.0
	var pitch := deg_to_rad(62.0)
	var tall := (south - north) * sin(pitch) + 22.0
	var wide := high - low + 16.0
	_view.size = Vector2i(roundi(2200.0 * wide / tall), 2200)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = tall
	lens.near = 1.0
	lens.far = 600.0
	_extras.add_child(lens)
	var focus := Vector3((low + high) * 0.5, 2.0, (south + north) * 0.5)
	lens.position = focus + Vector3(0.0, sin(pitch), cos(pitch)) * 250.0
	lens.rotation = Vector3(-pitch, 0.0, 0.0)
	lens.current = true
	var sky: Environment = (_art.get_node("ArenaEnvironment") as WorldEnvironment).environment
	sky.fog_enabled = false
	sky.volumetric_fog_enabled = false
	var moon: DirectionalLight3D = _art.get_node("Moonlight")
	moon.directional_shadow_max_distance = 420.0
	await _frames(10)
	await _shot("map%d_overview" % map)
	_view.size = Vector2i(1920, 1080)
	await _close()


func _shot(file: String) -> void:
	if not _wanted(file):
		return
	for i: int in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = _view.get_texture().get_image()
	var error := image.save_png(_out.path_join(file + ".png"))
	image.convert(Image.FORMAT_L8)
	image.save_png(_out.path_join("grey").path_join(file + ".png"))
	print("SHOT ", file, " err=", error)
	if error != OK:
		_failures += 1
