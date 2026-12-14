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
var _stage: AshArmoryStage
var _preview_panel: VBoxContainer
var _preview_title: Label
var _preview_summary: Label
var _slot_heading: Label
var _previous_buttons: Array[Button] = []
var _next_buttons: Array[Button] = []
var _shown_preview_id: StringName = &""
var _footer_hint: Label
var _run_mode := false
var _active_slot := 0
var _suggested := false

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
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 24)
	margin.add_child(content)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 485
	box.add_theme_constant_override("separation", 14)
	content.add_child(box)
	var title := _label("Choose your weapons", 34, AshUiTheme.INK)
	title.add_theme_font_override("font", AshUiTheme.serif())
	box.add_child(title)
	box.add_child(_label("Select a slot, then use its arrows to choose a weapon.", 16, AshUiTheme.MUTED))
	_slot_heading = _label("", 15, AshUiTheme.GOLD)
	box.add_child(_slot_heading)
	var slots := VBoxContainer.new()
	slots.add_theme_constant_override("separation", 7)
	box.add_child(slots)
	for i in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		slots.add_child(row)
		_previous_buttons.append(_add_arrow(row, i, -1))
		var button := Button.new()
		button.custom_minimum_size.y = 66
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		AshUiTheme.style_button(button, 17)
		button.pressed.connect(_slot_pressed.bind(i))
		button.focus_entered.connect(_slot_pressed.bind(i))
		row.add_child(button)
		_slot_buttons.append(button)
		_next_buttons.append(_add_arrow(row, i, 1))
	_footer_hint = _label("", 14, AshUiTheme.MUTED)
	box.add_child(_footer_hint)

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
	_vows.text = "Vows (optional)"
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

	_preview_panel = VBoxContainer.new()
	_preview_panel.custom_minimum_size = Vector2(248, 310)
	_preview_panel.add_theme_constant_override("separation", 7)
	content.add_child(_preview_panel)
	_preview_panel.add_child(_label("WEAPON PREVIEW", 15, AshUiTheme.GOLD))
	_preview_title = _label("", 23, AshUiTheme.INK)
	_preview_panel.add_child(_preview_title)
	_preview_summary = _label("", 15, AshUiTheme.MUTED)
	_preview_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_summary.custom_minimum_size.y = 54
	_preview_panel.add_child(_preview_summary)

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
	arrow.custom_minimum_size = Vector2(57, 66)
	AshUiTheme.style_button(arrow, 30)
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
	var cfg := ConfigFile.new()
	_suggested = cfg.load(WeaponRegistry.config_path) != OK
	_active_slot = 0
	var saved := WeaponRegistry.load_loadout()
	ids = [&"", &""]
	for i in 2:
		if i < saved.slots.size() and saved.slots[i] != null:
			ids[i] = saved.slots[i].id
	_ensure_stage()
	_refresh()
	visible = true
	_slot_buttons[0].grab_focus()

func _close() -> void:
	visible = false
	if _stage != null:
		_stage.queue_free()
		_stage = null
		_shown_preview_id = &""
	closed.emit()

func _ensure_stage() -> void:
	if _stage != null or DisplayServer.get_name() == "headless":
		return
	_stage = AshArmoryStage.new()
	_stage.tooltip_text = "Drag to rotate the model. Scroll to zoom."
	_stage.custom_minimum_size.y = 260
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_panel.add_child(_stage)

func _display_name(id: StringName) -> String:
	var def := WeaponRegistry.get_def(id)
	return def.display_name if def != null and def.display_name != "" else String(id)

func _refresh() -> void:
	var equipped := 2 - ids.count(&"")
	_slot_heading.text = "YOUR LOADOUT   %d / 2" % equipped
	if _suggested:
		_slot_heading.text += "   ·   Suggested starters"
	for slot in 2:
		var name := "Empty" if ids[slot] == &"" else _display_name(ids[slot])
		var slot_label := "SLOT 1 · STARTING WEAPON" if slot == 0 else "SLOT 2 · OPTIONAL"
		var selected := slot == _active_slot
		var slot_button := _slot_buttons[slot]
		slot_button.text = "%s\n%s" % [slot_label, name]
		slot_button.add_theme_color_override("font_color", AshUiTheme.INK if selected else AshUiTheme.MUTED)
		slot_button.add_theme_stylebox_override("normal", AshUiTheme.style(
			Color(0.26, 0.14, 0.11, 0.9) if selected else Color(0.11, 0.083, 0.12, 0.9),
			AshUiTheme.GOLD if selected else AshUiTheme.PANEL_EDGE, 3 if selected else 1, 1))
		var can_cycle := _slot_options(slot).size() > 1
		_previous_buttons[slot].disabled = not can_cycle
		_next_buttons[slot].disabled = not can_cycle
	_confirm.disabled = not is_choice_valid()
	_confirm.text = "ENTER BATTLE" if _run_mode else "APPLY LOADOUT"
	_footer_hint.text = "Slot 2 can be empty. Choose %s when ready." % ("Enter Battle" if _run_mode else "Apply Loadout")
	_vows.visible = _run_mode and SkillTreeFlags.enabled and PlaytestSession.mode == PlaytestSession.Mode.PLAY
	_vows.disabled = _confirm.disabled
	_show_preview(ids[_active_slot])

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

func _summary(def: WeaponDef) -> String:
	if def.is_ranged():
		return "Ranged. Hit enemies from a distance without closing in."
	if not def.grapple_action_ids.is_empty():
		return "Reach and control. Pull foes closer with grapple attacks."
	var stats := AshWeaponStats.for_weapon(def)
	var reach := float((stats["reach"] as Dictionary).get("max_m", 0.0))
	var max_chain := int((stats["light_chain"] as Dictionary).get("hits", 0))
	var role := "Close-range melee." if reach < 2.0 else "Melee with extra reach."
	if max_chain > 1:
		return "%s Chain up to %d light attacks." % [role, max_chain]
	return role

func _show_preview(id: StringName) -> void:
	var def := WeaponRegistry.get_def(id)
	_preview_title.text = _display_name(id) if def != null else "Empty slot"
	_preview_summary.text = _summary(def) if def != null else "You can enter with just your starting weapon."
	if _stage != null:
		_stage.visible = def != null
	if _stage == null or _shown_preview_id == id:
		return
	_shown_preview_id = id
	var pieces: Array[Node3D] = []
	if def != null and def.rig_scene != null:
		var rig := def.rig_scene.instantiate() as Node3D
		if rig != null:
			pieces.append(rig)
	elif def != null:
		var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
		var sword := player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
		if sword != null:
			sword.get_parent().remove_child(sword)
			pieces.append(sword)
		player.free()
	if def != null and def.offhand_rig_scene != null:
		var off := def.offhand_rig_scene.instantiate() as Node3D
		if off != null:
			pieces.append(off)
	_stage.show_pieces(pieces, true)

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
	if ids[slot] != id:
		ids[slot] = id
		_suggested = false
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
