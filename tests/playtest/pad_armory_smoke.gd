extends SceneTree
## Into the Armory by pad, then verify tab and input-device hints.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/pad_armory_smoke.gd

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL ", what)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _pad(button: int) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button as JoyButton
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(2)

func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		root.push_input(event, true)
		await _frames(2)

func _view_hint(armory: AshArmory) -> String:
	for hint: Node in armory._hint_bar.get_children():
		if (hint.get_child(-1) as Label).text == "View":
			var cap := hint.find_children("*", "Label", true, false).front() as Label
			return cap.text
	return ""

func _run() -> void:
	IsolatedUserConfig.begin("pad_armory")
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frames(6)
	var button: Button = menu.get("_armory_button")
	for i in 14:
		if root.gui_get_focus_owner() == button:
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(root.gui_get_focus_owner() == button, "d-pad reaches the Armory")
	await _pad(JOY_BUTTON_A)
	var armory: AshArmory = menu.armory
	_check(armory.visible, "A opens the Armory")
	_check(root.gui_get_focus_owner() == armory.entry_buttons[0], "the first weapon holds the focus")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(_view_hint(armory) == "X", "weapons advertise the pad X View action after pad input")
	_check(armory.selected_id == armory.entry_ids[1], "d-pad picks the next weapon")
	var view := armory.stage.view
	await _pad(JOY_BUTTON_X)
	_check(armory.stage.view != view, "X switches the view")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(armory.tab == AshArmory.Tab.CHARACTERS, "d-pad switches to the fighters")
	_check(root.gui_get_focus_owner() == armory.entry_buttons[0], "a fighter holds the focus")
	_check(_view_hint(armory).is_empty(), "fighters omit pad View after switching by d-pad")
	await _key(KEY_LEFT)
	_check(armory.tab == AshArmory.Tab.WEAPONS and _view_hint(armory) == "V", "a keyboard tab change restores V View on weapons")
	await _key(KEY_RIGHT)
	_check(armory.tab == AshArmory.Tab.CHARACTERS and _view_hint(armory).is_empty(), "fighters omit keyboard View")
	await _click(armory.tab_buttons[AshArmory.Tab.WEAPONS])
	_check(armory.tab == AshArmory.Tab.WEAPONS and _view_hint(armory) == "V", "pointer returns to weapons with V View")
	await _pad(JOY_BUTTON_X)
	_check(_view_hint(armory) == "X", "pad input refreshes the same weapons tab immediately")
	await _click(armory.tab_buttons[AshArmory.Tab.CHARACTERS])
	_check(armory.tab == AshArmory.Tab.CHARACTERS and _view_hint(armory).is_empty(), "pointer switches device and tab without a stale View hint")
	await _pad(JOY_BUTTON_B)
	_check(not armory.visible, "B leaves the Armory")
	_check(root.gui_get_focus_owner() == button, "focus returns to ARMORY")
	IsolatedUserConfig.end()
	print("PAD_ARMORY_SMOKE checks=%d failures=%d %s" % [checks, failures.size(), failures])
	quit(1 if not failures.is_empty() else 0)
