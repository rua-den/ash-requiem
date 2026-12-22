extends SceneTree
## Pad only: into the Armory from the main menu, browse, switch tab and view, and leave with B.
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
	_check(armory.selected_id == armory.entry_ids[1], "d-pad picks the next weapon")
	var view := armory.stage.view
	await _pad(JOY_BUTTON_X)
	_check(armory.stage.view != view, "X switches the view")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(armory.tab == AshArmory.Tab.CHARACTERS, "d-pad switches to the fighters")
	_check(root.gui_get_focus_owner() == armory.entry_buttons[0], "a fighter holds the focus")
	await _pad(JOY_BUTTON_B)
	_check(not armory.visible, "B leaves the Armory")
	_check(root.gui_get_focus_owner() == button, "focus returns to ARMORY")
	IsolatedUserConfig.end()
	print("PAD_ARMORY_SMOKE checks=%d failures=%d %s" % [checks, failures.size(), failures])
	quit(1 if not failures.is_empty() else 0)
