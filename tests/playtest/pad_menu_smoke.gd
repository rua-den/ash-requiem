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

## A key that does nothing on its own, to switch the shown device back to the keyboard.
func _keyboard_used() -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_F9
		event.physical_keycode = KEY_F9
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)

func _words(node: Node) -> String:
	var words: PackedStringArray = []
	for label: Node in node.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	return " ".join(words)

func _swap_button(picker: LoadoutPicker) -> Button:
	return picker.find_child("Swap", true, false) as Button

## Dodge moved off B, then Light Attack and later Switch Weapon bound to B: B still goes back everywhere.
func _swapped_buttons() -> void:
	var menu := current_scene
	var attack_button := int(InputSettings.current_pad("attack").substr(1))
	_check(InputSettings.set_pad_binding("dodge", JOY_BUTTON_DPAD_DOWN) == "" \
		and InputSettings.set_pad_binding("attack", JOY_BUTTON_B) == "", "Light Attack takes B")
	var menu_presses := [0]
	var count_press := func() -> void: menu_presses[0] += 1
	_check(await _seek("EXIT"), "swapped: d-pad reaches Exit")
	var quit_button := _focused()
	var quit_actions := quit_button.pressed.get_connections()
	for connection: Dictionary in quit_actions: # a failure must be counted, not close the test
		quit_button.pressed.disconnect(connection["callable"])
	quit_button.pressed.connect(count_press)
	await _pad(JOY_BUTTON_B)
	_check(menu_presses[0] == 0, "swapped: B does not press the focused main menu button")
	quit_button.pressed.disconnect(count_press)
	for connection: Dictionary in quit_actions:
		quit_button.pressed.connect(connection["callable"])
	await _tutorial_card_back()
	menu.play_button.grab_focus() # the card took the menu's focus with it
	_check(await _seek("ENDLESS"), "swapped: d-pad reaches Endless")
	await _pad(JOY_BUTTON_A)
	_check(menu.character_select.visible, "swapped: A opens fighter select")
	await _pad(JOY_BUTTON_B)
	_check(not menu.character_select.visible and not menu.loadout_picker.visible, "swapped: B leaves fighter select, it does not pick")
	_check(await _seek("ENDLESS"), "swapped: back on the menu")
	_check(InputSettings.set_pad_binding("attack", attack_button) == "" \
		and InputSettings.set_pad_binding("weapon_switch", JOY_BUTTON_B) == "", "Switch Weapon takes B")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	var picker: LoadoutPicker = menu.loadout_picker
	_check(picker.visible, "swapped: weapon slots open")
	_check(_swap_button(picker).text.ends_with("SWAP SLOTS") and not _words(picker._hint_bar).to_lower().contains("swap"),
		"no pad swap is advertised when B cannot swap (%s / %s)" % [_swap_button(picker).text, _words(picker._hint_bar)])
	var before := picker.ids.duplicate()
	await _pad(JOY_BUTTON_B)
	_check(not picker.visible and picker.ids == before, "swapped: B goes back without swapping")
	if menu.character_select.visible:
		await _pad(JOY_BUTTON_B)
	InputSettings.reset_to_defaults()

## The tutorial's completion card has no back action: B bound to attack must not press its focused button.
func _tutorial_card_back() -> void:
	var overlay := AshTutorialOverlay.new()
	root.add_child(overlay)
	var chosen := [0]
	overlay.retry_requested.connect(func() -> void: chosen[0] += 1)
	overlay.menu_requested.connect(func() -> void: chosen[0] += 1)
	overlay.show_completion("done")
	await _frames(3)
	_check(_focused() == overlay.retry_button, "the card focuses RETRY")
	await _pad(JOY_BUTTON_B)
	_check(chosen[0] == 0, "swapped: B does not press the card's button")
	await _pad(JOY_BUTTON_A)
	_check(chosen[0] == 1, "A still does")
	overlay.queue_free()
	await _frames(3)

## Pad B skips a film beat as Esc does; a B still held from before the film does nothing.
func _intro_back() -> void:
	await _button(JOY_BUTTON_B, true)
	var intro: Node = (load("res://game/campaign/veyr_intro.tscn") as PackedScene).instantiate()
	root.add_child(intro)
	await _frames(10)
	_check(intro.beat == 0 and not intro._transitioning, "a held B skips nothing")
	await _button(JOY_BUTTON_B, false)
	_check(intro.beat == 0, "nor does its release")
	await _button(JOY_BUTTON_B, true)
	await _frames(5)
	_check(intro.beat == 1, "a fresh B skips the first beat")
	await _button(JOY_BUTTON_B, false)
	_check(intro.beat == 1, "one press skips one beat")
	_check(intro.skip_button.tooltip_text.ends_with("B also skips."), "the skip tooltip names the pad button (%s)" % intro.skip_button.tooltip_text)
	await _keyboard_used()
	_check(intro.skip_button.tooltip_text.ends_with("Esc also skips."), "and Esc after a key press (%s)" % intro.skip_button.tooltip_text)
	intro.queue_free()
	await _frames(3)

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
	var view_cap: Label = picker.preview._view_cap
	_check(_swap_button(picker).text.ends_with("[Pad RB]") and view_cap.text == "X", "pad names the swap and view keys (%s, %s)" % [_swap_button(picker).text, view_cap.text])
	await _keyboard_used()
	_check(_swap_button(picker).text.ends_with("[Q]") and view_cap.text == "V", "keyboard names them after a key press (%s, %s)" % [_swap_button(picker).text, view_cap.text])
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
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(_text() == "3-WAVE CHALLENGE", "d-pad down from Enter Lab reaches the 3-Wave Challenge")
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(_text() == "ENTER LAB", "d-pad up returns to Enter Lab")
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
	_check(_words(pause._hints) == "B RESUME D-Pad ↑↓ MOVE A SELECT", "pause footer names pad buttons (%s)" % _words(pause._hints))
	await _keyboard_used()
	_check(_words(pause._hints).begins_with("Esc RESUME"), "pause footer follows the keyboard (%s)" % _words(pause._hints))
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

	await _swapped_buttons()
	await _intro_back()

	IsolatedUserConfig.end()
	print("PAD_MENU_SMOKE checks=%d failures=%d %s" % [checks, failures.size(), failures])
	quit(1 if not failures.is_empty() else 0)
