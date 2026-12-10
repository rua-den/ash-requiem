extends SceneTree

# Windowed capture of the Ashen Longbow on a rigged character: carried, mid-draw, full draw, release, light shot.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/bow_capture.gd -- <out_dir> [character_id]
# Writes bow_<phase>_{front,side}.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const KEY_J := 74
const KEY_K := 75

var _out := "user://"
var _arena: Node
var _cam: Camera3D
var _player: Node

func _initialize() -> void:
	call_deferred("_run")

func _secs(s: float) -> void:
	var t := 0.0
	while t < s:
		await process_frame
		t += root.get_process_delta_time()

func _key(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	_player.collector.accept_input_event(e)

func _shots(phase: String) -> void:
	var motor := _player.get_node("Motor") as Node3D
	var face := Vector3(motor.facing.x, 0.0, motor.facing.z) if motor.get("facing") is Vector3 else Vector3.FORWARD
	if face.length() < 0.01:
		face = Vector3.FORWARD
	face = face.normalized()
	var side := face.cross(Vector3.UP).normalized()
	var base := motor.global_position
	var views := {
		"front": [base + face * 4.6 + side * 2.0 + Vector3(0, 0.6, 0), base + Vector3(0, 0.1, 0)],
		"side": [base - side * 5.0 + Vector3(0, 0.3, 0) + face * 0.4, base + Vector3(0, 0.1, 0) + face * 0.4],
		"close": [base - side * 2.4 + Vector3(0, 0.5, 0) + face * 0.6, base + Vector3(0, 0.45, 0) + face * 0.35],
		"back": [base - face * 4.6 - side * 2.0 + Vector3(0, 0.8, 0), base + Vector3(0, 0.1, 0) + face * 0.5],
	}
	for view in views:
		_cam.look_at_from_position(views[view][0], views[view][1])
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/bow_%s_%s.png" % [_out, phase, view])
	print("SAVED ", phase)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	var character := StringName(args[1]) if args.size() > 1 else &"ronin"
	CharacterRegistry.config_path = "user://bow_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _secs(0.2)
	_player = _arena.player
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_arena.add_child(_cam)
	_cam.make_current()
	for layer in _arena.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	CharacterRegistry.apply_to(_player, character)
	_player.set_loadout(WeaponRegistry.build_loadout([&"bow"]))
	_player.reset_player()
	_player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
	await _secs(0.6)
	await _shots("1_idle")
	_key(KEY_K, true)
	await _secs(0.2)
	await _shots("2_draw_early")
	await _secs(0.5)
	await _shots("3_draw_mid")
	await _secs(1.1)
	await _shots("4_full_draw")
	_key(KEY_K, false)
	await _secs(0.07)
	await _shots("5_release")
	await _secs(0.12)
	await _shots("6_release_follow")
	await _secs(1.0)
	_key(KEY_J, true)
	_key(KEY_J, false)
	await _secs(0.07)
	await _shots("7_light_draw")
	await _secs(0.1)
	await _shots("8_light_release")
	quit(0)
