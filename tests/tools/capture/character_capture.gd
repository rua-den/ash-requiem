extends SceneTree

# Windowed capture of the playable characters (Training mode so all are unlocked).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/character_capture.gd -- <out_dir>
# Writes char_game_<id>.png (real game camera, cropped + enlarged), char_lineup_{idle,walk,back}.png,
# char_<id>_ability_*.png and char_select_{training,play}.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const GRUNT_SCENE := "res://game/enemy/grunt.tscn"
const KEY_W := 87
const KEY_J := 74

var _out := "user://"
var _arena: Node
var _cam: Camera3D
var _extras: Array = []
var _next_id := 900

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _secs(s: float) -> void:
	var t := 0.0
	while t < s:
		await process_frame
		t += root.get_process_delta_time()

func _save(img: Image, file: String) -> void:
	img.save_png("%s/%s.png" % [_out, file])
	print("SAVED ", file)

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()

func _basis(yaw_deg := 45.0) -> Basis:
	return Basis.from_euler(Vector3(-deg_to_rad(52.0), deg_to_rad(yaw_deg), 0.0))

func _aim_cam(center: Vector3, size: float, yaw_deg := 45.0) -> void:
	_cam.size = size
	_cam.global_transform = Transform3D(_basis(yaw_deg), center + _basis(yaw_deg).z * 26.1)
	_cam.make_current()

func _key(player: Node, code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	player.collector.accept_input_event(e)

func _spawn_player(id: StringName, pos: Vector3) -> Node:
	var p := (load(PLAYER_SCENE) as PackedScene).instantiate()
	_arena.add_child(p)
	p.get_node("Motor").global_position = Vector3(pos.x, 0.9, pos.z)
	CharacterRegistry.apply_to(p, id)
	_extras.append(p)
	return p

func _spawn_grunt(pos: Vector3, player: Node) -> Node:
	var g := (load(GRUNT_SCENE) as PackedScene).instantiate()
	g.position = pos
	_arena.add_child(g)
	g.setup(player, null, _next_id, 12.0)
	_next_id += 1
	return g

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	CharacterRegistry.config_path = "user://character_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(8)
	var main_player: Node = _arena.player
	var game_cam: Camera3D = _arena.camera_rig.get_node("Camera3D")

	# A. Real game camera, per character, cropped around the player and enlarged.
	for id in CharacterRegistry.ids():
		CharacterRegistry.apply_to(main_player, id)
		await _frames(8)
		var img := await _grab()
		var w := img.get_width()
		var h := img.get_height()
		var crop := img.get_region(Rect2i(w / 2 - 130, h / 2 - 100, 260, 200))
		crop.resize(780, 600, Image.INTERPOLATE_NEAREST)
		_save(crop, "char_game_%s" % id)
	main_player.get_node("Motor").global_position = Vector3(8, 0.9, 8)

	# B. Lineup next to the ronin (close camera).
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.05
	_cam.far = 200.0
	_arena.add_child(_cam)
	var right := Vector3(0.7071068, 0, -0.7071068)
	var line: Array = []
	var ids := CharacterRegistry.ids()
	for i in ids.size():
		line.append(_spawn_player(ids[i], right * (float(i) - 1.0) * 1.9 + Vector3(-4, 0, -4)))
	var center := Vector3(-4, 0.0, -4)
	_aim_cam(center + Vector3(0, 0.9, 0), 4.2)
	await _frames(10)
	_save(await _grab(), "char_lineup_idle")
	_aim_cam(center + Vector3(0, 0.9, 0), 4.2, 225.0)
	await _frames(3)
	_save(await _grab(), "char_lineup_back")
	_aim_cam(center + Vector3(0, 0.9, 0), 4.2)
	for p in line:
		_key(p, KEY_W, true)
	await _secs(0.55)
	var mid := Vector3.ZERO
	for p in line:
		mid += p.get_node("Motor").global_position
	mid /= float(line.size())
	_aim_cam(mid + Vector3(0, 0.0, 0), 4.2)
	await _frames(2)
	_save(await _grab(), "char_lineup_walk")
	for p in line:
		_key(p, KEY_W, false)
	for p in line:
		p.queue_free()
	await _frames(3)

	# C. Ability VFX on the real player.
	main_player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
	await _ability_shots("kagari", main_player)
	await _ability_shots("nokori", main_player)
	_arena.queue_free()
	await _frames(3)
	await _select_shots()
	quit(0)

func _ability_shots(id: StringName, player: Node) -> void:
	var kit := CharacterRegistry.apply_to(player, id)
	var motor := player.get_node("Motor") as Node3D
	motor.global_position = Vector3(0, 0.9, 0)
	player.reset_player()
	var grunts: Array = []
	if id == &"kagari":
		grunts.append(_spawn_grunt(Vector3(2.0, 0, -1.2), player))
		grunts.append(_spawn_grunt(Vector3(-1.5, 0, 2.2), player))
	else:
		grunts.append(_spawn_grunt(Vector3(-2.0, 0, -4.2), player))
		grunts.append(_spawn_grunt(Vector3(3.6, 0, 3.0), player))
	player.set_target_candidates(grunts)
	await _frames(10)
	_aim_cam(Vector3(0, 0.9, 0), 8.0)
	await _frames(4)
	_save(await _grab(), "char_%s_ability_0_before" % id)
	var fired: bool = kit.trigger_ability()
	print("ABILITY ", id, " fired=", fired)
	for step in [[0.08, "1_cast"], [0.35, "2_mid"], [1.2, "3_held"]]:
		await _secs(step[0])
		_aim_cam(motor.global_position.lerp((grunts[0] as Node3D).global_position, 0.35 if id == &"nokori" else 0.0) + Vector3(0, 0.9, 0), 8.0)
		await _frames(1)
		_save(await _grab(), "char_%s_ability_%s" % [id, step[1]])
	if id == &"nokori":
		# Strike the marked target so the crit shows.
		_key(player, KEY_J, true)
		_key(player, KEY_J, false)
		await _secs(0.3)
		_aim_cam(motor.global_position + Vector3(0, 0.9, 0), 6.0)
		await _frames(1)
		_save(await _grab(), "char_%s_ability_4_crit" % id)
	for g in grunts:
		g.queue_free()
	await _frames(4)

func _select_shots() -> void:
	var scene := load("res://game/ui/main_menu.tscn") as PackedScene
	for mode in [PlaytestSession.Mode.TRAINING, PlaytestSession.Mode.PLAY]:
		PlaytestSession.mode = mode
		var menu := scene.instantiate()
		root.add_child(menu)
		await _frames(4)
		if menu.has_method("open_character_select"):
			menu.open_character_select(mode)
		await _frames(30)
		_save(await _grab(), "char_select_%s" % ("training" if mode == PlaytestSession.Mode.TRAINING else "play"))
		menu.queue_free()
		await _frames(3)
