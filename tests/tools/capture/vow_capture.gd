extends SceneTree

# Windowed capture of the Vow picker (over the main menu) and the results screen with Vows (dummy numbers, nothing is written).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/vow_capture.gd -- <out_dir>

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(path: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)
	print("SAVED ", path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "user://"
	SkillTreeFlags.enabled = true
	SkillRuntime.profile = SkillProfile.new()
	IsolatedUserConfig.begin("vow_capture")
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(5)
	VowRun.set_picked([&"hastened_dead", &"no_mercy"])
	menu._pending_mode = PlaytestSession.Mode.PLAY
	menu._box.visible = false
	menu._footer.visible = false
	menu._on_character_confirmed(&"warden")
	menu.vow_picker._vow_buttons[&"fading_souls"].grab_focus()
	await _shot(dir + "/vow_picker.png")
	menu.queue_free()
	await _frames(3)
	var screen := AshResultsScreen.new()
	root.add_child(screen)
	await _frames(3)
	screen.show_results({"outcome": "VICTORY", "rank": "S", "max_combo": 23, "issen_true": 3, "issen_deflect": 2, "issen_chain": 1,
		"damage_taken": 36.0, "time": 214.0, "kills": 12, "vows": ["hastened_dead", "no_mercy"], "vow_multiplier": 1.25,
		"economy": {
			"cinders": {"base": 11, "loss_permille": 1000, "rank_permille": 1250, "vow_permille": 1250, "total": 17, "balance": 52},
			"mastery": {
				"edge": {"xp": 62, "total": 230, "rank_before": 0, "rank": 1},
				"vigil": {"xp": 41, "total": 141, "rank_before": 0, "rank": 0},
				"pyre": {"xp": 88, "total": 288, "rank_before": 1, "rank": 1},
			}}})
	await _shot(dir + "/vow_results.png")
	IsolatedUserConfig.end()
	quit(0)
