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
var _preview_id: StringName = &""
var _hint: Label
var _inventory_box: VBoxContainer
var _replace_box: HBoxContainer
var _remove_buttons: Array[Button] = []
var _run_mode := false
var _reviewing := false # Legacy compatibility. Run mode no longer enters a review step.
var _pending_id: StringName = &""
var _suggested := false

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var wash := ColorRect.new()
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.color = Color(0.015, 0.01, 0.025, 0.82)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-430, -340)
	panel.size = Vector2(860, 680)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.02, 0.035, 0.94)
	panel_style.border_color = Color(0.35, 0.25, 0.23, 0.8)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", panel_style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	move_child(wash, get_child_count() - 1)
	move_child(panel, get_child_count() - 1)
	move_child(center, get_child_count() - 1)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	center.add_child(content)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(590, 0)
	box.add_theme_constant_override("separation", 4)
	content.add_child(box)
	_stage = AshArmoryStage.new()
	_stage.custom_minimum_size = Vector2(240, 300)
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(_stage)
	var title := Label.new()
	title.text = "L O A D O U T"
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	box.add_child(title)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", AshUiTheme.MUTED)
	box.add_child(_hint)
	for i in 2:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		AshUiTheme.style_button(b)
		b.pressed.connect(_slot_pressed.bind(i))
		box.add_child(b)
		_slot_buttons.append(b)
		var remove := Button.new()
		remove.text = "REMOVE SLOT %d" % (i + 1)
		remove.custom_minimum_size = Vector2(0, 26)
		AshUiTheme.style_button(remove)
		remove.pressed.connect(remove_slot.bind(i))
		box.add_child(remove)
		_remove_buttons.append(remove)
	_inventory_box = VBoxContainer.new()
	_inventory_box.add_theme_constant_override("separation", 4)
	box.add_child(_inventory_box)
	_replace_box = HBoxContainer.new()
	_replace_box.add_theme_constant_override("separation", 4)
	box.add_child(_replace_box)
	_confirm = Button.new()
	_confirm.text = "APPLY"
	_confirm.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(_confirm)
	_confirm.pressed.connect(func() -> void:
		if _run_mode:
			_enter_battle()
		elif confirm():
			_close())
	box.add_child(_confirm)
	_vows = Button.new()
	_vows.text = "VOWS"
	_vows.custom_minimum_size = Vector2(0, 34)
	AshUiTheme.style_button(_vows)
	_vows.pressed.connect(_vows_pressed)
	box.add_child(_vows)
	_back = Button.new()
	_back.text = "BACK"
	_back.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(_back)
	_back.pressed.connect(_back_pressed)
	box.add_child(_back)

func open() -> void:
	_run_mode = false
	_reviewing = false
	_open_saved()

## Opens the bounded pre-run picker. The first click is review only; the final
## Enter Battle click is the sole point that persists and emits `applied`.
func open_for_run() -> void:
	_run_mode = true
	_reviewing = false
	_open_saved()

func _open_saved() -> void:
	var cfg := ConfigFile.new()
	_suggested = cfg.load(WeaponRegistry.config_path) != OK
	_pending_id = &""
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
	var pool := WeaponRegistry.available_ids()
	for i in 2:
		var label := _display_name(ids[i]).to_upper() if ids[i] != &"" else "EMPTY"
		_slot_buttons[i].text = "SLOT %d   %s" % [i + 1, label]
		_slot_buttons[i].disabled = pool.is_empty() or _reviewing or _pending_id != &""
	_confirm.disabled = not is_choice_valid() or _pending_id != &""
	_vows.visible = _run_mode and not _reviewing and SkillTreeFlags.enabled and PlaytestSession.mode == PlaytestSession.Mode.PLAY
	_vows.disabled = _confirm.disabled
	for i in 2:
		_remove_buttons[i].disabled = _reviewing or ids[i] == &"" or (i == 0 and ids[1] == &"")
		_remove_buttons[i].text = "KEEP ONE SLOT" if i == 0 and ids[1] == &"" else ("EMPTY SLOT %d" % (i + 1) if ids[i] == &"" else "REMOVE SLOT %d" % (i + 1))
	_refresh_inventory(pool)
	var preview_id := _preview_id if _preview_id != &"" else (ids[0] if ids[0] != &"" else (pool[0] if not pool.is_empty() else &""))
	_show_preview(preview_id)
	if pool.size() < 2:
		_hint.text = "One weapon available. SLOT 2 may stay EMPTY."
	else:
		_hint.text = "Choose a card to equip. Two slots max."
	if _suggested:
		_hint.text = "SUGGESTED FOR NEW PLAYERS — editable before battle.\n" + _hint.text
	if _reviewing:
		_hint.text = "Choose a card, then enter battle. ESC cancels."
		_confirm.text = "ENTER BATTLE"
		_back.text = "BACK"
	else:
		_confirm.text = "ENTER BATTLE" if _run_mode else "APPLY"
		_back.text = "BACK"

func _refresh_inventory(pool: Array[StringName]) -> void:
	for child in _inventory_box.get_children():
		_inventory_box.remove_child(child)
		child.free()
	var title := Label.new()
	title.text = "CHOOSE WEAPONS"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	_inventory_box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_inventory_box.add_child(grid)
	for id in pool:
		var def := WeaponRegistry.get_def(id)
		var button := Button.new()
		button.text = _display_name(id)
		button.custom_minimum_size = Vector2(0, 84)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = _reviewing or ids.has(id)
		button.pressed.connect(_inventory_pressed.bind(id))
		AshUiTheme.style_button(button)
		var art := _weapon_art(id, def)
		button.icon = art
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width", 46)
		button.add_theme_font_size_override("font_size", 13)
		if art == null:
			button.text = "%s\n%s" % [_weapon_glyph(id), _display_name(id).to_upper()]
		grid.add_child(button)
	for child in _replace_box.get_children():
		_replace_box.remove_child(child)
		child.free()
	if _pending_id != &"":
		var prompt := Label.new()
		prompt.text = "REPLACE WHICH SLOT WITH %s?" % _display_name(_pending_id).to_upper()
		_replace_box.add_child(prompt)
		for slot in 2:
			var replace := Button.new()
			replace.text = "SLOT %d" % (slot + 1)
			replace.disabled = _reviewing
			replace.pressed.connect(_replace_pending.bind(slot))
			_replace_box.add_child(replace)
		var cancel := Button.new()
		cancel.text = "CANCEL"
		cancel.pressed.connect(_cancel_replace)
		_replace_box.add_child(cancel)

func _inventory_pressed(id: StringName) -> void:
	if _reviewing or not WeaponRegistry.is_available(id):
		return
	_preview_id = id
	var empty := ids.find(&"")
	if empty >= 0:
		ids[empty] = id
		call_deferred("_refresh")
		call_deferred("_focus_after_edit")
	else:
		_pending_id = id
		call_deferred("_refresh")
		call_deferred("_focus_replace_slot")

func _slot_pressed(_slot: int) -> void:
	if _reviewing or _pending_id != "":
		return
	if _slot >= 0 and _slot < ids.size() and ids[_slot] != &"":
		_preview_id = ids[_slot]
	var cards: Array[Button] = []
	_collect_buttons(_inventory_box, cards)
	if not cards.is_empty():
		cards[0].grab_focus()

func _replace_pending(slot: int) -> void:
	if _pending_id == &"" or slot < 0 or slot > 1:
		return
	ids[slot] = _pending_id
	_pending_id = &""
	call_deferred("_refresh")
	call_deferred("_focus_after_edit")

func _cancel_replace() -> void:
	_pending_id = &""
	call_deferred("_refresh")
	call_deferred("_focus_after_replace")

func _focus_replace_slot() -> void:
	for child in _replace_box.get_children():
		if child is Button and (child as Button).text == "SLOT 1":
			(child as Button).grab_focus()
			return

func _focus_after_replace() -> void:
	if is_instance_valid(_confirm) and not _confirm.disabled:
		_confirm.grab_focus()

func _focus_after_edit() -> void:
	if is_instance_valid(_confirm) and not _confirm.disabled:
		_confirm.grab_focus()
		return
	for child in _inventory_box.get_children():
		if child is Button and not (child as Button).disabled:
			(child as Button).grab_focus()
			return

func remove_slot(slot: int) -> void:
	if _reviewing or slot < 0 or slot > 1:
		return
	if slot == 0 and ids[1] == &"":
		return
	if slot == 0 and ids[1] != &"":
		ids[0] = ids[1]
	ids[1] = &""
	_pending_id = &""
	call_deferred("_refresh")
	call_deferred("_focus_after_edit")

func _summary(def: WeaponDef) -> String:
	var stats := AshWeaponStats.for_weapon(def)
	var reach: Dictionary = stats.get("reach", {}) as Dictionary
	var max_range := float(reach.get("max_m", 0.0))
	var role := "Melee"
	var ranged := def.is_ranged()
	if ranged:
		role = "Ranged"
	if not def.grapple_action_ids.is_empty():
		role = "Control"
	if ranged:
		return "%s  |  projectile reach  |  %s" % [role, def.epithet if def.epithet != "" else "Style"]
	return "%s  |  %.1fm range  |  %s" % [role, max_range, def.epithet if def.epithet != "" else "Style"]

func _weapon_glyph(id: StringName) -> String:
	match id:
		&"katana": return "⚔"
		&"gauntlets": return "✦"
		&"twin_blades": return "⚔  ⚔"
		&"chain_whip": return "⌁"
		&"bow": return "➶"
	return "◆"

func _weapon_art(id: StringName, def: WeaponDef) -> Texture2D:
	var art_path := "res://game/ui/art/loadout/%s.png" % String(id)
	if ResourceLoader.exists(art_path):
		return load(art_path) as Texture2D
	return def.icon if def != null else null

func _show_preview(id: StringName) -> void:
	if _stage == null or DisplayServer.get_name() == "headless":
		return
	var def := WeaponRegistry.get_def(id)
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

## Sets a slot to a specific weapon. Duplicates of the other slot and unavailable ids are rejected.
func choose(slot: int, id: StringName) -> bool:
	if slot < 0 or slot > 1 or not WeaponRegistry.is_available(id) or ids[1 - slot] == id:
		return false
	ids[slot] = id
	_refresh()
	return true

## Cycles a slot to the next available weapon that the other slot does not hold.
func cycle(slot: int) -> void:
	if _reviewing or _pending_id != "":
		return
	var pool := WeaponRegistry.available_ids()
	if pool.is_empty():
		return
	var start := pool.find(ids[slot])
	for step in range(1, pool.size() + 1):
		var candidate := pool[(start + step) % pool.size()]
		if candidate != ids[1 - slot]:
			choose(slot, candidate)
			return

## Saves the choice (WeaponRegistry.save_loadout) and emits `applied`. False when the pick is invalid.
func confirm() -> bool:
	if _run_mode or _pending_id != "" or not is_choice_valid():
		return false
	var picked: Array = [String(ids[0])]
	if ids[1] != &"":
		picked.append(String(ids[1]))
	if not WeaponRegistry.save_loadout(picked):
		return false
	applied.emit(picked)
	return true

func _review() -> void:
	if _pending_id != "" or not is_choice_valid():
		return
	_reviewing = true
	_refresh()
	_confirm.grab_focus()

func _enter_battle() -> void:
	if _pending_id != "" or not is_choice_valid():
		return
	var picked: Array = [String(ids[0])] if ids[1] == &"" else [String(ids[0]), String(ids[1])]
	if not WeaponRegistry.save_loadout(picked):
		return
	visible = false
	applied.emit(picked)

func _vows_pressed() -> void:
	if not _run_mode or _pending_id != "" or not is_choice_valid():
		return
	vows_requested.emit()

func _back_pressed() -> void:
	_pending_id = &""
	if _reviewing:
		_reviewing = false
		call_deferred("_refresh")
		_confirm.grab_focus()
		return
	_close()

func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		_mark_input_handled()
		_back_pressed()
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var focus := viewport.gui_get_focus_owner() as Button
	if focus == null:
		return
	var buttons := _focusable_buttons()
	if buttons.is_empty():
		return
	var dir := InputSettings.nav_direction(event)
	if dir != 0 and not event.is_action_pressed("ui_up") and not event.is_action_pressed("ui_down"):
		buttons[(maxi(buttons.find(focus), 0) + dir + buttons.size()) % buttons.size()].grab_focus()
		_mark_input_handled()
	elif (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_J or event.is_action_pressed("attack")) and not focus.disabled:
		_mark_input_handled()
		focus.pressed.emit()

func _focusable_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for button in _slot_buttons + _remove_buttons:
		if is_instance_valid(button) and button.visible and not button.disabled:
			out.append(button)
	for host in [_inventory_box, _replace_box]:
		if host == null:
			continue
		_collect_buttons(host, out)
	for button in [_confirm, _vows, _back]:
		if is_instance_valid(button) and button.visible and not button.disabled:
			out.append(button)
	return out

func _collect_buttons(node: Node, out: Array[Button]) -> void:
	for child in node.get_children():
		if child is Button and (child as Button).visible and not (child as Button).disabled:
			out.append(child as Button)
		else:
			_collect_buttons(child, out)
