class_name ControlsMenu
extends Control
## Controls / settings screen: view and rebind keys, how to play, window mode,
## screen shake. Built in code. Emits `closed` when the player goes back.

signal closed

var _rows: Dictionary = {}  # action -> {key: Label, button: Button}
var _focusables: Array[Control] = []
var _status: Label
var _howto: Label
var _window_button: Button
var _shake_button: Button
var _reset_button: Button
var _back_button: Button
var _listening_action := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.04, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var outer := VBoxContainer.new()
	outer.custom_minimum_size = Vector2(620, 0)
	outer.add_theme_constant_override("separation", 8)
	center.add_child(outer)
	var title := Label.new()
	title.text = "CONTROLS & SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	outer.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	_section(list, "Key bindings")
	for a in InputSettings.ACTIONS:
		_add_row(list, a[0], a[1])

	_section(list, "Settings")
	_window_button = _add_button(list, "", _toggle_window)
	_shake_button = _add_button(list, "", _toggle_shake)

	_section(list, "How to play")
	_howto = Label.new()
	_howto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_howto.custom_minimum_size = Vector2(580, 0)
	list.add_child(_howto)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.modulate = Color(1.0, 0.85, 0.4)
	outer.add_child(_status)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	outer.add_child(bottom)
	_reset_button = _add_button(bottom, "Reset to defaults", _on_reset)
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_button = _add_button(bottom, "Back", close)
	_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh()

func _section(parent: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.modulate = Color(0.8, 0.85, 1.0)
	parent.add_child(l)

func _add_button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 36)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	parent.add_child(b)
	_focusables.append(b)
	return b

func _add_row(parent: Node, action: String, friendly: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var name_label := Label.new()
	name_label.text = friendly
	name_label.custom_minimum_size = Vector2(200, 0)
	row.add_child(name_label)
	var key_label := Label.new()
	key_label.custom_minimum_size = Vector2(120, 0)
	row.add_child(key_label)
	var btn := _add_button(row, "Rebind", _start_listening.bind(action))
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows[action] = {"key": key_label, "button": btn}

func is_listening() -> bool:
	return _listening_action != ""

func open() -> void:
	visible = true
	_listening_action = ""
	_status.text = ""
	refresh()
	_focusables[0].grab_focus.call_deferred()

func close() -> void:
	_listening_action = ""
	visible = false
	closed.emit()

func refresh() -> void:
	for action in _rows:
		var r: Dictionary = _rows[action]
		(r["key"] as Label).text = InputSettings.get_binding_text(action)
		(r["button"] as Button).text = "Press a key..." if action == _listening_action else "Rebind"
	_window_button.text = "Window mode: %s (click to change)" % ("Fullscreen" if GameSettings.is_fullscreen() else "Windowed")
	_shake_button.text = "Screen shake: %s (click to change)" % ("On" if GameSettings.screen_shake_enabled() else "Off")
	_howto.text = how_to_text()

static func how_to_text() -> String:
	var j := InputSettings.get_binding_text("attack")
	var k := InputSettings.get_binding_text("heavy_attack")
	var f := InputSettings.get_binding_text("dodge")
	var l := InputSettings.get_binding_text("guard")
	return "\n".join([
		"Light chain: %s %s %s." % [j, j, j],
		"%s heavy attack, after a light or from neutral." % k,
		"%s dodge. Attack during or right after a dodge = dash attack." % f,
		"Hold %s to guard (you auto-face the enemy)." % l,
		"Tap %s right as the enemy flashes white = perfect guard, which staggers it." % l,
		"A red zone on the floor is an enemy attack area.",
		"Esc pauses.",
	])

func _start_listening(action: String) -> void:
	_listening_action = action
	_status.text = "Press a key for %s (Esc cancels)" % InputSettings.friendly_name(action)
	refresh()

func _on_reset() -> void:
	InputSettings.reset_to_defaults()
	_listening_action = ""
	_status.text = "Bindings reset to defaults"
	refresh()

func _toggle_window() -> void:
	GameSettings.set_fullscreen(not GameSettings.is_fullscreen())
	refresh()

func _toggle_shake() -> void:
	GameSettings.set_screen_shake_enabled(not GameSettings.screen_shake_enabled())
	refresh()

## Apply a captured key to the action being rebound (also used by tests).
func apply_rebind(keycode: int) -> void:
	var action := _listening_action
	_listening_action = ""
	var swapped := InputSettings.set_binding(action, keycode)
	var key_name := OS.get_keycode_string(keycode)
	if swapped != "":
		_status.text = "%s was also on %s: swapped, %s is now %s" % [key_name, InputSettings.friendly_name(swapped), InputSettings.friendly_name(swapped), InputSettings.get_binding_text(swapped)]
	else:
		_status.text = "%s is now %s" % [InputSettings.friendly_name(action), key_name]
	refresh()
	(_rows[action]["button"] as Button).grab_focus()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if is_listening():
		if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			_listening_action = ""
			_status.text = "Rebind cancelled"
			refresh()
		else:
			var kc: int = key.physical_keycode if key.physical_keycode != 0 else key.keycode
			if kc != 0:
				apply_rebind(kc)
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
		return
	var dir := InputSettings.nav_direction(event)
	var focused := get_viewport().gui_get_focus_owner()
	var idx := _focusables.find(focused)
	if dir != 0 and not event.is_action_pressed("ui_up") and not event.is_action_pressed("ui_down"):
		_focusables[(maxi(idx, 0) + dir + _focusables.size()) % _focusables.size()].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack") and focused is Button and idx >= 0:
		(focused as Button).pressed.emit()
		get_viewport().set_input_as_handled()
