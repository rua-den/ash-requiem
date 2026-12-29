extends SceneTree
## "Auto" render scale: default and one-time migration of the old 100%, then the controller fed with injected
## GPU times (headless measures none). No claim about real GPU cost.
##   godot --headless --path . --script res://tests/playtest/auto_scale_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
const SLOW_MS := 26.0
const FAST_MS := 9.0

var _failures: Array[String] = []
var _ms := 0.0
var _fps := 60.0
var _minimized := false
var _ctl: AshAutoRenderScale

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Enough frames for one step: settle plus a judging window (plus slack).
func _one_step() -> void:
	await _frames(AshAutoRenderScale.SETTLE_FRAMES + AshAutoRenderScale.WINDOW_FRAMES + 5)

func _scale_is(v: float) -> bool:
	return is_equal_approx(root.scaling_3d_scale, v)

func _write(values: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for k: String in values:
		cfg.set_value("game", k, values[k])
	cfg.save(InputSettings.config_path)
	GameSettings.reload()

func _run() -> void:
	InputSettings.config_path = "user://test_auto_scale.cfg"
	var cfg_abs := ProjectSettings.globalize_path(InputSettings.config_path)
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	GameSettings.screen_size_override = Vector2i(1920, 1080)
	GameSettings.reload()
	_test_choice()
	await _test_controller()
	await _test_no_file_reads()
	await _test_minimized()
	await _test_headroom()
	await _test_real_arena()
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	GameSettings.screen_size_override = Vector2i.ZERO
	InputSettings.config_path = "user://input_settings.cfg"
	print("AUTO_SCALE_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _test_choice() -> void:
	_check(GameSettings.render_scale() == GameSettings.SCALE_AUTO, "a new user gets Auto")
	_write({"render_scale": 1.0})
	_check(GameSettings.render_scale() == GameSettings.SCALE_AUTO, "a 100% saved before Auto migrates to Auto")
	GameSettings.set_display({"max_fps": 60}, false)
	_check(GameSettings.render_scale() == GameSettings.SCALE_AUTO, "an unrelated save leaves it Auto")
	GameSettings.set_display({"render_scale": 1.0}, false)
	GameSettings.reload()
	_check(GameSettings.render_scale() == 1.0, "100% picked afterwards persists")
	for s: float in [0.85, 0.7]:
		_write({"render_scale": s})
		_check(GameSettings.render_scale() == s, "a saved %d%% from before stays" % roundi(s * 100.0))
	_write({"render_scale": "junk"})
	_check(GameSettings.render_scale() == GameSettings.SCALE_AUTO, "a malformed value reads as Auto")

func _test_controller() -> void:
	_write({})
	GameSettings.apply()
	await process_frame
	_ctl = root.get_node_or_null("AutoRenderScale") as AshAutoRenderScale
	_check(_ctl != null, "GameSettings.apply() installs the controller")
	if _ctl == null:
		return
	_ctl.gpu_ms_source = func() -> float: return _ms
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar ready_ok := false\nvar finished := false\n"
	stub.reload()
	var arena: Node = stub.new()
	root.add_child(arena)
	current_scene = arena

	_ms = SLOW_MS
	await _one_step()
	_check(_scale_is(1.0), "an arena still building is ignored")
	arena.set("ready_ok", true)
	var cover := CanvasLayer.new()
	cover.layer = AshLoadingScreen.LAYER
	arena.add_child(cover)
	await _one_step()
	_check(_scale_is(1.0), "a loading cover is ignored")
	cover.free()
	paused = true
	await _one_step()
	_check(_scale_is(1.0), "a paused game is ignored")
	paused = false

	_ms = FAST_MS
	await _frames(AshAutoRenderScale.SETTLE_FRAMES + 5)
	_ms = 200.0
	await _frames(20)
	_ms = FAST_MS
	await _one_step()
	_check(_scale_is(1.0), "a burst of slow frames does not step down")
	_ms = 0.0
	await _frames(600)
	_check(_scale_is(1.0), "no GPU time: stays at 100%")
	_ms = 20.0
	GameSettings.set_display({"max_fps": 30}, false)
	await _frames(600)
	_check(_scale_is(1.0), "max_fps 30: 20 ms is inside the budget")
	GameSettings.set_display({"max_fps": 120}, false)

	_ms = SLOW_MS
	await _one_step()
	_check(_scale_is(0.85) and root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR, "sustained over budget steps to 85%")
	var logger := PlaytestLogger.new()
	_check(is_equal_approx(float(logger._perf_config(root).get("viewport_scale_3d", 0.0)), 0.85), "the step shows in the logger's perf_config")
	logger.free()
	_ms = FAST_MS
	await _frames(900)
	_check(_scale_is(0.85), "fast frames never step back up")
	_ms = SLOW_MS
	await _one_step()
	_check(_scale_is(0.7), "still slow: 70%")
	await _frames(900)
	_check(_scale_is(0.7), "stops at the floor")

	_ms = FAST_MS
	arena.free()
	arena = stub.new()
	arena.set("ready_ok", true)
	root.add_child(arena)
	current_scene = arena
	GameSettings.apply()
	await _frames(5)
	_check(_scale_is(0.7), "the next arena starts at the found step")
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	_check(menu._scale_opt.selected == 0 and menu._scale_opt.get_item_text(0) == "Auto (70%)", "settings show Auto and the step in use")
	_check(menu.pending_display()["render_scale"] == GameSettings.SCALE_AUTO, "Apply keeps Auto")
	GameSettings.set_effects_level(0)
	await _frames(3)
	_check(_scale_is(1.0) and menu._scale_opt.get_item_text(0) == "Auto (100%)", "a new Effects level retries from the top")
	menu.free()

	_ms = SLOW_MS
	await _one_step()
	var was := root.size
	root.size = was + Vector2i(64, 36)  # the headless window is tiny: grow it
	_ms = FAST_MS
	await _frames(3)
	_check(root.size != was and _scale_is(1.0), "a new window size retries from the top")

	_ms = SLOW_MS
	for s: float in [1.0, 0.85, 0.7]:
		GameSettings.set_display({"render_scale": s})
		await _frames(600)
		_check(GameSettings.render_scale() == s and _scale_is(s), "explicit %d%% is left alone" % roundi(s * 100.0))
	arena.free()

## A stub arena with the controller judging it, Auto back at 100%.
func _stub_arena() -> Node:
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar ready_ok := true\nvar finished := false\n"
	stub.reload()
	var arena: Node = stub.new()
	root.add_child(arena)
	current_scene = arena
	return arena

func _test_no_file_reads() -> void:
	if _ctl == null:
		return
	_write({})
	GameSettings.set_display({"render_scale": GameSettings.SCALE_AUTO, "max_fps": 60})
	GameSettings.set_effects_level(1)
	var arena := _stub_arena()
	_ms = FAST_MS
	await _frames(5)
	var loads := GameSettings.file_loads
	await _frames(600)
	_check(GameSettings.file_loads == loads, "600 judged frames read the config file 0 times (%d)" % (GameSettings.file_loads - loads))
	# Each way a setting can change must reach the controller on its next frame.
	_check(is_equal_approx(AshAutoRenderScale.budget_ms(), 1000.0 / 60.0), "budget at max_fps 60")
	GameSettings.set_display({"max_fps": 30})
	_check(is_equal_approx(AshAutoRenderScale.budget_ms(), 1000.0 / 30.0), "set_display is seen at once")
	GameSettings.preview_display({"max_fps": 120, "render_scale": 0.7})
	_check(is_equal_approx(AshAutoRenderScale.budget_ms(), 1000.0 / 60.0) and GameSettings.live_render_scale() == 0.7, "preview_display is seen at once")
	GameSettings.keep_display()
	_check(GameSettings.live_render_scale() == 0.7, "keep is seen at once")
	GameSettings.set_display({"max_fps": 30, "render_scale": GameSettings.SCALE_AUTO})  # what Revert does
	_check(is_equal_approx(AshAutoRenderScale.budget_ms(), 1000.0 / 30.0) and GameSettings.live_render_scale() == GameSettings.SCALE_AUTO, "revert is seen at once")
	_write({"max_fps": 60, "render_scale": 0.85})  # ends in reload()
	_check(is_equal_approx(AshAutoRenderScale.budget_ms(), 1000.0 / 60.0) and GameSettings.live_render_scale() == 0.85, "reload() is seen at once")
	var path := InputSettings.config_path
	InputSettings.config_path = "user://test_auto_scale_other.cfg"
	_check(GameSettings.live_render_scale() == GameSettings.SCALE_AUTO, "a changed config path is seen at once")
	InputSettings.config_path = path
	_check(GameSettings.live_render_scale() == 0.85, "and so is changing it back")
	arena.free()

func _test_minimized() -> void:
	if _ctl == null:
		return
	_write({})
	GameSettings.set_display({"render_scale": GameSettings.SCALE_AUTO, "max_fps": 60})
	GameSettings.set_effects_level(2)  # a new level: back to 100%
	_ctl.minimized_source = func() -> bool: return _minimized
	var arena := _stub_arena()
	_ms = SLOW_MS  # the last frame drawn, repeated while nothing is drawn
	_minimized = true
	await _frames(900)
	_check(_scale_is(1.0), "a minimized window never steps down")
	_minimized = false
	await _frames(AshAutoRenderScale.SETTLE_FRAMES + AshAutoRenderScale.WINDOW_FRAMES - 20)
	_minimized = true
	await _frames(5)
	_minimized = false
	await _frames(60)
	_check(_scale_is(1.0), "minimizing restarts the count")
	await _one_step()
	_check(_scale_is(0.85), "judging resumes once restored")
	arena.free()

## Controlled inputs approximate the observed Morthis plateau. They are not a frame trace.
func _test_headroom() -> void:
	if _ctl == null:
		return
	GameSettings.set_effects_level(0)
	GameSettings.set_display({"render_scale": GameSettings.SCALE_AUTO, "max_fps": 120})
	var arena := _stub_arena()
	_ctl.fps_source = func() -> float: return _fps
	_ms = 16.0
	_fps = 60.0
	await _frames(400)
	_check(_scale_is(1.0), "16 ms with stable 60 FPS preserves full resolution")
	_fps = 54.0
	_ms = 6.0
	await _frames(400)
	_check(_scale_is(1.0), "low FPS without GPU pressure preserves full resolution")
	_ms = 16.0
	await _frames(120)
	_check(_scale_is(1.0), "a short near-budget burst does not downscale")
	paused = true
	await _frames(3)
	paused = false
	await _frames(AshAutoRenderScale.SETTLE_FRAMES + 150)
	_check(_scale_is(1.0), "a pause discards previous pressure")
	await _frames(110)
	_check(_scale_is(0.85), "sustained 54 FPS at 16 ms GPU triggers the first Auto step")
	await _frames(480)
	_check(_scale_is(0.85), "near-budget fallback alone never drops to 70%")
	GameSettings.set_display({"render_scale": 1.0})
	await _frames(480)
	_check(_scale_is(1.0), "explicit 100% always wins over near-budget pressure")
	_ctl.fps_source = Callable()
	_ms = FAST_MS
	arena.free()

## The real arena needs no wiring of its own for the controller to act on it.
func _test_real_arena() -> void:
	if _ctl == null:
		return
	GameSettings.set_display({"render_scale": GameSettings.SCALE_AUTO})
	GameSettings.set_effects_level(1)
	_ms = FAST_MS
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 120:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	_ms = SLOW_MS
	await _one_step()
	_check(_scale_is(0.85), "the real arena steps down")
	arena.queue_free()
	await process_frame
	PlaytestSession.fixed_seed = -1

