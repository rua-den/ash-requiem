extends SceneTree
## Display settings smoke: persistence, resolution filtering, render scale, max fps.
## Window calls are skipped under the headless display server. Pass `-- --fullscreen`
## (non-headless) to also verify the fullscreen window size equals the screen size.

## What the config file holds right now (no cache, no unkept preview).
func _saved(key: String, default: Variant) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(InputSettings.config_path)
	return cfg.get_value("game", key, default)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var fails := 0
	InputSettings.config_path = "user://test_display_settings.cfg"
	var cfg_abs := ProjectSettings.globalize_path(InputSettings.config_path)
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	var checks := {}
	var one: Array[Vector2i] = [Vector2i(1280, 720)]

	# resolution filtering by (mock) screen size
	checks["filter 1366x768"] = GameSettings.available_resolutions(Vector2i(1366, 768)) == one
	checks["filter 1920x1080"] = GameSettings.available_resolutions(Vector2i(1920, 1080)).size() == 3
	checks["filter 2560x1440"] = GameSettings.available_resolutions(Vector2i(2560, 1440)).size() == 4
	checks["filter tiny"] = GameSettings.available_resolutions(Vector2i(800, 600)) == one
	checks["default 1600x900"] = GameSettings.default_resolution(Vector2i(1920, 1080)) == Vector2i(1600, 900)
	checks["default small"] = GameSettings.default_resolution(Vector2i(1366, 768)) == Vector2i(1280, 720)
	GameSettings.screen_size_override = Vector2i(1920, 1080)

	# defaults for a new user
	var d := GameSettings.get_display()
	checks["default windowed"] = d["window_mode"] == GameSettings.MODE_WINDOWED
	checks["default res"] = d["resolution"] == "1600x900"
	checks["default scale Auto"] = d["render_scale"] == GameSettings.SCALE_AUTO
	checks["default fps"] = d["max_fps"] == 60 and d["vsync"] == true

	# persist and reload
	GameSettings.set_display({"window_mode": GameSettings.MODE_EXCLUSIVE, "resolution": "1920x1080", "render_scale": 0.85, "vsync": false, "max_fps": 144}, false)
	var r := GameSettings.get_display()
	checks["persist mode"] = r["window_mode"] == GameSettings.MODE_EXCLUSIVE
	checks["persist res"] = r["resolution"] == "1920x1080"
	checks["persist scale"] = is_equal_approx(r["render_scale"], 0.85)
	checks["persist vsync/fps"] = r["vsync"] == false and r["max_fps"] == 144
	checks["is_fullscreen"] = GameSettings.is_fullscreen()
	GameSettings.screen_size_override = Vector2i(1366, 768)
	checks["res clamps to screen"] = GameSettings.resolution() == Vector2i(1280, 720)
	GameSettings.screen_size_override = Vector2i(1920, 1080)
	GameSettings.set_display({"resolution": "native"}, false)
	checks["native persists"] = str(GameSettings.resolution()) == "native"
	var legacy := ConfigFile.new()
	legacy.set_value("game", "fullscreen", true)
	legacy.save(InputSettings.config_path)
	checks["legacy fullscreen"] = GameSettings.window_mode() == GameSettings.MODE_BORDERLESS

	# malformed hand-edited values fall back to their defaults without script errors
	var bad := ConfigFile.new()
	for key in ["window_mode", "render_scale", "vsync", "max_fps", "show_fps", "screen_shake", "shake_percent", "effects_level", "camera_zoom"]:
		bad.set_value("game", key, [1, 2])
	bad.save(InputSettings.config_path)
	GameSettings.reload()
	var b := GameSettings.get_display()
	checks["bad values: display defaults"] = b["window_mode"] == GameSettings.MODE_WINDOWED and b["render_scale"] == GameSettings.SCALE_AUTO and b["vsync"] == true and b["max_fps"] == 60
	checks["bad values: visual defaults"] = not GameSettings.show_fps_enabled() and GameSettings.shake_percent() == 100 and GameSettings.effects_level() == 1 and is_equal_approx(GameSettings.camera_zoom(), AshCombatCamera.ZOOM_DEFAULT)
	bad = ConfigFile.new()
	bad.set_value("game", "fullscreen", "yes")
	bad.set_value("game", "vsync", "off")
	bad.save(InputSettings.config_path)
	checks["bad bool strings"] = GameSettings.window_mode() == GameSettings.MODE_WINDOWED and GameSettings.vsync_enabled()
	bad = ConfigFile.new()
	bad.set_value("game", "window_mode", "2")
	bad.set_value("game", "max_fps", 120.0)
	bad.set_value("game", "vsync", 0)
	bad.save(InputSettings.config_path)
	checks["numeric forms still load"] = GameSettings.window_mode() == GameSettings.MODE_EXCLUSIVE and GameSettings.max_fps() == 120 and not GameSettings.vsync_enabled()

	# applied to engine / viewport
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "render_scale": 0.7, "max_fps": 120})
	checks["viewport scale 0.7"] = is_equal_approx(root.scaling_3d_scale, 0.7)
	checks["viewport FSR"] = root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR
	checks["engine max_fps 120"] = Engine.max_fps == 120
	checks["3D pixels are a fraction of the window"] = GameSettings.render_size(Vector2i(1920, 1080), 0.7) == Vector2i(1344, 756) \
		and GameSettings.render_size(Vector2i(1920, 1080), 0.85) == Vector2i(1632, 918) \
		and GameSettings.render_size(Vector2i(1024, 576), 0.85) == Vector2i(870, 489)
	GameSettings.set_display({"render_scale": 1.0, "max_fps": 0})
	checks["viewport scale 1.0"] = is_equal_approx(root.scaling_3d_scale, 1.0)
	checks["engine unlimited"] = Engine.max_fps == 0
	GameSettings.set_display({"render_scale": GameSettings.SCALE_AUTO})
	checks["Auto starts native"] = is_equal_approx(root.scaling_3d_scale, 1.0) and root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR
	GameSettings.set_display({"render_scale": 1.0})

	# menu wiring
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	menu._mode_opt.select(GameSettings.MODE_BORDERLESS)
	menu._scale_opt.select(2)
	menu._fps_opt.select(1)
	var p: Dictionary = menu.pending_display()
	checks["menu pending"] = p["window_mode"] == 1 and is_equal_approx(p["render_scale"], 0.85) and p["max_fps"] == 60
	checks["menu res options"] = menu._res_opt.item_count == 4
	menu._on_apply_display()
	checks["menu apply persists"] = GameSettings.window_mode() == GameSettings.MODE_BORDERLESS and Engine.max_fps == 60
	checks["unkept apply leaves the file alone"] = _saved("window_mode", GameSettings.MODE_WINDOWED) == GameSettings.MODE_WINDOWED \
		and is_equal_approx(_saved("render_scale", -1.0), 1.0) and _saved("max_fps", 0) == 0
	checks["menu confirm shown"] = menu.is_confirming()
	menu._on_revert()
	checks["menu revert"] = GameSettings.window_mode() == GameSettings.MODE_WINDOWED and not menu.is_confirming()
	# Applying twice before Keep still rolls back to the last kept settings.
	menu._mode_opt.select(GameSettings.MODE_BORDERLESS)
	menu._on_apply_display()
	menu._mode_opt.select(GameSettings.MODE_EXCLUSIVE)
	menu._on_apply_display()
	menu._on_revert()
	checks["double apply reverts to kept"] = GameSettings.window_mode() == GameSettings.MODE_WINDOWED
	# Every way of leaving without Keep reverts.
	menu._mode_opt.select(GameSettings.MODE_BORDERLESS)
	menu._on_apply_display()
	menu.close()
	checks["close reverts"] = GameSettings.window_mode() == GameSettings.MODE_WINDOWED and not menu.is_confirming()
	menu.open()
	menu._mode_opt.select(GameSettings.MODE_BORDERLESS)
	menu._on_apply_display()
	menu.visible = false # the pause menu hides the screen directly on resume
	checks["hide reverts"] = GameSettings.window_mode() == GameSettings.MODE_WINDOWED and not menu.is_confirming()
	menu.open()
	menu._mode_opt.select(GameSettings.MODE_BORDERLESS)
	menu._on_apply_display()
	menu._process(ControlsMenu.CONFIRM_SECONDS + 1.0)
	checks["timeout reverts"] = GameSettings.window_mode() == GameSettings.MODE_WINDOWED and not menu.is_confirming()
	menu._mode_opt.select(GameSettings.MODE_BORDERLESS)
	menu._on_apply_display()
	menu._on_keep()
	checks["keep writes the file"] = _saved("window_mode", GameSettings.MODE_WINDOWED) == GameSettings.MODE_BORDERLESS
	menu.close()
	checks["keep survives close"] = GameSettings.window_mode() == GameSettings.MODE_BORDERLESS
	menu.open()
	menu._mode_opt.select(GameSettings.MODE_EXCLUSIVE)
	menu._on_apply_display()
	menu.free() # scene change or quit while the countdown runs
	checks["free reverts"] = GameSettings.window_mode() == GameSettings.MODE_BORDERLESS
	checks["revert keeps the kept file"] = _saved("window_mode", GameSettings.MODE_WINDOWED) == GameSettings.MODE_BORDERLESS
	menu = ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	menu._fps_opt.select(GameSettings.FPS_OPTIONS.find(30))
	menu._on_apply_display()
	checks["no-confirm change saves at once"] = not menu.is_confirming() and _saved("max_fps", 0) == 30
	menu._mode_opt.select(GameSettings.MODE_EXCLUSIVE)
	menu._on_apply_display()
	menu._fps_opt.select(GameSettings.FPS_OPTIONS.find(120))
	menu._on_apply_display()
	checks["apply during countdown is unsaved"] = Engine.max_fps == 120 and _saved("max_fps", 0) == 30 and _saved("window_mode", 0) == GameSettings.MODE_BORDERLESS
	menu._on_keep()
	checks["keep saves both applies"] = _saved("max_fps", 0) == 120 and _saved("window_mode", 0) == GameSettings.MODE_EXCLUSIVE
	menu.free()

	if "--fullscreen" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		GameSettings.set_display({"window_mode": GameSettings.MODE_BORDERLESS, "render_scale": 1.0})
		for i in 10:
			await process_frame
		var scr := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
		var win := DisplayServer.window_get_size()
		print("DISPLAY_SMOKE INFO screen=%s window=%s viewport_rect=%s scale3d=%s text=%s" % [scr, win, root.get_visible_rect().size, root.scaling_3d_scale, GameSettings.rendering_text()])
		checks["fullscreen window == screen"] = win == scr
		GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED})

	for name in checks:
		if checks[name]:
			print("DISPLAY_SMOKE PASS %s" % name)
		else:
			fails += 1
			print("DISPLAY_SMOKE FAIL %s" % name)
	GameSettings.screen_size_override = Vector2i.ZERO
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	InputSettings.config_path = "user://input_settings.cfg"
	print("DISPLAY_SMOKE %s" % ("FAILED" if fails > 0 else "OK"))
	quit(1 if fails > 0 else 0)
