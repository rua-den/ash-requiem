extends "res://tests/playtest/garden_save_base.gd"
## The chapter book: without Seal I the menu has Veyr only; with it Campaign offers a chooser whose Continue,
## Replay and Retry each touch one chapter's save. user:// stand-ins take the Garden's maps and route, so this
## checks the book, not the chapter's content.

const MAP_THREE := "user://iso_garden_book_map3.tscn"
const MAP_FOUR := "user://iso_garden_book_map4.tscn"
const ROUTE := "user://iso_garden_book_route.gd"
const ROUTE_SOURCE := """extends "res://game/campaign/campaign_route.gd"
var run: GardenChapter.Run
var _arena: Node3D

func _init(arena: Node3D, stage: int) -> void:
	_arena = arena
	run = GardenChapter.for_map(stage)

func build_art() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12, 1, 12)
	shape.shape = box
	body.add_child(shape)
	body.position.y = -0.5
	_arena.add_child(body)

func place_player(motor: CharacterBody3D) -> Vector3:
	motor.global_position = Vector3(0, 0.95, 0)
	return motor.global_position

func local_checkpoint() -> String:
	return run.local_checkpoint()

func cleared() -> bool:
	return true
"""

var _fresh_veyr_sha: String

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	IsolatedUserConfig.begin("garden_book")
	GameSettings.set_tutorial_offered(true) # Campaign goes straight in; beta_polish_smoke covers the first-start offer
	PlaytestLogger.log_dir = "user://iso_garden_book_logs"
	_setup("garden_book")
	_stand_ins()
	_test_shipped_state()
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	var sealed := FileAccess.get_file_as_string(_veyr_path)
	await _test_without_seal()
	_store_text(_veyr_path, sealed)
	var veyr := Veyr.new(_veyr_path)
	veyr.load_save()
	_check(veyr.mark_outro_seen(), "fixture Veyr run is finished")
	_veyr_sha = FileAccess.get_sha256(_veyr_path)
	await _test_chooser()
	await _test_garden_arena()
	await _test_bad_saves()
	await _test_veyr_replay_and_results()
	await _test_rebirth_hook()
	_restore_statics()
	_wipe()
	IsolatedUserConfig.end()
	_finish("GARDEN_BOOK_SMOKE")

func _stand_ins() -> void:
	_store_text(ROUTE, ROUTE_SOURCE)
	for entry: Array in [[MAP_THREE, 3], [MAP_FOUR, 4]]:
		_store_text(entry[0], "[gd_scene load_steps=2 format=3]\n\n[ext_resource type=\"PackedScene\" path=\"%s\" id=\"1\"]\n\n[node name=\"Stand\" instance=ExtResource(\"1\")]\ncampaign_stage = %d\n"
			% [PlaytestSession.ARENA_SCENE, entry[1]])
	GardenChapter.map_scenes = {3: MAP_THREE, 4: MAP_FOUR}
	GardenChapter.route_script = ROUTE

func _restore_statics() -> void:
	CampaignBook.reset()
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.map_scenes = {3: GardenChapter.MAP_THREE_SCENE, 4: GardenChapter.MAP_FOUR_SCENE}
	GardenChapter.route_script = GardenChapter.ROUTE_SCRIPT
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	for path: String in [MAP_THREE, MAP_FOUR, ROUTE]:
		DirAccess.remove_absolute(path)

## The shipped flag is on, this smoke leaves the override alone, and no game script writes it.
func _test_shipped_state() -> void:
	_check(CampaignBook.GARDEN_OPEN and not CampaignBook.test_garden_open and CampaignBook.garden_open(),
		"the Garden ships open")
	_check(ResourceLoader.exists(GardenChapter.rebirth_scene), "an open Garden has its rebirth scene")
	var writers: Array[String] = []
	_find_writers("res://game", writers)
	_check(writers.is_empty(), "no game script sets the test override %s" % str(writers))

func _find_writers(folder: String, found: Array[String]) -> void:
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.ends_with(".gd"):
			var source := FileAccess.get_file_as_string(folder.path_join(file_name))
			if source.contains("test_garden_open =") and not source.contains("static var test_garden_open := false"):
				found.append(file_name)
	for sub: String in DirAccess.get_directories_at(folder):
		_find_writers(folder.path_join(sub), found)

func _scene(path: String, before_id: int = 0) -> Node:
	for i in 240:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != before_id \
				and current_scene.scene_file_path == path and current_scene.is_node_ready():
			return current_scene
	_check(false, "scene %s loaded" % path)
	return null

func _menu() -> Node:
	var before := current_scene.get_instance_id() if is_instance_valid(current_scene) else 0
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _scene(PlaytestSession.MENU_SCENE, before)
	await process_frame
	return menu

func _press(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _focus() -> Control:
	return root.gui_get_focus_owner()

## Every file of this smoke in user://, with its bytes.
func _files() -> Dictionary:
	var result: Dictionary = {}
	var prefix := _save_path.get_file().trim_suffix("_garden.cfg")
	for file_name: String in DirAccess.get_files_at("user://"):
		if file_name.begins_with(prefix):
			result[file_name] = FileAccess.get_sha256("user://" + file_name)
	return result

## No Seal I: a fresh install (no save at all) and a player in the middle of Veyr see the menu of the one-chapter
## game, and Campaign goes straight into Veyr.
func _test_without_seal() -> void:
	DirAccess.remove_absolute(_veyr_path)
	await _expect_veyr_only("fresh install", PlaytestSession.CAMPAIGN_INTRO_SCENE)
	_mid_veyr()
	await _expect_veyr_only("mid-Veyr", VeyrChapter.MAP_ONE_SCENE)
	var results := AshResultsScreen.new()
	root.add_child(results)
	_check(not await _garden_offered(results)
		and results.restart_button.get_node(results.restart_button.focus_neighbor_top) == results.menu_button,
		"no Seal I: Veyr Results has its two buttons")
	results.free()

## Opening watched and the first group of map I cleared.
func _mid_veyr() -> void:
	var veyr := Veyr.new(_veyr_path)
	veyr.load_save()
	veyr.complete_opening()
	_veyr_clear(veyr, ["01a"])

func _expect_veyr_only(who: String, destination: String) -> void:
	var menu := await _menu()
	_check(menu.chapter_box == null and menu.buttons.size() == 9
		and menu.campaign_button.get_meta(menu.DESCRIPTION_META).begins_with("Chapter I: Veyr. Play as Kane"),
		who + ": the title screen has its nine buttons and today's Campaign text")
	menu.campaign_button.grab_focus()
	var before := menu.get_instance_id()
	await _press(KEY_ENTER)
	_check(await _scene(destination, before) != null and not CampaignBook.in_garden(), who + ": Campaign goes straight to Veyr")
	_check(not CampaignBook.garden_available() and not FileAccess.file_exists(_save_path), who + ": no Garden, no Garden file")

func _test_chooser() -> void:
	var menu := await _menu()
	# Ten rows: a Seal also brings BOSS REMATCH.
	_check(menu.chapter_box == null and menu.buttons.size() == 10 and menu.rematch_button != null
		and menu.campaign_button.get_meta(menu.DESCRIPTION_META).contains("Chapter II"),
		"with Seal I the title screen only names Chapter II until Campaign is pressed")
	menu.campaign_button.grab_focus()
	var files := _files()
	await _press(KEY_ENTER)
	_check(current_scene == menu and menu.chapter_box.visible and not menu._box.visible, "open: Campaign shows the chooser")
	_check(_files() == files, "opening the chooser writes nothing")
	_check(menu.veyr_continue_button.disabled and menu.veyr_status.text == "Complete" and menu.garden_status.text == "Not started",
		"each chapter says where it stands")
	_check(_focus() == menu.garden_continue_button and not menu.garden_set_aside_button.visible, "focus starts on the next thing to play")
	await _press(KEY_DOWN)
	_check(_focus() == menu.garden_replay_button and menu.chapter_line.text.contains("Veyr is not touched"), "keyboard moves and describes")
	await _press(KEY_DOWN) # Weapons
	await _press(KEY_DOWN) # Back
	await _press(KEY_DOWN)
	_check(_focus() == menu.veyr_replay_button, "the ring skips the disabled Continue")
	await _press(KEY_ESCAPE)
	_check(not menu.chapter_box.visible and menu._box.visible and _focus() == menu.campaign_button, "Escape returns to Campaign")
	await _pad(JOY_BUTTON_B)
	_check(not menu.chapter_box.visible and _focus() == menu.campaign_button, "pad B returns too")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(menu.chapter_box.visible and _focus() == menu.garden_replay_button, "pad A opens, the d-pad moves")
	menu.garden_replay_button.grab_focus()
	var before := menu.get_instance_id()
	await _press(KEY_ENTER)
	await _scene(MAP_THREE, before)
	_veyr_untouched("Garden Replay from the chooser")
	_check(FileAccess.file_exists(_save_path), "Garden Replay writes the Garden save")

func _test_garden_arena() -> void:
	var arena := current_scene
	if arena == null or not arena.get("ready_ok"):
		_check(false, "the Garden arena is ready")
		return
	_check(CampaignBook.in_garden() and arena.campaign_stage == 3 and arena._campaign_route.run == GardenChapter.run
		and PlaytestSession.mode_title(PlaytestSession.mode) == "CAMPAIGN · GARDEN"
		and AshLoadingScreen._destination() == MAP_THREE, "map 3 runs as the Garden")
	var header: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arena.logger.log_path).get_slice("\n", 0))
	_check(header.get("chapter") == "garden_01" and int(header.get("map", 0)) == 3, "the log names the Garden and its map")
	var saved := FileAccess.get_sha256(_save_path)
	arena._on_player_died()
	for i in 4:
		await process_frame
	_check(arena.results.visible and arena.results.find_child("ChapterActionHint", true, false).text.contains("Map III: Ash Road")
		and not arena.results.garden_button.visible, "defeat names the Garden map")
	var before := arena.get_instance_id()
	arena.results.retry_requested.emit()
	arena = await _scene(MAP_THREE, before)
	if arena == null:
		return
	_check(CampaignBook.in_garden() and arena.campaign_stage == 3 and FileAccess.get_sha256(_save_path) == saved, "Retry reloads the Garden")
	arena._on_encounter_completed()
	for i in 4:
		await process_frame
	_check(arena.results.visible and arena.results.title_label.text == AshUiTheme.spaced("CHAPTER COMPLETE")
		and not arena.results.garden_button.visible, "the Garden's own victory offers no Continue")
	before = arena.get_instance_id()
	arena.results.restart_requested.emit()
	arena = await _scene(MAP_THREE, before)
	_check(FileAccess.get_sha256(_save_path) != saved, "Replay from Garden Results starts a new Garden run")
	_veyr_untouched("Garden Replay from Results")

func _test_bad_saves() -> void:
	var menu := await _menu()
	menu._on_campaign()
	GardenChapter.save_path = "user://no_such_folder/garden.cfg"
	for button: Button in [menu.garden_continue_button, menu.garden_replay_button]:
		button.pressed.emit()
		for i in 3:
			await process_frame
		_check(current_scene == menu and menu.chapter_box.visible and menu.garden_status.text.begins_with("Save error"),
			"a failed write stays on the chooser")
	_store_text(_save_path, "not a save [")
	var broken := FileAccess.get_sha256(_save_path)
	GardenChapter.save_path = _save_path
	menu._refresh_chapters()
	_check(menu.garden_set_aside_button.visible and menu.garden_status.text.begins_with("Save error"), "an unreadable save is named")
	for button: Button in [menu.garden_continue_button, menu.garden_replay_button]:
		button.pressed.emit()
		for i in 3:
			await process_frame
		_check(current_scene == menu and FileAccess.get_sha256(_save_path) == broken, "it is neither played nor overwritten")
	menu.garden_set_aside_button.pressed.emit()
	var kept := _files().keys().filter(func(n: String) -> bool: return n.contains(".unreadable-"))
	_check(kept.size() == 1 and _files()[kept[0]] == broken and not FileAccess.file_exists(_save_path)
		and menu.garden_status.text == "Not started", "set aside keeps the old file, on request only")
	# The same button works once the save can be written: Retry reloads the Garden.
	var before := menu.get_instance_id()
	menu.garden_continue_button.pressed.emit()
	await _scene(MAP_THREE, before)
	_check(CampaignBook.in_garden() and FileAccess.file_exists(_save_path), "Continue after the fix enters the Garden")
	_veyr_untouched("the bad Garden saves")

func _test_veyr_replay_and_results() -> void:
	var garden_sha := FileAccess.get_sha256(_save_path)
	var menu := await _menu()
	menu._on_campaign()
	var before := menu.get_instance_id()
	menu.veyr_replay_button.pressed.emit()
	await _scene(PlaytestSession.CAMPAIGN_INTRO_SCENE, before)
	_check(FileAccess.get_sha256(_save_path) == garden_sha, "Veyr Replay leaves the Garden save byte-identical")
	_check(FileAccess.get_sha256(_veyr_path) != _veyr_sha and GardenChapter.unlocked(), "it restarts Veyr and keeps Seal I")
	_mid_veyr()
	menu = await _menu()
	menu.campaign_button.grab_focus()
	await _press(KEY_ENTER)
	_check(menu.chapter_box.visible and _focus() == menu.veyr_continue_button, "a Veyr run under way is the default choice")
	before = menu.get_instance_id()
	await _press(KEY_ENTER)
	_check(await _scene(VeyrChapter.MAP_ONE_SCENE, before) != null and not CampaignBook.in_garden()
		and FileAccess.get_sha256(_save_path) == garden_sha, "Continue goes to Veyr, the Garden save untouched")
	_veyr_sha = FileAccess.get_sha256(_veyr_path)
	# A stand-in arena shows Veyr's victory: every arena wires the Continue button the same way.
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	before = current_scene.get_instance_id()
	change_scene_to_file(MAP_THREE)
	var arena := await _scene(MAP_THREE, before)
	if arena == null:
		return
	var results: AshResultsScreen = arena.results
	results.show_results({"outcome": "VICTORY", "chapter": VeyrChapter.ID, "campaign_stage": 2})
	for i in 3:
		await process_frame
	_check(results.visible and results.garden_button.visible and _focus() == results.garden_button, "Veyr Results offers the Garden")
	_check(not results.progression.visible and not results.review_button.visible, "no receipt means no progression detour")
	var deadline := Time.get_ticks_msec() + 1600
	while not results.accepting_input() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(results.accepting_input(), "the original Results grace has elapsed without bypass")
	await _press(KEY_S)
	_check(_focus() == results.restart_button, "keys walk down the three buttons")
	await _press(KEY_UP)
	_check(_focus() == results.garden_button, "and back up")
	GardenChapter.save_path = "user://no_such_folder/garden.cfg"
	before = arena.get_instance_id()
	var route_calls := [0]
	results.garden_requested.connect(func() -> void: route_calls[0] += 1)
	var saved_files := _files()
	var wallet := _hash_or_empty(SkillProfile.config_path)
	var mastery := _hash_or_empty(AshWeaponMastery.save_path)
	await _press(KEY_ENTER)
	_check(current_scene == arena and results.visible and _focus() == results.garden_button
		and results.find_child("ChapterActionHint", true, false).text.begins_with("GARDEN SAVE ERROR"), "a failed save keeps Results up")
	_check(route_calls[0] == 1 and results.accepting_input() and _files() == saved_files,
		"failed zero-delta route leaves a fresh confirmation ready after release and no altered save")

	# Mapped attack accepts the currently focused action on keydown, letting the route fail while
	# the key is genuinely held. A corrected save path must not turn held/echo input into a route.
	var old_key := InputSettings.current_key("attack")
	_check(InputSettings.set_binding("attack", KEY_F8).is_empty(), "remapped confirm can exercise hold on failure")
	await _held_key(KEY_F8, true)
	_check(route_calls[0] == 2 and not results.accepting_input() and Input.is_action_pressed("attack")
		and results.find_child("ChapterActionHint", true, false).text.begins_with("GARDEN SAVE ERROR"),
		"route failure while accepting key is down retains release latch")
	GardenChapter.save_path = _save_path
	await _held_key(KEY_F8, true, true)
	await _press(KEY_ENTER)
	_check(route_calls[0] == 2 and current_scene == arena and not results.progression.visible and _files() == saved_files,
		"echo and another accept while the first key is held do not dispatch or modify saves")
	await _held_key(KEY_F8, false)
	InputSettings.set_binding("attack", old_key)
	_check(results.accepting_input(), "release permits fresh retry without a second artificial cooldown")
	# No wall sleep or _shown_msec override: a fresh Enter after release must follow the original route.
	await _press(KEY_ENTER)
	await _scene(MAP_THREE, before)
	_check(route_calls[0] == 3 and CampaignBook.in_garden() and FileAccess.get_sha256(_save_path) == garden_sha,
		"fresh Continue resumes the same Garden exactly once")
	_check(_hash_or_empty(SkillProfile.config_path) == wallet and _hash_or_empty(AshWeaponMastery.save_path) == mastery,
		"failed and recovered route award no currency or mastery")
	_veyr_untouched("Continue to the Garden")

func _hash_or_empty(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""

func _held_key(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func _test_rebirth_hook() -> void:
	var run: Run = _open()
	_clear_all(run, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	_check(run.change_map(4), "fixture reaches map 4")
	_clear_all(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	var shipped := GardenChapter.rebirth_scene
	GardenChapter.rebirth_scene = ""
	_check(GardenChapter.resume() == OK and GardenChapter.destination() == MAP_FOUR, "without a rebirth scene: the boss map")
	var results := AshResultsScreen.new()
	root.add_child(results)
	_check(await _garden_offered(results), "a waiting rebirth is offered from Veyr Results")
	var menu := await _menu()
	menu._on_campaign()
	_check(menu.garden_replay_button.disabled and not menu._chapter_ring.has(menu.garden_replay_button)
		and not menu.garden_continue_button.disabled,
		"a waiting rebirth cannot be replayed away")
	GardenChapter.rebirth_scene = "res://rebirth.tscn"
	_check(GardenChapter.resume() == OK, "the menu dropped the run; Continue reads it again")
	_check(GardenChapter.destination() == "res://rebirth.tscn", "a pending rebirth goes to the G9 scene")
	_check(GardenChapter.run.finish_rebirth() and GardenChapter.destination() == MAP_FOUR, "and only while pending")
	_check(not await _garden_offered(results) and _focus() == results.menu_button
		and results.restart_button.get_node(results.restart_button.focus_neighbor_top) == results.menu_button,
		"a finished Garden has no Continue on Veyr Results")
	menu._refresh_chapters()
	_check(menu.garden_continue_button.disabled and not menu.garden_replay_button.disabled, "it is replayed from the chooser")
	GardenChapter.save_path = "user://no_such_folder/garden.cfg"
	_check(await _garden_offered(results), "no Garden save: offered")
	GardenChapter.save_path = _veyr_path # Not a Garden save: reads as an unreadable one.
	_check(await _garden_offered(results), "an unreadable Garden save: offered, Continue names the error")
	GardenChapter.save_path = _save_path
	_veyr_untouched("the Results looks")
	results.free()
	_check(GardenChapter.resume() == OK and GardenChapter.destination() == MAP_THREE
		and GardenChapter.run.has_entitlement(Run.SEAL_II), "a finished chapter starts over and keeps Seal II")
	GardenChapter.rebirth_scene = shipped

## Shows Veyr's victory on a bare Results screen; true when it offers the Garden.
func _garden_offered(results: AshResultsScreen) -> bool:
	results.show_results({"outcome": "VICTORY", "chapter": VeyrChapter.ID})
	for i in 3:
		await process_frame
	return results.garden_button.visible
