extends SmokeBase
## Real title and in-arena Settings: keyboard action, separate persistence
## from window settings, and an actually updating/hidden gameplay HUD.

const STALE := "stale sample"

func _run() -> void:
	if OS.get_cmdline_user_args().has("slow-frame"):
		await _slow_frame_probe()
		return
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
	var scroll := _scroll_of(button)
	_check(scroll != null and scroll.get_global_rect().encloses(button.get_global_rect()), "Show FPS fits the initial Settings viewport, above bindings")
	_check(button.text == "OFF", "title Settings labels the persisted Off state")
	await _focus_fps(settings, button)
	var original := GameSettings.get_display()
	var old_cap := Engine.max_fps
	settings._fps_opt.select(GameSettings.FPS_OPTIONS.find(30))
	var pending := settings.pending_display()
	_tap_device(KEY_J)
	_check(button.text == "ON" and _disk_preference(true), "keyboard activation saves On immediately")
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
		_check(button.text == "ON", "Pause Settings restores the current On state")
		await _focus_fps(settings, button)
		_tap_device(KEY_J)
		_check(button.text == "OFF" and _disk_preference(false), "pause keyboard activation persists Off")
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
	# The normal runner uses --fixed-fps; launch one unpaced child so a long
	# wall-clock frame actually reaches Timer's unscaled idle clock.
	var stall_output: Array = []
	var stall_exit: int = OS.execute(OS.get_executable_path(), PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tests/playtest/show_fps_smoke.gd", "--", "slow-frame",
	]), stall_output, true)
	var stall_log: String = str(stall_output[0]) if not stall_output.is_empty() else ""
	_check(stall_exit == 0 and not stall_log.contains("SCRIPT ERROR"), "cold-process FPS sampling recovers from a long frame without a burst: %s" % stall_log.strip_edges().right(750))
	_finish("show_fps")

func _slow_frame_probe() -> void:
	IsolatedUserConfig.begin("fps_slow_frame")
	GameSettings.set_show_fps_enabled(true)
	GameSettings.reload()
	var hud := (load("res://game/ui/playtest_hud.tscn") as PackedScene).instantiate() as CanvasLayer
	root.add_child(hud)
	var label := hud.find_child("FpsCounter", true, false) as Label
	var timer := hud.get("_fps_timer") as Timer
	_check(label.is_visible_in_tree(), "child process restores persisted On when HUD is first constructed")
	# Count real readout refreshes, not raw timeouts: the HUD handler is connected
	# first, so a timeout that refreshed the counter has replaced the marker.
	var samples: Array[int] = []
	timer.timeout.connect(func() -> void:
		if label.text != STALE:
			samples.append(Time.get_ticks_msec())
			label.text = STALE
	)
	label.text = STALE
	await _wait_for_fps_sample(samples, 1)
	_check(not samples.is_empty(), "cold HUD emits a real sample without toggling")
	# Both places a loading spike can land relative to the running interval.
	await _check_stall(timer, samples, false)
	await _check_stall(timer, samples, true)
	GameSettings.set_show_fps_enabled(false)
	var at_stop: int = samples.size()
	await create_timer(0.4, true, false, true).timeout
	_check(samples.size() == at_stop and not label.is_visible_in_tree(), "Off stops all subsequent FPS sampling")
	IsolatedUserConfig.end()
	_finish("fps_slow_frame")

## Stall one frame for 950 ms, then require the next two refreshes to stay apart.
## `expiring` makes the running interval end inside the stalled frame: that frame's
## delta predates the stall, which the engine then charges to the following frame.
func _check_stall(timer: Timer, samples: Array[int], expiring: bool) -> void:
	var phase := "expiring" if expiring else "mid-interval"
	var seen: int = samples.size()
	await _wait_for_fps_sample(samples, seen + 1)
	await process_frame
	await process_frame
	if expiring:
		var wait := timer.wait_time
		timer.start(0.001)
		timer.wait_time = wait
	var before_stall: int = samples.size()
	OS.delay_msec(950)
	await _wait_for_fps_sample(samples, before_stall + 2)
	var got: int = samples.size() - before_stall
	_check(got >= 2, "%s: the counter keeps refreshing after a 950 ms frame (got %d samples)" % [phase, got])
	if got >= 2:
		var interval: int = samples[before_stall + 1] - samples[before_stall]
		_check(interval >= 180, "%s: after a 950 ms frame, first two samples remain spaced (got %d ms)" % [phase, interval])

func _wait_for_fps_sample(samples: Array[int], minimum: int) -> void:
	var deadline := Time.get_ticks_msec() + 1800
	while samples.size() < minimum and Time.get_ticks_msec() < deadline:
		await process_frame

func _scroll_of(node: Node) -> ScrollContainer:
	var up := node.get_parent()
	while up != null and not (up is ScrollContainer):
		up = up.get_parent()
	return up as ScrollContainer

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
