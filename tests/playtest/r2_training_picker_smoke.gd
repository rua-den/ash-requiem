extends SmokeBase
## Native title -> explicit RAM-only Training picker -> actual arena. All device input here is simulated.

func _settle(count: int = 8) -> void:
	for frame: int in count:
		await process_frame

func _keyboard(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _inside(control: Control) -> bool:
	return is_instance_valid(control) and control.is_visible_in_tree() and root.get_visible_rect().encloses(control.get_global_rect())

func _focus_inside(panel: Control) -> bool:
	var focus: Control = root.gui_get_focus_owner()
	return _inside(focus) and panel.is_ancestor_of(focus)

func _snapshot(paths: Array[String]) -> Dictionary:
	var snapshot: Dictionary = {}
	for path: String in paths:
		snapshot[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return snapshot

func _check_skills(picker: Control, slot: int, weapon: StringName) -> void:
	var skills: AshSkillSet = AshSkillSet.for_weapon(WeaponRegistry.get_def(weapon))
	var line: Label = picker.get("skill_lines")[slot]
	_check(skills != null and line.text.contains("A") and line.text.contains(skills.a.display_name)
		and line.text.contains("B") and line.text.contains(skills.b.display_name), "slot %d shows actual original A/B names" % (slot + 1))

func _run() -> void:
	IsolatedUserConfig.begin("r2_training_picker")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	GameSettings.set_difficulty(&"normal")
	WeaponRegistry.save_loadout([&"bow", &"chain_whip"])
	CharacterRegistry.select(CharacterRegistry.DEFAULT_ID)
	var profile := SkillProfile.new()
	profile.cinders = 137
	profile.mastery_xp = {"edge": 12}
	profile.weapon_levels = {"katana": 2}
	_check(profile.save() == OK, "dirty profile fixture written")
	var paths: Array[String] = [InputSettings.config_path, WeaponRegistry.config_path, CharacterRegistry.config_path,
		SkillProfile.config_path, AshWeaponMastery.save_path, RunRecords.config_path]
	# The title may intentionally initialise a setting. Capture after the first title has settled.
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 61
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	var menu: Node = current_scene
	var entry: Button = menu.get("training_button") as Button
	_check(entry != null and _inside(entry), "explicit Training prototype entry exists and is visible on the actual title")
	if entry == null:
		IsolatedUserConfig.end()
		_finish("R2_TRAINING_PICKER")
		return
	var before: Dictionary = _snapshot(paths)
	var orig_mode: int = PlaytestSession.mode
	for size: Vector2i in [Vector2i(1024,768), Vector2i(1920,1080), Vector2i(1280,720)]:
		root.size = size
		await _settle()
		_check(_inside(entry) and _inside(menu.play_button) and not entry.get_global_rect().intersects(menu.play_button.get_global_rect())
			and not entry.get_global_rect().intersects(menu._footer.get_global_rect()), "%s title prototype and Lab stay discoverable and separate" % size)

	# Pointer opens the real modal; backing out is a draft-only no-op.
	await _click(entry)
	var picker: Control = menu.get("training_picker") as Control
	_check(picker != null and picker.visible and _focus_inside(picker), "pointer opens Training modal, focus within")
	if picker == null or not picker.visible:
		IsolatedUserConfig.end()
		_finish("R2_TRAINING_PICKER")
		return
	_check(not menu._box.visible and not menu.character_select.visible and not menu.loadout_picker.visible, "ordinary title, fighter and saved loadout picker cannot receive input")
	_check(picker.get("heading").text == "SKILL TRAINING · PROTOTYPE" and picker.get("notice").text.contains("No rewards"),
		"modal labels explicit prototype and no rewards")
	_check(picker.get("ids") == [&"katana", &"gauntlets"], "RAM draft defaults independent of dirty saved loadout")
	_check_skills(picker, 0, &"katana")
	_check_skills(picker, 1, &"gauntlets")

	# Reject malformed/duplicate selections without mutating the current draft or mode.
	_check(not bool(picker.call("choose_weapon", 0, &"")) and not bool(picker.call("choose_weapon", 0, &"gauntlets"))
		and not bool(picker.call("choose_weapon", 0, &"missing_weapon")) and not bool(picker.call("choose_weapon", 2, &"bow"))
		and not bool(picker.call("choose_alternate", &"katana", &"wrong_alt"))
		and picker.get("ids") == [&"katana", &"gauntlets"] and PlaytestSession.mode == orig_mode,
		"invalid weapon/slot/alternate and duplicate fail without mutating draft or mode")
	# Actual keyboard and pad navigate, select and restore focus. Selection of a single weapon is valid.
	await _keyboard(KEY_S)
	_check(_focus_inside(picker), "keyboard navigation stays modal")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(_focus_inside(picker), "simulated d-pad crosses selection columns")
	var pad_choice: Variant = (picker.get("weapon_buttons")[1] as Dictionary).find_key(root.gui_get_focus_owner())
	_check(pad_choice != null, "d-pad reaches a selectable second-slot choice")
	if pad_choice != null:
		await _pad(JOY_BUTTON_A)
		_check(picker.get("ids")[1] == pad_choice, "pad A picks the focused second-slot weapon without leaving the modal")
	for size: Vector2i in [Vector2i(1024,768), Vector2i(1920,1080), Vector2i(1280,720)]:
		root.size = size
		await _settle()
		_check(root.size == size and _focus_inside(picker) and _inside(picker.get("confirm_button")) and _inside(picker.get("back_button")),
			"%s viewport keeps modal focus/Back/Start in bounds" % size)
		for label: Label in picker.get("skill_lines"):
			_check(_inside(label), "%s weapon skill name label inside viewport" % size)
	await _keyboard(KEY_ESCAPE)
	_check(not picker.visible and root.gui_get_focus_owner() == entry and menu._box.visible and PlaytestSession.mode == orig_mode,
		"Escape closes only draft and returns title focus")
	_check(_snapshot(paths) == before, "invalid/cancelled draft writes no persistent files")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(root.gui_get_focus_owner() == menu.play_button, "title pad Left returns to Lab")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == entry, "title pad Right reaches the separate Training button")

	# Keyboard title focus can reach the adjacent entry, and pad can open it.
	await _click(menu.play_button) # prove no alias to the normal Lab entry
	_check(menu.character_select.visible and not picker.visible, "ordinary Enter Lab keeps its ordinary fighter setup")
	await _keyboard(KEY_ESCAPE)
	_check(root.gui_get_focus_owner() == menu.play_button, "Lab cancellation restores Lab focus")
	await _keyboard(KEY_D)
	_check(root.gui_get_focus_owner() == entry, "horizontal keyboard reaches adjacent Training entry")
	await _pad(JOY_BUTTON_A)
	_check(picker.visible and _focus_inside(picker), "simulated pad accepts focused Training entry")
	await _pad(JOY_BUTTON_B)
	_check(not picker.visible and root.gui_get_focus_owner() == entry, "pad B cancels and returns exact opener")
	await _keyboard(KEY_ENTER)
	_check(picker.visible and _focus_inside(picker), "keyboard Enter opens Training independently")
	# Actual click, not a direct setter, changes both slots and enters the arena.
	var slot_buttons: Array = picker.get("weapon_buttons")
	await _click(slot_buttons[0][&"twin_blades"])
	await _click(slot_buttons[1][&""])
	_check(picker.get("ids")[0] == &"twin_blades" and picker.get("ids")[1] == &"", "pointer picks a distinct single-weapon RAM loadout")
	_check_skills(picker, 0, &"twin_blades")
	await _click(picker.get("confirm_button"))
	for i: int in 240:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == PlaytestSession.ARENA_SCENE and is_instance_valid(current_scene.get("player")):
			break
		await process_frame
	var arena: Node = current_scene
	var session: GDScript = load("res://game/playtest/r2_training_session.gd") as GDScript
	_check(is_instance_valid(arena) and arena.scene_file_path == PlaytestSession.ARENA_SCENE and session != null and bool(session.call("active_for", arena)),
		"pointer confirmation claims explicit token in real Training arena")
	if is_instance_valid(arena) and arena.scene_file_path == PlaytestSession.ARENA_SCENE:
		await _settle(12)
		var player: Node = arena.get("player")
		var loadout: WeaponLoadout = player.get("weapon_loadout") as WeaponLoadout
		_check(PlaytestSession.mode == PlaytestSession.Mode.TRAINING and not PlaytestSession.endless and not PlaytestSession.tutorial
			and loadout != null and loadout.ids() == [&"twin_blades"], "arena uses RAM choice, exact non-tutorial Training, not saved bow")
		_check(player.action_runner.current_action == null and not player.collector.get_held(&"attack"), "modal confirmation does not latch combat attack")
		await _keyboard(KEY_ESCAPE)
		_check(arena.pause_menu.is_open() and not arena.pause_menu.can_edit_loadout(), "real prototype pause cannot re-equip")
		arena.call("_to_menu")
		await _settle(20)
		_check(current_scene.scene_file_path == PlaytestSession.MENU_SCENE and not bool(session.call("active_for", current_scene)), "title return clears active session")
	_check(_snapshot(paths) == before, "actual Training entry and return preserved persistent files byte-for-byte")
	IsolatedUserConfig.end()
	_finish("R2_TRAINING_PICKER")
