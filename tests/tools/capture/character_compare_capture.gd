extends SceneTree

# Side-by-side of the current KayKit Knight and the alternative Quaternius Superhero in a few clips.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/character_compare_capture.gd -- <out_dir>
# Writes compare_<clip>.png (Knight left, Superhero right).

const KNIGHT := "res://game/characters/models/third_party/kaykit_adventurers/Knight.glb"
const SUPERHERO := "res://game/characters/models/superhero_male_rigged.tscn"
const CLIPS := [["Idle", "Idle", 0.4], ["1H_Melee_Attack_Slice_Horizontal", "Sword_Attack", 0.35], ["Hit_A", "Hit_Chest", 0.2], ["Death_A", "Death01", 1.2]]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.08, 0.08, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.5, 0.5)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.3, 5.2), Vector3(0, 0.85, 0))
	cam.make_current()
	var knight := (load(KNIGHT) as PackedScene).instantiate() as Node3D
	knight.position = Vector3(-0.9, 0, 0)
	knight.scale = Vector3.ONE * 1.25
	root.add_child(knight)
	var hero := (load(SUPERHERO) as PackedScene).instantiate() as Node3D
	hero.position = Vector3(0.9, 0, 0)
	root.add_child(hero)
	await process_frame
	var knight_ap := knight.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var hero_ap := hero.get("animation_player") as AnimationPlayer
	for clip in CLIPS:
		if knight_ap.has_animation(clip[0]):
			knight_ap.play(clip[0])
			knight_ap.seek(clip[2], true)
		hero_ap.play(clip[1])
		hero_ap.seek(clip[2], true)
		knight_ap.pause()
		hero_ap.pause()
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/compare_%s.png" % [out, clip[1]])
		print("SAVED ", clip[1])
	quit(0)
