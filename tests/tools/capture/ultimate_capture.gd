extends SmokeBase
## The Demon Energy meter and the Ultimate at the real arena camera. Needs a real renderer:
## godot --fixed-fps 60 --resolution 1920x1080 --path . --script res://tests/tools/capture/ultimate_capture.gd -- <output_dir> [ronin|kagari]

const ARENA: PackedScene = preload("res://game/playtest/playtest_arena.tscn")

var _out: String
var _who: String


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Pass an output directory and use a real renderer.")
		quit(1)
		return
	_out = args[0]
	_who = args[1] if args.size() > 1 else "ronin"
	DirAccess.make_dir_recursive_absolute(_out)
	IsolatedUserConfig.begin("ultimate_capture")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	seed(5)
	var arena: Node3D = ARENA.instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	arena.set_physics_process(false)
	var player := arena.get("player") as Node3D
	input_target = player
	if _who != "ronin":
		CharacterRegistry.apply_to(player, StringName(_who))
	await _frames(20)
	var origin: Vector3 = player.motor.global_position
	var enemies: Array = []
	for spot: Array in [[&"elite", Vector3(0, 0, -2.6)], [&"grunt", Vector3(2.8, 0, 0.4)], [&"grunt", Vector3(-2.4, 0, -1.2)], [&"grunt", Vector3(-1.0, 0, 3.0)]]:
		var enemy := arena.call("spawn_enemy", spot[0], Vector3(origin.x + spot[1].x, 0.0, origin.z + spot[1].z)) as Node3D
		enemy.set_physics_process(false)
		enemies.append(enemy)
	player.motor.facing = Vector3.FORWARD
	var energy: AshDemonEnergy = player.get("demon_energy")
	energy.add(energy.tuning.max_energy * 0.45)
	await _frames(60)
	await _shot("0_meter_partial")
	energy.add(energy.tuning.max_energy)
	await _frames(20)
	await _shot("1_meter_ready")
	_key(KEY_V, true)
	_key(KEY_V, false)
	var tick := 0
	for mark: Array in [[8, "2_windup_early"], [24, "3_windup_late"], [29, "4_strike"], [35, "5_burst"], [46, "6_after"]]:
		while tick < int(mark[0]):
			await physics_frame
			tick += 1
		await _shot(mark[1])
		tick += 1
	_check(player.get_state_label() == "attack:ultimate_heavy_spin" or player.get_state_label() == "idle", "the Ultimate ran: " + player.get_state_label())
	IsolatedUserConfig.end()
	_finish("ULTIMATE_CAPTURE")


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _who, label])
