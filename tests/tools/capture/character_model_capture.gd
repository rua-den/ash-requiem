extends SceneTree

# Windowed capture of the rigged character models: idle, mid-swing, run and guard per character.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/character_model_capture.gd -- <out_dir>
# Writes charmodel_<id>_{idle,swing,run,guard}.png.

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
