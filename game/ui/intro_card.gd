class_name AshIntroCard
extends CanvasLayer
## Premise card shown over the arena at run start. Any attack/confirm key, or the timeout, dismisses it.
## Presentation only: it pauses nothing and never writes game state.

signal dismissed

const PREMISE := "The capital burned for a hundred days. Its dead did not rest \u2014 they rose as ash, hungry for the souls of the living.\n\nYou are a Requiem blade, sworn to walk into the ash and cut it down. Every fallen foe leaves its soul behind. Take it, and live.\n\nSurvive three waves. Read their strikes. Answer with steel."
const DISMISS_ACTIONS: Array[StringName] = [&"attack", &"heavy_attack", &"ui_accept"]
const FADE := 0.4

var timeout := 8.0
var is_open := false
var _age := 0.0
var _fading := false
var _root: Control
var _prompt: Label
var _begin_button: Button

static func show_card(parent: Node) -> AshIntroCard:
	var card := AshIntroCard.new()
	card.show_intro(parent)
	return card

func show_intro(parent: Node) -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.02, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var title := _label(box, 30, AshUiTheme.EMBER)
	title.text = AshUiTheme.spaced("ash requiem")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body := _label(box, 20, AshUiTheme.INK)
	body.text = PREMISE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt = _label(box, 13, AshUiTheme.MUTED)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_begin_button = Button.new()
	_begin_button.text = "BEGIN"
	_begin_button.custom_minimum_size = Vector2(0, 44)
	_begin_button.focus_mode = Control.FOCUS_ALL
	_begin_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_begin_button.pressed.connect(dismiss)
	box.add_child(_begin_button)
	_update_prompt()
	is_open = true
	parent.add_child(self)
	_begin_button.grab_focus.call_deferred()

func _update_prompt() -> void:
	if _prompt == null:
		return
	var remaining := maxi(0, ceili(timeout - _age))
	_prompt.text = "Press %s or Enter to begin  (starts by itself in %d s)" % [InputSettings.get_binding_text("attack"), remaining]

func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", AshUiTheme.serif())
	parent.add_child(l)
	return l

func _process(delta: float) -> void:
	if _fading:
		_age += delta
		_root.modulate.a = clampf(1.0 - _age / FADE, 0.0, 1.0)
		if _age >= FADE:
			queue_free()
		return
	_age += delta
	_update_prompt()
	if _age >= timeout:
		dismiss()

func _input(event: InputEvent) -> void:
	if not is_open or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and ((event as InputEventKey).keycode == KEY_ENTER or (event as InputEventKey).keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		dismiss()
		return
	for action in DISMISS_ACTIONS:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			dismiss()
			return

func dismiss() -> void:
	if not is_open:
		return
	is_open = false
	_fading = true
	_age = 0.0
	dismissed.emit()
