extends SmokeBase
## The story weapon choice: its rules and file, the screen driven from the real chapter chooser with keyboard,
## synthetic pad and pointer, and a campaign arena that wields it. The eight seals come from a region fixture,
## not from a playthrough.
##   godot --headless --path . --script res://tests/playtest/arsenal_choice_smoke.gd

const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const Home := preload("res://tests/playtest/support/throne_home_fixture.gd")

var _home := Home.new()
var _choice := ""
var _mastery := ""
var _menu: Node

func _run() -> void:
	var stem := "user://iso_arsenal_choice_%d" % OS.get_process_id()
	_choice = stem + "_choice.cfg"
	_mastery = stem + "_mastery.cfg"
	IsolatedUserConfig.begin("arsenal_choice")
	PlaytestLogger.log_dir = stem + "_logs"
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	_remove()
	_check(AshStoryArsenal.saved_choice().is_empty() and AshStoryArsenal.save_choice([&"bow"] as Array[StringName], Gate.IDS) == ERR_UNAUTHORIZED,
		"a test run neither reads nor writes the player's own choice file")
	AshStoryArsenal.choice_path = _choice
	AshWeaponMastery.save_path = _mastery
	_rules()
	_file()
	_check(_home.setup(), "eight chapter records hold all eight seals")
	# Eight seals also earn Kagari; her one-time notice would cover the title and take the keys (kagari_unlock_smoke).
	CharacterRegistry.mark_kagari_announced()
	await _screen()
	await _arena()
	_home.close()
	_remove()
	AshStoryArsenal.choice_path = AshStoryArsenal.DEFAULT_CHOICE_PATH
	AshWeaponMastery.save_path = AshWeaponMastery.DEFAULT_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	CampaignBook.reset()
	IsolatedUserConfig.end()
	_finish("ARSENAL_CHOICE_SMOKE")

func _remove() -> void:
	for path: String in [_choice, _mastery]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

func _ids(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: Variant in list:
		out.append(StringName(id))
	return out

func _rules() -> void:
	var rules := AshStoryArsenal.RULES
	var two: Array[String] = [Gate.IDS[0], Gate.IDS[2]]
	var fallback := _ids(["katana", "twin_blades"])
	_check(AshStoryArsenal.slot_ids(two, rules) == fallback, "nothing chosen: Vesper and the latest unlock")
	_check(AshStoryArsenal.slot_ids(two, rules, _ids(["twin_blades", "gauntlets"])) == _ids(["twin_blades", "gauntlets"]), "a choice keeps its order and may drop Vesper")
	_check(AshStoryArsenal.slot_ids(two, rules, _ids(["gauntlets"])) == _ids(["gauntlets"]), "one chosen weapon stays one slot")
	_check(AshStoryArsenal.slot_ids(two, rules, _ids(["bow", "gauntlets"])) == _ids(["gauntlets"]), "a locked weapon is dropped")
	_check(AshStoryArsenal.slot_ids(two, rules, _ids(["bow", "chain_whip"])) == fallback, "only locked weapons: the default")
	_check(AshStoryArsenal.slot_ids(Gate.IDS, rules, _ids(["bow", "bow", "chain_whip", "katana"])) == _ids(["bow", "chain_whip"]), "never more than two, never twice")

func _file() -> void:
	var one: Array[String] = [Gate.IDS[0]]
	var two: Array[String] = [Gate.IDS[0], Gate.IDS[2]]
	_check(AshStoryArsenal.save_choice(_ids(["katana", "gauntlets"]), one) == OK and not FileAccess.file_exists(_choice), "choosing the default stores nothing")
	_check(AshStoryArsenal.save_choice(_ids(["gauntlets", "katana"]), one) == OK and AshStoryArsenal.saved_choice() == _ids(["gauntlets", "katana"]), "a choice is stored and read back")
	_check(AshStoryArsenal.slot_ids(two, AshStoryArsenal.RULES, AshStoryArsenal.saved_choice()) == _ids(["gauntlets", "katana"]), "a later seal does not overwrite a choice")
	_check(AshStoryArsenal.save_choice(_ids([]), two) == OK and not FileAccess.file_exists(_choice), "an empty choice goes back to the default")
	_store("not a config [[[")
	_check(AshStoryArsenal.saved_choice().is_empty() and AshStoryArsenal.save_choice(_ids(["gauntlets"]), one) == OK and AshStoryArsenal.saved_choice() == _ids(["gauntlets"]), "a broken file reads as no choice and is replaced")
	_store("[story_arsenal]\nversion=99\nslots=[\"bow\"]\n")
	var digest := FileAccess.get_sha256(_choice)
	_check(AshStoryArsenal.saved_choice().is_empty() and AshStoryArsenal.save_choice(_ids(["gauntlets"]), one) == ERR_UNAVAILABLE
		and AshStoryArsenal.save_choice(_ids([]), one) == ERR_UNAVAILABLE and FileAccess.get_sha256(_choice) == digest, "a newer file is left alone")
	_remove()

func _store(text: String) -> void:
	var file := FileAccess.open(_choice, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _screen() -> void:
	var mastery := AshWeaponMastery.load_saved()
	mastery.add(&"gauntlets", 142)
	mastery.add(&"bow", 900)
	_check(mastery.save() == OK, "seeded Mastery XP")
	var lab_exists := FileAccess.file_exists(WeaponRegistry.config_path)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	_menu = current_scene
	_menu.campaign_button.grab_focus()
	await _keyboard(KEY_ENTER)
	_check(_menu.chapter_box != null and _menu.chapter_box.visible, "Enter opens the chapter chooser")
	await _walk_to(_menu.weapons_button)
	_check(root.gui_get_focus_owner() == _menu.weapons_button, "keyboard reaches WEAPONS")
	await _keyboard(KEY_ENTER)
	var screen: AshStoryArsenalScreen = _menu.arsenal_screen
	_check(screen != null and screen.visible and _focus_within(screen) and root.gui_get_focus_owner() == screen.slot_buttons[1], "Enter opens the weapons with slot 2 focused")
	_check(screen.ids() == _ids(["katana", "bow"]), "it shows the default: Vesper and the Seal VII bow")
	_check(screen.mastery_labels[&"gauntlets"].text == "Mastery 142 / 300 XP  ·  rank 1 of 3", "Mastery shows XP, next threshold and rank: " + screen.mastery_labels[&"gauntlets"].text)
	_check(screen.mastery_labels[&"katana"].text == "Mastery 0 / 100 XP  ·  rank 0 of 3", "an unused weapon shows the first threshold")
	_check(screen.mastery_labels[&"bow"].text == "Mastery 900 XP  ·  rank 3 of 3  ·  highest", "past the last threshold: " + screen.mastery_labels[&"bow"].text)
	# Keyboard, game bindings: S moves down, J picks.
	await _walk_to(screen.weapon_buttons[&"gauntlets"], KEY_S)
	await _keyboard(KEY_J)
	_check(screen.ids() == _ids(["katana", "gauntlets"]) and AshStoryArsenal.saved_choice() == screen.ids(), "J puts MOON in slot 2 and saves it")
	# Synthetic pad: D-pad and A, then B.
	await _pad_to(screen.slot_buttons[0], JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_A)
	await _pad_to(screen.weapon_buttons[&"twin_blades"], JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	_check(screen.ids() == _ids(["twin_blades", "gauntlets"]), "pad A picks Ember & Rime for slot 1: " + str(screen.ids()))
	# Picking the other slot's weapon swaps them.
	await _walk_to(screen.weapon_buttons[&"gauntlets"])
	await _keyboard(KEY_ENTER)
	_check(screen.ids() == _ids(["gauntlets", "twin_blades"]), "picking the other slot's weapon swaps: " + str(screen.ids()))
	await _pad(JOY_BUTTON_B)
	_check(not screen.visible and _menu.chapter_box.visible and root.gui_get_focus_owner() == _menu.weapons_button, "pad B returns to the chooser, focus on WEAPONS")
	# Pointer, both window sizes.
	await _click(_menu.weapons_button)
	_check(screen.visible and _focus_within(screen), "pointer opens the weapons")
	for window: Vector2i in [Vector2i(960, 540), Vector2i(1920, 1080)]:
		root.size = window
		await _settle()
		var inside := true
		for b: Button in screen.slot_buttons + screen.weapon_buttons.values() + [screen.default_button, screen.back_button]:
			inside = inside and root.get_visible_rect().encloses(b.get_global_rect())
		_check(inside and _focus_within(screen), "every control is inside a %s window" % window)
	await _click(screen.default_button)
	_check(screen.ids() == _ids(["katana", "bow"]) and not FileAccess.file_exists(_choice), "DEFAULT forgets the choice")
	await _click(screen.slot_buttons[0])
	await _click(screen.weapon_buttons[&"bow"])
	await _click(screen.slot_buttons[1])
	await _click(screen.weapon_buttons[&"chain_whip"])
	_check(screen.ids() == _ids(["bow", "chain_whip"]), "pointer picks two weapons without Vesper: " + str(screen.ids()))
	await _keyboard(KEY_ESCAPE)
	_check(not screen.visible and _menu.chapter_box.visible, "Escape closes only the weapons")
	await _keyboard(KEY_ESCAPE)
	_check(not _menu.chapter_box.visible and root.gui_get_focus_owner() == _menu.campaign_button, "a second Escape closes the chooser")
	_check(FileAccess.file_exists(WeaponRegistry.config_path) == lab_exists, "the screen writes no Lab loadout")

func _arena() -> void:
	_check(WeaponRegistry.save_loadout(["gauntlets", "twin_blades"]), "a Lab loadout is saved")
	var lab := FileAccess.get_sha256(WeaponRegistry.config_path)
	var chapter := FileAccess.get_sha256(VeyrChapter.save_path)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = VeyrChapter.ID
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "a Veyr replay starts")
	chapter = FileAccess.get_sha256(VeyrChapter.save_path)
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	for i in 600:
		await process_frame
		if current_scene != null and bool(current_scene.get("ready_ok")):
			break
	var arena := current_scene
	_check(arena != null and bool(arena.get("ready_ok")), "Map I is ready")
	if arena == null or not bool(arena.get("ready_ok")):
		return
	await _frames(8)
	var player: Node3D = arena.get("player")
	_check(player.weapon_loadout.ids() == _ids(["bow", "chain_whip"]) and player.weapon_loadout.active_def().id == &"bow",
		"the campaign arena wields the chosen two (%s)" % str(player.weapon_loadout.ids()))
	input_target = player
	_tap(KEY_TAB)
	await _frames(12)
	_check(player.weapon_loadout.active_def().id == &"chain_whip", "the switch key reaches slot 2")
	_check(FileAccess.get_sha256(WeaponRegistry.config_path) == lab and FileAccess.get_sha256(VeyrChapter.save_path) == chapter,
		"neither the Lab loadout nor the chapter save changed")
	input_target = null

func _walk_to(button: Button, down: Key = KEY_DOWN) -> void:
	for i in 40:
		if root.gui_get_focus_owner() == button:
			return
		await _keyboard(down)

func _pad_to(button: Button, direction: JoyButton) -> void:
	for i in 40:
		if root.gui_get_focus_owner() == button:
			return
		await _pad(direction)

func _focus_within(panel: Control) -> bool:
	var focus: Control = root.gui_get_focus_owner()
	return focus != null and panel.is_ancestor_of(focus) and focus.is_visible_in_tree()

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

func _settle() -> void:
	for frame in 4:
		await process_frame
