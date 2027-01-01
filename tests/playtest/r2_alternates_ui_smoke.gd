extends SmokeBase
## Actual title and all five authored picker toggles, with synthetic device navigation and logical Control bounds.
## This smoke witnesses two choices reaching the arena; OC's mode suite owns full retry/quit/normal-mode lifecycle.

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
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	await _press(event)

func _pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	await _press(event)

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	await _press(event)

func _inside(c: Control) -> bool:
	return is_instance_valid(c) and c.is_visible_in_tree() and root.get_visible_rect().encloses(c.get_global_rect())

func _fits(c: Control) -> bool:
	return _inside(c) and c.get_combined_minimum_size().x <= c.size.x + 1.0 and c.get_combined_minimum_size().y <= c.size.y + 1.0

func _labels(picker: AshR2TrainingPicker, slot: int, weapon: StringName, chosen: StringName) -> bool:
	var def := WeaponRegistry.get_def(weapon)
	var a := AshR2SkillCatalog.resolve(def, 0, chosen)
	var b := AshR2SkillCatalog.resolve(def, 1, chosen)
	return picker.skill_lines[slot].text == "A  ·  %s\nB  ·  %s" % [a.display_name, b.display_name]

func _snapshot(paths: Array[String]) -> Dictionary:
	var out := {}
	for path: String in paths:
		out[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return out

func _run() -> void:
	IsolatedUserConfig.begin("r2_alternates_ui")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	GameSettings.set_difficulty(&"normal")
	WeaponRegistry.save_loadout([&"chain_whip", &"bow"])
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 61
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	var menu: Node = current_scene
	var paths: Array[String] = [InputSettings.config_path, WeaponRegistry.config_path, CharacterRegistry.config_path, SkillProfile.config_path,
		AshWeaponMastery.save_path, RunRecords.config_path]
	var before := _snapshot(paths)
	_check(menu.play_button.get_node(menu.play_button.focus_next) == menu.challenge_button, "legacy Lab to Challenge Tab order intact")
	await _click(menu.get("training_button"))
	var picker: AshR2TrainingPicker = menu.get("training_picker")
	_check(picker != null and picker.visible, "actual title opens explicit alternate selector")
	await _click(picker.weapon_buttons[1][&""])
	for weapon: StringName in WeaponRegistry.available_ids():
		var alternate := AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(weapon))
		_check(alternate != null, "%s exact authored alternate available" % weapon)
		if alternate == null:
			continue
		await _click(picker.weapon_buttons[0][weapon])
		var toggle: Button = picker._alternate_buttons[0]
		_check(toggle.visible and not toggle.disabled and _labels(picker, 0, weapon, &""), "%s original A/B label before selection" % weapon)
		await _click(toggle)
		_check(picker.choices.get(weapon, &"") == alternate.id and _labels(picker, 0, weapon, alternate.id), "%s pointer chooses real alternate" % weapon)
		await _key_ui(KEY_ENTER)
		_check(not picker.choices.has(weapon) and _labels(picker, 0, weapon, &""), "%s keyboard restores original slot" % weapon)
		await _pad(JOY_BUTTON_A)
		_check(picker.choices.get(weapon, &"") == alternate.id and _labels(picker, 0, weapon, alternate.id), "%s pad A chooses real alternate" % weapon)
		var wrong: StringName = &"wrong_id"
		_check(not picker.choose_alternate(weapon, wrong) and not picker.choose_alternate(&"missing_weapon", alternate.id)
			and picker.choices.get(weapon, &"") == alternate.id, "%s wrong/foreign choices leave draft intact" % weapon)
		for size: Vector2i in [Vector2i(1024,768), Vector2i(1920,1080), Vector2i(1280,720)]:
			root.size = size
			await _settle()
			var label: Label = picker.skill_lines[0]
			_check(root.size == size and _fits(toggle) and _fits(label) and root.gui_get_focus_owner() == toggle and _fits(picker.confirm_button)
				and _fits(picker.back_button) and not toggle.get_global_rect().intersects(label.get_global_rect()),
				"%s %s alternate label/toggle/focus fit" % [weapon, size])
		await _pad(JOY_BUTTON_A)
		_check(not picker.choices.has(weapon) and _labels(picker, 0, weapon, &""), "%s pad restores original" % weapon)
	await _pad(JOY_BUTTON_B)
	_check(not picker.visible and root.gui_get_focus_owner() == menu.training_button and _snapshot(paths) == before, "pad Back restores title and no saved draft")
	await _key_ui(KEY_ENTER)
	_check(picker.visible and picker.choices.is_empty(), "keyboard reopen has original draft")
	await _click(picker.weapon_buttons[0][&"katana"])
	await _click(picker.weapon_buttons[1][&"twin_blades"])
	await _click(picker._alternate_buttons[0])
	await _click(picker._alternate_buttons[1])
	_check(_labels(picker, 0, &"katana", &"katana_epitaph_cut") and _labels(picker, 1, &"twin_blades", &"twin_blades_cross_weave"),
		"two weapons retain independent B and A selections")
	_check(not picker.choose_weapon(0, &"twin_blades") and not picker.choose_alternate(&"katana", &"twin_blades_cross_weave"), "duplicate weapon and foreign alternate refused")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(root.gui_get_focus_owner() == picker.confirm_button, "pad moves to actual Start button")
	await _click(picker.confirm_button)
	for i: int in 250:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == PlaytestSession.ARENA_SCENE and is_instance_valid(current_scene.get("player")):
			break
		await process_frame
	var arena: Node = current_scene
	if is_instance_valid(arena) and arena.scene_file_path == PlaytestSession.ARENA_SCENE:
		var player: Node = arena.get("player")
		_check(AshR2TrainingSession.active_for(arena) and player.weapon_loadout.ids() == [&"katana", &"twin_blades"]
			and AshR2TrainingSession.chosen_for(player, &"katana") == &"katana_epitaph_cut"
			and AshR2TrainingSession.chosen_for(player, &"twin_blades") == &"twin_blades_cross_weave", "actual confirmation claims both RAM alternate choices")
		await _settle(10)
		_check(player.action_runner.current_action == null and not player.collector.get_held(&"attack"), "alternate modal confirm does not leak attack input")
	else:
		_check(false, "actual alternate confirmation enters Training arena")
	_check(_snapshot(paths) == before, "UI selection and confirm never write saved loadout/character/progression")
	IsolatedUserConfig.end()
	_finish("R2_ALTERNATES_UI")
