extends SmokeBase
## Run on both checkouts with the same configuration, a real renderer, and a distinct output path:
## godot --fixed-fps 60 --path . --script res://tests/tools/capture/issen_r02_capture.gd -- <output_dir> [true|deflect|guard|heavy|slam] [zoom] [effects] [shake]
## post_00.png is the first rendered frame after the cue is resolved. pre_*.png precede it.
## The guard case omits the attack input and uses Perfect Guard as its timing reference.

const ARENA: PackedScene = preload("res://game/playtest/playtest_arena.tscn")
const CAPTURE_SEED: int = 5
const BEFORE: int = 6
const AFTER: int = 18

var _mode: String
var _out: String
var _guarded: bool
var _event: Dictionary
var _before: Array[Image] = []
var _after: Array[Image] = []
var _player: Node3D

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Pass an output directory and use a real renderer.")
		quit(1)
		return
	_out = ProjectSettings.globalize_path(args[0]) if args[0].begins_with("res://") else args[0]
	_mode = args[1] if args.size() > 1 else "true"
	if _mode not in ["true", "deflect", "guard", "heavy", "slam"]:
		printerr("Choose true, deflect, guard, heavy, or slam.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		printerr("Could not create capture directory: ", _out)
		quit(1)
		return

	IsolatedUserConfig.begin("issen_r02_capture")
	root.size = Vector2i(1280, 720)
	GameSettings.set_camera_zoom(float(args[2]) if args.size() > 2 else 16.5)
	GameSettings.set_effects_level(int(args[3]) if args.size() > 3 else 0)
	GameSettings.set_shake_percent(int(args[4]) if args.size() > 4 else 0)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = CAPTURE_SEED
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	seed(CAPTURE_SEED)
	var arena: Node3D = ARENA.instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	_player = arena.get("player") as Node3D
	input_target = _player
	_check(bool(_player.call("set_loadout", WeaponRegistry.build_loadout([&"katana"]))), "equip Vesper")
	await _frames(60)
	var grunts: Array = arena.get("grunts")
	_check(not grunts.is_empty(), "the PLAY encounter spawned an attacker")
	if grunts.is_empty():
		IsolatedUserConfig.end()
		_finish("ISSEN_R02_CAPTURE")
		return
	var grunt: AshGrunt = grunts[0] as AshGrunt
	_player.connect("issen_performed", _on_confirmed)
	_player.connect("damaged", _on_damaged)
	RenderingServer.frame_post_draw.connect(_capture_frame)
	var ground_case: bool = _mode in ["heavy", "slam"]
	if ground_case:
		await _drive_ground_case(grunts, grunt)
	var pressed: bool = ground_case
	for i: int in 900:
		await physics_frame
		if not pressed and is_instance_valid(grunt):
			var threat: Dictionary = grunt.get_threat()
			if bool(threat.get("in_cue", false)) and (_mode == "true" or float(threat.get("seconds_to_strike", 1.0)) <= 0.1):
				pressed = true
				if _mode == "true":
					_tap(KEY_F)
				else:
					_key(KEY_L, true)
		if _guarded and _mode == "deflect" and _event.is_empty():
			_key(KEY_L, false)
			_tap(KEY_J)
			_guarded = false
		if _after.size() >= AFTER:
			break
	RenderingServer.frame_post_draw.disconnect(_capture_frame)
	_key(KEY_L, false)
	_check(_event.get("kind") == _mode and _after.size() == AFTER, "received the requested event and captured its aftermath")
	for i: int in _before.size():
		_save_frame(_before[i], "pre_%02d.png" % i)
	for i: int in _after.size():
		_save_frame(_after[i], "post_%02d.png" % i)
	var camera: Camera3D = root.get_camera_3d()
	var manifest: Dictionary = {
		"seed": CAPTURE_SEED, "event": _event, "requested": _mode,
		"zoom": camera.size if camera != null else 0.0,
		"effects": GameSettings.effects_level(), "shake": GameSettings.shake_percent(),
		"viewport": str(root.size), "rate": 60, "pre_frames": _before.size(), "post_frames": _after.size(),
	}
	var output: FileAccess = FileAccess.open(_out.path_join("event.json"), FileAccess.WRITE)
	_check(output != null, "write event manifest")
	if output != null:
		output.store_string(JSON.stringify(manifest, "\t") + "\n")
	IsolatedUserConfig.end()
	_finish("ISSEN_R02_CAPTURE")

func _drive_ground_case(grunts: Array, target: AshGrunt) -> void:
	# Use a passive stock attacker at the same distance on both builds.
	for enemy: Node in grunts:
		if enemy is AshGrunt:
			(enemy as AshGrunt).practice_dummy = true
	var motor: AshPlayerMotor = _player.get_node("Motor") as AshPlayerMotor
	motor.facing = Vector3.FORWARD
	var at: Vector3 = motor.global_position + Vector3.FORWARD * 1.25
	at.y = 0.0
	target.global_position = at
	target.reset_physics_interpolation()
	target.hit_taken.connect(_on_ground_hit)
	_player.connect("aerial_event", _on_slam)
	await _frames(8)
	if _mode == "heavy":
		_tap(KEY_K)
	else:
		_tap(KEY_SPACE)
		await _frames(12)
		_tap(KEY_I)

func _on_ground_hit(_enemy: Node, event: Dictionary) -> void:
	if _mode == "heavy" and String(event.get("style_event", "")).contains("heavy"):
		_event = {"kind": "heavy", "tick": _player.get("physics_tick"), "hp_after": event.get("health_after")}

func _on_slam(event: StringName, details: Dictionary) -> void:
	if _mode == "slam" and event == &"slam_land" and int(details.get("hits", 0)) > 0:
		_event = {"kind": "slam", "tick": _player.get("physics_tick"), "hits": details["hits"]}

func _capture_frame() -> void:
	if _after.size() >= AFTER:
		return
	var image: Image = root.get_texture().get_image()
	if _event.is_empty():
		_before.append(image)
		if _before.size() > BEFORE:
			_before.pop_front()
	else:
		_after.append(image)

func _on_confirmed(kind: String, target: Node) -> void:
	var receiver: HitReceiver = target.get_node_or_null("HitReceiver") as HitReceiver
	_event = {"kind": kind, "tick": _player.get("physics_tick"), "hp_after": receiver.health if receiver != null else null}

func _on_damaged(row: Dictionary) -> void:
	if row.get("outcome") != "perfect_guard":
		return
	_guarded = true
	if _mode == "guard":
		_event = {"kind": "guard", "tick": row.get("tick")}

func _save_frame(image: Image, filename: String) -> void:
	_check(image.save_png(_out.path_join(filename)) == OK, "saved " + filename)
