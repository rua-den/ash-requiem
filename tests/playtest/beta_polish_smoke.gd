extends SmokeBase
## What an outside tester meets: the build's labels, FEEDBACK & LOGS, the one-time tutorial offer on the first
## Campaign start, and saves this build cannot read being copied aside before they are replaced.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/beta_polish_smoke.gd

const BuildLabel := preload("res://game/ui/build_label.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const FeedbackPage := preload("res://game/ui/feedback_page.gd")
const PauseMenu := preload("res://game/ui/pause_menu.gd")
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const VEYR_SAVE := "user://beta_polish_veyr.cfg"
const CONFIG := "user://beta_polish_config.cfg"
const RECORDS := "user://beta_polish_records.cfg"
const STYLE := "user://beta_polish_style.cfg"
const SIZES: Array[Vector2i] = [Vector2i(1024, 576), Vector2i(1920, 1080)]

var _opened: Array[String] = []

func _run() -> void:
	IsolatedUserConfig.begin("beta_polish")
	var veyr_path := VeyrChapter.save_path
	VeyrChapter.save_path = VEYR_SAVE
	_wipe()
	_check_labels()
	_check_saves()
	await _check_pause_labels()
	await _check_feedback()
	await _check_invite()
	_wipe()
	VeyrChapter.save_path = veyr_path
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	IsolatedUserConfig.end()
	_finish("BETA_POLISH_SMOKE")

func _wipe() -> void:
	for file_name: String in DirAccess.get_files_at("user://"):
		if file_name.begins_with("beta_polish_"):
			DirAccess.remove_absolute("user://" + file_name)

# ------------------------------------------------------------------ labels

func _check_labels() -> void:
	_check(BuildLabel.title_tag(true) == "CLOSED BETA" and BuildLabel.title_tag(false) == "DEVELOPMENT BUILD", "title tags")
	_check(not BuildLabel.is_beta(), "a source run is not the closed beta")
	var presets := ConfigFile.new()
	_check(presets.load("res://export_presets.cfg") == OK, "export presets load")
	var seen := 0
	for section: String in presets.get_sections():
		if not presets.has_section_key(section, "name"):
			continue
		seen += 1
		var beta: bool = presets.get_value(section, "name") == "Windows Beta"
		var features := String(presets.get_value(section, "custom_features", "")).split(",", false)
		var described := String(presets.get_value(section + ".options", "application/file_description", ""))
		_check(features.has(BuildLabel.BETA_FEATURE) == beta, "%s: close_beta belongs to the beta preset only" % section)
		_check(("Closed Beta" in described) == beta and ("Combat Lab" in described) != beta, "%s exe description: %s" % [section, described])
	_check(seen == 3, "three presets (%d)" % seen)

func _check_pause_labels() -> void:
	var cases := [
		[PlaytestSession.Mode.CAMPAIGN, false, false, "campaign"],
		[PlaytestSession.Mode.LAB, false, false, "combat lab"],
		[PlaytestSession.Mode.TRAINING, false, false, "training"],
		[PlaytestSession.Mode.TRAINING, false, true, "tutorial"],
		[PlaytestSession.Mode.PLAY, false, false, "3-wave challenge"],
		[PlaytestSession.Mode.PLAY, true, false, "endless"],
	]
	for case: Array in cases:
		PlaytestSession.mode = case[0]
		PlaytestSession.endless = case[1]
		PlaytestSession.tutorial = case[2]
		var pause := PauseMenu.new()
		root.add_child(pause)
		var words := PackedStringArray()
		for label: Node in pause.find_children("*", "Label", true, false):
			words.append((label as Label).text)
		_check(words.has(AshUiTheme.spaced(case[3])), "pause reads %s" % case[3])
		pause.queue_free()
		await _frames(1)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false

# ------------------------------------------------------------------ saves

func _text(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func _check_saves() -> void:
	const BROKEN := "[keys]\nattack=\"cut short"
	_text(CONFIG, BROKEN)
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shake_percent", 40)
	_check(UserConfig.save(cfg, CONFIG) == OK, "a damaged config is still replaced")
	_check(FileAccess.get_file_as_string(CONFIG + ".bak") == BROKEN, "the damaged config is kept as .bak")
	UserConfig.save(cfg, CONFIG)
	_check(not FileAccess.file_exists(CONFIG + ".bak2"), "a readable config is not copied")

	for case: Array in [["newer version", RunRecords.VERSION + 1, RunRecords.current_lab_revision()],
			["older Lab revision", RunRecords.VERSION, RunRecords.current_lab_revision() - 1]]:
		_wipe()
		var old := ConfigFile.new()
		old.set_value(RunRecords.SECTION, "version", case[1])
		old.set_value(RunRecords.SECTION, RunRecords.REVISION_KEY, case[2])
		old.save(RECORDS)
		var before := FileAccess.get_file_as_string(RECORDS)
		_check(RunRecords.load_records(RECORDS).save(RECORDS) == OK, "records %s: saved" % case[0])
		_check(FileAccess.get_file_as_string(RECORDS + ".bak") == before, "records %s: the old board is kept" % case[0])
		RunRecords.load_records(RECORDS).save(RECORDS)
		_check(not FileAccess.file_exists(RECORDS + ".bak2"), "records %s: copied once" % case[0])

	var style_path := ChapterStyle.save_path
	ChapterStyle.save_path = STYLE
	Store.new(STYLE, ChapterStyle.SECTION, "Chapter Style R00").write({"best": {"veyr_01": 3}, "maps": {}})
	var older := FileAccess.get_file_as_string(STYLE)
	_check(ChapterStyle.read_state().best.is_empty(), "another revision reads as empty")
	ChapterStyle._write({"best": {"veyr_01": 1}, "maps": {}})
	_check(FileAccess.get_file_as_string(STYLE + ".bak") == older, "the other revision's ranks are kept")
	_check(ChapterStyle.read_state().best.get("veyr_01") == 1, "and the new rank is saved")
	ChapterStyle._write({"best": {"veyr_01": 2}, "maps": {}})
	_check(not FileAccess.file_exists(STYLE + ".bak2"), "a readable rank file is not copied")
	ChapterStyle.save_path = style_path

# ------------------------------------------------------------------ menu helpers

func _open_menu() -> Node:
	var menu: Node = (load(PlaytestSession.MENU_SCENE) as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(4)
	return menu

func _close_menu(menu: Node) -> void:
	menu.queue_free()
	await _frames(3)

func _press(event: InputEvent) -> void:
	Input.parse_input_event(event)
	await _frames(2)

func _press_key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		await _press(event)

func _press_pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		await _press(event)

## Window coordinates, as a real mouse reports them.
func _click(control: Control) -> void:
	var at := root.get_final_transform() * control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	await _press(move)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		await _press(event)

func _focused() -> Control:
	return root.gui_get_focus_owner()

# ------------------------------------------------------------------ feedback & logs

func _check_feedback() -> void:
	var shown := FeedbackPage.display_path("C:/Users/someone/AppData/Roaming/Godot/app_userdata/ASH REQUIEM/playtest_logs",
		"C:\\Users\\someone\\AppData\\Roaming", "C:\\Users\\someone", "user://playtest_logs")
	_check(shown == "%APPDATA%\\Godot\\app_userdata\\ASH REQUIEM\\playtest_logs", "Windows path: %s" % shown)
	_check(FeedbackPage.display_path("/home/someone/.local/share/godot/logs", "", "/home/someone", "user://logs") == "~/.local/share/godot/logs", "home path")
	_check(FeedbackPage.display_path("/mnt/other/logs", "", "", "user://logs") == "user://logs", "unknown base stays user://")

	var menu := await _open_menu()
	_check(menu._footer.get_children().back().text.ends_with(BuildLabel.title_tag()), "the title names the build")
	var entry: Button = menu.feedback_button
	menu.buttons.back().grab_focus()
	await _press_key(KEY_DOWN)
	_check(_focused() == entry, "keyboard reaches the entry below EXIT")
	_check(menu.description_line.text == entry.get_meta(menu.DESCRIPTION_META), "it is described")
	await _press_key(KEY_UP)
	_check(_focused() == menu.buttons.back(), "and back up to EXIT")
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	_check(_focused() == entry, "the d-pad reaches it")

	for how in ["keyboard", "pad", "pointer"]:
		match how:
			"keyboard":
				entry.grab_focus()
				await _press_key(KEY_ENTER)
			"pad":
				entry.grab_focus()
				await _press_pad(JOY_BUTTON_A)
			"pointer":
				await _click(entry)
		var page: Control = menu.feedback_page
		_check(page != null and page.visible, "%s opens the page" % how)
		_check(_focused() == page.play_logs_button, "%s: first choice focused" % how)
		page.open_folder = func(path: String) -> Error:
			_opened.append(path)
			return OK
		var words := ""
		for label: Node in page.find_children("*", "Label", true, false):
			words += (label as Label).text + "\n"
		_check("Windows account name" in words and "playtest_logs" in words and "uploads nothing" in words, "%s: what a tester is told" % how)
		var account := OS.get_environment("USERNAME")
		_check(account.is_empty() or not (account.to_lower() in words.to_lower()), "%s: the account name is not on screen" % how)
		_opened.clear()
		match how:
			"keyboard":
				await _press_key(KEY_ENTER)
				await _press_key(KEY_DOWN)
				await _press_key(KEY_ENTER)
			"pad":
				await _press_pad(JOY_BUTTON_A)
				await _press_pad(JOY_BUTTON_DPAD_DOWN)
				await _press_pad(JOY_BUTTON_A)
			"pointer":
				await _click(page.play_logs_button)
				await _click(page.engine_log_button)
		_check(_opened.size() == 2 and _opened[0] == ProjectSettings.globalize_path(PlaytestLogger.log_dir)
			and _opened[1] == ProjectSettings.globalize_path(FeedbackPage.ENGINE_LOG_DIR), "%s opens both folders %s" % [how, _opened.size()])
		_check(DirAccess.dir_exists_absolute(PlaytestLogger.log_dir) and not page.status.visible, "%s: the folder exists" % how)
		match how:
			"keyboard":
				await _press_key(KEY_ESCAPE)
			"pad":
				await _press_pad(JOY_BUTTON_B)
			"pointer":
				await _click(page.back_button)
		_check(not page.visible and _focused() == entry, "%s: back returns to the entry" % how)
		_check(menu._box.visible and not menu.character_select.visible, "%s: nothing behind the page was pressed" % how)

	entry.pressed.emit()
	menu.feedback_page.open_folder = func(_path: String) -> Error: return FAILED
	menu.feedback_page.play_logs_button.pressed.emit()
	_check(menu.feedback_page.status.visible, "a folder that will not open says so")
	for size in SIZES:
		root.size = size
		await _frames(4)
		var view := root.get_visible_rect()
		for button: Button in menu.feedback_page.choices:
			_check(view.encloses(button.get_global_rect()), "%s: %s is on screen" % [size, button.text])
		_check(view.encloses(menu.feedback_page.status.get_global_rect()), "%s: the page fits" % size)
	menu.feedback_page.back_button.pressed.emit()
	for size in SIZES:
		root.size = size
		await _frames(4)
		var last := root.get_visible_rect()
		_check(last.encloses(entry.get_global_rect()) and not entry.get_global_rect().intersects(menu._box.get_global_rect()),
			"%s: the entry is on screen, clear of the column" % size)
		_check(not entry.get_global_rect().intersects(menu._footer.get_children().back().get_global_rect()), "%s: clear of the version" % size)
	menu._open_chapters()
	_check(not entry.visible, "the chapter chooser hides the entry")
	menu._close_chapters()
	_check(entry.visible, "and the title brings it back")
	await _close_menu(menu)

# ------------------------------------------------------------------ tutorial offer

func _fresh_player() -> void:
	_wipe()
	GameSettings.set_tutorial_completed(false)
	GameSettings.set_tutorial_offered(false)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false

## The scene a menu choice loaded; dropped again at once.
func _drop_scene() -> void:
	await _frames(3)
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null
	await _frames(3)

func _check_invite() -> void:
	for how in ["keyboard", "pad", "pointer"]:
		_fresh_player()
		var menu := await _open_menu()
		menu.campaign_button.grab_focus()
		match how:
			"keyboard":
				await _press_key(KEY_ENTER)
			"pad":
				await _press_pad(JOY_BUTTON_A)
			"pointer":
				await _click(menu.campaign_button)
		var invite: Control = menu.tutorial_invite
		_check(invite != null and invite.visible and PlaytestSession.mode != PlaytestSession.Mode.CAMPAIGN, "%s: first Campaign start offers the tutorial" % how)
		_check(_focused() == invite.choices[0], "%s: the tutorial is focused" % how)
		for size in SIZES:
			root.size = size
			await _frames(4)
			for button: Button in invite.choices:
				_check(root.get_visible_rect().encloses(button.get_global_rect()), "%s %s: %s on screen" % [how, size, button.text])
		match how:
			"keyboard":
				await _press_key(KEY_ESCAPE)
			"pad":
				await _press_pad(JOY_BUTTON_B)
			"pointer":
				await _click(invite.choices[2])
		_check(not invite.visible and _focused() == menu.campaign_button and not GameSettings.tutorial_offered(), "%s: back leaves the offer for next time" % how)
		menu.campaign_button.pressed.emit()
		match how:
			"keyboard":
				await _press_key(KEY_DOWN)
				await _press_key(KEY_ENTER)
			"pad":
				await _press_pad(JOY_BUTTON_DPAD_DOWN)
				await _press_pad(JOY_BUTTON_A)
			"pointer":
				await _click(invite.choices[1])
		_check(GameSettings.tutorial_offered(), "%s: skipping is remembered" % how)
		_check(PlaytestSession.mode == PlaytestSession.Mode.CAMPAIGN and not PlaytestSession.tutorial, "%s: skip starts the campaign" % how)
		await _drop_scene()
		await _close_menu(menu)

	_fresh_player()
	var taken := await _open_menu()
	taken.campaign_button.pressed.emit()
	taken.tutorial_invite.choices[0].pressed.emit()
	_check(PlaytestSession.tutorial and PlaytestSession.mode == PlaytestSession.Mode.TRAINING and GameSettings.tutorial_offered(), "the offer starts the tutorial")
	_check(not FileAccess.file_exists(VEYR_SAVE), "and no campaign save")
	await _drop_scene()
	await _close_menu(taken)

	for case in ["offered", "completed", "has a save"]:
		_fresh_player()
		match case:
			"offered":
				GameSettings.set_tutorial_offered(true)
			"completed":
				GameSettings.set_tutorial_completed(true)
			"has a save":
				_check(VeyrChapter.replay(), "a Veyr save to continue")
				VeyrChapter.reset_opening()
		var menu := await _open_menu()
		menu.campaign_button.pressed.emit()
		_check(menu.tutorial_invite == null and PlaytestSession.mode == PlaytestSession.Mode.CAMPAIGN, "no offer when %s" % case)
		await _drop_scene()
		await _close_menu(menu)
	CampaignBook.reset()
