extends SceneTree

# Windowed capture of every guided-tutorial step in the real arena (config redirected, nothing persisted).
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/tutorial_capture.gd -- <out_dir> [pad]

const ARENA := "res://game/playtest/playtest_arena.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)
	print("SAVED ", path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://tutorial"
	DirAccess.make_dir_recursive_absolute(out_dir)
	IsolatedUserConfig.begin("tutorial_capture")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.endless = false
	PlaytestSession.tutorial = true
	PlaytestSession.intro_seen = true
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	var director: AshTutorialDirector = arena.get("tutorial")
	director.step_delay_ticks = 0
	for i in director.steps.size():
		await _ticks(100)
		if i == 0:
			director._idle = AshTutorialDirector.HINT_TICKS - 1
			await _ticks(3)
		await _shot("%s/step_%02d_%s.png" % [out_dir, i + 1, director.current_id()])
		director.skip_step()
	await _ticks(10)
	await _shot("%s/step_%02d_complete.png" % [out_dir, director.steps.size() + 1])
	IsolatedUserConfig.end()
	PlaytestSession.tutorial = false
	quit(0)
