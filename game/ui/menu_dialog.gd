extends Control
## A modal page over the title screen: heading, a few lines and a column of choices. It takes keyboard and gamepad
## presses while it is up, so nothing behind it moves or confirms; the mouse is stopped by its backdrop.
## B / Esc emits `cancelled`. Owners build it with `add_line` / `add_choice`, add it to the tree, then `open()`.

signal cancelled

const MenuKit := preload("res://game/ui/menu_kit.gd")
const DIM := Color(0.03, 0.02, 0.035, 0.94)
const PANEL_FILL := Color(0.05, 0.035, 0.05, 0.98)
const PANEL_MARGIN := 30.0
const SEPARATION := 12
const BODY_SIZE := 18

var choices: Array[Button] = []
var _box: VBoxContainer
var _buttons: VBoxContainer

func _init(kicker: String, title: String, width: float) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var style := AshUiTheme.panel_style()
	style.bg_color = PANEL_FILL
	style.set_content_margin_all(PANEL_MARGIN)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", SEPARATION)
	panel.add_child(_box)
	add_line(AshUiTheme.spaced(kicker), 13, AshUiTheme.EMBER)
	add_line(title, 36, AshUiTheme.GOLD).add_theme_font_override("font", AshUiTheme.serif())
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 6)
	_box.add_child(_buttons)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## A wrapped line of text above the choices.
func add_line(text: String, font_size: int = BODY_SIZE, color: Color = AshUiTheme.INK) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_box.add_child(label)
	if _buttons != null:
		_box.move_child(_buttons, -1)
	return label

func add_choice(text: String, icon_kind: StringName, callback: Callable) -> Button:
	var button := MenuKit.make_button(text, "", icon_kind)
	button.pressed.connect(callback)
	_buttons.add_child(button)
	choices.append(button)
	return button

func open() -> void:
	visible = true
	for i in choices.size():
		var button := choices[i]
		var previous := button.get_path_to(choices[(i - 1 + choices.size()) % choices.size()])
		var next := button.get_path_to(choices[(i + 1) % choices.size()])
		button.focus_neighbor_top = previous
		button.focus_neighbor_bottom = next
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_previous = previous
		button.focus_next = next
	choices[0].grab_focus()

## Stick motion is left to the GUI focus neighbours; presses are handled here. Releases pass through.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		return
	if focused == null or not choices.has(focused):
		choices[0].grab_focus()
		return
	var step := InputSettings.nav_direction(event)
	if step != 0:
		choices[(choices.find(focused) + step + choices.size()) % choices.size()].grab_focus()
		return
	var enter := event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]
	if enter or InputSettings.is_accept(event):
		focused.pressed.emit()
