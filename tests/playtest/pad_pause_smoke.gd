extends SceneTree
## Gamepad Start toggles pause while alive; after a Training death it must NOT open pause (it restarts instead).
##   godot --headless --path . --script res://tests/playtest/pad_pause_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _start_button() -> void:
	_pad_button(JOY_BUTTON_START)

func _pad_button(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	var up := e.duplicate() as InputEventJoypadButton
	up.pressed = false
	Input.parse_input_event(up)

func _training_arena() -> Node:
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	await _frames(10)
	return arena

func _run() -> void:
	IsolatedUserConfig.begin("pad_pause")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena: Node = await _training_arena()
	var pm: Node = arena.pause_menu
	_check(not pm.is_open() and not paused, "starts unpaused")
	_start_button()
	await _frames(3)
	_check(pm.is_open() and paused, "pad Start opens pause")
	_start_button()
	await _frames(3)
	_check(not pm.is_open() and not paused, "pad Start resumes")
	arena.set("dead", true)
	_start_button()
	await _frames(3)
	_check(not is_instance_valid(pm) or not pm.is_open(), "after death pad Start does not open pause")
	_check(not is_instance_valid(arena), "after death pad Start restarts the scene (old arena freed)")

	# A remapped Restart button restarts a dead run; Start no longer does once Restart left it.
	if current_scene != null:
		current_scene.free()
	InputSettings.apply_saved()
	_check(InputSettings.set_pad_binding("restart", JOY_BUTTON_DPAD_DOWN) == "", "pad Restart moved to D-pad down")
	arena = await _training_arena()
	arena.set("dead", true)
	_start_button()
	await _frames(3)
	_check(is_instance_valid(arena), "after the remap pad Start does not restart")
	_pad_button(JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	_check(not is_instance_valid(arena), "after death the remapped pad Restart restarts")
	InputSettings.reset_to_defaults()
	print("FAILED: %d" % _failures.size() if not _failures.is_empty() else "ALL PASS")
	quit(1 if not _failures.is_empty() else 0)
