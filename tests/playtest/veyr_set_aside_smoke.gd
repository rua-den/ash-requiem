extends SmokeBase
## A Veyr save that cannot be used never locks the Campaign: the chooser opens with a way to set the file aside,
## the file is kept under a new name, and a new run starts. A good or missing save is never renamed.

var _path := ""

func _run() -> void:
	IsolatedUserConfig.begin("veyr_set_aside")
	_path = "user://veyr_set_aside_%d.cfg" % OS.get_process_id()
	_wipe()
	var old := VeyrChapter.save_path
	VeyrChapter.save_path = _path

	_check(not VeyrChapter.unreadable() and not VeyrChapter.set_aside_unreadable_save(), "no save: nothing to set aside")
	_check(VeyrChapter.replay() and FileAccess.file_exists(_path), "a good save")
	_check(not VeyrChapter.unreadable() and not VeyrChapter.set_aside_unreadable_save() and FileAccess.file_exists(_path),
		"a good save is never renamed")
	VeyrChapter.reset_opening()

	for bad: String in ["[campaign\nnot a config \u0001", "[campaign]\nschema=1\nrevision=\"Veyr R03\"\nstate={\"map\": 9}\n"]:
		await _locked_menu(bad)

	VeyrChapter.save_path = old
	VeyrChapter.reset_opening()
	_wipe()
	IsolatedUserConfig.end()
	_finish("veyr_set_aside_smoke")

func _locked_menu(text: String) -> void:
	_wipe()
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	_check(VeyrChapter.unreadable() and not VeyrChapter.resume(), "the save is refused and not overwritten")
	_check(FileAccess.get_file_as_string(_path) == text, "refusal leaves the file alone")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await process_frame
	var menu: Node = current_scene
	menu.campaign_button.pressed.emit()
	await process_frame
	await process_frame
	_check(menu.chapter_box != null and menu.chapter_box.visible, "Campaign opens the chooser")
	var aside: Button = menu.veyr_set_aside_button
	_check(aside.is_visible_in_tree() and not aside.disabled and aside in menu._chapter_ring,
		"the chooser offers to set the save aside")
	_check(menu.veyr_replay_button.disabled and not menu.veyr_continue_button.disabled
		and menu.garden_continue_button.disabled, "Replay and a locked Garden cannot run over the bad save")
	_check(String(menu.veyr_status.text).begins_with("Save error"), "the status names the error: %s" % menu.veyr_status.text)
	aside.pressed.emit()
	await process_frame
	await process_frame
	var kept := Array(DirAccess.get_files_at("user://")).filter(func(name: String) -> bool:
		return name.begins_with(_path.get_file() + ".unreadable-"))
	_check(not FileAccess.file_exists(_path) and kept.size() == 1
		and FileAccess.get_file_as_string("user://" + String(kept[0] if not kept.is_empty() else "")) == text,
		"the bad file is kept, byte for byte, under a new name")
	_check(not aside.visible and not menu.veyr_continue_button.disabled and not menu.veyr_replay_button.disabled,
		"the row is usable again")
	_check(VeyrChapter.resume() and FileAccess.file_exists(_path) and not VeyrChapter.unreadable(), "a new run starts")
	VeyrChapter.reset_opening()

func _wipe() -> void:
	for name: String in DirAccess.get_files_at("user://"):
		if name.begins_with(_path.get_file()):
			DirAccess.remove_absolute("user://" + name)
