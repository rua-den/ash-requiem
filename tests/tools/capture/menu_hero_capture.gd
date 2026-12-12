extends SceneTree

# Windowed capture of the main menu (new player, tutorial done) and the results screen (victory, defeat) with the live hero.
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/menu_hero_capture.gd -- <out_dir> [character_id]

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)
	print("SAVED ", path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://menu_hero"
	DirAccess.make_dir_recursive_absolute(out_dir)
	IsolatedUserConfig.begin("menu_hero_capture")
	if args.size() > 1:
		CharacterRegistry.select(StringName(args[1]))
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(40)
	await _shot("%s/menu_new_player.png" % out_dir)
	menu.queue_free()
	await _frames(2)
	GameSettings.set_tutorial_completed(true)
	menu = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(40)
	await _shot("%s/menu_tutorial_done.png" % out_dir)
	menu.queue_free()
	await _frames(2)
	var stats := {"outcome": "VICTORY", "rank": "S", "max_combo": 42, "issen_true": 5, "issen_deflect": 3, "issen_chain": 2, "damage_taken": 120.0, "time": 187.0, "kills": 31}
	for outcome in ["VICTORY", "DEFEAT"]:
		var results := AshResultsScreen.new()
		root.add_child(results)
		stats["outcome"] = outcome
		results.show_results(stats)
		await _frames(40)
		await _shot("%s/results_%s.png" % [out_dir, outcome.to_lower()])
		results.queue_free()
		await _frames(2)
	IsolatedUserConfig.end()
	quit(0)
