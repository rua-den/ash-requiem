class_name CharacterSelect
extends Control
## Fighter select screen (ink / ember, serif), image-led. Left: one portrait card per fighter (a frozen
## head-and-shoulders render, name, role tag; the cursor is a cream outline, the chosen fighter an ember bar plus a
## check badge). Centre: one large live 3D preview of the highlighted fighter with its skin switcher. Right: icon + pip
## ratings and a concise description each for ability and passive. In Play mode locked fighters are greyed with a lock;
## in Training every fighter is available.

signal confirmed(id: StringName)
signal closed

const INK := Color("e8dfd4")
const MUTED := Color("b3a7a1")
const EMBER := Color("e08b68")
const CREAM := Color("f1e6c8")
const GOLD := Color("d9b36a")
const SHADE := Color(0.03, 0.02, 0.035)
const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const PREVIEW_SIZE := Vector2i(520, 480)
const PREVIEW_FOV := 19.0
## Headroom around the model's own height when the preview camera is fitted.
const PREVIEW_MARGIN := 1.3
const PORTRAIT_FOV := 22.0
const PORTRAIT_YAW_DEGREES := 28.0
## Frames the portrait viewport waits (plus its card index, so the builds stagger) before it is created.
const PORTRAIT_DELAY_FRAMES := 2
## Frames a portrait renders (idle pose settles), after which its viewport stops updating.
const PORTRAIT_RENDER_FRAMES := 8
const LIST_WIDTH := 300.0
const INFO_WIDTH := 380.0
const RATING_ICONS: Dictionary[String, StringName] = {
	"vitality": &"heart", "mobility": &"chevrons", "defense": &"shield", "offense": &"sword", "complexity": &"gear",
}

var mode: int = PlaytestSession.Mode.TRAINING
## Set when the screen picks the New Game+ fighter instead of a Lab or challenge one.
var _heading := ""
var cards: Array[Button] = []
var back_button: Button
var continue_button: Button
var status: Label
var _serif: Font
var _previews: Array[Node3D] = []
## Per fighter: the preview player (skin swaps re-skin it), the offered skins, the shown index and the skin widgets.
var _preview_players: Array[Node] = []
var _card_skins: Array[Array] = []
var _card_skin_idx: Array[int] = []
## Per fighter: the preview is built on first use (cursor, skin change); until then these hold its slot.
var _preview_defs: Array[CharacterDef] = []
var skin_prev_buttons: Array[Button] = []
var skin_next_buttons: Array[Button] = []
var skin_labels: Array[Label] = []
var _skin_pips: Array[Control] = []
## Per fighter: card portrait (a small viewport that renders a few frames, then stops), its figure and placeholder.
var _portrait_views: Array[SubViewport] = []
var _portrait_players: Array[Node] = []
var _portrait_holders: Array[Control] = []
var _portrait_placeholders: Array[Control] = []
## Per fighter: stage widgets shown only while that fighter holds the cursor.
var _preview_holders: Array[Control] = []
var _skin_rows: Array[Control] = []
var _info_panels: Array[Control] = []
var _selected_tags: Array[Control] = []
var _chosen_bars: Array[Control] = []
var _cursor := 0
var _time := 0.0
## Bumped whenever the cards are rebuilt or freed, so a pending portrait build knows it is stale.
var _generation := 0
var _title: Label
var _mode_line: Label
var _mode_icon: AshIcon
var _hint_bar: HBoxContainer
var _row: HBoxContainer
var _list: VBoxContainer
var _stage: Control
var _skin_stage: Control
var _info_stage: Control
var _chosen_id: StringName = &""
var _accept_latched := false
var _pad_hints := false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_serif = AshUiTheme.serif()
	var wash := ColorRect.new()
	wash.color = Color(0.03, 0.025, 0.035, 0.9)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	head.anchor_left = 0.05
	head.anchor_top = 0.04
	head.offset_top = 6.0
	_mode_icon = AshIcon.make(&"fighter", 30.0, EMBER)
	head.add_child(_mode_icon)
	_title = _label(head, "S E L E C T   F I G H T E R", 17, EMBER)
	_mode_line = _label(head, "", 12, MUTED)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 28)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_row.anchor_left = 0.05
	_row.anchor_right = 0.95
	_row.anchor_top = 0.14
	_row.anchor_bottom = 0.84
	_row.offset_left = 0.0
	_row.offset_right = 0.0
	_row.offset_top = 0.0
	_row.offset_bottom = 0.0
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	_list.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_list)
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.add_theme_constant_override("separation", 6)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(centre)
	# The same framed stage as the weapon screens, with rounded corners over the 3D view.
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var frame_style := AshStatWidgets.card_style()
	frame_style.bg_color = Color(0.03, 0.024, 0.036, 1.0)
	frame_style.set_content_margin_all(0.0)
	frame.add_theme_stylebox_override("panel", frame_style)
	centre.add_child(frame)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	frame.add_child(_stage)
	_skin_stage = Control.new()
	_skin_stage.custom_minimum_size = Vector2(0, 44)
	_skin_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(_skin_stage)
	_info_stage = Control.new()
	_info_stage.custom_minimum_size = Vector2(INFO_WIDTH, 0)
	_info_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_stage.clip_contents = true
	_row.add_child(_info_stage)
	status = _label(self, "", 14, EMBER)
	status.anchor_left = 0.05
	status.anchor_top = 0.9
	_hint_bar = HBoxContainer.new()
	_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_bar)
	_hint_bar.anchor_left = 0.05
	_hint_bar.anchor_top = 1.0
	_hint_bar.anchor_bottom = 1.0
	_hint_bar.offset_top = -62.0
	_hint_bar.offset_bottom = -26.0
	_hint_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	back_button = Button.new()
	back_button.text = "BACK"
	back_button.focus_mode = Control.FOCUS_ALL
	back_button.add_theme_font_size_override("font_size", 16)
	back_button.add_theme_color_override("font_color", MUTED)
	back_button.add_theme_color_override("font_hover_color", INK)
	back_button.add_theme_color_override("font_focus_color", INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		back_button.add_theme_stylebox_override(state, _style(Color(0.08, 0.06, 0.07, 0.3), EMBER if state != "normal" else Color(0.45, 0.32, 0.29, 0.35), 1 if state == "normal" else 3, 8.0))
	back_button.pressed.connect(_close)
	add_child(back_button)
	back_button.anchor_left = 0.95
	back_button.anchor_right = 0.95
	back_button.anchor_top = 0.04
	back_button.anchor_bottom = 0.04
	back_button.offset_left = -120.0
	back_button.offset_bottom = 40.0
	back_button.add_theme_constant_override("h_separation", 0)
	_attach_icon(back_button, &"back", 18.0, MUTED, -1)
	back_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	continue_button = Button.new()
	continue_button.text = "CONTINUE"
	continue_button.focus_mode = Control.FOCUS_ALL
	continue_button.add_theme_font_size_override("font_size", 22)
	continue_button.add_theme_color_override("font_color", INK)
	continue_button.add_theme_color_override("font_hover_color", CREAM)
	continue_button.add_theme_color_override("font_focus_color", CREAM)
	continue_button.add_theme_color_override("font_disabled_color", Color(MUTED, 0.5))
	continue_button.add_theme_stylebox_override("normal", _primary(Color(0.34, 0.19, 0.12, 0.96), GOLD))
	continue_button.add_theme_stylebox_override("hover", _primary(Color(0.46, 0.24, 0.14, 0.98), CREAM))
	continue_button.add_theme_stylebox_override("pressed", _primary(Color(0.52, 0.26, 0.15, 1.0), CREAM))
	continue_button.add_theme_stylebox_override("focus", _primary(Color(0.46, 0.24, 0.14, 0.98), CREAM, 3))
	continue_button.add_theme_stylebox_override("disabled", _primary(Color(0.08, 0.06, 0.07, 0.5), Color(0.3, 0.25, 0.25, 0.4)))
	continue_button.pressed.connect(_confirm_choice)
	add_child(continue_button)
	continue_button.anchor_left = 0.95
	continue_button.anchor_right = 0.95
	continue_button.anchor_top = 0.9
	continue_button.anchor_bottom = 0.9
	continue_button.offset_left = -250.0
	continue_button.offset_bottom = 58.0
	_attach_icon(continue_button, &"play", 22.0, GOLD, 1)

func _label(parent: Node, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _style(fill: Color, edge: Color, width: int, margin := 14.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.border_width_left = width
	s.border_width_top = 1 if width > 1 else 0
	s.border_width_right = 1 if width > 1 else 0
	s.border_width_bottom = 1 if width > 1 else 0
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s

## Uniform outline box (the cream cursor frame).
func _outline(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	return s

## Filled call-to-action box with a full border and room for the corner icon.
func _primary(fill: Color, edge: Color, width := 2) -> StyleBoxFlat:
	var s := _outline(fill, edge, width)
	s.set_corner_radius_all(8)
	s.content_margin_left = 24.0
	s.content_margin_right = 24.0
	s.content_margin_top = 12.0
	s.content_margin_bottom = 12.0
	return s

## Puts an AshIcon inside a button: `side` -1 left, 1 right, 0 centred.
func _attach_icon(button: Button, kind: StringName, px: float, tint: Color, side: int) -> AshIcon:
	var icon := AshIcon.make(kind, px, tint)
	icon.name = "Icon"
	button.add_child(icon)
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_top = -px * 0.5
	icon.offset_bottom = px * 0.5
	match side:
		-1:
			icon.anchor_left = 0.0
			icon.anchor_right = 0.0
			icon.offset_left = 14.0
			icon.offset_right = 14.0 + px
		1:
			icon.anchor_left = 1.0
			icon.anchor_right = 1.0
			icon.offset_left = -(14.0 + px)
			icon.offset_right = -14.0
		_:
			icon.anchor_left = 0.5
			icon.anchor_right = 0.5
			icon.offset_left = -px * 0.5
			icon.offset_right = px * 0.5
	return icon

# ------------------------------------------------------------------ open / close

func open(p_mode: int, heading: String = "") -> void:
	_heading = heading
	_accept_latched = false
	mode = p_mode
	PlaytestSession.mode = p_mode
	_build_cards()
	if cards.is_empty():
		status.text = "No fighters available."
		visible = true
		back_button.grab_focus.call_deferred()
		return
	var training := PlaytestSession.is_training()
	_mode_line.text = PlaytestSession.mode_title(mode) if _heading.is_empty() else _heading
	_mode_icon.kind = &"dummy" if training else (&"infinity" if PlaytestSession.endless else &"fighter")
	_build_hints()
	status.text = ""
	visible = true
	var focus_id := CharacterRegistry.resolve_id(CharacterRegistry.selected())
	var idx := maxi(CharacterRegistry.ids().find(focus_id), 0)
	_chosen_id = focus_id
	_set_cursor(idx)
	_refresh_chosen()
	_refresh_continue()
	cards[idx].grab_focus.call_deferred()

## Key hints follow the device in use.
func _track_device(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)
	if AshTutorialKeys.pad_mode() != _pad_hints:
		_build_hints()

func _build_hints() -> void:
	for child in _hint_bar.get_children():
		_hint_bar.remove_child(child)
		child.queue_free()
	_pad_hints = AshTutorialKeys.pad_mode()
	var hints: Array = []
	if _pad_hints:
		hints.append([PackedStringArray(["D-Pad ←→"]), "choose"])
		if _skin_stage.visible:
			hints.append([PackedStringArray(["LB", "RB"]), "skin"])
		hints.append([PackedStringArray(["A"]), "pick"])
		hints.append([PackedStringArray(["B"]), "back"])
	else:
		var accept := InputSettings.get_binding_text("attack")
		var pick := PackedStringArray(["Enter"]) if accept == "Enter" else PackedStringArray(["Enter", accept])
		hints.append([PackedStringArray([InputSettings.get_binding_text("move_left"), InputSettings.get_binding_text("move_right")]), "choose"])
		if _skin_stage.visible:
			hints.append([PackedStringArray(["PgUp", "PgDn"]), "skin"])
		hints.append([pick, "pick"])
		hints.append([PackedStringArray(["Esc"]), "back"])
	_hint_bar.add_child(AshPreviewKit.hint_row(hints))

func _close() -> void:
	visible = false
	_clear_previews()
	_free_hosts()
	closed.emit()

## Frees every built card, preview viewport, skin row and info panel.
func _free_hosts() -> void:
	for host in [_list, _stage, _skin_stage, _info_stage]:
		for child in host.get_children():
			host.remove_child(child)
			child.queue_free()

func _clear_previews() -> void:
	_generation += 1
	_previews.clear()
	_preview_players.clear()
	_preview_defs.clear()
	_card_skins.clear()
	_card_skin_idx.clear()
	skin_prev_buttons.clear()
	skin_next_buttons.clear()
	skin_labels.clear()
	_skin_pips.clear()
	_portrait_views.clear()
	_portrait_players.clear()
	_portrait_holders.clear()
	_portrait_placeholders.clear()
	_preview_holders.clear()
	_skin_rows.clear()
	_info_panels.clear()
	_selected_tags.clear()
	_chosen_bars.clear()
	for card in cards:
		card.queue_free()
	cards.clear()

func _build_cards() -> void:
	_clear_previews()
	_free_hosts()
	for def in CharacterRegistry.all():
		_build_card(def)
	var n := cards.size()
	for i in n:
		var prev := cards[(i - 1 + n) % n]
		var next := cards[(i + 1) % n]
		cards[i].focus_neighbor_left = cards[i].get_path_to(prev)
		cards[i].focus_neighbor_top = cards[i].get_path_to(prev)
		cards[i].focus_neighbor_right = cards[i].get_path_to(next)
		cards[i].focus_neighbor_bottom = cards[i].get_path_to(next)
		if skin_prev_buttons[i] == null:
			continue
		skin_prev_buttons[i].focus_neighbor_right = skin_prev_buttons[i].get_path_to(skin_next_buttons[i])
		skin_prev_buttons[i].focus_neighbor_left = skin_prev_buttons[i].get_path_to(skin_next_buttons[i])
		skin_next_buttons[i].focus_neighbor_left = skin_next_buttons[i].get_path_to(skin_prev_buttons[i])
		skin_next_buttons[i].focus_neighbor_right = skin_next_buttons[i].get_path_to(skin_prev_buttons[i])
		for b in [skin_prev_buttons[i], skin_next_buttons[i]]:
			b.focus_neighbor_top = b.get_path_to(cards[i])
			b.focus_neighbor_bottom = b.get_path_to(back_button)
	if n > 0:
		back_button.focus_neighbor_bottom = back_button.get_path_to(cards[0])
		back_button.focus_neighbor_top = back_button.get_path_to(cards[0])
	_set_cursor(clampi(_cursor, 0, maxi(n - 1, 0)), false)  # open() picks the real cursor and builds only that preview

## Moves the cursor: shows that fighter's preview, skin row and info column.
func _set_cursor(idx: int, build := true) -> void:
	_cursor = idx
	if build:
		_ensure_preview(idx)
	for i in _preview_holders.size():
		var on := i == idx
		_preview_holders[i].visible = on
		if _skin_rows[i] != null:
			_skin_rows[i].visible = on
		_info_panels[i].visible = on
	var show_skin_row := idx < _skin_rows.size() and _skin_rows[idx] != null
	if _skin_stage.visible != show_skin_row:
		_skin_stage.visible = show_skin_row
		_build_hints()

func _refresh_chosen() -> void:
	var chosen_id := _chosen_id
	for i in cards.size():
		var on: bool = cards[i].get_meta("character_id") == chosen_id and CharacterRegistry.is_unlocked(chosen_id)
		_selected_tags[i].visible = on
		_chosen_bars[i].visible = on

func _fill_stage(host: Control) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func _build_card(def: CharacterDef) -> void:
	var unlocked := CharacterRegistry.is_unlocked(def.id)
	var idx := cards.size()
	var dim := Color.WHITE if unlocked else Color(0.55, 0.53, 0.56, 1.0)
	# --- list entry: a portrait card
	var card := Button.new()
	card.name = "Card_%s" % def.id
	card.focus_mode = Control.FOCUS_ALL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 150)
	card.clip_contents = true
	card.set_meta("character_id", def.id)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var plain := Color(0.07, 0.055, 0.065, 0.78)
	var edge := Color(0.45, 0.32, 0.29, 0.4)
	card.add_theme_stylebox_override("normal", _outline(plain, edge, 1))
	card.add_theme_stylebox_override("hover", _outline(Color(0.12, 0.08, 0.085, 0.85), Color(0.7, 0.55, 0.45, 0.7), 2))
	card.add_theme_stylebox_override("pressed", _outline(Color(0.2, 0.1, 0.09, 0.92), CREAM, 3))
	card.add_theme_stylebox_override("focus", _outline(Color(0.13, 0.095, 0.09, 0.92), CREAM, 3))
	card.pressed.connect(_on_card_pressed.bind(def.id))
	card.focus_entered.connect(_set_cursor.bind(idx, true))
	card.mouse_entered.connect(card.grab_focus)
	_list.add_child(card)
	cards.append(card)
	# Portrait backdrop tinted with the fighter's first palette colour, the portrait viewport above it, then a shade for the caption.
	var backdrop := ColorRect.new()
	backdrop.color = (def.palette[0] if def.palette.size() > 0 else Color(0.2, 0.12, 0.12)).darkened(0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inset(backdrop, 3.0)
	var placeholder := AshIcon.make(&"fighter", 96.0, Color(1.0, 1.0, 1.0, 0.1))
	card.add_child(placeholder)
	placeholder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	placeholder.offset_left = -48.0
	placeholder.offset_right = 48.0
	placeholder.offset_top = -80.0
	placeholder.offset_bottom = 16.0
	var portrait := Control.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inset(portrait, 3.0)
	portrait.modulate = dim
	var shade := TextureRect.new()
	shade.texture = _shade_texture()
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.5
	_inset(shade, 3.0)
	shade.offset_top = 0.0
	var bar := ColorRect.new()
	bar.color = EMBER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 3.0
	bar.offset_right = -3.0
	bar.offset_top = -9.0
	bar.offset_bottom = -3.0
	_chosen_bars.append(bar)
	var caption := VBoxContainer.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_constant_override("separation", 0)
	caption.alignment = BoxContainer.ALIGNMENT_END
	card.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = 18.0
	caption.offset_right = -14.0
	caption.offset_top = 8.0
	caption.offset_bottom = -16.0
	var name_label := _label(caption, def.display_name, 30, INK if unlocked else MUTED)
	name_label.add_theme_font_override("font", _serif)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var role := _label(caption, def.epithet.to_upper(), 11, EMBER if unlocked else MUTED)
	role.clip_text = true
	role.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	role.modulate = dim
	if not unlocked:
		var tag := _label(caption, "LOCKED", 10, EMBER)
		tag.name = "LockedTag"
	var badge := PanelContainer.new()
	badge.name = "SelectedTag"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_box := StyleBoxFlat.new()
	badge_box.bg_color = EMBER
	badge_box.set_corner_radius_all(16)
	badge_box.set_content_margin_all(7.0)
	badge.add_theme_stylebox_override("panel", badge_box)
	badge.add_child(AshIcon.make(&"check", 18.0, Color(0.1, 0.06, 0.05)))
	card.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	badge.offset_left = -46.0
	badge.offset_right = -14.0
	badge.offset_top = 14.0
	badge.offset_bottom = 46.0
	_selected_tags.append(badge)
	_portrait_holders.append(portrait)
	_portrait_placeholders.append(placeholder)
	_portrait_views.append(null)
	_portrait_players.append(null)
	# --- centre: big live preview
	var holder := _fill_stage(_stage)
	_preview_holders.append(holder)
	_preview_defs.append(def)
	_previews.append(null)
	_preview_players.append(null)
	var skin_list := SkinRegistry.skins_for(def)
	var current := SkinRegistry.resolve(def)
	_card_skins.append(skin_list)
	_card_skin_idx.append(maxi(skin_list.find(current), 0))
	if not unlocked:
		var lock := AshIcon.make(&"lock", 64.0, EMBER)
		holder.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.offset_left = -32.0
		lock.offset_right = 32.0
		lock.offset_top = -44.0
		lock.offset_bottom = 20.0
		var lock_text := _label(holder, "LOCKED", 13, EMBER)
		lock_text.name = "LockedCaption"
		lock_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock_text.offset_left = -90.0
		lock_text.offset_right = 90.0
		lock_text.offset_top = 28.0
		lock_text.offset_bottom = 52.0
		lock_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if unlocked and skin_list.size() > 1:
		var skin_host := _fill_stage(_skin_stage)
		_skin_rows.append(skin_host)
		_build_skin_row(skin_host, idx)
	else:
		_skin_rows.append(null)
		skin_prev_buttons.append(null)
		skin_next_buttons.append(null)
		skin_labels.append(null)
		_skin_pips.append(null)
	# --- right: ratings / ability / passive
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override("separation", 12)
	_info_stage.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_info_panels.append(info)
	var big_name := _label(info, def.display_name, 46, INK if unlocked else MUTED)
	big_name.add_theme_font_override("font", _serif)
	big_name.clip_text = true
	big_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var tag_row := HBoxContainer.new()
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(tag_row)
	tag_row.add_child(_pill(def.epithet.to_upper(), EMBER if unlocked else MUTED))
	var ratings := _ratings_panel(def)
	ratings.modulate = dim
	info.add_child(ratings)
	var ability_title := def.ability_name.to_upper() if def.has_ability() else "NO ABILITY"
	var ability_line := AshUiTheme.glue_units(def.ability_text) if def.has_ability() else "Pure blade work."
	var ability_row := _feature_row(&"bolt", ability_title, ability_line, "%ds" % int(def.ability_cooldown) if def.has_ability() else "")
	ability_row.name = "Ability"
	ability_row.modulate = dim
	info.add_child(ability_row)
	var passive_row := _feature_row(&"sparkle", def.passive_name.to_upper(), AshUiTheme.glue_units(def.passive_text), "")
	passive_row.name = "Passive"
	passive_row.modulate = dim
	info.add_child(passive_row)
	var quote := _label(info, def.personality, 14, MUTED)
	quote.add_theme_font_override("font", _serif)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.modulate = dim
	_refresh_chosen()
	_build_portrait.call_deferred(idx, _generation)

static func _inset(control: Control, amount: float) -> void:
	control.offset_left = amount
	control.offset_top = amount
	control.offset_right = -amount
	control.offset_bottom = -amount

## Soft vertical fade from clear to dark, laid under the card caption so the name reads over any portrait.
func _shade_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(SHADE, 0.0), Color(SHADE, 0.94)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 4
	tex.height = 64
	return tex

## Short tag: dark rounded chip with small ember text.
func _pill(text: String, color: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.065, 0.07, 0.9)
	box.border_color = Color(color, 0.6)
	box.set_border_width_all(1)
	box.set_corner_radius_all(11)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	pill.add_theme_stylebox_override("panel", box)
	_label(pill, text, 12, color)
	return pill

## Five icon + pip rows (heart / chevrons / shield / sword / gear). No labels: the icon is the label, hover names it.
func _ratings_panel(def: CharacterDef) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Ratings"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.045, 0.058, 0.85)
	box.border_color = Color(0.45, 0.32, 0.29, 0.4)
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(14.0)
	panel.add_theme_stylebox_override("panel", box)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)
	var ratings: Dictionary = AshCharacterStats.for_character(def)["ratings"]
	for key in AshCharacterStats.RATING_KEYS:
		var row := HBoxContainer.new()
		row.name = "Rating_%s" % key
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = key.capitalize()
		row.add_theme_constant_override("separation", 14)
		row.add_child(AshIcon.make(RATING_ICONS[key], 24.0, EMBER))
		row.add_child(AshStatWidgets.RatingBar.new(int(ratings.get(key, 0)), 34.0, 14.0))
		var tiny := _label(row, key.to_upper(), 10, Color(MUTED, 0.7))
		tiny.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rows.add_child(row)
	return panel

## One icon + name + short line (+ optional small cooldown chip) in a dark row.
func _feature_row(kind: StringName, title: String, line: String, chip: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.045, 0.058, 0.85)
	box.border_color = EMBER
	box.border_width_left = 3
	box.set_corner_radius_all(4)
	box.content_margin_left = 14.0
	box.content_margin_right = 12.0
	box.content_margin_top = 9.0
	box.content_margin_bottom = 9.0
	panel.add_theme_stylebox_override("panel", box)
	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 12)
	panel.add_child(hbox)
	var icon := AshIcon.make(kind, 26.0, EMBER)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(icon)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	hbox.add_child(text)
	var head := _label(text, title, 14, EMBER)
	head.clip_text = true
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var body := _label(text, line, 13, MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if chip != "":
		var chip_row := HBoxContainer.new()
		chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_row.add_theme_constant_override("separation", 4)
		chip_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip_row.add_child(AshIcon.make(&"clock", 16.0, MUTED))
		_label(chip_row, chip, 13, MUTED)
		hbox.add_child(chip_row)
	return panel

## Builds fighter `idx`'s 3D preview (viewport, scene, lights) once; later calls are no-ops until the screen closes.
func _ensure_preview(idx: int) -> void:
	if idx < 0 or idx >= _previews.size() or _previews[idx] != null:
		return
	var def := _preview_defs[idx]
	var holder := _preview_holders[idx]
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(svc)
	holder.move_child(svc, 0)
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.modulate = Color.WHITE if CharacterRegistry.is_unlocked(def.id) else Color(0.1, 0.1, 0.13, 1.0)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = PREVIEW_SIZE
	svc.add_child(vp)
	_previews[idx] = _build_preview(vp, def, _card_skins[idx][_card_skin_idx[idx]] as SkinDef, idx)

## Card portrait: built a couple of frames after the card (staggered per fighter), renders briefly, then stops updating.
func _build_portrait(idx: int, generation: int) -> void:
	for i in PORTRAIT_DELAY_FRAMES + idx:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if generation != _generation:
			return
	if generation != _generation or idx >= _portrait_holders.size() or _portrait_views[idx] != null:
		return
	var def := _preview_defs[idx]
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_holders[idx].add_child(svc)
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(int(LIST_WIDTH), int(LIST_WIDTH))
	svc.add_child(vp)
	_portrait_views[idx] = vp
	var figure := _build_figure(vp, def, _card_skins[idx][_card_skin_idx[idx]] as SkinDef, true)
	_portrait_players[idx] = figure["player"]
	(figure["pivot"] as Node3D).rotation.y = deg_to_rad(PORTRAIT_YAW_DEGREES)
	_frame_portrait(idx)
	_freeze_portrait(idx, generation)

func _frame_portrait(idx: int) -> void:
	var player := _portrait_players[idx]
	if not is_instance_valid(player):
		return
	for node in _portrait_views[idx].find_children("*", "Camera3D", true, false):
		var cam := node as Camera3D
		cam.fov = PORTRAIT_FOV
		var skin := _card_skins[idx][_card_skin_idx[idx]] as SkinDef
		var chibi := skin != null and skin.model_family == SkinDef.FAMILY_KAYKIT
		AshPreviewKit.frame_portrait(cam, player, PORTRAIT_FOV, AshPreviewKit.CHIBI_PORTRAIT_FRACTION if chibi else AshPreviewKit.PORTRAIT_FRACTION)

## Lets the portrait render a few frames (the idle clip needs one to pose the skeleton), then stops its updates.
func _freeze_portrait(idx: int, generation: int) -> void:
	var vp := _portrait_views[idx]
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in PORTRAIT_RENDER_FRAMES:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if generation != _generation:
			return
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_portrait_placeholders[idx].visible = false

func _build_skin_row(host: Control, idx: int) -> void:
	var row := HBoxContainer.new()
	row.name = "SkinRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	host.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var prev := _skin_button(row, &"chevron_left", idx, -1)
	var middle := VBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_theme_constant_override("separation", 2)
	middle.custom_minimum_size = Vector2(240, 0)
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(middle)
	var label := _label(middle, "", 13, EMBER)
	label.name = "SkinName"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var pips := SkinPips.new()
	pips.custom_minimum_size = Vector2(0, 8)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(pips)
	var next := _skin_button(row, &"chevron_right", idx, 1)
	skin_prev_buttons.append(prev)
	skin_next_buttons.append(next)
	skin_labels.append(label)
	_skin_pips.append(pips)
	_refresh_skin_label(idx)

func _skin_button(row: HBoxContainer, kind: StringName, card_idx: int, step: int) -> Button:
	var b := Button.new()
	b.name = "SkinPrev" if step < 0 else "SkinNext"
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(44, 36)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _style(Color(0.08, 0.06, 0.07, 0.4), EMBER if state != "normal" else Color(0.45, 0.32, 0.29, 0.4), 1 if state == "normal" else 3, 6.0))
	b.pressed.connect(cycle_skin.bind(card_idx, step))
	row.add_child(b)
	_attach_icon(b, kind, 20.0, EMBER, 0)
	return b

func _refresh_skin_label(idx: int) -> void:
	var list: Array = _card_skins[idx]
	if list.is_empty():
		return
	var skin := list[_card_skin_idx[idx]] as SkinDef
	var text := skin.display_name.to_upper()
	if not SkinRegistry.is_unlocked(skin.id):
		text += "   (LOCKED)"
	skin_labels[idx].text = text
	(_skin_pips[idx] as SkinPips).set_state(list.size(), _card_skin_idx[idx])

## Shows the next/previous skin of fighter `idx` (wraps). An unlocked skin is persisted for that class at once.
func cycle_skin(idx: int, step: int) -> void:
	if idx < 0 or idx >= cards.size() or _skin_rows[idx] == null:
		return
	var list: Array = _card_skins[idx]
	_card_skin_idx[idx] = (_card_skin_idx[idx] + step + list.size()) % list.size()
	var skin := list[_card_skin_idx[idx]] as SkinDef
	var def := CharacterRegistry.get_def(cards[idx].get_meta("character_id"))
	if SkinRegistry.is_unlocked(skin.id):
		SkinRegistry.select(def, skin.id)
		status.text = ""
	else:
		status.text = "%s skin is locked." % skin.display_name
	_refresh_skin_label(idx)
	_reskin_portrait(idx, skin)
	if _previews[idx] == null:
		_ensure_preview(idx)  # built straight from the new skin index
		return
	var player := _preview_players[idx]
	if is_instance_valid(player):
		CharacterRegistry.apply_visual(player, def, skin)
		var cam := _previews[idx].get_meta("camera", null) as Camera3D
		if cam != null:
			_frame_camera(cam, player)

## The card portrait follows the shown skin (a portrait not built yet simply picks the skin up when it is).
func _reskin_portrait(idx: int, skin: SkinDef) -> void:
	var player := _portrait_players[idx]
	if not is_instance_valid(player):
		return
	CharacterRegistry.apply_visual(player, _preview_defs[idx], skin)
	_pose_rest(player, skin)
	_start_idle(player)
	_hide_for_portrait(player)
	_frame_portrait(idx)
	_freeze_portrait(idx, _generation)

## The stage preview: the fighter standing on the shared dais with the default weapon in its in-game idle stance.
func _build_preview(vp: SubViewport, def: CharacterDef, skin: SkinDef, idx: int) -> Node3D:
	var figure := _build_figure(vp, def, skin, false)
	_preview_players[idx] = figure["player"]
	return figure["pivot"] as Node3D

## World, lights, the fighter and a camera framed on the whole body. Returns {pivot, player}; the camera is stored on
## the pivot's "camera" meta. `portrait` is the still head-and-shoulders card: body only, on a clear background.
func _build_figure(vp: SubViewport, def: CharacterDef, skin: SkinDef, portrait: bool) -> Dictionary:
	var world := Node3D.new()
	vp.add_child(world)
	if portrait:
		AshPreviewSet.light_transparent_figure(world)
	else:
		var stage_set := AshPreviewSet.new()
		world.add_child(stage_set)
		stage_set.face(PI)  # the camera below looks from -Z
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	world.add_child(pivot)
	var player: Node
	if portrait:
		player = (load(PLAYER_SCENE) as PackedScene).instantiate()
		player.process_mode = Node.PROCESS_MODE_DISABLED
		pivot.add_child(player)
		CharacterRegistry.apply_visual(player, def, skin)
		_pose_rest(player, skin)
		_start_idle(player)
		_hide_for_portrait(player)
	else:
		var demo := AshWeaponDemo.new()
		demo.idle_only = true
		pivot.add_child(demo)
		demo.build(def, skin)
		demo.equip(WeaponRegistry.get_def(WeaponRegistry.DEFAULT_ID))
		player = demo.player
	for hidden in ["SwordTrail", "Motor/GuardShield"]:
		var n := player.get_node_or_null(hidden) as Node3D
		if n != null:
			n.visible = false
	var motor := player.get_node_or_null("Motor") as Node3D
	if motor != null:
		motor.position = Vector3.ZERO if portrait else AshWeaponDemo.HOME
		motor.rotation = Vector3.ZERO
	var cam := Camera3D.new()
	cam.fov = PREVIEW_FOV
	world.add_child(cam)
	cam.current = true
	pivot.set_meta("camera", cam)
	_frame_camera(cam, player)
	return {"pivot": pivot, "player": player}

func _hide_for_portrait(player: Node) -> void:
	var arm := player.get_node_or_null("Motor/ArmRig") as Node3D
	if arm != null:
		arm.visible = false

## Fits the camera to the worn model's real height (a chibi is shorter and wider than the tall bodies), so no skin is cropped.
func _frame_camera(cam: Camera3D, player: Node) -> void:
	var box := AshPreviewKit.body_bounds(player)
	var centre_y := 0.35
	var half_h := 1.7
	if box.size.y > 0.1:
		centre_y = box.position.y + box.size.y * 0.5
		half_h = box.size.y * 0.5 * PREVIEW_MARGIN
	var dist := maxf(half_h / tan(deg_to_rad(PREVIEW_FOV * 0.5)), 4.0)
	cam.look_at_from_position(Vector3(0.0, centre_y + dist * 0.14, -dist), Vector3(0.0, centre_y, 0.0), Vector3.UP)

## The preview player is process-disabled, so its rigged body would stay in the bind (T) pose.
## Let only the AnimationPlayer run; SkeletalAnimator already queued the idle clip in setup().
func _start_idle(player: Node) -> void:
	for node in player.find_children("*", "AnimationPlayer", true, false):
		var anim := node as AnimationPlayer
		anim.process_mode = Node.PROCESS_MODE_ALWAYS
		for idle in [SkeletalAnimator.IDLE, SuperheroAnimator.S_IDLE]:
			if anim.has_animation(idle):
				anim.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
				anim.play(idle)
				break

func _pose_rest(player: Node, skin: SkinDef) -> void:
	AshPreviewKit.mount_weapon(player, skin != null and skin.model_family == SkinDef.FAMILY_KAYKIT)
	var values := WeaponPresenter.to_values(WeaponPresenter.POSES["rest"])
	var arm := player.get_node_or_null("Motor/ArmRig") as Node3D
	var fore := player.get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	var sword := player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if arm == null or fore == null or sword == null:
		return
	arm.rotation = values.arm_rot
	arm.position = values.arm_pos
	fore.rotation = values.fore_rot
	sword.rotation = values.sword_rot

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for i in _previews.size():
		var pivot := _previews[i]
		if is_instance_valid(pivot):
			pivot.rotation.y = deg_to_rad(28.0) + sin(_time * 0.7 + float(i) * 1.3) * 0.65

# ------------------------------------------------------------------ input

func _on_card_pressed(id: StringName) -> void:
	if not CharacterRegistry.is_unlocked(id):
		var def := CharacterRegistry.get_def(id)
		status.text = "%s is locked. Clear map VIII of the campaign to play as her." % def.display_name \
			if id == CharacterRegistry.DEV_FIGHTER_ID else "%s is locked." % def.display_name
		return
	_chosen_id = id
	CharacterRegistry.select(id)
	_refresh_chosen()
	_refresh_continue()
	status.text = ""

func _refresh_continue() -> void:
	if continue_button == null:
		return
	continue_button.disabled = _chosen_id == &"" or not CharacterRegistry.is_unlocked(_chosen_id)
	var ready_text := "Choose weapons before entering the lab." if _heading.is_empty() else "Start New Game+ with this fighter."
	continue_button.tooltip_text = "Select an unlocked fighter first." if continue_button.disabled else ready_text

func _confirm_choice() -> void:
	if _chosen_id == &"" or not CharacterRegistry.is_unlocked(_chosen_id):
		return
	confirmed.emit(_chosen_id)

func _focused_index() -> int:
	return cards.find(get_viewport().gui_get_focus_owner() as Button)

## Fighter index when focus sits on one of its skin buttons (-1 otherwise).
func _card_of_focus() -> int:
	var viewport := get_viewport()
	if viewport == null:
		return -1
	var focused := viewport.gui_get_focus_owner() as Button
	if focused == null:
		return -1
	var i := skin_prev_buttons.find(focused)
	return i if i >= 0 else skin_next_buttons.find(focused)

## PageUp/PageDown or the pad shoulders cycle the skin of the highlighted fighter: -1 previous, 1 next, 0 not a skin input.
static func _skin_cycle_step(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_PAGEUP:
				return -1
			KEY_PAGEDOWN:
				return 1
	elif event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				return -1
			JOY_BUTTON_RIGHT_SHOULDER:
				return 1
	return 0

static func _is_step(event: InputEvent, actions: Array[StringName]) -> bool:
	for a in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a):
			return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and not event.pressed:
		_accept_latched = false
		return
	if _skin_cycle_step(event) != 0:
		var focus := _focused_index()
		if focus < 0:
			focus = _card_of_focus()
		if focus < 0:
			focus = _cursor
		cycle_skin(focus, _skin_cycle_step(event))
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var idx := _focused_index()
	if idx < 0:
		idx = _cursor
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif _is_step(event, [&"move_left", &"ui_left", &"move_up", &"ui_up"]):
		if cards.is_empty():
			return
		cards[(idx - 1 + cards.size()) % cards.size()].grab_focus()
	elif _is_step(event, [&"move_right", &"ui_right", &"move_down", &"ui_down"]):
		if cards.is_empty():
			return
		cards[(idx + 1) % cards.size()].grab_focus()
	elif InputSettings.is_accept(event) and not _accept_latched:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and not focused.disabled:
			var focused_id := StringName(str(focused.get_meta("character_id", &"")))
			focused.pressed.emit()
			if focused in cards and focused_id != &"" and CharacterRegistry.is_unlocked(focused_id) and _chosen_id == focused_id:
				continue_button.grab_focus()
		_accept_latched = true
	else:
		return
	# Confirming can change the scene; the select screen may already be out of the tree.
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		vp.set_input_as_handled()

## Scoped pre-GUI accept path for native Return/KP Enter, the configured attack input and pad A, so a pad press
## picks and moves on to CONTINUE exactly like the keyboard.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	_track_device(event)
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if not event.is_pressed():
		_accept_latched = false
		return
	if event.is_echo() or _accept_latched:
		return
	# Pad back wins over accept: with Light Attack bound to B it must still reach the ui_cancel check.
	if event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		return
	var key := event as InputEventKey
	var accept := (key != null and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER)) or InputSettings.is_accept(event)
	if not accept:
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var focused := viewport.gui_get_focus_owner() as Button
	if focused == null or focused.disabled:
		return
	_accept_latched = true
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		vp.set_input_as_handled()
	var focused_id := StringName(str(focused.get_meta("character_id", &"")))
	focused.pressed.emit()
	if focused in cards and focused_id != &"" and CharacterRegistry.is_unlocked(focused_id) and _chosen_id == focused_id:
		continue_button.grab_focus()


## Soft ember glow and a floor ellipse behind the 3D figure.
## Row of dots, one per skin; the shown skin is the filled ember one.
class SkinPips extends Control:
	const DOT := 4.0
	const GAP := 14.0
	var count := 0
	var index := 0

	func set_state(p_count: int, p_index: int) -> void:
		count = p_count
		index = p_index
		queue_redraw()

	func _draw() -> void:
		var total := float(count - 1) * GAP
		var origin := Vector2(size.x * 0.5 - total * 0.5, size.y * 0.5)
		for i in count:
			var on := i == index
			draw_circle(origin + Vector2(float(i) * GAP, 0.0), DOT if on else DOT - 1.0, Color("e08b68") if on else Color(0.45, 0.32, 0.29, 0.6))
