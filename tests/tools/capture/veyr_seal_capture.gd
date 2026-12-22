extends SceneTree
## Renders every beat of the B01C seal scene from the real Bellfoundry map with the game camera.
## Needs a real window:
##   godot --path . -s res://tests/tools/capture/veyr_seal_capture.gd -- <output_dir> [width height] [seconds...]

const BEATS := [0.0, 1.0, 1.9, 2.7, 3.55, 4.6, 5.6, 6.4, 7.2, 7.7, 9.6]

var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("veyr_seal")
	var size := Vector2i(1280, 720)
	if args.size() > 2:
		size = Vector2i(int(args[1]), int(args[2]))
	var beats: Array = BEATS
	if args.size() > 3:
		beats = []
		for index in range(3, args.size()):
			beats.append(float(args[index]))
	DirAccess.make_dir_recursive_absolute(_out)
	IsolatedUserConfig.begin("veyr_seal_capture")
	VeyrChapter.save_path = "user://veyr_seal_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	VeyrChapter.replay()
	var run := VeyrChapter.run
	run.complete_opening()
	# A committed, not yet shown ending: the map resumes straight into the scene.
	run.current_map = 2
	run.cleared_groups["04c"] = true
	run.cleared_groups["05e"] = true
	run.cleared_groups["06"] = true
	run.chapter_complete = true
	root.size = size
	# Borderless, or the desktop clamps a 1080p window to what fits between its bars.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(DisplayServer.screen_get_position())
	DisplayServer.window_set_size(size)
	root.msaa_3d = Viewport.MSAA_4X
	change_scene_to_file(VeyrChapter.MAP_TWO_SCENE)
	await scene_changed
	var arena := current_scene
	for i in 20:
		await process_frame
	var scene: Node = arena._campaign_route._subdual
	scene.set_physics_process(false)
	arena._campaign_route._outro_left = 1000.0
	var strip := OS.get_environment("SEAL_STRIP")
	if strip != "": # "from,to,step": a dense run of frames to check motion
		var range_of := strip.split(",")
		beats = []
		var at := float(range_of[0])
		while at <= float(range_of[1]) + 0.001:
			beats.append(at)
			at += float(range_of[2])
	for beat: float in beats:
		scene.seek(beat)
		arena.camera_rig.reset_physics_interpolation()
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := "%dp_%05.2f.png" % [size.y, beat]
		print("SHOT ", file, " err=", root.get_texture().get_image().save_png(_out.path_join(file)))
	IsolatedUserConfig.end()
	quit(0)
