extends SceneTree

# Windowed: Gravechain light attack, prints SwordTrail visibility per frame and saves frames while the ribbon is up.
#   godot --path . --script res://tests/tools/capture/whip_trail_capture.gd -- <out_dir> [weapon_id] [zoom]

var _player: Node3D

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://"
	var id := args[1] if args.size() > 1 else "chain_whip"
	var zoom := float(args[2]) if args.size() > 2 else 9.0
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	for i in 30:
		await physics_frame
	_player = arena.get("player")
	_player.set_loadout(WeaponRegistry.build_loadout([&"katana", StringName(id)]))
	var cam := root.get_viewport().get_camera_3d()
	cam.size = zoom
	for g in arena.get("grunts"):
		g.global_position = Vector3(40, 0, 40)
	for i in 10:
		_player.set("_invuln_left", 100000)
		await physics_frame
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	for i in 20:
		_player.set("_invuln_left", 100000)
		await physics_frame
	var trail := _player.get_node("SwordTrail") as SwordTrail
	print("trail base=", trail._base, " tip=", trail._tip)
	# Warm-up swing first so first-use shader compiles do not skew the sampled frames.
	_key(KEY_J, true)
	_key(KEY_J, false)
	for i in 60:
		_player.set("_invuln_left", 100000)
		await physics_frame
		await process_frame
	_key(KEY_J, true)
	_key(KEY_J, false)
	var shots := 0
	var images := {}
	for f in 40:
		_player.set("_invuln_left", 100000)
		await physics_frame
		await process_frame
		var rn = _player.get("action_runner")
		print("f", f, " vis=", trail.visible, " fade=", trail._fade, " samples=", trail._bases.size(), " emitting=", trail._emitting, " el=", rn.elapsed_ticks)
		if trail.is_trail_visible() and shots < 6:
			images[f] = root.get_texture().get_image()
			shots += 1
	for f in images:
		(images[f] as Image).save_png("%s/trail_%s_%d.png" % [out, id, f])
	quit(0)
