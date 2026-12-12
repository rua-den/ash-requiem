extends SceneTree
## Tutorial exit from the real menu: enter the tutorial, press the quit key (Backspace) at several steps,
## land on the menu, re-enter, repeat. Any engine or script error logged meanwhile fails the smoke
## (regression: null viewport on set_input_as_handled() after quit() left the scene).
##   godot --headless --path . --script res://tests/playtest/tutorial_exit_smoke.gd

class ErrorCatcher extends Logger:
	var errors: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		errors.append("%s:%d %s %s" % [file, line, code, rationale])

var _failures: Array[String] = []
var _catcher := ErrorCatcher.new()

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _press(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventKey.new()
	r.physical_keycode = code as Key
	r.keycode = code as Key
	r.pressed = false
	Input.parse_input_event(r)

func _wait_scene(path: String) -> bool:
	for i in 600:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return true
	return false

func _run() -> void:
	OS.add_logger(_catcher)
	IsolatedUserConfig.begin("tutorial_exit")
	PlaytestSession.intro_seen = true
	var menu: Node = (load(PlaytestSession.MENU_SCENE) as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frames(5)
	var skips_before_quit := [0, 1, 3, 0, 6]
	for round_i in skips_before_quit.size():
		var m := current_scene
		_check(m.scene_file_path == PlaytestSession.MENU_SCENE, "round %d starts on the menu" % round_i)
		m.call("_on_tutorial")
		_check(await _wait_scene(PlaytestSession.ARENA_SCENE), "round %d tutorial arena loaded" % round_i)
		var arena := current_scene
		for i in 200:
			await physics_frame
			if bool(arena.get("ready_ok")) and arena.get("tutorial") != null:
				break
		var d: AshTutorialDirector = arena.get("tutorial")
		_check(d != null, "round %d director present" % round_i)
		d.step_delay_ticks = 0
		for s in skips_before_quit[round_i]:
			d.skip_step()
			await _frames(8)
		await _frames(20)
		_press(KEY_BACKSPACE)
		_check(await _wait_scene(PlaytestSession.MENU_SCENE), "round %d Backspace returns to the menu" % round_i)
		await _frames(10)
	# Quit immediately after entering (before the director has any step time).
	current_scene.call("_on_tutorial")
	await _wait_scene(PlaytestSession.ARENA_SCENE)
	_press(KEY_BACKSPACE)
	_check(await _wait_scene(PlaytestSession.MENU_SCENE), "instant Backspace returns to the menu")
	await _frames(20)
	_check(_catcher.errors.is_empty(), "no engine/script errors logged (%d) %s" % [_catcher.errors.size(), str(_catcher.errors.slice(0, 3))])
	OS.remove_logger(_catcher)
	IsolatedUserConfig.end()
	PlaytestSession.tutorial = false
	print("TUTORIAL_EXIT_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
