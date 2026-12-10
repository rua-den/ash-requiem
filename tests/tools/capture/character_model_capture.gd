extends SceneTree

# Windowed capture of the rigged character models: idle, mid-swing, run and guard per character.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/character_model_capture.gd -- <out_dir>
# Writes charmodel_<id>_{idle,swing,run,guard}.png.
# Weapon mode (shows each weapon held by each character, close up):
#   ... character_model_capture.gd -- <out_dir> weapons [weapon_ids,comma] [character_ids,comma]
# Writes weaponview_<character>_<weapon>_{idle,swing}.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const KEY_W := 87
const KEY_J := 74
const KEY_F := 73

var _out := "user://"
var _arena: Node
var _cam: Camera3D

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

func _key(player: Node, code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	player.collector.accept_input_event(e)

func _shot(player: Node, file: String) -> void:
	var motor := player.get_node("Motor") as Node3D
	_cam.look_at_from_position(motor.global_position + Vector3(4.2, 2.2, -7.0), motor.global_position + Vector3(0, 0.15, 0))
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/charmodel_%s.png" % [_out, file])
	print("SAVED ", file)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	CharacterRegistry.config_path = "user://character_model_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(8)
	var player: Node = _arena.player
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_arena.add_child(_cam)
	_cam.make_current()
	if args.size() > 1 and args[1] == "weapons":
		await _weapon_views(player, args)
		quit(0)
		return
	for id in CharacterRegistry.ids():
		CharacterRegistry.apply_to(player, id)
		player.reset_player()
		player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
		await _secs(0.5)
		await _shot(player, "%s_idle" % id)
		_key(player, KEY_J, true)
		_key(player, KEY_J, false)
		await _secs(0.14)
		await _shot(player, "%s_swing" % id)
		await _secs(0.7)
		_key(player, KEY_W, true)
		await _secs(0.6)
		await _shot(player, "%s_run" % id)
		_key(player, KEY_W, false)
		player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
		await _secs(0.3)
		_key(player, KEY_F, true)
		await _secs(0.4)
		await _shot(player, "%s_guard" % id)
		_key(player, KEY_F, false)
	quit(0)

func _weapon_views(player: Node, args: PackedStringArray) -> void:
	var weapons: Array = Array(args[2].split(",")) if args.size() > 2 and args[2] != "" else Array(WeaponRegistry.available_ids())
	var characters: Array = Array(args[3].split(",")) if args.size() > 3 and args[3] != "" else Array(CharacterRegistry.ids())
	_cam.fov = 36.0
	for layer in _arena.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for id in characters:
		CharacterRegistry.apply_to(player, StringName(id))
		for weapon in weapons:
			player.set_loadout(WeaponRegistry.build_loadout([StringName(weapon)]))
			player.reset_player()
			player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
			await _secs(0.5)
			await _view_shot(player, "weaponview_%s_%s_idle" % [id, weapon])
			await _side_shot(player, "weaponside_%s_%s_idle" % [id, weapon])
			await _game_shot(player, "gameplay_%s_%s_idle" % [id, weapon])
			_key(player, KEY_J, true)
			_key(player, KEY_J, false)
			await _secs(0.16)
			await _view_shot(player, "weaponview_%s_%s_swing" % [id, weapon])
			await _game_shot(player, "gameplay_%s_%s_swing" % [id, weapon])
			await _secs(1.0)

func _view_shot(player: Node, file: String) -> void:
	var motor := player.get_node("Motor") as Node3D
	_cam.look_at_from_position(motor.global_position + Vector3(3.2, 1.6, -5.2), motor.global_position + Vector3(0, 0.45, 0))
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("SAVED ", file)

## The combat camera's pose (orthographic, size 14, yaw 45, pitch 52, boom 26.1), cropped around the player
## and doubled so the weapon is judged at the size the player actually sees it.
func _game_shot(player: Node, file: String) -> void:
	var motor := player.get_node("Motor") as Node3D
	var focus := motor.global_position + Vector3(0, 0.3, 0)
	var yaw := deg_to_rad(45.0)
	var pitch := deg_to_rad(52.0)
	var boom := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)).normalized() * 26.1
	var saved_fov := _cam.fov
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 14.0
	_cam.global_position = focus + boom
	_cam.global_rotation = Vector3(-pitch, yaw, 0.0)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var c := img.get_size() / 2
	var crop := img.get_region(Rect2i(c.x - 160, c.y - 120, 320, 240))
	crop.resize(960, 720, Image.INTERPOLATE_LANCZOS)
	crop.save_png("%s/%s.png" % [_out, file])
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = saved_fov
	print("SAVED ", file)

## Low view along the combat camera heading (yaw 45), for judging how the weapon is held.
func _side_shot(player: Node, file: String) -> void:
	var motor := player.get_node("Motor") as Node3D
	_cam.look_at_from_position(motor.global_position + Vector3(4.0, 1.1, 4.0), motor.global_position + Vector3(0, 0.3, 0))
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("SAVED ", file)
