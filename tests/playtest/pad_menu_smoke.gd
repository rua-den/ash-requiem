extends SceneTree
## Pad only: main menu, Controls, fighter select, weapon slots, Vows, into the fight, pause and back to the menu,
## using nothing but synthetic joypad events. A accepts, B goes back, the d-pad moves a visible focus, and no menu
## press leaks into combat.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/pad_menu_smoke.gd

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

func _button(button: int, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button as JoyButton
	event.pressed = down
	Input.parse_input_event(event)
	await _frames(2)

func _pad(button: int) -> void:
	await _button(button, true)
	await _button(button, false)
	await _frames(2)

func _focused() -> Button:
	var focus := root.gui_get_focus_owner() as Button
	return focus if focus != null and focus.is_visible_in_tree() else null

func _text() -> String:
	var focus := _focused()
	return "" if focus == null else focus.text.to_upper()

## Presses `direction` until the focused button's text is `text`. False when the d-pad cannot get there.
func _seek(text: String, direction: int = JOY_BUTTON_DPAD_DOWN) -> bool:
	for i in 14:
		if _text() == text:
			return true
		await _pad(direction)
	return false

## Waits for the scene that `ready` recognises.
func _await_scene(ready: Callable) -> bool:
	for i in 1200:
		await _frames(1)
		if current_scene != null and ready.call(current_scene):
			await _frames(4)
			return true
	return false

func _is_menu(scene: Node) -> bool:
	return "character_select" in scene and scene.is_node_ready()

func _run() -> void:
	IsolatedUserConfig.begin("pad_menu")
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	_check(await _await_scene(_is_menu), "main menu loads")
	var menu := current_scene
	_check(_focused() != null, "main menu shows a focus")

	_check(await _seek("CONTROLS & SETTINGS"), "d-pad reaches Controls")
	await _pad(JOY_BUTTON_A)
	_check(menu.controls_menu.visible, "A opens Controls")
	_check(root.gui_get_focus_owner() != null, "Controls shows a focus")
	var first := root.gui_get_focus_owner()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(root.gui_get_focus_owner() != first and root.gui_get_focus_owner() != null, "d-pad moves the focus in Controls")
	await _pad(JOY_BUTTON_B)
	_check(not menu.controls_menu.visible, "B leaves Controls")
	_check(_focused() != null, "focus returns to the menu")

	_check(await _seek("ENDLESS", JOY_BUTTON_DPAD_UP), "d-pad reaches Endless")
	await _pad(JOY_BUTTON_A)
	_check(menu.character_select.visible, "A opens fighter select")
	_check(_focused() in menu.character_select.cards, "a fighter card holds the focus")
	await _pad(JOY_BUTTON_B)
	_check(not menu.character_select.visible and _focused() != null, "B returns from fighter select")
	_check(await _seek("ENDLESS"), "back on the menu")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	_check(_focused() == menu.character_select.continue_button, "A picks the fighter and moves to CONTINUE")
	await _pad(JOY_BUTTON_A)
	var picker: LoadoutPicker = menu.loadout_picker
	_check(picker.visible and _focused() != null, "A on CONTINUE opens the weapon slots with a focus")
	var before := picker.ids.duplicate()
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(picker.ids != before, "d-pad browses the weapons")
	await _pad(JOY_BUTTON_A)
	_check(_text() == "ENTER BATTLE", "A on a slot moves to ENTER BATTLE")
	_check(await _seek("VOWS", JOY_BUTTON_DPAD_LEFT), "d-pad reaches Vows")
	await _pad(JOY_BUTTON_A)
	_check(menu.vow_picker.visible and _focused() != null, "A opens Vows with a focus")
	await _pad(JOY_BUTTON_B)
	_check(not menu.vow_picker.visible and picker.visible, "B leaves Vows for the weapon slots")
	await _pad(JOY_BUTTON_B)
	_check(not picker.visible and _focused() != null, "B leaves the weapon slots")
	if menu.character_select.visible:
		await _pad(JOY_BUTTON_B)

	_check(await _seek("ENTER LAB", JOY_BUTTON_DPAD_UP), "d-pad reaches Enter Lab")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	_check(await _await_scene(func(scene: Node) -> bool: return "pause_menu" in scene and scene.pause_menu != null and scene.player != null), "A on ENTER BATTLE starts the fight")
	var arena := current_scene
	await _frames(90)
	if arena.is_intro_open():
		await _pad(JOY_BUTTON_A)
		await _frames(30)
	_check(not arena.is_intro_open(), "no card blocks the fight")
	_check(_focused() == null, "nothing on screen holds a menu focus during the fight (%s)" % _text())

	await _pad(JOY_BUTTON_START)
	var pause: Node = arena.pause_menu
	_check(pause.is_open() and _text() == "RESUME", "Start pauses on RESUME")
	await _button(JOY_BUTTON_B, true)
	_check(not pause.is_open() and not paused, "B closes the pause menu")
	await _frames(3)
	_check(not arena.player.is_dodging(), "the closing B does not dodge")
	await _button(JOY_BUTTON_B, false)
	_check(not arena.player.is_dodging(), "nor does its release")

	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_A)
	_check(not pause.is_open() and not paused, "A on RESUME resumes")
	_check(arena.player.action_runner.current_action == null, "the resuming A does not attack")
	await _frames(20)
	await _pad(JOY_BUTTON_A)
	_check(arena.player.action_runner.current_action != null, "the next A attacks as usual")
	await _frames(90)
	await _pad(JOY_BUTTON_B)
	_check(arena.player.is_dodging(), "and B dodges as usual")
	await _frames(60)

	await _pad(JOY_BUTTON_START)
	_check(await _seek("CONTROLS"), "d-pad reaches Controls in pause")
	await _pad(JOY_BUTTON_A)
	_check(pause.controls_menu.visible, "A opens Controls from pause")
	await _pad(JOY_BUTTON_B)
	_check(not pause.controls_menu.visible and pause.is_open(), "B returns to the pause menu, still paused")
	_check(await _seek("MAIN MENU"), "d-pad reaches Main Menu")
	await _pad(JOY_BUTTON_A)
	_check(await _await_scene(_is_menu), "back at the main menu")
	_check(_focused() != null, "the menu has a focus again")

	IsolatedUserConfig.end()
	print("PAD_MENU_SMOKE checks=%d failures=%d %s" % [checks, failures.size(), failures])
	quit(1 if not failures.is_empty() else 0)
