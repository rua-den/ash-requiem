extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var fails := 0
	var menu_scene := load("res://game/ui/main_menu.tscn") as PackedScene
	if menu_scene == null:
		print("SHELL_SMOKE FAIL menu load")
		quit(1)
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var focusable := 0
	for b in menu.buttons:
		if b.focus_mode != Control.FOCUS_NONE:
			focusable += 1
	if focusable < 4:
		fails += 1
		print("SHELL_SMOKE FAIL menu focusable buttons=%d" % focusable)
	elif root.gui_get_focus_owner() != menu.play_button:
		fails += 1
		print("SHELL_SMOKE FAIL play not focused")
	else:
		print("SHELL_SMOKE PASS menu buttons=%d" % focusable)
	menu.queue_free()
	await process_frame

	var arena_ok := ResourceLoader.exists("res://game/player/player_combat.tscn") and ResourceLoader.exists("res://game/enemy/grunt.tscn")
	var arena_scene := load("res://game/playtest/playtest_arena.tscn") as PackedScene
	if arena_scene == null:
		fails += 1
		print("SHELL_SMOKE FAIL arena load")
	else:
		var arena := arena_scene.instantiate()
		root.add_child(arena)
		for i in 60:
			await physics_frame
		if not arena_ok:
			print("SHELL_SMOKE SKIP arena (player/grunt scenes missing; shell loaded only)")
		elif not arena.ready_ok or arena.grunts.is_empty():
			fails += 1
			print("SHELL_SMOKE FAIL arena ready=%s grunts=%d" % [arena.ready_ok, arena.grunts.size()])
		else:
			print("SHELL_SMOKE PASS arena wave=%d grunts=%d" % [arena.wave, arena.grunts.size()])
		arena.queue_free()
		await process_frame
	print("SHELL_SMOKE %s" % ("FAILED" if fails > 0 else "OK"))
	quit(1 if fails > 0 else 0)
