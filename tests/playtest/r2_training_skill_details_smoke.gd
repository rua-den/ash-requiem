extends SmokeBase
## Actual title modal, resource-authored current/available comparison, native Control bounds and synthetic inputs.

func _settle(n: int = 8) -> void:
	for i: int in n:
		await process_frame

func _press(event: InputEvent) -> void:
	for down: bool in [true, false]:
		event.set("pressed", down)
		root.push_input(event, true)
		await process_frame
	await _settle()

func _key_ui(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	await _press(e)

func _pad(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	await _press(e)

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = MOUSE_BUTTON_LEFT
	await _press(e)

func _inside(c: Control) -> bool:
	return is_instance_valid(c) and c.is_visible_in_tree() and root.get_visible_rect().encloses(c.get_global_rect())

func _fits(c: Control) -> bool:
	return _inside(c) and c.get_combined_minimum_size().x <= c.size.x + 1.0 and c.get_combined_minimum_size().y <= c.size.y + 1.0

func _heading(picker: AshR2TrainingPicker) -> Label:
	return picker.find_child("SkillDetailHeading", true, false) as Label

func _lines(picker: AshR2TrainingPicker) -> Array:
	var lines: Variant = picker.get("detail_lines")
	return lines if lines is Array else []

func _match(picker: AshR2TrainingPicker, slot: int, weapon: StringName, chosen: StringName) -> bool:
	var head := _heading(picker)
	var lines := _lines(picker)
	var def := WeaponRegistry.get_def(weapon)
	if not _inside(head) or lines.size() != 3 or def == null:
		return false
	if head.text != "WEAPON %d · %s" % [slot + 1, def.display_name]:
		return false
	for index: int in 2:
		var current := AshR2SkillCatalog.resolve(def, index, chosen)
		if current == null or not _inside(lines[index]) or lines[index].text != "CURRENT %s · %s\n%s" % ["A" if index == 0 else "B", current.display_name, current.description]:
			return false
	var alternate := AshR2SkillCatalog.load_alternate(def)
	var index := AshR2SkillCatalog.alternate_slot(weapon)
	var original := AshR2SkillCatalog.resolve(def, index, &"")
	if alternate == null or original == null:
		return false
	var other: AshSkillDef = original if chosen == alternate.id else alternate
	return _inside(lines[2]) and lines[2].text == "AVAILABLE REPLACEMENT %s · %s\n%s" % ["A" if index == 0 else "B", other.display_name, other.description]

func _empty(picker: AshR2TrainingPicker) -> bool:
	var head := _heading(picker)
	var lines := _lines(picker)
	if not _inside(head) or head.text != "WEAPON 2 · No second weapon selected" or lines.size() != 3:
		return false
	for line: Label in lines:
		if not line.text.is_empty():
			return false
	return true

func _layout(picker: AshR2TrainingPicker) -> bool:
	var panel: Control = picker.get("detail_panel") as Control
	var head := _heading(picker)
	var lines := _lines(picker)
	if not _fits(panel) or not _fits(head) or lines.size() != 3 or not panel.is_ancestor_of(head):
		return false
	var rect: Rect2 = panel.get_global_rect()
	var controls: Array[Control] = [picker.heading, picker.notice, picker.back_button, picker.confirm_button]
	for line: Label in picker.skill_lines:
		controls.append(line)
	for slot: int in 2:
		for button: Button in picker.weapon_buttons[slot].values():
			controls.append(button)
		if picker._alternate_buttons[slot].visible:
			controls.append(picker._alternate_buttons[slot])
	for c: Control in controls:
		if not _fits(c) or rect.intersects(c.get_global_rect()):
			return false
	for index: int in lines.size():
		var line: Label = lines[index]
		if not _fits(line) or not panel.is_ancestor_of(line) or not rect.encloses(line.get_global_rect()) or line.get_theme_font_size("font_size") < 14 or line.autowrap_mode == TextServer.AUTOWRAP_OFF:
			return false
		if line.get_visible_line_count() != line.get_line_count() or line.get_global_rect().intersects(head.get_global_rect()):
			return false
		for j: int in range(index):
			if line.get_global_rect().intersects(lines[j].get_global_rect()):
				return false
	if panel.focus_mode != Control.FOCUS_NONE or panel.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for child: Control in panel.find_children("*", "Control", true, false):
		if child.focus_mode != Control.FOCUS_NONE or child.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return false
	return true

func _snapshot(paths: Array[String]) -> Dictionary:
	var out := {}
	for path: String in paths:
		out[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return out

func _run() -> void:
	IsolatedUserConfig.begin("r2_training_skill_details")
	InputSettings.reset_to_defaults()
	_check(InputSettings.set_binding("move_right", KEY_N) == "", "isolated move-right remap accepted")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	WeaponRegistry.save_loadout([&"chain_whip", &"bow"])
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	var menu: Node = current_scene
	var paths: Array[String] = [InputSettings.config_path, WeaponRegistry.config_path, CharacterRegistry.config_path, SkillProfile.config_path, AshWeaponMastery.save_path, RunRecords.config_path]
	var before := _snapshot(paths)
	await _click(menu.training_button)
	var picker: AshR2TrainingPicker = menu.training_picker
	_check(picker.visible and _match(picker, 0, &"katana", &""), "opening native title modal inspects first weapon's two original skills and real counterpart")
	var initial_ids: Array[StringName] = picker.ids.duplicate()
	await _key_ui(KEY_N)
	_check(picker.ids == initial_ids and _match(picker, 1, &"gauntlets", &""), "remapped keyboard shifts inspection to second selected weapon, not merely highlighted weapon")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(picker.ids == initial_ids and _match(picker, 0, &"katana", &""), "pad horizontal returns inspection to first selected weapon without equip")
	await _click(picker.weapon_buttons[1][&""])
	_check(picker.ids[1] == &"" and _empty(picker), "empty optional selection clears all previous descriptions")
	for weapon: StringName in WeaponRegistry.available_ids():
		var alt := AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(weapon))
		_check(alt != null, "%s real authored counterpart exists" % weapon)
		if alt == null:
			continue
		await _click(picker.weapon_buttons[0][weapon])
		var toggle: Button = picker._alternate_buttons[0]
		_check(_match(picker, 0, weapon, &""), "%s pointer selection shows exact original A/B descriptions and available alternate" % weapon)
		await _click(toggle)
		_check(picker.choices.get(weapon, &"") == alt.id and _match(picker, 0, weapon, alt.id), "%s pointer switch explains actual equipped alternate and available original" % weapon)
		for dims: Vector2i in [Vector2i(1024,768), Vector2i(1920,1080), Vector2i(1280,720)]:
			root.size = dims
			await _settle()
			_check(root.size == dims and _layout(picker) and root.gui_get_focus_owner() == toggle, "%s %s every label wraps/fits, detail noninteractive, footer and all controls unobstructed" % [weapon, dims])
		await _key_ui(KEY_ENTER)
		_check(not picker.choices.has(weapon) and _match(picker, 0, weapon, &""), "%s Enter restores original and comparison reverses" % weapon)
		_check(_layout(picker), "%s original variant layout at 720p" % weapon)
		await _pad(JOY_BUTTON_A)
		_check(picker.choices.get(weapon, &"") == alt.id and _match(picker, 0, weapon, alt.id), "%s pad accept updates alternate description" % weapon)
		_check(not picker.choose_alternate(weapon, &"bad_id") and not picker.choose_weapon(0, &"bad_weapon") and not picker.choose_weapon(1, weapon) and _match(picker, 0, weapon, alt.id), "%s malformed/duplicate choices leave truthful current details" % weapon)
		await _pad(JOY_BUTTON_DPAD_DOWN)
		_check(root.gui_get_focus_owner() == picker.confirm_button and _match(picker, 0, weapon, alt.id), "%s footer retains last inspected weapon and has no extra focus stop" % weapon)
		await _pad(JOY_BUTTON_DPAD_UP)
		_check(_inside(root.gui_get_focus_owner()) and _empty(picker), "%s focus into empty second column never shows stale first/previous second" % weapon)
	await _click(picker.weapon_buttons[1][&"katana"])
	_check(_match(picker, 1, &"katana", &""), "new valid second selection updates after empty")
	await _click(picker._alternate_buttons[1])
	var katana_alt := AshR2SkillCatalog.alternate_id(&"katana")
	_check(_match(picker, 1, &"katana", katana_alt), "second slot toggle shows exact available original and actual equipped alternate")
	# A reversible in-memory resource fixture; no authored asset or saved selection is edited.
	var katana_def := WeaponRegistry.get_def(&"katana")
	var set_ := AshSkillSet.for_weapon(katana_def)
	var original: AshSkillDef = set_.b
	set_.b = null
	picker._refresh()
	await _settle()
	var lines := _lines(picker)
	var missing_safe: bool = lines.size() == 3 and lines[2].text.is_empty() and not picker._alternate_buttons[1].visible
	set_.b = original
	picker._refresh()
	await _settle()
	_check(missing_safe and _match(picker, 1, &"katana", katana_alt), "missing original slot clears unavailable comparison and toggle, restored resource restores actual comparison")
	await _pad(JOY_BUTTON_B)
	_check(not picker.visible and root.gui_get_focus_owner() == menu.training_button and _snapshot(paths) == before and PlaytestSession.mode == PlaytestSession.Mode.PLAY, "Back closes only RAM draft, no saved selection or mode writes")
	await _key_ui(KEY_ENTER)
	_check(picker.visible and picker.choices.is_empty() and _match(picker, 0, &"katana", &"") and _layout(picker), "reopen resets inspect to first weapon and original authored descriptions")
	await _key_ui(KEY_ESCAPE)
	_check(not picker.visible and root.gui_get_focus_owner() == menu.training_button and _snapshot(paths) == before, "Escape preserves existing title focus and persistent bytes")
	IsolatedUserConfig.end()
	_finish("R2_TRAINING_SKILL_DETAILS")
