class_name AshIntroCard
extends CanvasLayer
## Premise card shown over the arena at run start. Any attack/confirm key, or the timeout, dismisses it.
## Presentation only: it pauses nothing and never writes game state.

signal dismissed

const MenuKit := preload("res://game/ui/menu_kit.gd")
## The premise in three short lines, each with its own glyph: the hook, the goal, one piece of advice.
const HOOK := "The capital burned. Its dead rose as ash."
const GOAL := "Survive 3 waves."
const ADVICE := "Read their strikes. Answer with steel."
const DISMISS_ACTIONS: Array[StringName] = [&"attack", &"heavy_attack", &"ui_accept"]
const FADE := 0.4
const PANEL_WIDTH := 620.0
const PANEL_MARGIN := 28.0
const BOX_SEPARATION := 16
const LINE_TILE := 40.0
const LINE_FONT_SIZE := 22
const GOAL_FONT_SIZE := 28
const RULE_COLOR := Color(0.66, 0.39, 0.29, 0.7)
const RULE_WIDTH := 200.0
const BAR_HEIGHT := 4.0
const CLOCK_SIZE := 16.0

var timeout := 8.0
var is_open := false
var _age := 0.0
var _fading := false
var _root: Control
var _prompt: Label
var _timer_bar: ProgressBar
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
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := AshUiTheme.panel_style()
	panel_style.content_margin_left = PANEL_MARGIN
	panel_style.content_margin_right = PANEL_MARGIN
	panel_style.content_margin_top = PANEL_MARGIN
	panel_style.content_margin_bottom = PANEL_MARGIN
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", BOX_SEPARATION)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var title := _label(box, 30, AshUiTheme.EMBER)
	title.text = AshUiTheme.spaced("ash requiem")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rule := ColorRect.new()
	rule.color = RULE_COLOR
	rule.custom_minimum_size = Vector2(RULE_WIDTH, 1.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	_line(box, &"skull", HOOK, LINE_FONT_SIZE, AshUiTheme.INK)
	_line(box, &"waves", GOAL, GOAL_FONT_SIZE, AshUiTheme.GOLD)
	_line(box, &"shield", ADVICE, LINE_FONT_SIZE, AshUiTheme.INK)
	_begin_button = MenuKit.make_button("BEGIN", "", &"play")
	_begin_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_begin_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_begin_button.pressed.connect(dismiss)
	box.add_child(_begin_button)
	var timer_row := HBoxContainer.new()
	timer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_row.add_theme_constant_override("separation", 6)
	box.add_child(timer_row)
	MenuKit.hint(timer_row, [InputSettings.get_binding_text("attack"), "Enter"], "BEGIN")
	var spring := Control.new()
	spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timer_row.add_child(spring)
	var clock := AshIcon.make(&"clock", CLOCK_SIZE, AshUiTheme.MUTED)
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	timer_row.add_child(clock)
	_prompt = _label(timer_row, 13, AshUiTheme.MUTED)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0.0, BAR_HEIGHT)
	_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_back := StyleBoxFlat.new()
	bar_back.bg_color = Color(0.12, 0.09, 0.1, 0.9)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = AshUiTheme.EMBER
	_timer_bar.add_theme_stylebox_override("background", bar_back)
	_timer_bar.add_theme_stylebox_override("fill", bar_fill)
	box.add_child(_timer_bar)
	_update_prompt()
	is_open = true
	parent.add_child(self)
	_begin_button.grab_focus.call_deferred()

func _update_prompt() -> void:
	if _prompt == null:
		return
	var remaining := maxi(0, ceili(timeout - _age))
	_prompt.text = "%d s" % remaining
	_timer_bar.max_value = timeout
	_timer_bar.value = maxf(0.0, timeout - _age)

## One icon-led line: glyph tile on the left, one short sentence.
func _line(parent: Node, kind: StringName, text: String, font_size: int, color: Color) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var plate := MenuKit.tile(kind, LINE_TILE)
	MenuKit.set_tile_lit(plate, true)
	row.add_child(plate)
	var label := _label(row, font_size, color)
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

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
