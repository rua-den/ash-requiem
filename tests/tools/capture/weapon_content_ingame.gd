extends SceneTree

# Windowed in-game screenshots: playtest arena, loadout [katana, <weapon>], Tab-switch, real attacks.
#   godot --path . --script res://tests/tools/capture/weapon_content_ingame.gd -- <out_dir> <weapon_id> [zoom]

var _player: Node3D
var _arena: Node
var _out := ""
var _id := ""

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _frames(n: int) -> void:
	for i in n:
		_player.set("_invuln_left", 100000)
		await physics_frame

func _shot(label: String) -> void:
	await process_frame
	await process_frame
	var path := "%s/weapons_ingame_%s_%s.png" % [_out, _id, label]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	_id = args[1] if args.size() > 1 else "gauntlets"
	var zoom := float(args[2]) if args.size() > 2 else 8.0
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	for i in 30:
		await physics_frame
	_player = _arena.get("player")
	_player.set_loadout(WeaponRegistry.build_loadout([&"katana", StringName(_id)]))
	var cam := root.get_viewport().get_camera_3d()
	if cam != null:
		cam.size = zoom
	await _frames(10)
	_tap(KEY_TAB)
	await _frames(20)
	await _shot("0_idle")
	var grunts: Array = _arena.get("grunts")
	var target: Node3D = grunts[0] if not grunts.is_empty() else null
	if target != null:
		target.global_position = _player.motor.global_position + Vector3(0, 0, -1.6 if _id != "chain_whip" else -3.5)
	await _frames(2)
	match _id:
		"gauntlets":
			_tap(KEY_J)
			await _frames(8)
			await _shot("1_jab")
			await _frames(14)
			_tap(KEY_J)
			await _frames(9)
			await _shot("2_hook")
			await _frames(30)
			_key(KEY_K, true)
			await _frames(60)
			await _shot("3_charge")
			if target != null and is_instance_valid(target):
				target.global_position = _player.motor.global_position + Vector3(0, 0, -1.4)
			_key(KEY_K, false)
			await _frames(14)
			await _shot("4_dive")
		"twin_blades":
			_tap(KEY_J)
			await _frames(7)
			await _shot("1_fire_slash")
			_tap(KEY_J)
			await _frames(15)
			await _shot("2_ice_slash")
			await _frames(8)
			if target != null and is_instance_valid(target):
				target.status.apply_burn(5.0, 3.0)
			await _frames(10)
			await _shot("3_burn")
			await _frames(40)
			if target != null and is_instance_valid(target):
				target.status.clear()
				target.status.apply_chill(0.4, 3.0)
			await _frames(10)
			await _shot("4_chill")
			if target != null and is_instance_valid(target):
				target.status.apply_burn(5.0, 3.0)
				target.status.shatter()
			await _frames(6)
			await _shot("5_shatter")
			await _frames(40)
			_tap(KEY_K)
			await _frames(30)
			await _shot("6_orbit")
		"chain_whip":
			_tap(KEY_J)
			await _frames(9)
			await _shot("1_sweep")
			await _frames(30)
			_tap(KEY_K)
			await _frames(14)
			await _shot("2_grapple")
			await _frames(5)
			await _shot("2b_grapple")
			await _frames(40)
			_tap(KEY_J)
			await _frames(2)
			_tap(KEY_J)
			await _frames(30)
			_key(KEY_K, true)
			_key(KEY_K, false)
			await _frames(20)
			await _shot("3_spin")
	quit(0)
