extends SceneTree

# Non-headless visual capture of the real arena (PLAY mode).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/visual_capture.gd -- <out_dir> [wait_seconds] [x,z]
# Writes visual_full.png, visual_close.png (centre crop, 2x) and prints the FPS after warmup.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://"
	var wait := float(args[1]) if args.size() > 1 else 3.0
	var suffix := "_edge" if args.size() > 2 else ""
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	if args.size() > 2:
		var xz := args[2].split(",")
		var motor := arena.get("player").get_node("Motor") as Node3D
		motor.position = Vector3(float(xz[0]), 0.9, float(xz[1]))
	var t := 0.0
	while t < wait:
		await process_frame
		t += root.get_process_delta_time()
	var frames := 0
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 2000:
		await process_frame
		frames += 1
	print("FPS_ENGINE ", Engine.get_frames_per_second(), " measured ", float(frames) / 2.0)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir + "/visual_full%s.png" % suffix)
	var w := img.get_width()
	var h := img.get_height()
	var crop := img.get_region(Rect2i(w / 2 - 240, h / 2 - 150, 480, 300))
	crop.resize(960, 600, Image.INTERPOLATE_LANCZOS)
	crop.save_png(out_dir + "/visual_close%s.png" % suffix)
	print("SAVED ", w, "x", h)
	quit(0)
