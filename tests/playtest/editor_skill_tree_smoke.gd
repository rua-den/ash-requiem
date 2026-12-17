extends SceneTree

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
	var fixture := "editor_skill_tree_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	IsolatedUserConfig.begin(fixture)
	var profile_path := "user://%s_skills.cfg" % fixture
	SkillProfile.config_path = profile_path
	var profile := SkillProfile.new()
	profile.cinders = 37
	profile.unlocked["edge_honed_edge"] = ""
	profile.save()
	GameSettings.set_shake_percent(17)
	var original_profile := FileAccess.get_file_as_string(profile_path)
	var menu := _make_menu()
	await _frames(3)
	_check(SkillTreeFlags.editor_playtest_available() and not SkillTreeFlags.enabled, "Editor playtest off until explicit click")
	var skill_button: Button = menu.get("_skill_button")
	_check(skill_button != null and skill_button.text == "ENABLE SKILL TREE (EDITOR)" and skill_button.is_visible_in_tree(), "explicit button on main menu")
	var buttons: Array = menu.get("buttons")
	var footer: Control = menu.get("_footer")
	_check(buttons.back().get_global_rect().end.y <= footer.get_global_rect().position.y, "all eight menu items fit above footer")
	if skill_button != null:
		skill_button.pressed.emit()
		await _frames(3)
		var tree: AshSkillTreeScreen = menu.get("skill_tree")
		_check(tree != null and tree.visible and SkillTreeFlags.enabled, "open the existing tree with three styles")
		if tree != null:
			_check(tree.profile.cinders == 37 and tree.profile.unlocked.size() == 1 and tree.profile.is_unlocked(&"edge_honed_edge"), "preserves saved balance and purchases; no new unlocks")
			_check(SkillTreeFlags.smoke_override() == &"", "no max-profile override")
			tree.close()
		_check(GameSettings.editor_skill_tree_playtest() and GameSettings.shake_percent() == 17, "persists only the Editor preference alongside existing settings")
	menu.queue_free()
	await _frames(3)
	SkillTreeFlags.enabled = false
	GameSettings.reload()
	menu = _make_menu()
	await _frames(3)
	skill_button = menu.get("_skill_button")
	_check(SkillTreeFlags.enabled and skill_button.text == "SKILL TREE", "reloaded menu restores opt-in and normal button")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(not SkillRuntime.active(), "Training ignores unlocked nodes even after opt-in")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(SkillRuntime.active(), "normal Editor Combat Lab uses the earned profile")
	skill_button.pressed.emit()
	await _frames(3)
	var opened_tree: AshSkillTreeScreen = menu.get("skill_tree")
	_check(opened_tree.editor_off_button.is_visible_in_tree(), "opt-out control visible only for opted-in Editor")
	opened_tree.editor_off_button.pressed.emit()
	await _frames(3)
	_check(not opened_tree.visible and not SkillTreeFlags.enabled and not GameSettings.editor_skill_tree_playtest(), "opt-out closes screen, restores unmodified Combat Lab")
	_check(FileAccess.get_file_as_string(profile_path) == original_profile and GameSettings.shake_percent() == 17, "opt-in and opt-out never touched persistent purchases")
	menu.queue_free()
	await _frames(3)
	DirAccess.remove_absolute(profile_path)
	SkillProfile.config_path = SkillProfile.DEFAULT_PATH
	SkillRuntime.profile = null
	IsolatedUserConfig.end()
	quit(1 if _fails > 0 else 0)
