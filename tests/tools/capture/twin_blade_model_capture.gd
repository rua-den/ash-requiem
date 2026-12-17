extends SceneTree

# Renders the Ember and Rime falchions side by side on a dark ground: blade-plane view and 3/4 view.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/twin_blade_model_capture.gd -- <out_dir>

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.04, 0.03, 0.05)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.4, 0.4, 0.5)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sun)
	var ember := TwinBladeModel.build(TwinRig.EMBER_SPEC)
	var rime := TwinBladeModel.build(TwinRig.RIME_SPEC)
	root.add_child(ember)
	root.add_child(rime)
	ember.position = Vector3(-0.35, 0.0, 0.0)
	rime.position = Vector3(0.35, 0.0, 0.0)
	var cam := Camera3D.new()
	cam.fov = 35.0
	root.add_child(cam)
	cam.make_current()
	var views := {
		"plane": [Vector3(0, -0.02, 1.6), Vector3(0, -0.02, 0)],
		"three_quarter": [Vector3(0.7, 0.5, 1.3), Vector3(0, -0.02, 0)],
		"far": [Vector3(0, -0.02, 6.0), Vector3(0, -0.02, 0)],
	}
	for v in views:
		cam.look_at_from_position(views[v][0], views[v][1])
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/model_%s.png" % [out, v])
	quit(0)
