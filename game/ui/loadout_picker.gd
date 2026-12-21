class_name LoadoutPicker
extends Control
## Shared loadout screen for pause/training and the pre-run character flow.
## Run mode confirms the bounded two-slot choice directly from this screen.

signal applied(ids: Array)
signal closed
signal vows_requested

const GOLD_DARK := Color(0.1, 0.07, 0.04)
const PAPER := Color("f7edda")
const PANEL_WIDTH := 830.0
const FACE_SIZE := Vector2(176.0, 132.0)
const ARROW_SIZE := Vector2(42.0, 44.0)
const CARD_FILL := Color("1b181c")
const CARD_FILL_ACTIVE := Color("2e2521")
const ART_FILL := Color("121116")
const QUIET_BORDER := Color("59483d")
## Weapon rating shown as an icon + pips under the name (power, speed, reach).
const STAT_ICONS: Dictionary[String, StringName] = {"power": &"flame", "speed": &"bolt", "reach": &"reach"}

var ids: Array[StringName] = [&"", &""]
var _slot_buttons: Array[Button] = []
var _confirm: Button
var _back: Button
var _vows: Button
var _cards: Array[PanelContainer] = []
var _weapon_labels: Array[Label] = []
var _slot_tags: Array[PanelContainer] = []
var _slot_tag_labels: Array[Label] = []
var _stat_rows: Array[HBoxContainer] = []
var _stats_cache: Dictionary[StringName, Dictionary] = {}
var _hint_bar: HBoxContainer
var _mode_label: Label
var _previous_buttons: Array[Button] = []
var _next_buttons: Array[Button] = []
var _art_cache: Dictionary[StringName, Texture2D] = {}
var _run_mode := false
var _active_slot := 0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var wash := ColorRect.new()
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.color = Color(0.015, 0.01, 0.025, 0.86)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = PANEL_WIDTH
	var panel_style := _box(Color("120f14"), QUIET_BORDER, 1, 12)
	panel_style.border_color = Color("82694d")
	panel_style.border_width_top = 2
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 20
	panel_style.content_margin_bottom = 16
	panel_style.shadow_color = Color(0, 0, 0, 0.56)
	panel_style.shadow_size = 15
	panel_style.shadow_offset = Vector2(0, 6)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 13)
	box.add_child(head)
	var crest := PanelContainer.new()
	crest.custom_minimum_size = Vector2(52.0, 52.0)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var crest_style := _box(Color("271c19"), QUIET_BORDER, 1, 9)
	crest_style.set_content_margin_all(0.0)
	crest.add_theme_stylebox_override("panel", crest_style)
	head.add_child(crest)
	var icon_center := CenterContainer.new()
	crest.add_child(icon_center)
	icon_center.add_child(AshIcon.make(&"swords", 24.0, AshUiTheme.GOLD))
	var title_block := VBoxContainer.new()
	title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_block.add_theme_constant_override("separation", 1)
	head.add_child(title_block)
	title_block.add_child(_label("W E A P O N   L O A D O U T", 11, AshUiTheme.GOLD))
	var title := _label("Choose weapons", 34, PAPER)
	title.add_theme_font_override("font", AshUiTheme.serif())
	title_block.add_child(title)
	_mode_label = _label("", 13, AshUiTheme.GOLD)
	_mode_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mode_label.hide()
	head.add_child(_mode_label)
	var divider := ColorRect.new()
	divider.color = QUIET_BORDER
	divider.custom_minimum_size.y = 1.0
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(divider)

	var slots := VBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	box.add_child(slots)
	for slot in 2:
		_add_slot(slots, slot)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	box.add_child(footer)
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
	var footer_space := Control.new()
	footer_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(footer_space)
	_confirm = Button.new()
	_confirm.custom_minimum_size = Vector2(231, 47)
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
	box.add_child(_hint_bar)
	for button: Button in _slot_buttons:
		button.focus_entered.connect(_on_hint_focus.bind(button))
	for button: Button in _previous_buttons + _next_buttons + [_confirm, _back, _vows]:
		button.focus_entered.connect(_on_hint_focus.bind(button))

func _add_slot(slots: VBoxContainer, slot: int) -> void:
	var card := PanelContainer.new()
	_cards.append(card)
	slots.add_child(card)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	card.add_child(content)

	var browse := HBoxContainer.new()
	browse.add_theme_constant_override("separation", 7)
	content.add_child(browse)
	_previous_buttons.append(_add_arrow(browse, slot, -1))
	var face := Button.new()
	face.custom_minimum_size = FACE_SIZE
	face.expand_icon = true
	face.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	AshUiTheme.style_button(face, 40)
	face.alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.add_theme_constant_override("icon_max_width", int(FACE_SIZE.x) - 14)
	face.add_theme_stylebox_override("normal", _image_box(ART_FILL, QUIET_BORDER, 1))
	face.add_theme_stylebox_override("hover", _image_box(Color("201820"), AshUiTheme.EMBER, 2))
	face.add_theme_stylebox_override("pressed", _image_box(Color("2b1c20"), AshUiTheme.GOLD, 2))
	face.add_theme_stylebox_override("focus", _image_box(Color.TRANSPARENT, PAPER, 2))
	face.pressed.connect(_slot_pressed.bind(slot))
	face.focus_entered.connect(_slot_pressed.bind(slot))
	browse.add_child(face)
	_slot_buttons.append(face)
	_next_buttons.append(_add_arrow(browse, slot, 1))

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.add_theme_constant_override("separation", 4)
	content.add_child(copy)
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 9)
	copy.add_child(tag_row)
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", _tag_style(false))
	tag_row.add_child(tag)
	var tag_label := _label("SLOT %02d" % (slot + 1), 11, AshUiTheme.GOLD)
	tag.add_child(tag_label)
	_slot_tags.append(tag)
	_slot_tag_labels.append(tag_label)
	var role := _label("PRIMARY WEAPON" if slot == 0 else "SECONDARY · OPTIONAL", 11, AshUiTheme.MUTED)
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_row.add_child(role)

	var name := _label("", 36, PAPER)
	name.add_theme_font_override("font", AshUiTheme.serif())
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	copy.add_child(name)
	_weapon_labels.append(name)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 18)
	stats.custom_minimum_size.y = 36.0
	copy.add_child(stats)
	_stat_rows.append(stats)

func _image_box(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var s := _box(fill, edge, width, 6)
	s.set_content_margin_all(7.0)
	return s

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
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
	arrow.tooltip_text = "%s weapon in slot %d" % ["Previous" if direction < 0 else "Next", slot + 1]
	arrow.custom_minimum_size = ARROW_SIZE
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.add_theme_stylebox_override("normal", _box(Color("251e21"), QUIET_BORDER, 1, 6))
	arrow.add_theme_stylebox_override("hover", _box(Color("402b24"), AshUiTheme.EMBER, 1, 6))
	arrow.add_theme_stylebox_override("pressed", _box(Color("553825"), AshUiTheme.GOLD, 2, 6))
	arrow.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, PAPER, 2, 6))
	arrow.add_theme_stylebox_override("disabled", _box(Color("1b171a"), Color(QUIET_BORDER, 0.55), 1, 6))
	arrow.pressed.connect(cycle.bind(slot, direction))
	arrow.focus_entered.connect(_slot_pressed.bind(slot))
	row.add_child(arrow)
	_attach_icon(arrow, &"chevron_left" if direction < 0 else &"chevron_right", 18.0, AshUiTheme.INK, 0)
	return arrow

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
	_mode_label.text = PlaytestSession.mode_title(PlaytestSession.mode)
	_mode_label.visible = _run_mode
	_build_hints(_card_hint())
	_refresh()
	visible = true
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
		var name := "Empty" if empty else _display_name(ids[slot])
		var face := _slot_buttons[slot]
		face.icon = _weapon_art(ids[slot])
		face.text = "+" if empty else ""
		face.tooltip_text = "Slot %d: %s" % [slot + 1, name]
		_weapon_labels[slot].text = name
		_weapon_labels[slot].modulate = Color(1, 1, 1, 0.55) if empty else Color.WHITE
		var selected := slot == _active_slot
		var card_style := _box(CARD_FILL_ACTIVE if selected else CARD_FILL,
			AshUiTheme.GOLD if selected else QUIET_BORDER, 1, 8)
		card_style.border_width_left = 3 if selected else 1
		_cards[slot].add_theme_stylebox_override("panel", card_style)
		_slot_tags[slot].add_theme_stylebox_override("panel", _tag_style(selected))
		_slot_tag_labels[slot].add_theme_color_override("font_color", GOLD_DARK if selected else AshUiTheme.GOLD)
		_fill_stats(slot)
		var can_cycle := _slot_options(slot).size() > 1
		_previous_buttons[slot].disabled = not can_cycle
		_next_buttons[slot].disabled = not can_cycle
	_confirm.disabled = not is_choice_valid()
	_confirm.text = "ENTER BATTLE" if _run_mode else "APPLY LOADOUT"
	_vows.visible = _run_mode and PlaytestSession.mode == PlaytestSession.Mode.PLAY
	_vows.disabled = _confirm.disabled

## Power / speed / reach as icon + pips under the weapon name; nothing for an empty slot.
func _fill_stats(slot: int) -> void:
	var row := _stat_rows[slot]
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	if ids[slot] == &"":
		row.add_child(_label("No secondary weapon equipped", 13, AshUiTheme.MUTED))
		return
	var ratings := _ratings_of(ids[slot])
	for key: String in STAT_ICONS:
		var group := VBoxContainer.new()
		group.add_theme_constant_override("separation", 3)
		var label_row := HBoxContainer.new()
		label_row.add_theme_constant_override("separation", 4)
		label_row.add_child(AshIcon.make(STAT_ICONS[key], 13.0, AshUiTheme.EMBER))
		label_row.add_child(_label(key.to_upper(), 11, AshUiTheme.MUTED))
		group.add_child(label_row)
		group.add_child(AshStatWidgets.RatingBar.new(int(ratings.get(key, 0)), 10.0, 6.0))
		row.add_child(group)

func _ratings_of(id: StringName) -> Dictionary:
	if not _stats_cache.has(id):
		var def := WeaponRegistry.get_def(id)
		_stats_cache[id] = (AshWeaponStats.for_weapon(def).get("ratings", {}) as Dictionary) if def != null else {}
	return _stats_cache[id]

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
	_build_hints(action_word)

func _build_hints(action_word: String) -> void:
	for child in _hint_bar.get_children():
		_hint_bar.remove_child(child)
		child.queue_free()
	_hint_bar.add_child(AshPreviewKit.hint_row([
		[PackedStringArray([InputSettings.get_binding_text("move_left"), InputSettings.get_binding_text("move_right")]), "weapon"],
		[PackedStringArray([InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down")]), "slot"],
		[PackedStringArray(["Enter"]), action_word],
		[PackedStringArray(["Esc"]), "back"],
	]))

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

## Crop the transparent margins from the existing armory assets before scaling.
## The card stays useful even when a weapon only supplies its definition icon.
func _weapon_art(id: StringName) -> Texture2D:
	if id == &"":
		return null
	if not _art_cache.has(id):
		var def := WeaponRegistry.get_def(id)
		var art_path := "res://game/ui/art/loadout/%s.png" % String(id)
		var art := load(art_path) as Texture2D if ResourceLoader.exists(art_path) else null
		if art == null and def != null:
			art = def.icon
		if art != null:
			var source := art.get_image()
			var region := source.get_used_rect() if source != null else Rect2i()
			if region.has_area():
				var cropped := AtlasTexture.new()
				cropped.atlas = art
				cropped.region = Rect2(region)
				cropped.filter_clip = true
				art = cropped
		_art_cache[id] = art
	return _art_cache[id]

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
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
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
	var slot := _focused_slot(focus)
	if slot >= 0:
		var horizontal := int(event.is_action_pressed("ui_right") or event.is_action_pressed("move_right")) \
			- int(event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"))
		if horizontal != 0:
			viewport.set_input_as_handled()
			cycle(slot, horizontal)
			return
	var vertical := InputSettings.nav_direction(event)
	if vertical != 0 and (slot >= 0 or vertical < 0):
		viewport.set_input_as_handled()
		if slot == 0 and vertical > 0 or slot < 0:
			_slot_buttons[1].grab_focus()
		elif slot == 1 and vertical < 0:
			_slot_buttons[0].grab_focus()
		elif slot == 1 and vertical > 0 and not _confirm.disabled:
			_confirm.grab_focus()
		return
	var native_accept := key != null and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_J)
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
