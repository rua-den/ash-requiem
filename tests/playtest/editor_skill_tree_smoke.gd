extends SceneTree

# Migration/normal-menu smoke. Neither legacy editor config nor the obsolete max-profile
# environment variable can decide whether the tree is available or materialize free ranks.
var _fails := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	if not ok:
		_fails += 1

func _frames(count: int) -> void:
	for _i in count:
		await process_frame

func _make_menu() -> Control:
	var menu := (load(PlaytestSession.MENU_SCENE) as PackedScene).instantiate() as Control
	root.add_child(menu)
	return menu

func _run() -> void:
	var fixture := "skill_tree_migration_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	IsolatedUserConfig.begin(fixture)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	var profile_path := SkillProfile.config_path
	var profile := SkillProfile.new()
	profile.cinders = 37
	profile.unlocked["edge_honed_edge"] = ""
	profile.mastery_xp = {"edge": 120, "vigil": 16, "pyre": 37}
	profile.save_preset(&"ronin", 1)
	_check(profile.save() == OK, "write fixture as a real old-format earned profile")
	GameSettings.set_shake_percent(17)
	var old_settings := ConfigFile.new()
	_check(old_settings.load(InputSettings.config_path) == OK, "read legacy settings fixture")
	# Settings load tolerates extra keys. Never write or delete this key in normal runtime.
	old_settings.set_value("game", "editor_skill_tree_playtest", false)
	_check(UserConfig.save(old_settings, InputSettings.config_path) == OK, "preserve legacy opt-out as inert data")
	GameSettings.reload()
	var original_profile := FileAccess.get_file_as_string(profile_path)
	var original_settings := FileAccess.get_file_as_string(InputSettings.config_path)
	var previous_env := OS.get_environment("ASH_SKILL_TREE_MAX")
	OS.set_environment("ASH_SKILL_TREE_MAX", "b")
	var earned := SkillRuntime.current_profile()
	_check(earned.unlocked.size() == 1 and earned.cinders == 37, "legacy max env cannot change the normal runtime save")
	_check(earned.mastery_xp == profile.mastery_xp and earned.presets == profile.presets, "legacy Mastery, ranks and loadout presets survive")
	var menu := _make_menu()
	await _frames(3)
	var skill_button: Button = menu.get("_skill_button")
	_check(skill_button != null and skill_button.text == "SKILL TREE" and skill_button.is_visible_in_tree(), "normal menu shows SKILL TREE with legacy opt-out")
	var buttons: Array = menu.get("buttons")
	var footer: Control = menu.get("_footer")
	_check(buttons.size() == 9 and buttons.back().get_global_rect().end.y <= footer.get_global_rect().position.y, "all nine menu items fit above footer")
	_check(buttons.filter(func(b: Button) -> bool: return b.text == "TRAINING").is_empty(), "Lab is the only practice entry")
	skill_button.grab_focus()
	var accept := InputEventKey.new()
	accept.keycode = KEY_ENTER
	accept.pressed = true
	menu._input(accept)
	await _frames(3)
	var tree: AshSkillTreeScreen = menu.get("skill_tree")
	_check(tree != null and tree.visible and tree.columns.size() == 3, "keyboard Enter opens three Styles directly")
	_check(tree.profile.is_unlocked(&"edge_honed_edge") and tree.profile.unlocked.size() == 1 and tree.profile.cinders == 37, "normal UI displays only earned progress")
	for button in tree.find_children("*", "Button", true, false):
		_check(not (button as Button).text.contains("PLAYTEST"), "no opt-out or test button")
	var before := tree.profile.cinders
	tree.select(&"edge_honed_edge")
	_check(tree.buy() != "" and tree.profile.cinders == before, "repeated purchase does not double spend")
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	tree._input(cancel)
	await _frames(2)
	_check(not tree.visible and root.gui_get_focus_owner() == skill_button, "keyboard Cancel returns to SKILL TREE")
	_check(FileAccess.get_file_as_string(profile_path) == original_profile and FileAccess.get_file_as_string(InputSettings.config_path) == original_settings, "open/back never rewrites stored progress or settings")
	_check(GameSettings.shake_percent() == 17, "unrelated legacy setting preserved")
	skill_button.pressed.emit()
	await _frames(2)
	tree.select(&"edge_honed_edge")
	var missing_path := "user://%s_absent/skills.cfg" % fixture
	SkillProfile.config_path = missing_path
	_check(tree.refund_selected() == "could not save skill progress" and tree.profile.cinders == before and tree.profile.is_unlocked(&"edge_honed_edge"), "failed profile write does not bank a phantom refund or remove the node")
	SkillProfile.config_path = profile_path
	var cost := tree.tree.find(&"edge_honed_edge").cost
	_check(tree.refund_selected() == "" and tree.profile.cinders == before + SkillProfile.refund_value(cost), "refund applies once")
	_check(tree.refund_selected() != "" and tree.profile.cinders == before + SkillProfile.refund_value(cost), "a repeated refund gives no extra Cinders")
	var reloaded := SkillProfile.load_profile()
	_check(reloaded.cinders == before + SkillProfile.refund_value(cost) and not reloaded.is_unlocked(&"edge_honed_edge") and reloaded.mastery_xp == profile.mastery_xp, "normal refund persists, Mastery preserved")
	var synthetic := SkillSandbox.maxed(&"a")
	_check(synthetic.save("user://%s_synthetic.cfg" % fixture) == ERR_UNAUTHORIZED, "even an explicitly injected max fixture cannot save")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(not SkillRuntime.active(), "Training ignores purchased progression")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(SkillRuntime.active(), "Combat Lab remains active independent of stale flags")
	if previous_env.is_empty():
		OS.unset_environment("ASH_SKILL_TREE_MAX")
	else:
		OS.set_environment("ASH_SKILL_TREE_MAX", previous_env)
	menu.queue_free()
	await _frames(3)
	IsolatedUserConfig.end()
	print("SKILL_MENU_MIGRATION failures=", _fails)
	quit(1 if _fails else 0)
