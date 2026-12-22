extends SceneTree
## Actual V5/E meshes in broadside, 3/4, and distance views; --icon renders
## the 512px transparent loadout portrait. Run with a real renderer:
## godot --path . --resolution 768x768 --script res://tests/tools/capture/twin_blade_model_capture.gd -- /absolute/output --icon

func _initialize() -> void:
	call_deferred("_run")

func _light(heading: Vector3, energy: float, color: Color) -> void:
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.look_at_from_position(heading, Vector3.ZERO)
	sun.light_energy = energy
	sun.light_color = color

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var icon := args.has("--icon")
	root.transparent_bg = icon
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1a1c23")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce1f4")
	env.ambient_light_energy = 0.8
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("94aacb")
	sky_mat.sky_horizon_color = Color("e6dfdb")
	sky_mat.ground_horizon_color = Color("8a8082")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = env
	root.add_child(world)
	_light(Vector3(-2.5, 4, 3), 2.0, Color("fff0db"))
	_light(Vector3(3, 1, 3), 1.25, Color("d1e4ff"))
	_light(Vector3(1, 3, -3), 1.5, Color("ffffef"))
	var ember := TwinBladeModel.build(TwinRig.EMBER_SPEC)
	var rime := TwinBladeModel.build(TwinRig.RIME_SPEC)
	root.add_child(ember)
	root.add_child(rime)
	ember.position = Vector3(0.082, -0.18, 0)
	rime.position = Vector3(-0.082, -0.16, 0)
	ember.rotation_degrees = Vector3(-14, 0, 72)
	rime.rotation_degrees = Vector3(15, 0, 109)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 0.88
	cam.make_current()
	var views := {"plane": Vector3(0, 0, 3), "three_quarter": Vector3(1.2, 0.25, 2.4), "far": Vector3(0, 0, 3)}
	for v: String in views:
		if v == "far":
			cam.size = 2.7
		cam.look_at_from_position(views[v], Vector3.ZERO)
		for i in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var filename := "model_%s.png" % v
		if icon:
			var rect := img.get_used_rect()
			if not rect.has_area() or rect.size.x >= img.get_width() or rect.size.y >= img.get_height():
				push_error("Empty or clipped icon")
				quit(1)
				return
			var side := ceili(maxf(rect.size.x, rect.size.y) * 1.13)
			var square := Image.create(side, side, false, img.get_format())
			square.blit_rect(img, rect, (Vector2i(side, side) - rect.size) / 2)
			square.resize(512, 512, Image.INTERPOLATE_LANCZOS)
			img = square
			filename = "twin_blades.png"
		if img.save_png(out.path_join(filename)) != OK:
			quit(1)
			return
		if icon:
			break
	quit(0)
