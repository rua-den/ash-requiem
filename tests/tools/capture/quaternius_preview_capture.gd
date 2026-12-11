extends SceneTree

# Windowed preview of the (unused) Quaternius Superhero base body: three clips, three angles.
#   godot --path . --resolution 600x900 --script res://tests/tools/capture/quaternius_preview_capture.gd -- <out_dir>
# Writes quaternius_<clip>_<angle>.png.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := "user://"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.09, 0.11)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	root.add_child(sun)
	var model := (load("res://game/characters/models/superhero_male_rigged.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 0.95, 2.1)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	for i in 5:
		await process_frame
	var clips := {"Idle": 0.3, "Sword_Attack": 0.35, "Jog_Fwd": 0.2}
	for clip in clips.keys():
		model.animation_player.play(clip)
		model.animation_player.seek(clips[clip], true)
		for angle in [0, 50, 180]:
			model.rotation_degrees.y = angle
			for i in 4:
				await process_frame
			root.get_texture().get_image().save_png("%s/quaternius_%s_%d.png" % [out, clip, angle])
	quit()
