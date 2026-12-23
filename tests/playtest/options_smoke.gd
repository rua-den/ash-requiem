extends SceneTree
## Slice options: persisted shake/effects/damage-number settings, camera shake, endless menu entry,
## run-end input lock and results-screen accept grace.
##   godot --headless --path . --script res://tests/playtest/options_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _run() -> void:
	InputSettings.config_path = "user://test_options_settings.cfg"
	var cfg_abs := ProjectSettings.globalize_path(InputSettings.config_path)
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	GameSettings.reload()
	_test_persistence()
	await _test_settings_screen()
	await _test_camera_shake()
	await _test_menu_endless()
	await _test_run_end_lock()
	await _test_results_grace()
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	print("OPTIONS_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _test_persistence() -> void:
	_check(GameSettings.shake_percent() == 100 and GameSettings.effects_level() == 1 and GameSettings.damage_numbers_enabled(), "defaults: shake 100, effects Normal, numbers on")
	GameSettings.set_shake_percent(40)
	GameSettings.set_effects_level(2)
	GameSettings.set_damage_numbers_enabled(false)
	GameSettings.reload()  # force a re-read from disk
	_check(GameSettings.shake_percent() == 40, "shake persists")
	_check(GameSettings.effects_level() == 2 and is_equal_approx(GameSettings.effects_scale(), 1.5), "effects level persists")
	_check(not GameSettings.damage_numbers_enabled(), "damage numbers off persists")
	_check(AshDamageNumber.spawn(root, Vector3.ZERO, 5.0) == null, "no damage number when disabled")
	GameSettings.set_screen_shake_enabled(false)
	GameSettings.reload()
	_check(GameSettings.shake_percent() == 0 and not GameSettings.screen_shake_enabled(), "legacy off maps to persisted 0 %")
	GameSettings.set_screen_shake_enabled(true)
	GameSettings.set_damage_numbers_enabled(true)
	GameSettings.set_effects_level(1)

func _test_settings_screen() -> void:
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	var no_pad: bool = Input.get_connected_joypads().is_empty()
	if no_pad:
		var row := menu.find_child("GamepadStatus", true, false) as Label
		_check(row != null and row.text == "No gamepad detected", "gamepad row says no gamepad detected")
		_check((menu.find_child("RumbleTest", true, false) as Button).disabled, "rumble test disabled without a pad")
	_check(ControlsMenu.gamepad_status_text([] as Array[int]) == "No gamepad detected", "status text for an empty pad list")
	_check(ControlsMenu.gamepad_status_text([0] as Array[int]).begins_with("Connected: "), "status text for a connected pad")
	# widget -> GameSettings round-trip for the controller and visuals rows
	menu.shake_slider.value = 30
	menu._rumble_slider.value = 40
	menu._toggle_rumble()
	menu._toggle_numbers()
	menu._effects_buttons[2].pressed.emit()
	GameSettings.reload()
	_check(GameSettings.shake_percent() == 30 and GameSettings.rumble_percent() == 40, "shake and rumble strength sliders persist")
	_check(not GameSettings.rumble_enabled() and not GameSettings.damage_numbers_enabled(), "rumble and number switches persist")
	_check(GameSettings.effects_level() == 2, "effects segment persists")
	var lit := func() -> Array: return menu._effects_buttons.map(func(b: Button) -> bool: return b.button_pressed)
	menu._effects_buttons[0].grab_focus()
	var key := InputEventKey.new()
	key.physical_keycode = InputSettings.current_key("attack") as Key
	key.keycode = key.physical_keycode
	key.pressed = true
	menu._input(key)
	_check(GameSettings.effects_level() == 0 and lit.call() == [true, false, false], "attack key confirm lights the saved effects level %s" % str(lit.call()))
	for i in 2: # Enter on the already lit segment must not switch it off
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		var up := enter.duplicate() as InputEventKey
		up.pressed = false
		Input.parse_input_event(up)
		await process_frame
		await process_frame
	_check(GameSettings.effects_level() == 0 and lit.call() == [true, false, false], "Enter on the lit segment keeps it lit %s" % str(lit.call()))
	_check(menu._scale_opt.item_count == GameSettings.RENDER_SCALES.size() + 1 and menu._scale_opt.selected == 0
		and menu._scale_opt.get_item_text(0).begins_with("Auto ("), "render scale defaults to Auto and names its step")
	menu.refresh()
	_check(menu._rumble_slider.value == 40 and menu.shake_slider.value == 30, "menu reloads saved values")
	GameSettings.set_rumble_enabled(true)
	GameSettings.set_rumble_percent(100)
	GameSettings.set_damage_numbers_enabled(true)
	GameSettings.set_effects_level(1)
	GameSettings.set_shake_percent(100)
	menu.queue_free()

func _test_camera_shake() -> void:
	var rig := (load("res://game/camera/combat_camera.tscn") as PackedScene).instantiate() as AshCombatCamera
	root.add_child(rig)
	await process_frame
	GameSettings.set_shake_percent(100)
	AshCombatCamera.request_shake(1.0)
	rig.apply_shake(1.0 / 60.0)
	_check(absf(rig.camera.h_offset) + absf(rig.camera.v_offset) > 0.0, "shake 100 offsets the camera on a hit")
	GameSettings.set_shake_percent(0)
	AshCombatCamera.request_shake(1.0)
	AshHitSpark.spawn(root, Vector3.ZERO, Vector3.ZERO)  # a real hit path too
	for i in 5:
		rig.apply_shake(1.0 / 60.0)
		_check(rig.camera.h_offset == 0.0 and rig.camera.v_offset == 0.0, "shake 0 keeps camera offset zero (%d)" % i)
	rig.queue_free()
	GameSettings.set_shake_percent(100)

func _test_menu_endless() -> void:
	PlaytestSession.endless = false
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_endless()
	_check(PlaytestSession.endless and menu.character_select.visible, "Endless menu path sets endless and opens fighter select")
	menu._on_play()
	_check(not PlaytestSession.endless, "normal Play clears endless")
	menu._on_endless()
	menu._on_lab()
	_check(not PlaytestSession.endless and PlaytestSession.is_lab(), "Enter Lab clears endless and selects Lab practice")
	menu.queue_free()
	await process_frame
	PlaytestSession.endless = false

func _new_arena() -> Node:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.fixed_seed = 7
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 120:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	return arena

func _test_run_end_lock() -> void:
	var arena := await _new_arena()
	var collector: Node = arena.player.get("collector")
	_check(collector.is_processing_input(), "input live before the run ends")
	arena._finish("DEFEAT")
	await physics_frame
	_check(not collector.is_processing_input() and not collector.get_held(&"attack"), "player combat input locked once finished")
	arena.queue_free()
	await process_frame
	PlaytestSession.fixed_seed = -1

func _test_results_grace() -> void:
	var results := AshResultsScreen.new()
	root.add_child(results)
	var restarts := [0]
	results.restart_requested.connect(func() -> void: restarts[0] += 1)
	results.show_results({"outcome": "VICTORY"})
	results.restart_button.pressed.emit()
	_check(restarts[0] == 0 and not results.accepting_input(), "restart ignored inside the 0.6 s grace")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 700:
		await process_frame
	results.restart_button.pressed.emit()
	_check(restarts[0] == 1 and results.accepting_input(), "restart works after the grace %s %s" % [restarts[0], results.accepting_input()])
	results.queue_free()
