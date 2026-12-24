extends "res://tests/playtest/garden_save_base.gd"
## Chapter III in the book: before Kagari's rebirth the menu and Results say nothing of it; after it, the chooser has a third
## chapter, Garden Results lead down, a lost run names its map and tip, and the ending survives a quit. Also the
## subtitles' queue. The arena is the real map with the stand-ins of morthis_stubs.

const StandIns := preload("res://tests/playtest/support/morthis_stubs/stand_ins.gd")
const MRun := preload("res://game/campaign/morthis/logic/run.gd")

var _morthis_path: String
var _garden_sha: String

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	IsolatedUserConfig.begin("morthis_book")
	PlaytestLogger.log_dir = "user://iso_morthis_book_logs"
	_setup("morthis_book")
	_morthis_path = _save_path.replace("_garden.cfg", "_morthis.cfg")
	var run: Run = _open()
	_clear_all(run, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	run.change_map(4)
	_clear_all(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	_check(run.finish_rebirth(), "fixture Garden save holds the rebirth")
	_garden_sha = FileAccess.get_sha256(_save_path)
	StandIns.use()
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	MorthisChapter.save_path = _morthis_path
	await _subtitles()
	GardenChapter.save_path = _save_path + ".none"
	await _locked()
	GardenChapter.save_path = _save_path
	await _chooser()
	await _results()
	await _ending()
	_veyr_untouched("chapter III's menus")
	_check(FileAccess.get_sha256(_save_path) == _garden_sha, "the Garden save is byte-identical")
	StandIns.restore()
	CampaignBook.reset()
	MorthisChapter.save_path = MorthisChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("MORTHIS_BOOK_SMOKE")

func _subtitles() -> void:
	var lines := AshCampaignSubtitles.new()
	root.add_child(lines)
	lines.say("KANE", "One.", 0.2)
	lines.say("KAGARI", "Two.", 0.2)
	_check(lines.line() == "One." and lines.speaker() == "KANE" and lines.pending() == 1, "one line at a time")
	await process_frame
	var box := lines.box()
	_check(absf(box.get_center().x - root.get_visible_rect().size.x * 0.5) < 2.0
		and box.get_center().y > root.get_visible_rect().size.y * 0.7, "the line sits low and centred " + str(box))
	paused = true
	await _frames(30)
	_check(lines.line() == "One.", "pause stops its clock")
	paused = false
	await _frames(30)
	_check(lines.line() == "Two." and lines.speaker() == "KAGARI" and lines.pending() == 0, "then the next")
	lines.clear()
	_check(lines.line().is_empty() and lines.pending() == 0, "clear empties it")
	lines.free()

func _scene(path: String, before_id: int = 0) -> Node:
	for i in 600:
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

## A Results screen showing `summary`.
func _shown(results: AshResultsScreen, summary: Dictionary) -> void:
	results.show_results(summary)
	for i in 3:
		await process_frame

func _locked() -> void:
	_check(CampaignBook.MORTHIS_OPEN and not CampaignBook.morthis_available(), "chapter III waits for the rebirth")
	var menu := await _menu()
	_check(not menu.campaign_button.get_meta(menu.DESCRIPTION_META).contains("Morthis"), "locked: today's title text")
	menu._on_campaign()
	_check(menu.chapter_box.visible and menu.morthis_continue_button == null and menu.morthis_status == null
		and menu.veyr_continue_button.get_parent() == menu.chapter_box, "locked: the two-chapter chooser")
	var results := AshResultsScreen.new()
	root.add_child(results)
	await _shown(results, {"outcome": "VICTORY", "chapter": GardenChapter.ID})
	_check(not results.morthis_button.visible and results.title_label.text == AshUiTheme.spaced("CHAPTER COMPLETE"),
		"locked: the Garden ends as before")
	results.free()

func _chooser() -> void:
	var menu := await _menu()
	_check(menu.campaign_button.get_meta(menu.DESCRIPTION_META).contains("Chapter III"), "open: the title names it")
	menu._on_campaign()
	await process_frame
	_check(menu.morthis_status.text == "Not started" and menu._chapter_ring.has(menu.morthis_continue_button)
		and menu._chapter_ring.has(menu.morthis_replay_button) and not menu.morthis_set_aside_button.visible,
		"a third chapter")
	var box: Control = menu.chapter_box
	_check(box.get_global_rect().position.y >= 0.0 and box.get_global_rect().end.y <= root.get_visible_rect().size.y,
		"the three fit on the screen " + str(box.get_global_rect()))
	_store_text(_morthis_path, "not a save [")
	menu._refresh_chapters()
	_check(menu.morthis_status.text.begins_with("Save error") and menu.morthis_set_aside_button.visible, "unreadable is named")
	menu.morthis_set_aside_button.pressed.emit()
	_check(not FileAccess.file_exists(_morthis_path) and menu.morthis_status.text == "Not started", "and set aside")
	var before := menu.get_instance_id()
	menu.morthis_replay_button.pressed.emit()
	await _scene(MorthisChapter.MAP_FIVE_SCENE, before)
	_check(CampaignBook.in_morthis() and FileAccess.file_exists(_morthis_path)
		and PlaytestSession.mode_title(PlaytestSession.mode) == "CAMPAIGN · THE DEAD CITY", "Replay starts Morthis")

func _results() -> void:
	var arena := current_scene
	if arena == null or not arena.get("ready_ok"):
		_check(false, "the Morthis arena is ready")
		return
	arena._on_player_died()
	for i in 5:
		await process_frame
	var hint: String = arena.results.find_child("ChapterActionHint", true, false).text
	_check(arena.results.visible and hint.contains("Far Gate") and hint.contains("Map V: Morthis"), "defeat names it: " + hint)
	_check(arena.results._defeat_tip_label.text == "Hold them with Kagari, then use the heavy.", "her tip when she was not used")
	var results := AshResultsScreen.new()
	root.add_child(results)
	await _shown(results, {"outcome": "VICTORY", "chapter": GardenChapter.ID})
	_check(results.morthis_button.visible and results.morthis_button.text == "CONTINUE TO THE DEAD CITY"
		and root.gui_get_focus_owner() == results.morthis_button, "the Garden leads down")
	await _shown(results, {"outcome": "VICTORY", "chapter": MorthisChapter.ID})
	_check(not results.morthis_button.visible and not results.garden_button.visible
		and results.find_child("ChapterActionHint", true, false).text.contains("Morthis"), "Morthis's own victory")
	results.free()
	# The Garden's button does what it says, from any arena.
	var before := arena.get_instance_id()
	arena.results.morthis_requested.emit()
	arena = await _scene(MorthisChapter.MAP_FIVE_SCENE, before)
	_check(arena != null and CampaignBook.in_morthis(), "Continue goes to Morthis")

func _ending() -> void:
	var run := MRun.new(_morthis_path)
	run.load_save()
	for id: String in ["10a", "10b", "10c", "10d", "10e", "10f", "10z"]:
		_fell(run, id)
	_check(run.ending_pending, "fixture: the ending waits")
	var menu := await _menu()
	menu._on_campaign()
	_check(menu.morthis_status.text == "The ending is waiting" and menu.morthis_replay_button.disabled,
		"a waiting ending cannot be replayed away")
	var before := menu.get_instance_id()
	menu.morthis_continue_button.pressed.emit()
	var scene := await _scene(MorthisChapter.ending_scene, before)
	if scene == null:
		return
	_check(scene.line_label.text == "The dead lie down" and scene.title_label.visible, "the title card")
	before = scene.get_instance_id()
	change_scene_to_file(PlaytestSession.MENU_SCENE)  # quit halfway
	await _scene(PlaytestSession.MENU_SCENE, before)
	_check(MorthisChapter.peek().ending_pending and MorthisChapter.resume() == OK
		and MorthisChapter.destination() == MorthisChapter.ending_scene, "pending survives a quit")
	before = current_scene.get_instance_id()
	change_scene_to_file(MorthisChapter.ending_scene)
	scene = await _scene(MorthisChapter.ending_scene, before)
	var seen: Array[String] = []
	while scene.beat < scene.BEATS.size() - 1:
		seen.append(scene.line_label.text)
		scene.advance(5.0)
	_check(seen.size() == 13 and seen[1].begins_with("MORTHIS:") and seen[12].contains("You said the road"), "all the lines")
	before = scene.get_instance_id()
	scene.advance(5.0)
	await _scene(PlaytestSession.MENU_SCENE, before)
	var after := MorthisChapter.peek()
	_check(after.chapter_complete and not after.ending_pending, "watched: written once, back at the menu")

func _fell(run: MRun, group_id: String) -> void:
	run.activate(group_id)
	for actor: Dictionary in run.actors(group_id):
		run.register_spawn(actor["id"], run.active_attempt)
		run.record_death(actor["id"], run.active_attempt)
