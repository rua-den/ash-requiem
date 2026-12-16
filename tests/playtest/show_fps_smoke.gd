extends SmokeBase
## Real title and in-arena Settings: keyboard action, separate persistence
## from window settings, and an actually updating/hidden gameplay HUD.

func _run() -> void:
	IsolatedUserConfig.begin("show_fps")
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await process_frame
	var menu: Node = current_scene
	_check(not GameSettings.show_fps_enabled(), "Show FPS defaults off with an empty user config")
	(menu._controls_button as Button).pressed.emit()
	await process_frame
	var settings: ControlsMenu = menu.controls_menu
	var button := _fps_button(settings)
	if button == null:
		IsolatedUserConfig.end()
		_finish("show_fps")
		return
	var scroll := button.get_parent().get_parent() as ScrollContainer
	_check(scroll != null and scroll.get_global_rect().encloses(button.get_global_rect()), "Show FPS fits the initial Settings viewport, above bindings")
	_check(button.text == "Show FPS: Off", "title Settings labels the persisted Off state")
	await _focus_fps(settings, button)
	var original := GameSettings.get_display()
	var old_cap := Engine.max_fps
	settings._fps_opt.select(GameSettings.FPS_OPTIONS.find(30))
	var pending := settings.pending_display()
	_tap_device(KEY_J)
	_check(button.text == "Show FPS: On" and _disk_preference(true), "keyboard activation saves On immediately")
	_check(GameSettings.get_display() == original and Engine.max_fps == old_cap and settings.pending_display() == pending, "Show FPS neither applies nor discards pending render/window settings")
	(settings._apply_button as Button).pressed.emit()
	_check(Engine.max_fps == 30 and _disk_preference(true), "existing Apply works and leaves Show FPS alone")
	_tap_device(KEY_ESCAPE)
	_check(not settings.visible, "Escape returns to the title menu")

	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	await _frames(4)
	var arena: Node = current_scene
	var counter := _verify_hud(arena, true)
	_check(counter != null and counter.mouse_filter == Control.MOUSE_FILTER_IGNORE and counter.focus_mode == Control.FOCUS_NONE, "FPS readout never intercepts game input")
	if counter != null:
		counter.text = "stale sample"
		await _frames(19)
		_check(counter.text == "%d FPS" % Engine.get_frames_per_second(), "enabled timer refreshes the numerical counter from Engine FPS")

	_tap_device(KEY_ESCAPE)
	await process_frame
	var pause: Node = arena.pause_menu
	_check(paused and pause.is_open(), "actual Escape input opens Pause")
	(pause._controls_button as Button).pressed.emit()
	await process_frame
	settings = pause.controls_menu
	button = _fps_button(settings)
	if button != null:
		_check(button.text == "Show FPS: On", "Pause Settings restores the current On state")
		await _focus_fps(settings, button)
		_tap_device(KEY_J)
		_check(button.text == "Show FPS: Off" and _disk_preference(false), "pause keyboard activation persists Off")
		_verify_hud(arena, false)
	_tap_device(KEY_ESCAPE)
	_tap_device(KEY_ESCAPE)
	_check(not paused, "close settings then resume through Escape")
	arena.call("restart")
	await scene_changed
	await _frames(4)
	arena = current_scene
	_verify_hud(arena, false)

	# Both launch modes instantiate the same counter and use the same saved preference.
	GameSettings.set_show_fps_enabled(true)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	await _frames(4)
	_verify_hud(current_scene, true)
	_check(GameSettings.max_fps() == 30, "FPS cap stays at its independently applied setting across sessions")
	IsolatedUserConfig.end()
	_finish("show_fps")

func _fps_button(settings: ControlsMenu) -> Button:
	var button := settings.find_child("ShowFps", true, false) as Button
	_check(button != null and button.is_visible_in_tree(), "Show FPS button is visible in real Settings")
	return button

func _focus_fps(settings: ControlsMenu, target: Button) -> void:
	# Move down using the game's existing menu-navigation binding.
	for _i: int in 8:
		if root.gui_get_focus_owner() == target:
			break
		_tap_device(KEY_S)
		await process_frame
	_check(settings.visible and root.gui_get_focus_owner() == target, "keyboard can focus the FPS setting before the binding list")

func _verify_hud(arena: Node, enabled: bool) -> Label:
	var hud: CanvasLayer = arena.get("hud") as CanvasLayer
	var label := hud.find_child("FpsCounter", true, false) as Label
	var timer: Timer = hud.get("_fps_timer") as Timer
	_check(label != null and label.is_visible_in_tree() == enabled, "gameplay FPS visibility matches saved option: %s" % enabled)
	_check(timer != null and timer.is_stopped() != enabled, "FPS sampling only runs while enabled")
	return label

func _tap_device(key: Key) -> void:
	for pressed: bool in [true, false]:
		var edge := InputEventKey.new()
		edge.keycode = key
		edge.physical_keycode = key
		edge.pressed = pressed
		Input.parse_input_event(edge)
	Input.flush_buffered_events()

func _disk_preference(expected: bool) -> bool:
	GameSettings.reload()
	var cfg := ConfigFile.new()
	return cfg.load(InputSettings.config_path) == OK and cfg.get_value("game", "show_fps", null) == expected and GameSettings.show_fps_enabled() == expected
