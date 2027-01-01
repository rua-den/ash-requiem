extends SceneTree
## Gamepad Start toggles pause. There is no restart key: after a Training death the pause menu still opens, and its
## Restart button works from keyboard, mouse and pad. R and Start restart nothing by themselves.
##   godot --headless --path . --script res://tests/playtest/pad_pause_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
const RESTART_CAPTION := "RESTART TRAINING"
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

func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frames(2)

func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frames(2)

func _click(target: Control) -> void:
	var at := target.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = pressed
		root.push_input(e, true)
		await _frames(2)

func _ready_arena(arena: Node) -> Node:
	for i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	await _frames(10)
	return arena

func _kill(arena: Node) -> void:
	var player: Node = arena.player
	player.set("health", 1.0)
	for i in 90:
		if bool(player.call("is_dead")):
			break
		player.call("receive_enemy_attack", {"damage": 9999.0, "attacker_position": player.motor.global_position + Vector3(1, 0, 0), "attacker_id": 0, "unblockable": true})
		await physics_frame
		await physics_frame
	await _frames(10)
	_check(bool(arena.get("dead")) and (arena.get("hud").death_overlay as Control).visible, "the Training death shows")
	_check((arena.get("hud").death_hint as Label).text.ends_with(RESTART_CAPTION), "the death text names the pause menu button")

func _restart_button(pm: Node) -> Button:
	for button: Button in pm.get("_buttons"):
		if button.text == RESTART_CAPTION:
			return button
	return null

## Waits for the reloaded arena and checks it is a clean, unpaused, living run.
func _fresh_arena(old_id: int, how: String) -> Node:
	for i in 600:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != old_id and current_scene.scene_file_path == ARENA:
			var fresh := await _ready_arena(current_scene)
			_check(not paused and not bool(fresh.get("dead")) and not fresh.pause_menu.is_open(), how + " Restart starts a clean run")
			return fresh
	_check(false, how + " Restart reloads the arena")
	return null

func _run() -> void:
	IsolatedUserConfig.begin("pad_pause")
	InputSettings.apply_saved()
	_check(not InputMap.has_action("restart"), "there is no restart action")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _ready_arena(arena)
	var pm: Node = arena.pause_menu
	_check(not pm.is_open() and not paused, "starts unpaused")
	await _pad(JOY_BUTTON_START)
	_check(pm.is_open() and paused, "pad Start opens pause")
	await _pad(JOY_BUTTON_START)
	_check(not pm.is_open() and not paused, "pad Start resumes")
	await _key(KEY_R)
	_check(current_scene == arena, "R does not restart a live run")

	for how: String in ["keyboard", "mouse", "gamepad"]:
		if arena == null:
			break
		pm = arena.pause_menu
		await _kill(arena)
		await _key(KEY_R)
		_check(is_instance_valid(arena) and current_scene == arena, how + ": R does not restart a dead run")
		if how == "gamepad":
			await _pad(JOY_BUTTON_START)
		else:
			await _key(KEY_ESCAPE)
		_check(pm.is_open() and paused, how + ": pause opens after death")
		var button := _restart_button(pm)
		_check(button != null, how + ": the pause menu offers Restart")
		if button == null:
			break
		var old_id := arena.get_instance_id()
		match how:
			"keyboard":
				await _key(KEY_S)
				_check(root.gui_get_focus_owner() == button, "keyboard reaches Restart")
				await _key(KEY_J)
			"mouse":
				await _click(button)
			"gamepad":
				await _pad(JOY_BUTTON_DPAD_DOWN)
				_check(root.gui_get_focus_owner() == button, "d-pad reaches Restart")
				await _pad(JOY_BUTTON_A)
		arena = await _fresh_arena(old_id, how)

	if arena != null:
		# A finished (scored) run still refuses Pause.
		arena.set("dead", true)
		arena.set("finished", true)
		await _pad(JOY_BUTTON_START)
		_check(not arena.pause_menu.is_open(), "a finished run refuses pad Start")
	IsolatedUserConfig.end()
	print("FAILED: %d" % _failures.size() if not _failures.is_empty() else "ALL PASS")
	quit(1 if not _failures.is_empty() else 0)
