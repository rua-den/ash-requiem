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
	elif root.gui_get_focus_owner() != menu.tutorial_button:
		fails += 1
		print("SHELL_SMOKE FAIL tutorial not focused")
	else:
		print("SHELL_SMOKE PASS menu buttons=%d" % focusable)
	fails += await _controls_checks(menu)
	menu.queue_free()
	await process_frame

	var arena_ok := ResourceLoader.exists("res://game/player/player_combat.tscn") and ResourceLoader.exists("res://game/enemy/grunt.tscn")
	var arena_scene := load("res://game/playtest/playtest_arena.tscn") as PackedScene
	if arena_scene == null:
		fails += 1
		print("SHELL_SMOKE FAIL arena load")
	else:
		PlaytestSession.intro_seen = true  # the premise card gates the encounter; this smoke checks composition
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

func _controls_checks(menu: Node) -> int:
	var fails := 0
	InputSettings.config_path = "user://test_input_settings.cfg"
	var cfg_abs := ProjectSettings.globalize_path(InputSettings.config_path)
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	InputSettings.apply_saved()
	menu._on_controls()
	await process_frame
	if not menu.controls_menu.visible:
		fails += 1
		print("SHELL_SMOKE FAIL controls menu not visible")
	var hud_scene := load("res://game/ui/playtest_hud.tscn") as PackedScene
	var hud := hud_scene.instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame
	var checks := {}
	checks["default J"] = InputSettings.get_binding_text("attack") == "J"
	menu.controls_menu._start_listening("attack")
	menu.controls_menu.apply_rebind(KEY_Y)
	await process_frame
	await process_frame
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_Y
	ev.pressed = true
	checks["InputMap has Y"] = InputMap.event_is_action(ev, "attack")
	checks["binding text Y"] = InputSettings.get_binding_text("attack") == "Y"
	checks["quick help text shows Y"] = hud.controls_text().contains("Y light")
	checks["gamepad kept"] = InputMap.action_get_events("attack").size() >= 2
	# conflict: heavy_attack -> U is rejected (attack keeps Y, heavy_attack keeps K)
	var rejected := InputSettings.set_binding("heavy_attack", KEY_Y)
	checks["conflict rejected"] = rejected == "attack" and InputSettings.get_binding_text("attack") == "Y" and InputSettings.get_binding_text("heavy_attack") == "K"
	checks["config saved"] = FileAccess.file_exists(InputSettings.config_path)
	InputSettings.reset_to_defaults()
	await process_frame
	await process_frame
	checks["reset J"] = InputSettings.get_binding_text("attack") == "J" and InputSettings.get_binding_text("heavy_attack") == "K"
	checks["quick help text shows J"] = hud.controls_text().contains("J light")
	checks["shake default"] = GameSettings.screen_shake_enabled()
	GameSettings.set_screen_shake_enabled(false)
	checks["shake off"] = not GameSettings.screen_shake_enabled()
	menu.controls_menu.close()
	checks["menu restored"] = menu._box.visible
	for name in checks:
		if checks[name]:
			print("SHELL_SMOKE PASS controls %s" % name)
		else:
			fails += 1
			print("SHELL_SMOKE FAIL controls %s" % name)
	hud.queue_free()
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	InputSettings.config_path = "user://input_settings.cfg"
	return fails
