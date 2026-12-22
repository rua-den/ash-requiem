class_name AshTutorialOverlay
extends CanvasLayer
## On-screen side of the guided tutorial: step title and instruction, progress bar, big pulsing key caps
## (keyboard keys OR gamepad glyphs, one device at a time, built live from the InputMap), the hint line, and the completion card.
## Presentation only: it reads the InputMap and never touches combat or game state.

signal retry_requested
signal menu_requested

const INK := AshUiTheme.INK
const MUTED := AshUiTheme.MUTED
const EMBER := AshUiTheme.EMBER
const GOLD := AshUiTheme.GOLD
const GREEN := Color(0.55, 0.85, 0.5)
## Left edge (screen fraction) of the instruction panel when a step keeps the screen centre clear.
const CLEAR_LEFT := 0.58
const WRAP_WIDTH := 636.0

var step_label: Label
var title_label: Label
var text_label: Label
var note_label: Label
var progress_label: Label
var hint_label: Label
var done_label: Label
var tag_label: Label
var caps_box: HBoxContainer
var card: Control
var retry_button: Button
var menu_button: Button
var is_card_open := false
## Live text of the prompt (resolved from the InputMap each time it is drawn); tests read these.
var hint_visible := false
var hint_is_notice := false
var _root: Control
var _fill: ColorRect
var _bar: Control
var _caps_panel: PanelContainer
var _hint_panel: PanelContainer
var _top_panel: PanelContainer
var _footer_panel: PanelContainer
var _footer: Label
var _hint_style: StyleBoxFlat
var _notice_style: StyleBoxFlat
var _step: Dictionary = {}
var _hint_raw := ""
var _done_raw := ""
var _text_override := ""
var _skip_text := ""
var _quit_text := ""
var _revision := -1
var _device_revision := -1
var _fraction := 0.0
var _pulse := 0.0
var _notice_left := 0.0

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	if not Input.joy_connection_changed.is_connected(AshTutorialKeys.on_joy_connection_changed):
		Input.joy_connection_changed.connect(AshTutorialKeys.on_joy_connection_changed)

func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = AshUiTheme.make_theme()

	# --- top: step counter, progress, title, instruction (right of centre so it clears the vitality bar and wave line in the top-left corner)
	_top_panel = PanelContainer.new()
	_top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.028, 0.04, 0.88)))
	_root.add_child(_top_panel)
	_top_panel.anchor_left = 0.5
	_top_panel.anchor_right = 0.5
	_top_panel.offset_left = -172.0
	_top_panel.offset_right = 448.0
	_top_panel.offset_top = 14.0
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 4)
	_top_panel.add_child(top)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(head)
	head.add_child(_label(AshUiTheme.spaced("tutorial"), 13, EMBER))
	tag_label = _label("", 14, Color("d8c8b0"))
	tag_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(tag_label)
	step_label = _label("", 16, GOLD)
	head.add_child(step_label)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size = Vector2(0, 5)
	top.add_child(_bar)
	var track := ColorRect.new()
	track.color = Color(0.45, 0.32, 0.29, 0.35)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(track)
	track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fill = ColorRect.new()
	_fill.color = EMBER
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_fill)
	_bar.resized.connect(_apply_fill)
	title_label = _label("", 28, INK)
	top.add_child(title_label)
	text_label = _wrapped(19, INK)
	top.add_child(text_label)
	note_label = _wrapped(15, Color("c9b8a0"))
	top.add_child(note_label)

	# --- bottom stack: hint / notice, key caps, footer
	var bottom := VBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 10)
	_root.add_child(bottom)
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -16.0

	_hint_panel = PanelContainer.new()
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_style = AshUiTheme.style(Color(0.1, 0.07, 0.05, 0.9), GOLD, 3)
	_notice_style = AshUiTheme.style(Color(0.12, 0.05, 0.04, 0.92), Color("e06a4a"), 3)
	for st in [_hint_style, _notice_style]:
		(st as StyleBoxFlat).content_margin_top = 7.0
		(st as StyleBoxFlat).content_margin_bottom = 7.0
		(st as StyleBoxFlat).content_margin_left = 18.0
		(st as StyleBoxFlat).content_margin_right = 18.0
	_hint_panel.add_theme_stylebox_override("panel", _hint_style)
	_hint_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hint_panel.visible = false
	bottom.add_child(_hint_panel)
	hint_label = _wrapped(18, GOLD)
	hint_label.custom_minimum_size = Vector2(600, 0)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_panel.add_child(hint_label)

	_caps_panel = PanelContainer.new()
	_caps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caps_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.028, 0.04, 0.84)))
	_caps_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_caps_panel)
	var caps_col := VBoxContainer.new()
	caps_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caps_col.add_theme_constant_override("separation", 6)
	_caps_panel.add_child(caps_col)
	done_label = _wrapped(20, GREEN)
	done_label.custom_minimum_size = Vector2(600, 0)
	done_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	done_label.visible = false
	caps_col.add_child(done_label)
	caps_box = HBoxContainer.new()
	caps_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caps_box.alignment = BoxContainer.ALIGNMENT_CENTER
	caps_box.add_theme_constant_override("separation", 22)
	caps_col.add_child(caps_box)
	progress_label = _label("", 20, GOLD)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caps_col.add_child(progress_label)

	_footer_panel = PanelContainer.new()
	_footer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := AshUiTheme.style(Color(0.03, 0.025, 0.035, 0.8), Color(0, 0, 0, 0), 0)
	fs.content_margin_top = 4.0
	fs.content_margin_bottom = 4.0
	fs.content_margin_left = 16.0
	fs.content_margin_right = 16.0
	_footer_panel.add_theme_stylebox_override("panel", fs)
	_footer_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_footer_panel)
	_footer = _label("", 14, Color("d8c8b0"))
	_footer_panel.add_child(_footer)
	_refresh_footer()

func _panel_style(fill: Color) -> StyleBoxFlat:
	var s := AshUiTheme.style(fill, EMBER, 3)
	s.content_margin_left = 22.0
	s.content_margin_right = 22.0
	s.content_margin_top = 10.0
	s.content_margin_bottom = 12.0
	return s

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", AshUiTheme.serif())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _wrapped(size: int, color: Color) -> Label:
	var l := _label("", size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(WRAP_WIDTH, 0)
	return l

# ------------------------------------------------------------------ content

func show_step(index: int, total: int, step: Dictionary) -> void:
	is_card_open = false
	if card != null:
		card.visible = false
	_top_panel.visible = true
	_caps_panel.visible = true
	_footer_panel.visible = true
	_step = step
	_place_top_panel(bool(step.get("clear_centre", false)))
	_text_override = ""
	_done_raw = ""
	_hint_raw = ""
	_notice_left = 0.0
	step_label.text = "STEP %d / %d" % [index + 1, total]
	tag_label.text = "OPTIONAL" if bool(step.get("optional", false)) else ""
	_fraction = float(index) / float(maxi(total, 1))
	_apply_fill()
	progress_label.text = ""
	progress_label.visible = false
	hide_hint()
	_render()

## The target stands at the top of the screen centre, above the player. A step that needs its head and telegraph
## cue visible ("clear_centre") moves the instruction panel to the right edge, below the F1 label, instead.
func _place_top_panel(clear_centre: bool) -> void:
	for wrapped in [text_label, note_label]:
		(wrapped as Label).custom_minimum_size = Vector2(0.0 if clear_centre else WRAP_WIDTH, 0.0)
	if clear_centre:
		_top_panel.anchor_left = CLEAR_LEFT
		_top_panel.anchor_right = 0.985
		_top_panel.offset_left = 0.0
		_top_panel.offset_right = 0.0
		_top_panel.offset_top = 40.0
	else:
		_top_panel.anchor_left = 0.5
		_top_panel.anchor_right = 0.5
		_top_panel.offset_left = -172.0
		_top_panel.offset_right = 448.0
		_top_panel.offset_top = 14.0

## Redraws everything that shows a binding (text, note, hint, caps) from the InputMap as it is right now.
func _render() -> void:
	_revision = InputSettings.revision
	_device_revision = AshTutorialKeys.device_revision
	var title := String(_step.get("title", ""))
	title_label.text = AshUiTheme.spaced(title) if title.length() <= 18 else title
	text_label.text = AshTutorialKeys.resolve(_text_override if _text_override != "" else String(_step.get("text", "")))
	note_label.text = AshTutorialKeys.resolve(String(_step.get("note", "")))
	note_label.visible = note_label.text != ""
	done_label.text = AshTutorialKeys.resolve(_done_raw)
	done_label.visible = _done_raw != ""
	if hint_visible:
		hint_label.text = AshTutorialKeys.resolve(_hint_raw)
	set_keys(_step.get("keys", []))
	_refresh_footer()

func set_text(raw: String) -> void:
	_text_override = raw
	text_label.text = AshTutorialKeys.resolve(raw if raw != "" else String(_step.get("text", "")))

func set_progress_note(text: String) -> void:
	progress_label.text = text
	progress_label.visible = text != ""

## Idle hint (stays until hidden). Ignored while a failure notice is showing.
func show_hint(raw: String) -> void:
	if _notice_left > 0.0:
		return
	_hint_raw = raw
	hint_is_notice = false
	hint_visible = true
	hint_label.text = AshTutorialKeys.resolve(raw)
	hint_label.add_theme_color_override("font_color", GOLD)
	_hint_panel.add_theme_stylebox_override("panel", _hint_style)
	_hint_panel.visible = true

## Calm failure message: says what went wrong, hides itself after `seconds`.
func show_notice(raw: String, seconds: float = 6.0) -> void:
	_hint_raw = raw
	hint_is_notice = true
	hint_visible = true
	_notice_left = seconds
	hint_label.text = AshTutorialKeys.resolve(raw)
	hint_label.add_theme_color_override("font_color", Color("f0b49c"))
	_hint_panel.add_theme_stylebox_override("panel", _notice_style)
	_hint_panel.visible = true

func hide_hint() -> void:
	hint_visible = false
	hint_is_notice = false
	_notice_left = 0.0
	_hint_panel.visible = false

## Success line: what the player should have just seen happen.
func show_done(raw: String) -> void:
	_done_raw = raw if raw != "" else "Step complete."
	done_label.text = AshTutorialKeys.resolve(_done_raw)
	done_label.visible = true

## Redraws the key caps for `keys` (action names and connectors) from the live InputMap.
func set_keys(keys: Array) -> void:
	for child in caps_box.get_children():
		caps_box.remove_child(child)
		child.free()
	for item in keys:
		var name := String(item)
		if AshTutorialKeys.is_connector(name):
			caps_box.add_child(_connector(name))
		else:
			caps_box.add_child(_group(name))

func _connector(name: String) -> Control:
	var text := "THEN" if name == "then" else ("OR" if name == "or" else "x 3")
	var l := _label(text, 22 if name == "x3" else 16, GOLD if name == "x3" else EMBER)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

## Keyboard cap(s) and the gamepad glyph of one action, side by side, with its name underneath.
func _group(action: String) -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 5)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var shown := AshTutorialKeys.shown(action)
	var key := shown[0]
	var pad := shown[1]
	if key == "" and pad == "":
		row.add_child(AshKeyCap.make("NOT BOUND", AshKeyCap.Kind.PILL, Color("e06a4a")))
	elif key != "":
		if action == "move":
			for a in AshTutorialKeys.MOVE_ACTIONS:
				row.add_child(AshKeyCap.make(AshTutorialKeys.key_text(a), AshKeyCap.Kind.KEY))
		else:
			row.add_child(AshKeyCap.make(key, AshKeyCap.Kind.KEY))
	else:
		var cap_kind := AshKeyCap.Kind.PILL
		match AshTutorialKeys.pad_kind(pad):
			"face":
				cap_kind = AshKeyCap.Kind.FACE
			"stick":
				cap_kind = AshKeyCap.Kind.STICK
			"dpad":
				cap_kind = AshKeyCap.Kind.DPAD
		row.add_child(AshKeyCap.make(pad, cap_kind, AshTutorialKeys.FACE_COLORS.get(pad, EMBER)))
	var caption := _label("Move" if action == "move" else InputSettings.friendly_name(action), 16, Color("d8c8b0"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(caption)
	return col

func _refresh_footer() -> void:
	if _footer == null:
		return
	var skip := OS.get_keycode_string(AshTutorialKeys.free_key(AshTutorialSteps.SKIP_KEY_CANDIDATES) as Key)
	var quit := OS.get_keycode_string(AshTutorialKeys.free_key(AshTutorialSteps.QUIT_KEY_CANDIDATES) as Key)
	var pad_free := not AshTutorialKeys.pad_in_use(AshTutorialSteps.SKIP_PAD)
	if AshTutorialKeys.pad_mode() and pad_free:
		_skip_text = "D-Pad Down"
		_quit_text = "hold D-Pad Down"
	else:
		_skip_text = skip
		_quit_text = quit
	_footer.text = "%s: skip this step      %s: quit tutorial      Esc: pause" % [_skip_text, _quit_text]

func _apply_fill() -> void:
	if _fill == null or _bar == null:
		return
	_fill.position = Vector2.ZERO
	_fill.size = Vector2(_bar.size.x * _fraction, _bar.size.y)

# ------------------------------------------------------------------ completion card

func show_completion(recap: String) -> void:
	is_card_open = true
	_top_panel.visible = false
	_caps_panel.visible = false
	_hint_panel.visible = false
	_footer_panel.visible = false
	if card == null:
		_build_card()
	(card.find_child("Recap", true, false) as Label).text = recap
	card.visible = true
	retry_button.grab_focus.call_deferred()

func _build_card() -> void:
	card = Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.025, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(520, 0)
	panel.add_child(box)
	var title := _label(AshUiTheme.spaced("tutorial complete"), 30, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var recap := _label("", 19, MUTED)
	recap.name = "Recap"
	recap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(recap)
	retry_button = _card_button(box, "RETRY", func() -> void: retry_requested.emit())
	menu_button = _card_button(box, "BACK TO MENU", func() -> void: menu_requested.emit())
	retry_button.focus_neighbor_top = retry_button.get_path_to(menu_button)
	retry_button.focus_neighbor_bottom = retry_button.get_path_to(menu_button)
	menu_button.focus_neighbor_top = menu_button.get_path_to(retry_button)
	menu_button.focus_neighbor_bottom = menu_button.get_path_to(retry_button)

func _card_button(parent: Node, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.focus_mode = Control.FOCUS_ALL
	AshUiTheme.style_button(b, 22)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	if _root == null:
		return
	if (InputSettings.revision != _revision or AshTutorialKeys.device_revision != _device_revision) and not _step.is_empty():
		_render()
	_pulse += delta
	if _caps_panel.visible:
		_caps_panel.pivot_offset = _caps_panel.size * 0.5
		_caps_panel.scale = Vector2.ONE * (1.0 + 0.03 * (0.5 + 0.5 * sin(_pulse * 5.0)))
		var glow := 0.88 + 0.12 * (0.5 + 0.5 * sin(_pulse * 5.0))
		caps_box.modulate = Color(glow, glow, glow, 1.0)
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			hide_hint()

func _input(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)
	if not is_card_open or not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if InputSettings.nav_direction(event) != 0 and focused != null:
		(menu_button if focused == retry_button else retry_button).grab_focus()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled() # the card has no back action, and B bound to attack must not pick
	elif InputSettings.is_accept(event) and focused != null:
		focused.pressed.emit()
		get_viewport().set_input_as_handled()
