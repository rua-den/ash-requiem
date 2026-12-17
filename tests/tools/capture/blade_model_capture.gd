extends SceneTree

# Windowed turntable-style capture of the katana and the whip head/handle alone on a dark backdrop.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/blade_model_capture.gd -- <out_dir>
# Writes katana_{side,top,three}.png and whip_{side,top,three}.png.

var _out := "user://"

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(cam: Camera3D, from: Vector3, to: Vector3, file: String) -> void:
	cam.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.BACK)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.6)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.make_current()
	var katana := (load("res://game/weapons/katana/katana_rig.tscn") as PackedScene).instantiate()
	root.add_child(katana)
	await _frames(3)
	var c := Vector3(0.5, 0, 0)
	await _shot(cam, c + Vector3(0, 0, 2.6), c, "katana_side")
	await _shot(cam, c + Vector3(0, 2.6, 0.01), c, "katana_top")
	await _shot(cam, c + Vector3(1.4, 1.0, 1.8), c, "katana_three")
	await _shot(cam, Vector3(0, 0.0, 0.7), Vector3(0, 0, 0), "katana_hilt")
	katana.queue_free()
	var whip := (load("res://game/weapons/chain_whip/whip_rig.tscn") as PackedScene).instantiate()
	whip.reach = 1.0
	root.add_child(whip)
	await _frames(3)
	var head := whip.get_node("Chain/Link17/BoneTip") as Node3D
	var h := head.global_position
	await _shot(cam, h + Vector3(0, 0, 1.4), h, "whip_head_side")
	await _shot(cam, h + Vector3(0.5, 1.0, 1.0), h, "whip_head_three")
	await _shot(cam, Vector3(0, 0.2, 1.6), Vector3(0, 0, 0), "whip_handle")
	quit(0)
