extends SceneTree

# Windowed capture of every weapon's guard pose (front and side).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/guard_capture.gd -- <out_dir> [character_id]
# Writes guard_<weapon>_{front,side}.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const WEAPONS: Array[StringName] = [&"katana", &"twin_blades", &"gauntlets", &"chain_whip", &"bow"]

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

func _guard(pressed: bool) -> void:
	var key := KEY_K
	for e in InputMap.action_get_events(&"guard"):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	var character := StringName(args[1]) if args.size() > 1 else &"ronin"
	CharacterRegistry.config_path = "user://guard_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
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
	for id in WEAPONS:
		_player.set_loadout(WeaponRegistry.build_loadout([id]))
		_player.reset_player()
		_player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
		await _secs(0.5)
		_guard(true)
		await _secs(0.5)
		var motor := _player.get_node("Motor") as Node3D
		var face := -motor.global_basis.z
		var side := face.cross(Vector3.UP).normalized()
		var base := motor.global_position
		var views := {
			"front": [base + face * 6.0 + side * 1.0 + Vector3(0, 0.7, 0), base + Vector3(0, 0.3, 0)],
			"side": [base - side * 5.5 + Vector3(0, 0.5, 0), base + Vector3(0, 0.3, 0)],
		}
		for view in views:
			_cam.look_at_from_position(views[view][0], views[view][1])
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s/guard_%s_%s.png" % [_out, id, view])
		_guard(false)
		await _secs(0.4)
		print("SAVED ", id)
	quit(0)
