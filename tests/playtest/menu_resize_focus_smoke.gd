extends SmokeBase
## Drive the real menus with viewport pointer events, keyboard and a synthetic pad.

func _run() -> void:
	IsolatedUserConfig.begin("menu_resize_focus")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	var menu: Node = current_scene
	root.size = Vector2i(1280, 720)
	await _settle()
	_check(root.size == Vector2i(1280, 720), "title starts in the small window")
	await _click(menu._controls_button)
	_check(menu.controls_menu.visible and _focus_within(menu.controls_menu), "pointer opens Settings and transfers focus")
	await _click(menu.controls_menu.credits_button)
	var credits: Control = menu.controls_menu.credits
	_check(credits.visible and _focus_within(credits), "pointer opens Credits with its own focus")
	root.size = Vector2i(1920, 1080)
	await _settle()
	_check(root.size == Vector2i(1920, 1080) and _focus_within(credits), "larger window keeps the Credits back control visible and focused")
	await _pad(JOY_BUTTON_B)
	_check(not credits.visible and root.gui_get_focus_owner() == menu.controls_menu.credits_button, "pad B returns from Credits to its opener")
	await _keyboard(KEY_ESCAPE)
	_check(not menu.controls_menu.visible and root.gui_get_focus_owner() == menu._controls_button, "keyboard Escape returns to the Settings button")
	await _click(menu.play_button)
	_check(menu.character_select.visible and _focus_within(menu.character_select), "pointer opens the fighter picker")
	root.size = Vector2i(1280, 720)
	await _settle()
	_check(root.size == Vector2i(1280, 720) and _focus_within(menu.character_select), "smaller window keeps the fighter focus visible")
	await _keyboard(KEY_ESCAPE)
	_check(not menu.character_select.visible and root.gui_get_focus_owner() == menu.play_button, "Escape returns from fighter picker to its opener")
	IsolatedUserConfig.end()
	_finish("MENU_RESIZE_FOCUS")

func _focus_within(panel: Control) -> bool:
	var focus: Control = root.gui_get_focus_owner()
	return (focus != null and panel.is_ancestor_of(focus) and focus.is_visible_in_tree()
		and root.get_visible_rect().encloses(focus.get_global_rect()))

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _keyboard(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _settle() -> void:
	for frame in 8:
		await process_frame
