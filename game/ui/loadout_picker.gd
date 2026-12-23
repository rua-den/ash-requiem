class_name LoadoutPicker
extends Control
## Weapon-slot screen for pause/training and the pre-run character flow: both slots on the left, the fighter holding
## the choice for the active slot in the middle, its card (compared with the saved weapon) on the right.
## Run mode confirms the bounded two-slot choice directly from this screen.

signal applied(ids: Array)
signal closed
signal vows_requested

const GOLD_DARK := Color(0.1, 0.07, 0.04)
const PAPER := Color("f7edda")
const SLOTS_WIDTH := 296.0
const SHEET_WIDTH := 372.0
## Smallest art; it grows into whatever height the card has left.
const FACE_HEIGHT := 68.0
const CARD_RATINGS: Array[String] = ["power", "speed", "reach"]
const CARD_PIP := Vector2(22.0, 7.0)
## Keyboard swap (the pad uses the weapon_switch button; its keyboard key, Tab, stays focus navigation here).
const SWAP_KEY := KEY_Q
const ARROW_SIZE := Vector2(36.0, 48.0)
const STRIP_SIZE := Vector2(72.0, 56.0)
const CARD_FILL := Color("1b181c")
const CARD_FILL_ACTIVE := Color("2e2521")
const ART_FILL := Color("121116")
const QUIET_BORDER := Color("59483d")
const ROLE_NAMES: Array[String] = ["MAIN WEAPON", "SECOND · OPTIONAL"]

var ids: Array[StringName] = [&"", &""]
var preview: AshPreviewPanel
## The card shown now (a cached page of `_pages`).
var sheet: VBoxContainer
var _pages: AshSheetPages
var _centre: VBoxContainer
var _slot_buttons: Array[Button] = []
var _confirm: Button
var _back: Button
var _vows: Button
var _swap: Button
var _cards: Array[PanelContainer] = []
var _weapon_labels: Array[Label] = []
var _role_labels: Array[Label] = []
var _card_ratings: Array[GridContainer] = []
var _slot_tags: Array[PanelContainer] = []
var _slot_tag_labels: Array[Label] = []
var _strip: HBoxContainer
var _strip_buttons: Dictionary[StringName, Button] = {}
var _summary: Label
var _hint_bar: HBoxContainer
var _mode_label: Label
var _previous_buttons: Array[Button] = []
var _next_buttons: Array[Button] = []
var _equipped: Array[StringName] = [&"", &""]
var _staged_id: StringName = &""
var _sheet_key := ""
var _hint_word := ""
var _pad_hints := false
var _notice_tween: Tween
var _run_mode := false
var _active_slot := 0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var wash := ColorRect.new()
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.color = Color(0.03, 0.025, 0.035, 1.0)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	root.add_child(head)
	head.add_child(_label("C H O O S E   W E A P O N S", 30, AshUiTheme.INK, true))
	var head_space := Control.new()
	head_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_space)
	_mode_label = _label("", 15, AshUiTheme.GOLD)
	_mode_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mode_label.hide()
	head.add_child(_mode_label)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)

	var slots := VBoxContainer.new()
	slots.custom_minimum_size.x = SLOTS_WIDTH
	slots.add_theme_constant_override("separation", 8)
	body.add_child(slots)
	_add_slot(slots, 0)
	_swap = Button.new()
	_swap.name = "Swap"
	AshStatWidgets.style_action_button(_swap, 14)
	_swap.pressed.connect(swap)
	slots.add_child(_swap)
	_add_slot(slots, 1)
	slots.resized.connect(_even_slot_cards.bind(slots))

	_centre = VBoxContainer.new()
	_centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_centre.add_theme_constant_override("separation", 8)
	body.add_child(_centre)
	_strip = HBoxContainer.new()
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_theme_constant_override("separation", 8)
	_centre.add_child(_strip)

	var sheet_panel := PanelContainer.new()
	sheet_panel.custom_minimum_size.x = SHEET_WIDTH
	sheet_panel.add_theme_stylebox_override("panel", AshStatWidgets.card_style())
	body.add_child(sheet_panel)
	var scroll := ScrollContainer.new()
	scroll.name = "SheetScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_panel.add_child(scroll)
	_pages = AshSheetPages.new()
	scroll.add_child(_pages)
	sheet = _pages

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	root.add_child(footer)
	_back = Button.new()
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(105, 47)
	AshUiTheme.style_button(_back, 16)
	_back.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_back.pressed.connect(_back_pressed)
	footer.add_child(_back)
	_attach_icon(_back, &"back", 18.0, AshUiTheme.MUTED, -1)
	_vows = Button.new()
	_vows.text = "Vows"
	_vows.custom_minimum_size = Vector2(110, 47)
	AshUiTheme.style_button(_vows, 16)
	_vows.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vows.pressed.connect(_vows_pressed)
	footer.add_child(_vows)
	_attach_icon(_vows, &"scroll", 20.0, AshUiTheme.GOLD, -1)
	_summary = _label("", 18, PAPER, true)
	_summary.name = "Summary"
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_summary.clip_text = true
	footer.add_child(_summary)
	_confirm = Button.new()
	_confirm.custom_minimum_size = Vector2(250, 47)
	AshUiTheme.style_button(_confirm, 20)
	_confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_theme_color_override("font_color", AshUiTheme.INK)
	_confirm.add_theme_color_override("font_hover_color", Color("f1e6c8"))
	_confirm.add_theme_color_override("font_focus_color", Color("f1e6c8"))
	_confirm.add_theme_color_override("font_disabled_color", Color(AshUiTheme.MUTED, 0.5))
	_confirm.add_theme_stylebox_override("normal", _box(Color(0.34, 0.19, 0.12, 0.96), AshUiTheme.GOLD, 2, 8))
	_confirm.add_theme_stylebox_override("hover", _box(Color(0.46, 0.24, 0.14, 0.98), Color("f1e6c8"), 2, 8))
	_confirm.add_theme_stylebox_override("pressed", _box(Color(0.52, 0.26, 0.15), Color("f1e6c8"), 2, 8))
	_confirm.add_theme_stylebox_override("focus", _box(Color(0.46, 0.24, 0.14, 0.98), Color("f1e6c8"), 3, 8))
	_confirm.add_theme_stylebox_override("disabled", _box(Color(0.08, 0.06, 0.07, 0.5), Color(0.3, 0.25, 0.25, 0.4), 1, 8))
	_confirm.pressed.connect(func() -> void:
		if _run_mode:
			_enter_battle()
		elif confirm():
			_close())
	footer.add_child(_confirm)
	_attach_icon(_confirm, &"play", 24.0, AshUiTheme.GOLD, 1)
	_hint_bar = HBoxContainer.new()
	_hint_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_hint_bar)
	for button: Button in _slot_buttons:
		button.focus_entered.connect(_on_hint_focus.bind(button))
	for button: Button in _previous_buttons + _next_buttons + [_confirm, _back, _vows, _swap]:
		button.focus_entered.connect(_on_hint_focus.bind(button))

func _add_slot(slots: VBoxContainer, slot: int) -> void:
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_cards.append(card)
	slots.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	card.add_child(content)
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 9)
	content.add_child(tag_row)
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", _tag_style(false))
	tag_row.add_child(tag)
	var tag_label := _label("SLOT %d" % (slot + 1), 11, AshUiTheme.GOLD)
	tag.add_child(tag_label)
	_slot_tags.append(tag)
	_slot_tag_labels.append(tag_label)
	var role := _label(ROLE_NAMES[slot], 11, AshUiTheme.MUTED)
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_row.add_child(role)

	var name_label := _label("", 26, PAPER, true)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	content.add_child(name_label)
	_weapon_labels.append(name_label)

	var browse := HBoxContainer.new()
	browse.add_theme_constant_override("separation", 6)
	browse.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(browse)
	_previous_buttons.append(_add_arrow(browse, slot, -1))
	var face := Button.new()
	face.custom_minimum_size = Vector2(0.0, FACE_HEIGHT)
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face.expand_icon = true
	face.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	AshUiTheme.style_button(face, 40)
	face.alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.add_theme_stylebox_override("normal", _image_box(ART_FILL, QUIET_BORDER, 1))
	face.add_theme_stylebox_override("hover", _image_box(Color("201820"), AshUiTheme.EMBER, 2))
	face.add_theme_stylebox_override("pressed", _image_box(Color("2b1c20"), AshUiTheme.GOLD, 2))
	face.add_theme_stylebox_override("focus", _image_box(Color.TRANSPARENT, PAPER, 3))
	face.pressed.connect(_slot_pressed.bind(slot))
	face.focus_entered.connect(_slot_pressed.bind(slot))
	browse.add_child(face)
	_slot_buttons.append(face)
	_next_buttons.append(_add_arrow(browse, slot, 1))

	var role_line := _label("", 12, AshUiTheme.MUTED, true)
	role_line.name = "Role"
	role_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_line.max_lines_visible = 2
	role_line.custom_minimum_size = Vector2(SLOTS_WIDTH - 32.0, 34.0)
	content.add_child(role_line)
	_role_labels.append(role_line)
	var ratings := GridContainer.new()
	ratings.name = "Ratings"
	ratings.columns = 2
	ratings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ratings.add_theme_constant_override("h_separation", 10)
	ratings.add_theme_constant_override("v_separation", 2)
	content.add_child(ratings)
	_card_ratings.append(ratings)

## The two cards share the column's height: an odd leftover pixel goes to the swap button, not to one card.
func _even_slot_cards(slots: VBoxContainer) -> void:
	var swap_height := int(_swap.get_minimum_size().y)
	var free := int(slots.size.y) - swap_height - 2 * slots.get_theme_constant("separation")
	_swap.custom_minimum_size.y = swap_height + posmod(free, 2)

func _image_box(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var s := _box(fill, edge, width, 6)
	s.set_content_margin_all(7.0)
	return s

func _label(text: String, size: int, color: Color, serif := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if serif:
		label.add_theme_font_override("font", AshUiTheme.serif())
	return label

## Rounded box with a full border (cards, weapon faces, arrows, buttons).
func _box(fill: Color, edge: Color, border: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = 12.0
	s.content_margin_bottom = 12.0
	return s

## Small slot tag: gold outline, filled gold while that slot is the active one.
func _tag_style(active: bool) -> StyleBoxFlat:
	var s := _box(AshUiTheme.GOLD if active else Color(0.1, 0.07, 0.05, 0.9), AshUiTheme.GOLD, 1, 11)
	s.content_margin_left = 14.0
	s.content_margin_right = 14.0
	s.content_margin_top = 2.0
	s.content_margin_bottom = 2.0
	return s

## Puts an AshIcon inside a button: `side` -1 left, 1 right, 0 centred.
func _attach_icon(button: Button, kind: StringName, px: float, tint: Color, side: int) -> void:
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

func _add_arrow(row: HBoxContainer, slot: int, direction: int) -> Button:
	var arrow := Button.new()
	arrow.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	arrow.tooltip_text = "%s weapon in slot %d" % ["Previous" if direction < 0 else "Next", slot + 1]
	arrow.custom_minimum_size = ARROW_SIZE
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.add_theme_stylebox_override("normal", _box(Color("251e21"), QUIET_BORDER, 1, 6))
	arrow.add_theme_stylebox_override("hover", _box(Color("402b24"), AshUiTheme.EMBER, 1, 6))
	arrow.add_theme_stylebox_override("pressed", _box(Color("553825"), AshUiTheme.GOLD, 2, 6))
	arrow.add_theme_stylebox_override("focus", _box(Color("402b24"), PAPER, 2, 6))
	arrow.add_theme_stylebox_override("disabled", _box(Color("1b171a"), Color(QUIET_BORDER, 0.55), 1, 6))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		(arrow.get_theme_stylebox(state) as StyleBoxFlat).set_content_margin_all(0.0)
	arrow.pressed.connect(cycle.bind(slot, direction))
	arrow.focus_entered.connect(_slot_pressed.bind(slot))
	row.add_child(arrow)
	_attach_icon(arrow, &"chevron_left" if direction < 0 else &"chevron_right", 18.0, AshUiTheme.INK, 0)
	return arrow

## The 3D stage is built on first open, so the hidden picker costs the menus nothing.
func _ensure_preview() -> void:
	if preview != null:
		return
	preview = AshPreviewPanel.new()
	_centre.add_child(preview)
	_centre.move_child(preview, 0)

func open() -> void:
	_run_mode = false
	_open_saved()

## Opens the bounded pre-run picker. The arrows only edit a draft; the final
## Enter Battle click is the sole point that persists and emits `applied`.
func open_for_run() -> void:
	_run_mode = true
	_open_saved()

func _open_saved() -> void:
	_active_slot = 0
	var saved := WeaponRegistry.load_loadout()
	ids = [&"", &""]
	for i in 2:
		if i < saved.slots.size() and saved.slots[i] != null:
			ids[i] = saved.slots[i].id
	_equipped = ids.duplicate()
	_staged_id = &""
	_sheet_key = ""
	_pages.clear()  # the comparisons follow the loadout saved now
	_mode_label.text = PlaytestSession.mode_title(PlaytestSession.mode)
	_mode_label.visible = _run_mode
	_build_strip()
	_build_hints(_card_hint())
	visible = true
	_ensure_preview()
	preview.sync_view()
	_refresh()
	_queue_cards()
	_slot_buttons[0].grab_focus()

func _close() -> void:
	visible = false
	closed.emit()

func _display_name(id: StringName) -> String:
	var def := WeaponRegistry.get_def(id)
	return def.display_name if def != null and def.display_name != "" else String(id)

func _refresh() -> void:
	for slot in 2:
		var empty := ids[slot] == &""
		var shown := "Empty" if empty else _display_name(ids[slot])
		var face := _slot_buttons[slot]
		face.icon = _weapon_art(ids[slot])
		face.text = "+" if empty else ""
		face.tooltip_text = "Slot %d: %s" % [slot + 1, shown]
		_weapon_labels[slot].text = shown
		_weapon_labels[slot].modulate = Color(1, 1, 1, 0.55) if empty else Color.WHITE
		_fill_slot_summary(slot, WeaponRegistry.get_def(ids[slot]) if not empty else null)
		var selected := slot == _active_slot
		var card_style := _box(CARD_FILL_ACTIVE if selected else CARD_FILL,
			AshUiTheme.GOLD if selected else QUIET_BORDER, 2 if selected else 1, 8)
		card_style.border_width_left = 5 if selected else 1
		card_style.content_margin_left = 12.0
		card_style.content_margin_right = 12.0
		card_style.content_margin_top = 8.0
		card_style.content_margin_bottom = 10.0
		_cards[slot].add_theme_stylebox_override("panel", card_style)
		_slot_tags[slot].add_theme_stylebox_override("panel", _tag_style(selected))
		_slot_tag_labels[slot].text = "SLOT %d · CHOOSING" % (slot + 1) if selected else "SLOT %d" % (slot + 1)
		_slot_tag_labels[slot].add_theme_color_override("font_color", GOLD_DARK if selected else AshUiTheme.GOLD)
		var can_cycle := _slot_options(slot).size() > 1
		_previous_buttons[slot].disabled = not can_cycle
		_next_buttons[slot].disabled = not can_cycle
	_swap.disabled = ids[0] == &"" or ids[1] == &""
	_refresh_swap_label()
	_confirm.disabled = not is_choice_valid()
	_confirm.text = "ENTER BATTLE" if _run_mode else "APPLY LOADOUT"
	_vows.visible = _run_mode and PlaytestSession.mode == PlaytestSession.Mode.PLAY
	_vows.disabled = _confirm.disabled
	_link_footer()
	var taken := PackedStringArray()
	for id in ids:
		if id != &"":
			taken.append(_display_name(id))
	_summary.text = ("You take  " + "  +  ".join(taken)) if not taken.is_empty() else ""
	_refresh_strip()
	_refresh_preview()

## What the slot's weapon is for and its three headline ratings; the full card is on the right for the active slot.
func _fill_slot_summary(slot: int, def: WeaponDef) -> void:
	_role_labels[slot].text = AshWeaponSheet.role_line(def) if def != null else "Optional: switch weapons in the middle of a fight."
	var grid := _card_ratings[slot]
	for child in grid.get_children():
		grid.remove_child(child)
		child.free()
	if def == null:
		return
	var ratings: Dictionary = AshWeaponSheet.stats_of(def).get("ratings", {})
	for key in CARD_RATINGS:
		# Projectile flight is not a melee reach (same rule as the full card).
		var value := int(ratings.get(key, 0))
		var text := String(AshWeaponSheet.RATING_LABELS[key]).to_upper()
		if key == "reach" and def.is_ranged():
			value = int(ratings.get("control", 0))
			text = "CONTROL"
		var head := _label(text, 10, AshUiTheme.MUTED)
		head.custom_minimum_size.x = 92.0
		grid.add_child(head)
		var bar := AshStatWidgets.RatingBar.new(value, CARD_PIP.x, CARD_PIP.y)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)

## Left / right walks the footer (Back, Vows, the main button); geometry alone would jump into the slot cards.
func _link_footer() -> void:
	if not is_inside_tree():
		return
	var row: Array[Button] = [_back]
	if _vows.visible:
		row.append(_vows)
	row.append(_confirm)
	for i in row.size():
		row[i].focus_neighbor_left = row[i].get_path_to(row[maxi(i - 1, 0)])
		row[i].focus_neighbor_right = row[i].get_path_to(row[mini(i + 1, row.size() - 1)])

## The stage and card show the active slot's weapon; an empty second slot keeps the main one and says so.
## Nothing is built while the screen is hidden.
func _refresh_preview() -> void:
	if not visible or preview == null:
		return
	var id := ids[_active_slot]
	var shown := id if id != &"" else ids[0]
	preview.set_notice("Slot 2 is empty: you fight with %s only.\nPress left / right to add a second weapon." % _display_name(ids[0]) if id == &"" and ids[0] != &"" else "")
	var def := WeaponRegistry.get_def(shown) if shown != &"" else null
	if shown != _staged_id:
		_staged_id = shown
		preview.stage.show_weapon(def)
		preview.content_changed()
		preview.fade_in()
	var key := "%s/%d/%s" % [shown, _active_slot, id]
	if key == _sheet_key:
		return
	_sheet_key = key
	sheet = _pages.show_page(key, _fill_card.bind(_active_slot, id))
	if is_inside_tree():
		sheet.modulate.a = 0.25
		create_tween().tween_property(sheet, "modulate:a", 1.0, 0.15)

func _fill_card(page: VBoxContainer, slot: int, id: StringName) -> void:
	if id == &"":
		_fill_empty_sheet(page)
		return
	var saved := _equipped[slot]
	var equipped := WeaponRegistry.get_def(saved) if saved != &"" else null
	var status := "Equipped in this slot" if saved == id else ("This slot was empty" if saved == &"" else "")
	AshWeaponSheet.fill(page, WeaponRegistry.get_def(id), equipped, status, SHEET_WIDTH - 40.0)

## The other weapons of both slots are built one per idle frame, so browsing to them costs nothing.
func _queue_cards() -> void:
	for slot: int in [_active_slot, 1 - _active_slot]:
		for id in _slot_options(slot):
			if id != &"":
				_pages.queue_page("%s/%d/%s" % [id, slot, id], _fill_card.bind(slot, id))

func _fill_empty_sheet(page: VBoxContainer) -> void:
	page.add_child(AshStatWidgets.label("No second weapon", 28, AshUiTheme.INK, true))
	var text := AshStatWidgets.label("You can fight with one weapon. A second one lets you switch mid-combo.", 14, AshUiTheme.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = SHEET_WIDTH - 40.0
	page.add_child(text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(AshStatWidgets.label("Switch weapon", 13, AshUiTheme.INK))
	row.add_child(AshWeaponSheet.bindings(["weapon_switch"]))
	page.add_child(row)

## One tile per weapon under the stage (mouse shortcut and overview): the badge says which slot holds it.
func _build_strip() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	_strip_buttons.clear()
	for id in WeaponRegistry.available_ids():
		var tile := Button.new()
		tile.name = "Tile_%s" % id
		tile.custom_minimum_size = STRIP_SIZE
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tile.icon = _weapon_art(id)
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tile.tooltip_text = _display_name(id)
		tile.pressed.connect(pick.bind(id))
		var badge := AshStatWidgets.keycap("1", 10)
		badge.name = "Badge"
		badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
		badge.position = Vector2(2.0, 2.0)
		tile.add_child(badge)
		_strip.add_child(tile)
		_strip_buttons[id] = tile

func _refresh_strip() -> void:
	for id: StringName in _strip_buttons:
		var tile := _strip_buttons[id]
		var slot := ids.find(id)
		var badge := tile.get_node("Badge") as PanelContainer
		badge.visible = slot >= 0
		if slot >= 0:
			(badge.get_child(0) as Label).text = str(slot + 1)
		var active := slot == _active_slot
		for state in ["normal", "hover", "pressed"]:
			var box := _image_box(CARD_FILL_ACTIVE if active else ART_FILL,
				AshUiTheme.EMBER if state != "normal" else (AshUiTheme.GOLD if active else QUIET_BORDER), 2 if active or state != "normal" else 1)
			box.set_content_margin_all(4.0)
			tile.add_theme_stylebox_override(state, box)

## A strip tile: puts that weapon in the active slot, swapping when the other slot holds it.
func pick(id: StringName) -> void:
	if ids[1 - _active_slot] == id and ids[_active_slot] == &"":
		_refuse_pick(id)
	elif ids[1 - _active_slot] == id:
		swap()
	else:
		choose(_active_slot, id)

## The weapon is already in the other slot and this one is empty, so there is nothing to swap: say so and flash
## the card that holds it.
func _refuse_pick(id: StringName) -> void:
	preview.set_notice("%s is already in slot %d.\nPick another weapon for slot %d." % [_display_name(id), 2 - _active_slot, _active_slot + 1])
	var card := _cards[1 - _active_slot]
	if _notice_tween != null:
		_notice_tween.kill()
	card.modulate = Color(1.7, 1.35, 1.1)
	_notice_tween = create_tween()
	_notice_tween.tween_property(card, "modulate", Color.WHITE, 0.5)

## Exchanges the two slots; needs both filled (slot 1 can never be empty).
func swap() -> void:
	if ids[0] == &"" or ids[1] == &"":
		return
	ids = [ids[1], ids[0]] as Array[StringName]
	_refresh()

func _card_hint() -> String:
	return "focus enter battle" if _run_mode else "focus apply"

func _on_hint_focus(button: Button) -> void:
	var action_word: String = "confirm"
	if button in _slot_buttons:
		action_word = _card_hint()
	elif button in _previous_buttons or button in _next_buttons:
		action_word = "change weapon"
	elif button == _back:
		action_word = "back"
	elif button == _vows:
		action_word = "vows"
	elif button == _swap:
		action_word = "swap"
	_build_hints(action_word)

func _build_hints(action_word: String) -> void:
	for child in _hint_bar.get_children():
		_hint_bar.remove_child(child)
		child.queue_free()
	_hint_word = action_word
	_pad_hints = AshTutorialKeys.pad_mode()
	_refresh_swap_label()
	if _pad_hints:
		var row := [
			[PackedStringArray(["D-Pad ←→"]), "weapon"],
			[PackedStringArray(["D-Pad ↑↓"]), "slot"],
			[PackedStringArray(["A"]), action_word],
			[PackedStringArray(["B"]), "back"],
		]
		if _pad_can_swap():
			row.append([PackedStringArray([InputSettings.get_pad_text("weapon_switch").trim_prefix("Pad ")]), "swap"])
		row.append([PackedStringArray(["X"]), "view"])
		_hint_bar.add_child(AshPreviewKit.hint_row(row))
		return
	_hint_bar.add_child(AshPreviewKit.hint_row([
		[PackedStringArray([InputSettings.get_binding_text("move_left"), InputSettings.get_binding_text("move_right")]), "weapon"],
		[PackedStringArray([InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down")]), "slot"],
		[PackedStringArray(["Enter"]), action_word],
		[PackedStringArray(["Esc"]), "back"],
		[PackedStringArray([OS.get_keycode_string(SWAP_KEY)]), "swap"],
		[PackedStringArray([OS.get_keycode_string(AshPreviewPanel.VIEW_KEY)]), "view"],
	]))

## The swap button names the key of the device in use.
func _refresh_swap_label() -> void:
	var key := OS.get_keycode_string(SWAP_KEY)
	if AshTutorialKeys.pad_mode():
		key = InputSettings.get_pad_text("weapon_switch") if _pad_can_swap() else ""
	_swap.text = "⇅  SWAP SLOTS" + ("" if key == "" else "   [%s]" % key)

## False when Switch Weapon sits on a button the screen needs for accept, back or focus: those keep it.
func _pad_can_swap() -> bool:
	for bound in InputMap.action_get_events("weapon_switch"):
		if not (bound is InputEventJoypadButton):
			continue
		var press := bound.duplicate() as InputEventJoypadButton
		press.pressed = true
		if not press.is_action_pressed("ui_cancel") and not _keeps_meaning(press):
			return true
	return false

## An input the player bound to accept or to moving keeps that meaning here.
func _keeps_meaning(event: InputEvent) -> bool:
	return InputSettings.is_accept(event) or InputSettings.nav_direction(event) != 0 \
		or event.is_action_pressed("move_left") or event.is_action_pressed("move_right")

func _slot_pressed(slot: int) -> void:
	if _active_slot != slot:
		_active_slot = slot
		_refresh()

func _slot_options(slot: int) -> Array[StringName]:
	var choices: Array[StringName] = []
	if slot == 1:
		choices.append(&"")
	for id in WeaponRegistry.available_ids():
		if id != ids[1 - slot]:
			choices.append(id)
	return choices

func _weapon_art(id: StringName) -> Texture2D:
	return AshWeaponArt.texture(id)

## The preview is freed while the screen is hidden and rebuilt when it returns (Vows, pause).
func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or preview == null:
		return
	if not is_visible_in_tree():
		preview.stage.release()
		_staged_id = &""
	elif ids[0] != &"":
		_refresh_preview()

func is_choice_valid() -> bool:
	if ids.size() != 2 or ids[0] == &"":
		return false
	var picked: Array = [String(ids[0])]
	if ids[1] != &"":
		picked.append(String(ids[1]))
	return WeaponRegistry.is_valid_loadout_ids(picked)

## Edit only the named slot. Slot 1 is required; slot 2 may be empty.
func choose(slot: int, id: StringName) -> bool:
	if slot < 0 or slot > 1 or not _slot_options(slot).has(id):
		return false
	_active_slot = slot
	ids[slot] = id
	_refresh()
	return true

## Browse either way without moving or changing the other slot.
func cycle(slot: int, direction := 1) -> void:
	if slot < 0 or slot > 1 or direction == 0:
		return
	var choices := _slot_options(slot)
	if choices.size() <= 1:
		return
	var index := choices.find(ids[slot])
	var next := 0 if index < 0 else posmod(index + signi(direction), choices.size())
	choose(slot, choices[next])

## Saves the choice (WeaponRegistry.save_loadout) and emits `applied`. False when the pick is invalid.
func confirm() -> bool:
	if _run_mode or not is_choice_valid():
		return false
	var picked: Array = [String(ids[0])]
	if ids[1] != &"":
		picked.append(String(ids[1]))
	if not WeaponRegistry.save_loadout(picked):
		return false
	applied.emit(picked)
	return true

func _enter_battle() -> void:
	if not is_choice_valid():
		return
	var picked: Array = [String(ids[0])] if ids[1] == &"" else [String(ids[0]), String(ids[1])]
	if not WeaponRegistry.save_loadout(picked):
		return
	visible = false
	applied.emit(picked)

func _vows_pressed() -> void:
	if not _run_mode or not is_choice_valid():
		return
	vows_requested.emit()

func _back_pressed() -> void:
	_close()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	AshTutorialKeys.note_event(event)
	if AshTutorialKeys.pad_mode() != _pad_hints:
		_build_hints(_hint_word)
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var viewport := get_viewport()
	var focus := viewport.gui_get_focus_owner() as Button
	if focus == null or not is_ancestor_of(focus):
		return
	var key := event as InputEventKey
	if (key != null and key.keycode == KEY_ESCAPE) or event.is_action_pressed("ui_cancel"):
		viewport.set_input_as_handled()
		_back_pressed()
		return
	var pressed_key := event as InputEventKey
	if not _keeps_meaning(event) and ((pressed_key != null and pressed_key.keycode == SWAP_KEY) \
			or (event is InputEventJoypadButton and event.is_action_pressed("weapon_switch"))):
		viewport.set_input_as_handled()
		swap()
		return
	if preview.handle_input(event):
		viewport.set_input_as_handled()
		return
	var slot := _focused_slot(focus)
	if slot >= 0:
		var horizontal := int(event.is_action_pressed("ui_right") or event.is_action_pressed("move_right")) \
			- int(event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"))
		if horizontal != 0:
			viewport.set_input_as_handled()
			cycle(slot, horizontal)
			return
	var vertical := InputSettings.nav_direction(event)
	if vertical != 0 and focus == _swap:
		viewport.set_input_as_handled()
		_slot_buttons[0 if vertical < 0 else 1].grab_focus()
		return
	if vertical != 0 and (slot >= 0 or vertical < 0):
		viewport.set_input_as_handled()
		if slot == 0 and vertical > 0 or slot < 0:
			_slot_buttons[1].grab_focus()
		elif slot == 1 and vertical < 0:
			_slot_buttons[0].grab_focus()
		elif slot == 1 and vertical > 0 and not _confirm.disabled:
			_confirm.grab_focus()
		return
	var native_accept := key != null and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER)
	if (native_accept or InputSettings.is_accept(event)) and not focus.disabled:
		viewport.set_input_as_handled()
		# Accept on a card advances to the CTA, but never confirms in the same event.
		# Arrow buttons keep their own pressed handlers; mouse card clicks still select.
		if focus in _slot_buttons:
			if not _confirm.disabled:
				_confirm.grab_focus()
		else:
			focus.pressed.emit()

func _focused_slot(button: Button) -> int:
	for slot in 2:
		if button in [_slot_buttons[slot], _previous_buttons[slot], _next_buttons[slot]]:
			return slot
	return -1
