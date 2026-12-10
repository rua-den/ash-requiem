extends SceneTree

# Windowed capture of the fighter select screen.
#   godot --path . --resolution 1920x1080 --script res://tests/tools/capture/char_select_capture.gd -- <out.png> [armory]

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://char_select.png"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(4)
	if args.size() > 1 and args[1] == "armory":
		menu.armory.open(AshArmory.Tab.CHARACTERS)
		menu.armory.select(&"kagari")
	elif args.size() > 1 and args[1] == "controls":
		menu.controls_menu.open()
		menu.controls_menu._start_listening("heavy_attack")
		menu.controls_menu.apply_rebind(KEY_J)
	else:
		menu.open_character_select(PlaytestSession.Mode.TRAINING)
	await _frames(40)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	quit(0)
