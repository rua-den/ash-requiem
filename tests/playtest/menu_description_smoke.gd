extends SceneTree
## Main menu description line: keyboard focus, pad focus and mouse hover all show the current button's text, no
## tooltip pops up on top of it, the column never moves and nothing overlaps or leaves the screen.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/menu_description_smoke.gd

const EXPECTED := {
	"TUTORIAL": "A guided, hands-on lesson: every button, one step at a time.",
	"ENTER LAB": "Practice against the full enemy roster. No rewards.",
	"3-WAVE CHALLENGE": "Scored three-wave run. Pays rewards.",
	"CAMPAIGN": "Chapter I: Veyr. Play as Kane, cross the ruins and confront Varkhan.",
	"ENDLESS": "Endless waves with no end.",
	"ARMORY": "Inspect weapons and fighters with their stats.",
	"SKILL TREE": "Spend earned Cinders on Edge, Vigil and Pyre.",
	"CONTROLS & SETTINGS": "Key bindings, window, shake, effects and credits.",
	"EXIT": "Close ASH REQUIEM.",
}
## 16:9 twice, an odd height and 16:10.
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1366, 767), Vector2i(1280, 800), Vector2i(1024, 576)]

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

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)

func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)

## Window coordinates, as a real mouse reports them.
func _hover(canvas_point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * canvas_point
	event.global_position = event.position
	Input.parse_input_event(event)
	await _frames(2)

func _focused() -> Button:
	return root.gui_get_focus_owner() as Button

func _check_current(menu: Node, button: Button, column: Rect2, how: String) -> void:
	var line: Label = menu.description_line
	_check(line.text == EXPECTED.get(button.text, ""), "%s %s: line reads '%s'" % [how, button.text, line.text])
	_check(line.get_line_count() <= 2 and line.get_line_height() * line.get_line_count() <= line.size.y + 1,
		"%s %s: readable description fits reserved lines" % [how, button.text])
	_check(menu._box.get_global_rect() == column, "%s %s: column does not move or resize" % [how, button.text])

func _check_layout(menu: Node, size: Vector2i) -> void:
	var view := root.get_visible_rect()
	var line: Label = menu.description_line
	var parts: Array[Control] = []
	for child: Node in menu._box.get_children():
		parts.append(child as Control)
	for i in parts.size():
		var rect := parts[i].get_global_rect()
		_check(view.encloses(rect), "%s: column row %d is on screen (%s)" % [size, i, rect])
		if i > 0:
			_check(rect.position.y >= parts[i - 1].get_global_rect().end.y, "%s: column row %d does not overlap the one above" % [size, i])
	_check(not menu._box.get_global_rect().intersects(menu._footer.get_global_rect()), "%s: column clears the footer (%.1f / %.1f)" % [size, menu._box.get_global_rect().end.y, menu._footer.get_global_rect().position.y])
	_check(view.encloses(menu._footer.get_global_rect()), "%s: footer is on screen" % size)
	_check(line.get_theme_font_size("font_size") >= 14 and line.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART,
		"%s: title descriptions use legible wrapped text" % size)

## CREDITS opens from Controls by pad and by key, B and Esc close only it, and the CC BY music is attributed.
func _check_credits(menu: Node) -> void:
	var controls: ControlsMenu = menu.controls_menu
	for by_pad in [true, false]:
		controls.credits_button.grab_focus()
		await _frames(2)
		if by_pad:
			await _pad(JOY_BUTTON_A)
		else:
			await _key(KEY_ENTER)
		await _frames(2)
		_check(controls.credits.visible and _focused() == controls.credits.back_button, "credits open with BACK focused (pad %s)" % by_pad)
		var scroll: ScrollContainer = controls.credits._scroll
		_check(scroll.scroll_vertical == 0, "credits start at the top")
		if scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page:
			if by_pad:
				await _pad(JOY_BUTTON_DPAD_DOWN)
			else:
				await _key(KEY_DOWN)
			_check(scroll.scroll_vertical > 0 and controls.credits.visible, "credits scroll without leaving the page")
		var words := PackedStringArray()
		for label: Node in controls.credits.find_children("*", "Label", true, false):
			words.append((label as Label).text)
		var text := " ".join(words)
		for needed: String in ["Lightless Dawn", "Five Armies", "Mountain Emperor", "Halls of the Undead", "Song Of The Forge", "Kevin MacLeod", "Scott Buckley",
				"https://creativecommons.org/licenses/by/4.0/", "incompetech.com", "scottbuckley.com.au", "Edited"]:
			_check(text.contains(needed), "credits name %s" % needed)
		_check(root.get_visible_rect().encloses(controls.credits.back_button.get_global_rect()), "credits BACK is on screen")
		if by_pad:
			await _pad(JOY_BUTTON_B)
		else:
			await _key(KEY_ESCAPE)
		_check(not controls.credits.visible and controls.visible and _focused() == controls.credits_button, "back from credits lands on its button (pad %s)" % by_pad)

## CREDITS opens from Controls by pad and by key, B and Esc close only it, and the CC BY music is attributed.
func _check_credits(menu: Node) -> void:
	var controls: ControlsMenu = menu.controls_menu
	for by_pad in [true, false]:
		controls.credits_button.grab_focus()
		await _frames(2)
		if by_pad:
			await _pad(JOY_BUTTON_A)
		else:
			await _key(KEY_ENTER)
		await _frames(2)
		_check(controls.credits.visible and _focused() == controls.credits.back_button, "credits open with BACK focused (pad %s)" % by_pad)
		var words := PackedStringArray()
		for label: Node in controls.credits.find_children("*", "Label", true, false):
			words.append((label as Label).text)
		var text := " ".join(words)
		for needed: String in ["Lightless Dawn", "Five Armies", "Mountain Emperor", "Halls of the Undead", "Song Of The Forge", "Kevin MacLeod", "Scott Buckley",
				"https://creativecommons.org/licenses/by/4.0/", "incompetech.com", "scottbuckley.com.au", "Edited"]:
			_check(text.contains(needed), "credits name %s" % needed)
		_check(root.get_visible_rect().encloses(controls.credits.back_button.get_global_rect()), "credits BACK is on screen")
		if by_pad:
			await _pad(JOY_BUTTON_B)
		else:
			await _key(KEY_ESCAPE)
		_check(not controls.credits.visible and controls.visible and _focused() == controls.credits_button, "back from credits lands on its button (pad %s)" % by_pad)

func _run() -> void:
	IsolatedUserConfig.begin("menu_description")
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	for i in 600:
		await _frames(1)
		if current_scene != null and "description_line" in current_scene and current_scene.is_node_ready():
			break
	await _frames(4)
	var menu := current_scene
	var buttons: Array[Button] = menu.buttons
	_check(buttons.size() == EXPECTED.size(), "nine buttons (%d)" % buttons.size())
	_check(menu._part_i_heading.text == "PART I  ·  CAMPAIGN", "fresh title names the campaign, not just Lab")
	_check(menu._footer.get_children().back().text == "v%s  ·  DEVELOPMENT BUILD" % str(ProjectSettings.get_setting("application/config/version")),
		"branding reads the actual development version, not a new release")
	for button in buttons:
		_check(button.tooltip_text == "", "%s has no floating tooltip" % button.text)

	for size in SIZES:
		root.size = size
		buttons[0].grab_focus()
		await _frames(4)
		_check_layout(menu, size)
		var column: Rect2 = menu._box.get_global_rect()
		_check_current(menu, buttons[0], column, "%s focus" % size)
		for i in range(1, buttons.size()):
			await _key(KEY_DOWN)
			_check(_focused() == buttons[i], "%s: the key moves to %s" % [size, buttons[i].text])
			_check_current(menu, buttons[i], column, "%s keyboard" % size)
		for i in range(buttons.size() - 2, -1, -1):
			await _pad(JOY_BUTTON_DPAD_UP)
			_check(_focused() == buttons[i], "%s: the d-pad moves to %s" % [size, buttons[i].text])
			_check_current(menu, buttons[i], column, "%s pad" % size)
		for button in buttons:
			await _hover(button.get_global_rect().get_center())
			_check(button.is_hovered(), "%s: the mouse is over %s" % [size, button.text])
			_check_current(menu, button, column, "%s hover" % size)
		await _hover(Vector2(1200.0, 100.0))
		_check_current(menu, buttons[0], column, "%s hover left, focus again" % size)
		await _hover(buttons[2].get_global_rect().get_center())
		await _key(KEY_DOWN)
		_check_current(menu, buttons[1], column, "%s key after a resting mouse" % size)
		await _hover(Vector2(1200.0, 100.0))

	menu._controls_button.grab_focus()
	await _key(KEY_ENTER)
	_check(menu.controls_menu.visible and not menu.description_line.is_visible_in_tree(), "the line hides with the column on a sub-screen")
	await _check_credits(menu)
	await _pad(JOY_BUTTON_B)
	_check(menu.description_line.is_visible_in_tree(), "and returns with it")
	_check_current(menu, menu._controls_button, menu._box.get_global_rect(), "back from Controls")

	IsolatedUserConfig.end()
	print("MENU_DESCRIPTION_SMOKE checks=%d failures=%d %s" % [checks, failures.size(), failures])
	quit(1 if not failures.is_empty() else 0)
