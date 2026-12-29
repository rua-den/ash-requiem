extends SceneTree
## Review pictures of dressed Morthis at the gameplay camera, with Kane and enemies in each area, and the draw calls
## of each view. Needs a real window:
##   godot --path . --resolution 1280x720 --script res://game/campaign/morthis/art/morthis_art_pictures.gd -- <out_dir> [name ...]

const Layout := preload("res://game/campaign/morthis/terrain/layout.gd")
const Art := preload("res://game/campaign/morthis/art/morthis_art.gd")
const GardenLayout := preload("res://game/campaign/garden/terrain/layout.gd")
const GardenArt := preload("res://game/campaign/garden/art/garden_art.gd")
const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const ENEMIES: Array[PackedScene] = [preload("res://game/enemy/grunt.tscn"), preload("res://game/enemy/lancer/lancer.tscn"),
	preload("res://game/enemy/caster/caster.tscn"), preload("res://game/enemy/chainbearer/chainbearer.tscn")]
## name: [Kane x, Kane z, deck, enemy offsets from Kane]
const SHOTS := {
	"gate": [0.0, 1.5, "FarGate", [Vector2(1.0, -5.0)]],
	"stair": [1.3, -10.5, "Stair", [Vector2(0.5, -3.0)]],
	"street_a": [6.5, -20.0, "StreetA", [Vector2(-2.5, -2.0), Vector2(2.5, -2.5), Vector2(0.5, -5.0)]],
	"street_b": [-4.5, -34.5, "StreetB", [Vector2(-0.5, -4.5), Vector2(-3.5, -1.0), Vector2(2.8, -1.5)]],
	"landing": [1.0, -45.7, "Landing", [Vector2(4.0, -3.0)]],
	"well": [-14.5, -55.5, "WellYard", [Vector2(-1.5, -2.5), Vector2(-3.0, 2.0)]],
	"bridge": [8.0, -57.0, "Bridge", [Vector2(-2.5, -2.0), Vector2(2.5, -3.0), Vector2(0.0, -4.5)]],
	"lower_a": [11.5, -71.5, "LowerA", [Vector2(-2.5, -1.5), Vector2(0.0, -3.5), Vector2(3.5, -2.0)]],
	"lower_b": [6.2, -81.5, "LowerB", [Vector2(-3.5, -1.0), Vector2(0.0, -3.5), Vector2(3.5, -1.0)]],
	"court": [2.0, -96.5, "BellCourt", [Vector2(0.0, -4.0), Vector2(-5.0, -1.0), Vector2(5.0, -2.0)]],
	"court_north": [1.0, -105.0, "BellCourt", [Vector2(2.0, -3.0), Vector2(-3.0, -1.0)]],
}

var _out := ""
var _only: PackedStringArray
var _layout: Node3D
var _player: Node3D
var _camera: AshCombatCamera
var _extras: Node3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://.agent-work/previews/m2")
	_only = args.slice(1)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _wanted(file: String) -> bool:
	return _only.is_empty() or _only.has(file)


func _open(layout: Node3D, stage: int, art: GDScript) -> void:
	_layout = layout
	root.add_child(_layout)
	_layout.build(stage)
	var dressed: Node3D = art.dress(_layout, stage)
	_player = PLAYER.instantiate()
	root.add_child(_player)
	CharacterRegistry.apply_to(_player, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	_player.motor.collision_mask |= Layout.PLAYER_FENCE_LAYER
	dressed.hero.follow(_player.motor)
	_camera = CAMERA.instantiate()
	root.add_child(_camera)
	_camera.camera.size = AshCombatCamera.ZOOM_DEFAULT
	_camera.set_process(false)
	_camera.camera.current = true
	_extras = Node3D.new()
	root.add_child(_extras)
	await _frames(3)


func _close() -> void:
	for node: Node in [_layout, _player, _camera, _extras]:
		node.queue_free()
	await _frames(3)


func _place(kane: Vector3, offsets: Array) -> void:
	_extras.queue_free()
	_extras = Node3D.new()
	root.add_child(_extras)
	await _frames(2)
	_player.motor.global_position = kane + Vector3.UP * 0.92
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3(0.4, 0, -1).normalized()
	_player.motor.reset_physics_interpolation()
	_camera.bind_anchors(_player.motor, null, kane.y)
	_camera.teleport_to_floor(kane.y)
	for index: int in offsets.size():
		var offset: Vector2 = offsets[index]
		var at := kane + Vector3(offset.x, 0, offset.y)
		var enemy: Node3D = ENEMIES[index % ENEMIES.size()].instantiate()
		enemy.call("setup", _player, null, 41 + index, 0.0)
		enemy.set_meta(&"veyr_ground", at.y)
		_extras.add_child(enemy)
		enemy.global_position = at
		enemy.rotation.y = AshGardenShape.yaw_of(kane - at)
		enemy.set("practice_dummy", true)
		enemy.reset_physics_interpolation()
	await _frames(40)


## A red fan and a red lane like the real warnings, to check them against this floor.
func _tells(kane: Vector3) -> void:
	var arc := AshGardenLowArc.spawn(_extras, preload("res://game/campaign/garden/rules/low_arc_chainbearer.tres"),
		kane + Vector3(-2.5, 0, -1.2), Vector3(2.5, 0, 1.2), _player)
	arc.auto_step = false
	arc.step(arc.def.warn_ticks * 0.7 / 60.0)
	# And the pale zone, which is what Kagari's command will look like.
	var zone := AshGardenStillZone.spawn(_extras, preload("res://game/campaign/garden/rules/still_zone.tres"),
		kane + Vector3(3.6, 0, 1.0), Vector3(-0.4, 0, 1))
	zone.auto_step = false
	zone.step(zone.def.warn_ticks / 60.0 + 1.0 / 60.0)
	await _frames(4)


func _shot(file: String) -> void:
	for i: int in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(_out.path_join(file + ".png"))
	print("SHOT %s draws=%d objects=%d primitives=%d" % [file,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## Luminance of the picture's middle of a standing body against the floor it covers: the same frame with it hidden.
func _against_floor(body: Node3D, foot: Vector3) -> Vector3:
	var top: Vector2 = _camera.camera.unproject_position(foot + Vector3.UP * 1.5)
	var bottom: Vector2 = _camera.camera.unproject_position(foot + Vector3.UP * 0.15)
	await RenderingServer.frame_post_draw
	var with: Image = root.get_texture().get_image()
	body.visible = false
	for i: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var without: Image = root.get_texture().get_image()
	body.visible = true
	var own := 0.0
	var floor_under := 0.0
	var apart := 0.0
	var count := 0
	for y: int in range(int(top.y), int(bottom.y)):
		for x: int in range(int(bottom.x) - 14, int(bottom.x) + 15):
			var a: Color = with.get_pixel(x, y)
			var b: Color = without.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.03:
				continue
			own += a.get_luminance()
			floor_under += b.get_luminance()
			apart += absf(a.get_luminance() - b.get_luminance())
			count += 1
	return Vector3(own, floor_under, apart) * 255.0 / maxi(count, 1)


## body / floor under it / mean difference, for Kane and for the first enemy.
func _contrast(file: String, kane: Vector3) -> void:
	paused = true
	var mine: Vector3 = await _against_floor(_player, kane)
	var enemy := _extras.get_child(0) as Node3D
	var theirs: Vector3 = await _against_floor(enemy, enemy.global_position)
	paused = false
	print("CONTRAST %s kane body=%.0f floor=%.0f apart=%.0f | enemy body=%.0f floor=%.0f apart=%.0f" % [file, mine.x,
		mine.y, mine.z, theirs.x, theirs.y, theirs.z])


func _run() -> void:
	var started := Time.get_ticks_msec()
	await _open(Layout.new(), 5, Art)
	print("LOAD morthis build+dress %d ms" % (Time.get_ticks_msec() - started))
	for file: String in SHOTS:
		if not _wanted(file) and not _wanted(file + "_tells"):
			continue
		var spec: Array = SHOTS[file]
		var y := 0.0
		for deck: Dictionary in _layout.decks:
			if deck.site == spec[2] and spec[1] <= deck.z0 and spec[1] >= deck.z1:
				y = lerpf(deck.y0, deck.y1, (deck.z0 - spec[1]) / (deck.z0 - deck.z1))
		var kane := Vector3(spec[0], y, spec[1])
		await _place(kane, spec[3])
		if _wanted(file):
			await _shot(file)
		if _wanted(file) and file in ["gate", "street_a", "bridge", "court"]:
			await _contrast(file, kane)
		if file in ["street_b", "court", "lower_a"]:
			await _tells(kane)
			await _shot(file + "_tells")
	await _close()
	# The Garden at the same camera, for the draw-call budget.
	if _only.is_empty() or _only.has("garden"):
		started = Time.get_ticks_msec()
		await _open(GardenLayout.new(), 3, GardenArt)
		print("LOAD garden build+dress %d ms" % (Time.get_ticks_msec() - started))
		for spec: Array in [["garden_07b", Vector3(0, 4, -22)], ["garden_07g", Vector3(0, 0, -112)]]:
			await _place(spec[1], [Vector2(-2.5, -2.0), Vector2(2.5, -2.5), Vector2(0.5, -5.0)])
			await _shot(spec[0])
		await _close()
	quit()
