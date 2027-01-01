extends SmokeBase
## Source-guided HUD/Result readability regression using real UI, live binding updates and synthetic viewport input.
## No native pixel/physical pad claim, no actual settlement call.

func _settle(n: int = 6) -> void:
	for i: int in n:
		await process_frame

func _push(event: InputEvent) -> void:
	for down: bool in [true, false]:
		event.set("pressed", down)
		root.push_input(event, true)
		await process_frame
	await _settle()

func _key_ui(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	await _push(ev)

func _pad(button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	await _push(ev)

func _inside(c: Control) -> bool:
	return is_instance_valid(c) and c.is_visible_in_tree() and root.get_visible_rect().encloses(c.get_global_rect())

func _font(c: Label) -> Color:
	return c.get_theme_color("font_color")

func _run() -> void:
	IsolatedUserConfig.begin("hud_readability")
	InputSettings.reset_to_defaults()
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var hud: CanvasLayer = load("res://game/ui/playtest_hud.gd").new() as CanvasLayer
	root.add_child(hud)
	hud.set_stats({"hp": 74, "max_hp": 120, "enemies_left": 3, "time": 4.0, "kills": 2, "wave": 1, "state": "active"})
	hud.set_style({"rank": "B", "points": 264.0, "combo": 8})
	await _settle()
	var plate: Panel = hud.find_child("VitalsBacking", true, false) as Panel
	_check(is_instance_valid(plate) and plate.mouse_filter == Control.MOUSE_FILTER_IGNORE, "local vital/status backplate exists and never intercepts clicks")
	if is_instance_valid(plate):
		var style: StyleBoxFlat = plate.get_theme_stylebox("panel") as StyleBoxFlat
		_check(style != null and style.bg_color.a >= 0.75 and style.bg_color.r < 0.12, "local backing dark enough to separate HUD ink from terrain")
	_check(_font(hud.hp_label) == AshUiTheme.INK, "actual vitality number uses high-contrast theme ink")
	for dims: Vector2i in [Vector2i(1024,576), Vector2i(1920,1080), Vector2i(1280,720)]:
		root.size = dims
		await _settle()
		var covers: bool = _inside(plate) and plate.get_global_rect().encloses(hud.hp_bar.get_global_rect()) \
			and plate.get_global_rect().encloses(hud.hp_label.get_global_rect()) and plate.get_global_rect().encloses(hud.info_label.get_global_rect()) \
			and plate.get_global_rect().encloses(hud.style_label.get_global_rect())
		_check(root.size == dims and covers and plate.size.x < root.get_visible_rect().size.x * 0.5
			and plate.size.y < root.get_visible_rect().size.y * 0.45, "%s local backplate covers the HUD cluster without dimming combat center" % dims)

	# Real HUD polling the actual SoulDirector, not synthetic prompt strings.
	var player := Node3D.new()
	var motor := Node3D.new()
	motor.name = "Motor"
	player.add_child(motor)
	root.add_child(player)
	var director := AshSoulDirector.new()
	root.add_child(director)
	hud.bind_souls(director, player)
	hud._process(0.016)
	_check(not hud.absorb_prompt.visible, "no prompt before any souls")
	director.rules.spawn(Vector3(50,0,0), 1, 0)
	await _key_ui(KEY_W)
	hud._process(0.016)
	var key: String = InputSettings.get_binding_text("absorb_souls")
	_check(hud.absorb_prompt.visible and hud.absorb_prompt.text == "Press [%s] Absorb Souls" % key, "keyboard activity shows only current bound key")
	var local_style: StyleBoxFlat = hud.absorb_prompt.get_theme_stylebox("normal") as StyleBoxFlat
	_check(local_style != null and local_style.bg_color.a >= 0.75 and hud.absorb_prompt.size.x < root.get_visible_rect().size.x * 0.65,
		"Soul prompt gets a fitted dark backing, not full-width wash")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	hud._process(0.016)
	var pad_name: String = AshTutorialKeys.pad_text("absorb_souls")
	_check(hud.absorb_prompt.text == "Press [pad %s] Absorb Souls" % pad_name and not hud.absorb_prompt.text.contains(" / "), "actual simulated pad activity shows only pad binding")
	_check(InputSettings.set_binding("absorb_souls", KEY_N) == "", "isolated absorb key remap accepted")
	await _key_ui(KEY_W)
	hud._process(0.016)
	_check(hud.absorb_prompt.text == "Press [%s] Absorb Souls" % InputSettings.get_binding_text("absorb_souls")
		and hud.absorb_prompt.text.contains("N"), "keyboard after pad and remap updates live, never stale/dual")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.02
	root.push_input(stick, true)
	await _settle()
	_check(hud.absorb_prompt.text.contains("[N]"), "stick noise does not switch prompt device")
	director.rules.begin_absorb(motor.global_position, 0, true, true)
	hud._process(0.016)
	_check(not hud.absorb_prompt.visible and hud.absorb_ring.visible, "absorb progress owns the prompt space, backing hides with prompt")
	hud.queue_free()
	director.queue_free()
	player.queue_free()
	await _settle()

	# Actual Results UI, presentation-only fixture. No save, settlement or retry callback.
	var screen := AshResultsScreen.new()
	root.add_child(screen)
	var summary := {"outcome": "DEFEAT", "chapter": BragorChapter.ID, "time": 29.0, "attempt_time": 29.0,
		"damage_taken": 136, "attempt_damage": 136, "defeat_reason": "DEFEATED BY ENEMY STRIKE", "rank": "D"}
	var original: Dictionary = summary.duplicate(true)
	screen.show_results(summary)
	await _settle()
	_check(screen._defeat_reason_label.visible and screen._defeat_reason_label.text == "DEFEATED BY ENEMY STRIKE"
		and _font(screen._defeat_reason_label) == AshUiTheme.INK, "defeat reason text is theme ink instead of low-contrast crimson")
	_check((screen._defeat_reason_row.get_child(0) as AshIcon).tint == AshUiTheme.CRIMSON and summary == original,
		"red skull preserves the warning accent, settlement data unchanged")
	IsolatedUserConfig.end()
	_finish("HUD_READABILITY")
