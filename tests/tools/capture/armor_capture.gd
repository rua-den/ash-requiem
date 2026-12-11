extends SceneTree

# Windowed preview of the Quaternius armor kit: each variant, Idle, Sword_Attack and Sprint (played live so cloth sways), front/side/back.
#   godot --path . --resolution 600x900 --script res://tests/tools/capture/armor_capture.gd -- <out_dir>
# Writes armor_<variant>_<clip>_<angle>.png (plus armor_none_* for the bare body).

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := "user://"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var view := SubViewport.new()
	view.size = Vector2i(600, 900)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.09, 0.11)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.45, 0.5)
	env.environment = e
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	view.add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-20, 150, 0)
	back.light_energy = 0.5
	back.light_color = Color(1.0, 0.6, 0.35)
	view.add_child(back)
	var model := (load("res://game/characters/models/superhero_male_rigged.tscn") as PackedScene).instantiate() as SuperheroRigged
	view.add_child(model)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.position = Vector3(0, 0.95, 2.6)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	for i in 5:
		await process_frame
	var variants: Array[StringName] = [&"none"]
	variants.append_array(AshArmorKit.variants())
	var clips := {"Idle": 0.3, "Sword_Attack": 0.35, "Sprint": -1.0}
	for variant in variants:
		if variant == &"none":
			AshArmorKit.clear(model.skeleton)
		else:
			AshArmorKit.apply(model.skeleton, variant)
		for clip in clips.keys():
			model.animation_player.play(clip)
			if clips[clip] >= 0.0:
				model.animation_player.seek(clips[clip], true)
			else:
				for i in 40:
					await process_frame
			for angle in [0, 90, 180]:
				model.rotation_degrees.y = angle
				for i in 4:
					await process_frame
				view.get_texture().get_image().save_png("%s/armor_%s_%s_%d.png" % [out, variant, clip, angle])
	quit()
