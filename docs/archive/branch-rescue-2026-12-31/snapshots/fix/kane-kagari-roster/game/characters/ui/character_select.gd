class_name CharacterSelect
extends Control
## Fighter select screen (ink / ember, serif). Left: compact list of fighters (the cursor is a cream
## outline, the chosen fighter an ember bar plus SELECTED). Centre: one large live 3D preview of the
## highlighted fighter with its skin switcher. Right: ratings, personality, ability and passive.
## In Play mode locked fighters are greyed with "UNLOCKS IN STORY"; in Training every fighter is available.

signal confirmed(id: StringName)
signal closed

const INK := Color("e8dfd4")
const MUTED := Color("b3a7a1")
const EMBER := Color("e08b68")
const CREAM := Color("f1e6c8")
const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const PREVIEW_SIZE := Vector2i(520, 480)
const PREVIEW_FOV := 19.0
## Headroom around the model's own height when the preview camera is fitted.
const PREVIEW_MARGIN := 1.14
const LIST_WIDTH := 290.0
const INFO_WIDTH := 340.0

var mode: int = PlaytestSession.Mode.TRAINING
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
## Per fighter: stage widgets shown only while that fighter holds the cursor.
var _preview_holders: Array[Control] = []
var _skin_rows: Array[Control] = []
var _info_panels: Array[Control] = []
var _selected_tags: Array[Label] = []
var _chosen_bars: Array[Control] = []
var _cursor := 0
var _time := 0.0
var _title: Label
var _mode_line: Label
var _hint: Label
var _row: HBoxContainer
var _list: VBoxContainer
var _stage: Control
var _skin_stage: Control
var _info_stage: Control
var _chosen_id: StringName = &""
var _accept_latched := false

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
	_title = _label(self, "S E L E C T   F I G H T E R", 15, EMBER)
	_title.anchor_left = 0.05
	_title.anchor_top = 0.05
	_mode_line = _label(self, "", 12, MUTED)
	_mode_line.anchor_left = 0.05
	_mode_line.anchor_top = 0.05
	_mode_line.offset_top = 26.0
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 24)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_row.anchor_left = 0.05
	_row.anchor_right = 0.95
	_row.anchor_top = 0.14
	_row.anchor_bottom = 0.86
	_row.offset_left = 0.0
	_row.offset_right = 0.0
	_row.offset_top = 0.0
	_row.offset_bottom = 0.0
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_list)
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.add_theme_constant_override("separation", 6)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(centre)
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	centre.add_child(_stage)
	_skin_stage = Control.new()
	_skin_stage.custom_minimum_size = Vector2(0, 34)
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
	_hint = _label(self, "", 12, MUTED)
	_hint.anchor_left = 0.05
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -40.0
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
	back_button.offset_left = -110.0
	back_button.offset_bottom = 38.0
	continue_button = Button.new()
	continue_button.text = "CONTINUE"
	continue_button.focus_mode = Control.FOCUS_ALL
	continue_button.add_theme_font_size_override("font_size", 18)
	continue_button.add_theme_color_override("font_color", INK)
	continue_button.add_theme_color_override("font_focus_color", INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		continue_button.add_theme_stylebox_override(state, _style(Color(0.12, 0.07, 0.07, 0.72), EMBER if state != "normal" else Color(0.45, 0.32, 0.29, 0.55), 2 if state != "normal" else 1, 10.0))
	continue_button.pressed.connect(_confirm_choice)
	add_child(continue_button)
	continue_button.anchor_left = 0.95
	continue_button.anchor_right = 0.95
	continue_button.anchor_top = 0.9
	continue_button.anchor_bottom = 0.9
	continue_button.offset_left = -190.0
	continue_button.offset_right = -20.0
	continue_button.offset_bottom = 46.0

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

# ------------------------------------------------------------------ open / close

func open(p_mode: int) -> void:
	_accept_latched = false
	mode = p_mode
	PlaytestSession.mode = p_mode
	_build_cards()
	if cards.is_empty():
		status.text = "No fighters available."
		visible = true
		back_button.grab_focus.call_deferred()
		return
	var training := mode == PlaytestSession.Mode.TRAINING
	_mode_line.text = "TRAINING   /   ALL FIGHTERS AVAILABLE" if training else "THE LAB   /   CHOOSE YOUR FIGHTER"
	_hint.text = "%s / %s  or  Up / Down  choose     PgUp / PgDn  or  LB / RB  skin     Enter / %s  select     Continue  confirm     Esc  back" % [InputSettings.get_binding_text("move_left"), InputSettings.get_binding_text("move_right"), InputSettings.get_binding_text("attack")]
	status.text = ""
	visible = true
	var focus_id := CharacterRegistry.resolve_id(CharacterRegistry.selected())
	var idx := maxi(CharacterRegistry.ids().find(focus_id), 0)
	_chosen_id = focus_id
	_set_cursor(idx)
	_refresh_chosen()
	_refresh_continue()
	cards[idx].grab_focus.call_deferred()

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
	_previews.clear()
	_preview_players.clear()
	_preview_defs.clear()
	_card_skins.clear()
	_card_skin_idx.clear()
	skin_prev_buttons.clear()
	skin_next_buttons.clear()
	skin_labels.clear()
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
		_skin_rows[i].visible = on
		_info_panels[i].visible = on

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
	# --- list entry
	var card := Button.new()
	card.name = "Card_%s" % def.id
	card.focus_mode = Control.FOCUS_ALL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 72)
	card.clip_contents = true
	card.set_meta("character_id", def.id)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var plain := Color(0.07, 0.055, 0.065, 0.78)
	var edge := Color(0.45, 0.32, 0.29, 0.4)
	card.add_theme_stylebox_override("normal", _outline(plain, edge, 1))
	card.add_theme_stylebox_override("hover", _outline(Color(0.12, 0.08, 0.085, 0.85), Color(0.7, 0.55, 0.45, 0.7), 1))
	card.add_theme_stylebox_override("pressed", _outline(Color(0.2, 0.1, 0.09, 0.92), CREAM, 2))
	card.add_theme_stylebox_override("focus", _outline(Color(0.13, 0.095, 0.09, 0.92), CREAM, 2))
	card.pressed.connect(_on_card_pressed.bind(def.id))
	card.focus_entered.connect(_set_cursor.bind(idx, true))
	card.mouse_entered.connect(card.grab_focus)
	_list.add_child(card)
	cards.append(card)
	var bar := ColorRect.new()
	bar.color = EMBER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	bar.offset_left = 3.0
	bar.offset_right = 9.0
	bar.offset_top = 3.0
	bar.offset_bottom = -3.0
	_chosen_bars.append(bar)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.offset_left = 20.0
	text.offset_right = -10.0
	text.offset_top = 4.0
	text.offset_bottom = -4.0
	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_row)
	var name_label := _label(name_row, def.display_name, 22, INK if unlocked else MUTED)
	name_label.add_theme_font_override("font", _serif)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var sel := _label(name_row, "SELECTED", 10, EMBER)
	sel.name = "SelectedTag"
	_selected_tags.append(sel)
	var epithet := _label(text, def.epithet.to_upper(), 11, EMBER if unlocked else MUTED)
	epithet.clip_text = true
	epithet.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	epithet.modulate = dim
	if not unlocked:
		var tag := _label(text, "UNLOCKS IN STORY", 10, EMBER)
		tag.name = "LockedTag"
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
		var lock := LockIcon.new()
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.offset_left = -27.0
		lock.offset_right = 27.0
		lock.offset_top = -44.0
		lock.offset_bottom = 20.0
		var lock_text := _label(holder, "UNLOCKS IN STORY", 13, EMBER)
		lock_text.name = "LockedCaption"
		lock_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock_text.offset_left = -90.0
		lock_text.offset_right = 90.0
		lock_text.offset_top = 28.0
		lock_text.offset_bottom = 52.0
		lock_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skin_host := _fill_stage(_skin_stage)
	_skin_rows.append(skin_host)
	_build_skin_row(skin_host, def, idx, unlocked)
	# --- right: stats / ability / passive
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override("separation", 5)
	_info_stage.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_info_panels.append(info)
	var big_name := _label(info, def.display_name, 34, INK if unlocked else MUTED)
	big_name.add_theme_font_override("font", _serif)
	big_name.clip_text = true
	big_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var big_epithet := _label(info, def.epithet.to_upper(), 12, EMBER if unlocked else MUTED)
	big_epithet.modulate = dim
	var rating_box := AshStatWidgets.compact_ratings("", AshCharacterStats.for_character(def)["ratings"], AshCharacterStats.RATING_KEYS)
	rating_box.name = "Ratings"
	rating_box.modulate = dim
	info.add_child(rating_box)
	var quote := _label(info, def.personality, 14, MUTED)
	quote.add_theme_font_override("font", _serif)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var swatches := HBoxContainer.new()
	swatches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatches.add_theme_constant_override("separation", 6)
	info.add_child(swatches)
	for color in def.palette:
		var sw := ColorRect.new()
		sw.color = color if unlocked else color.darkened(0.6)
		sw.custom_minimum_size = Vector2(26, 8)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatches.add_child(sw)
	_spacer(info, 4)
	var ability_head := "ABILITY   %s" % def.ability_name if def.has_ability() else "ABILITY   none"
	if def.has_ability():
		ability_head += "   %ds" % int(def.ability_cooldown)
	var ah := _label(info, ability_head.to_upper(), 12, EMBER)
	ah.modulate = dim
	var at := _label(info, AshUiTheme.glue_units(def.ability_text) if def.has_ability() else "Pure blade work.", 13, MUTED)
	at.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	at.modulate = dim
	var ph := _label(info, ("PASSIVE   %s" % def.passive_name).to_upper(), 12, EMBER)
	ph.modulate = dim
	var pt := _label(info, AshUiTheme.glue_units(def.passive_text), 13, MUTED)
	pt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pt.modulate = dim
	_refresh_chosen()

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
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = PREVIEW_SIZE
	svc.add_child(vp)
	_previews[idx] = _build_preview(vp, def, _card_skins[idx][_card_skin_idx[idx]] as SkinDef, idx)

func _build_skin_row(host: Control, def: CharacterDef, idx: int, unlocked: bool) -> void:
	var row := HBoxContainer.new()
	row.name = "SkinRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	host.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var prev := _skin_button(row, "<", idx, -1)
	var label := _label(row, "", 13, EMBER if unlocked else MUTED)
	label.name = "SkinName"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(220, 0)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var next := _skin_button(row, ">", idx, 1)
	var many: bool = _card_skins[idx].size() > 1
	prev.visible = many
	next.visible = many
	skin_prev_buttons.append(prev)
	skin_next_buttons.append(next)
	skin_labels.append(label)
	_refresh_skin_label(idx)

func _skin_button(row: HBoxContainer, text: String, card_idx: int, step: int) -> Button:
	var b := Button.new()
	b.name = "SkinPrev" if step < 0 else "SkinNext"
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(34, 26)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", EMBER)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _style(Color(0.08, 0.06, 0.07, 0.4), EMBER if state != "normal" else Color(0.45, 0.32, 0.29, 0.4), 1 if state == "normal" else 3, 6.0))
	b.pressed.connect(cycle_skin.bind(card_idx, step))
	row.add_child(b)
	return b

func _refresh_skin_label(idx: int) -> void:
	var list: Array = _card_skins[idx]
	if list.is_empty():
		return
	var skin := list[_card_skin_idx[idx]] as SkinDef
	var text := "SKIN   %s" % skin.display_name
	if not SkinRegistry.is_unlocked(skin.id):
		text += "   (LOCKED)"
	skin_labels[idx].text = text

## Shows the next/previous skin of fighter `idx` (wraps). An unlocked skin is persisted for that class at once.
func cycle_skin(idx: int, step: int) -> void:
	if idx < 0 or idx >= cards.size() or _card_skins[idx].size() < 2:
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
	if _previews[idx] == null:
		_ensure_preview(idx)  # built straight from the new skin index
		return
	var player := _preview_players[idx]
	if is_instance_valid(player):
		CharacterRegistry.apply_visual(player, def, skin)
		_pose_rest(player, skin)
		_start_idle(player)
		var cam := _previews[idx].get_meta("camera", null) as Camera3D
		if cam != null:
			_frame_camera(cam, player)

func _spacer(parent: Node, height: float) -> void:
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.custom_minimum_size = Vector2(0.0, height)
	parent.add_child(space)

## Body-only preview: the real player scene with processing disabled, posed at rest.
func _build_preview(vp: SubViewport, def: CharacterDef, skin: SkinDef, idx: int) -> Node3D:
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.7)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.6
	rim.light_color = Color(1.0, 0.7, 0.5)
	world.add_child(rim)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	world.add_child(pivot)
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	pivot.add_child(player)
	_preview_players[idx] = player
	CharacterRegistry.apply_visual(player, def, skin)
	_pose_rest(player, skin)
	_start_idle(player)
	for hidden in ["SwordTrail", "Motor/GuardShield"]:
		var n := player.get_node_or_null(hidden) as Node3D
		if n != null:
			n.visible = false
	var motor := player.get_node_or_null("Motor") as Node3D
	if motor != null:
		motor.position = Vector3.ZERO
		motor.rotation = Vector3.ZERO
	var cam := Camera3D.new()
	cam.fov = PREVIEW_FOV
	world.add_child(cam)
	cam.current = true
	pivot.set_meta("camera", cam)
	_frame_camera(cam, player)
	return pivot

## Fits the camera to the worn model's real height (a chibi is shorter and wider than the tall bodies), so no skin is cropped.
func _frame_camera(cam: Camera3D, player: Node) -> void:
	var box := AshPreviewKit.body_bounds(player)
	var centre_y := 0.35
	var half_h := 1.7
	if box.size.y > 0.1:
		centre_y = box.position.y + box.size.y * 0.5
		half_h = box.size.y * 0.5 * PREVIEW_MARGIN
	var dist := maxf(half_h / tan(deg_to_rad(PREVIEW_FOV * 0.5)), 4.0)
	cam.look_at_from_position(Vector3(0.0, centre_y + dist * 0.02, -dist), Vector3(0.0, centre_y, 0.0), Vector3.UP)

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
		status.text = "%s is locked. Unlocks in story progression." % def.display_name
		return
	_chosen_id = id
	CharacterRegistry.select(id)
	_refresh_chosen()
	_refresh_continue()
	status.text = "%s selected. Continue to choose weapons." % CharacterRegistry.get_def(id).display_name

func _refresh_continue() -> void:
	if continue_button == null:
		return
	continue_button.disabled = _chosen_id == &"" or not CharacterRegistry.is_unlocked(_chosen_id)
	continue_button.tooltip_text = "Select an unlocked fighter first." if continue_button.disabled else "Choose weapons before entering the lab."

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

## Scoped pre-GUI accept path for native Return/KP Enter and the configured attack key.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed:
		_accept_latched = false
		return
	if key.echo or _accept_latched:
		return
	var accept := key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or InputSettings.is_accept(key)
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


class LockIcon extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var col := Color(0.88, 0.55, 0.4, 0.95)
		var body := Rect2(w * 0.08, h * 0.42, w * 0.84, h * 0.54)
		draw_rect(body, Color(0.1, 0.07, 0.08, 0.95))
		draw_rect(body, col, false, 3.0)
		draw_arc(Vector2(w * 0.5, h * 0.42), w * 0.28, PI, TAU, 24, col, 4.0)
		draw_line(Vector2(w * 0.22, h * 0.42), Vector2(w * 0.22, h * 0.3), col, 4.0)
		draw_line(Vector2(w * 0.78, h * 0.42), Vector2(w * 0.78, h * 0.3), col, 4.0)
		draw_circle(Vector2(w * 0.5, h * 0.62), w * 0.07, col)
		draw_rect(Rect2(w * 0.485, h * 0.62, w * 0.03, h * 0.16), col)
