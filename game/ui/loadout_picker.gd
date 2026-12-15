class_name LoadoutPicker
extends Control
## Shared loadout screen for pause/training and the pre-run character flow.
## Run mode confirms the bounded two-slot choice directly from this screen.

signal applied(ids: Array)
signal closed
signal vows_requested

var ids: Array[StringName] = [&"", &""]
var _slot_buttons: Array[Button] = []
var _confirm: Button
var _back: Button
var _vows: Button
var _cards: Array[PanelContainer] = []
var _weapon_labels: Array[Label] = []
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
	var panel_style := AshUiTheme.style(Color(0.035, 0.026, 0.045, 0.98), AshUiTheme.PANEL_EDGE, 1, 1)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 15)
	margin.add_child(box)
	var title := _label("Choose weapons", 34, AshUiTheme.INK)
	title.add_theme_font_override("font", AshUiTheme.serif())
	box.add_child(title)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 14)
	box.add_child(slots)
	for slot in 2:
		_add_slot(slots, slot)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	box.add_child(footer)
	_back = Button.new()
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(86, 44)
	AshUiTheme.style_button(_back, 16)
	_back.pressed.connect(_back_pressed)
	footer.add_child(_back)
	_vows = Button.new()
	_vows.text = "Vows"
	_vows.custom_minimum_size = Vector2(140, 44)
	AshUiTheme.style_button(_vows, 16)
	_vows.pressed.connect(_vows_pressed)
	footer.add_child(_vows)
	_confirm = Button.new()
	_confirm.custom_minimum_size.y = 44
	_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AshUiTheme.style_button(_confirm, 18)
	_confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_theme_color_override("font_color", AshUiTheme.INK)
	_confirm.add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.34, 0.19, 0.12, 0.96), AshUiTheme.GOLD, 3, 1))
	_confirm.pressed.connect(func() -> void:
		if _run_mode:
			_enter_battle()
		elif confirm():
			_close())
	footer.add_child(_confirm)

func _add_slot(slots: HBoxContainer, slot: int) -> void:
	var card := PanelContainer.new()
	_cards.append(card)
	slots.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)
	var header := _label("SLOT 1" if slot == 0 else "SLOT 2 · OPTIONAL", 14, AshUiTheme.GOLD)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(header)

	var browse := HBoxContainer.new()
	browse.add_theme_constant_override("separation", 9)
	content.add_child(browse)
	_previous_buttons.append(_add_arrow(browse, slot, -1))
	var face := Button.new()
	face.custom_minimum_size = Vector2(216, 224)
	face.expand_icon = true
	face.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	AshUiTheme.style_button(face, 44)
	face.alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.add_theme_constant_override("icon_max_width", 202)
	face.add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.13, 0.094, 0.105), Color(0.27, 0.19, 0.18, 0.8), 1, 1))
	face.pressed.connect(_slot_pressed.bind(slot))
	face.focus_entered.connect(_slot_pressed.bind(slot))
	browse.add_child(face)
	_slot_buttons.append(face)
	_next_buttons.append(_add_arrow(browse, slot, 1))

	var name := _label("", 22, AshUiTheme.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(name)
	_weapon_labels.append(name)

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _add_arrow(row: HBoxContainer, slot: int, direction: int) -> Button:
	var arrow := Button.new()
	arrow.text = "‹" if direction < 0 else "›"
	arrow.tooltip_text = "%s weapon in slot %d" % ["Previous" if direction < 0 else "Next", slot + 1]
	arrow.custom_minimum_size = Vector2(42, 52)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	AshUiTheme.style_button(arrow, 28)
	arrow.alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.add_theme_color_override("font_color", AshUiTheme.INK)
	arrow.add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.18, 0.10, 0.10, 0.9), AshUiTheme.EMBER, 1, 1))
	arrow.pressed.connect(cycle.bind(slot, direction))
	arrow.focus_entered.connect(_slot_pressed.bind(slot))
	row.add_child(arrow)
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
		var selected := slot == _active_slot
		_cards[slot].add_theme_stylebox_override("panel", AshUiTheme.style(
			Color(0.12, 0.074, 0.079) if selected else Color(0.072, 0.055, 0.072),
			AshUiTheme.GOLD if selected else AshUiTheme.PANEL_EDGE, 3 if selected else 1, 1))
		var can_cycle := _slot_options(slot).size() > 1
		_previous_buttons[slot].disabled = not can_cycle
		_next_buttons[slot].disabled = not can_cycle
	_confirm.disabled = not is_choice_valid()
	_confirm.text = "ENTER BATTLE" if _run_mode else "APPLY LOADOUT"
	_vows.visible = _run_mode and SkillTreeFlags.enabled and PlaytestSession.mode == PlaytestSession.Mode.PLAY
	_vows.disabled = _confirm.disabled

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
		focus.pressed.emit()

func _focused_slot(button: Button) -> int:
	for slot in 2:
		if button in [_slot_buttons[slot], _previous_buttons[slot], _next_buttons[slot]]:
			return slot
	return -1
