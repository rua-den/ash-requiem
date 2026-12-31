extends SmokeBase
## R02-05 chapter Style Rank: retry, death, cold Continue and replay never count a map twice, the best rank persists,
## the store survives a corrupt file, and the scored Lab writes nothing. Run states are fixtures made through the
## chapters' own save calls; no fight is played.

const STYLE_PATH := "res://game/style/chapter/chapter_style.gd"
const RULES_PATH := "res://game/style/chapter/chapter_style_rules.tres"
const RANKS: Array[String] = ["D", "C", "B", "A", "S", "SS"]

class FakeRun extends RefCounted:
	var cleared_groups: Dictionary = {}
	var chapter_complete := false

var _style: GDScript
var _path := ""

func _run() -> void:
	IsolatedUserConfig.begin("chapter_style")
	if not ResourceLoader.exists(STYLE_PATH):
		_check(false, "chapter style recorder exists")
		IsolatedUserConfig.end()
		_finish("CHAPTER_STYLE_SMOKE")
		return
	_style = load(STYLE_PATH)
	var old_path: String = _style.save_path
	_path = "user://chapter_style_smoke_%d.cfg" % OS.get_process_id()
	_style.save_path = _path
	_wipe(_path)
	_rules()
	_store()
	await _two_maps()
	await _preview_keeps_nothing()
	await _arena_lifecycle()
	await _lab_writes_nothing()
	_wipe(_path)
	_style.save_path = old_path
	IsolatedUserConfig.end()
	_finish("CHAPTER_STYLE_SMOKE")

func _wipe(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _best(chapter: StringName) -> int:
	return int(_style.read_state().best.get(String(chapter), -1))

func _map_rank(chapter: StringName, stage: int) -> int:
	return int(_style.read_state().maps.get(String(chapter), {}).get(stage, -1))

func _stats(rank: int) -> AshRunStats:
	var stats := AshRunStats.new()
	_earn(stats, rank)
	return stats

## The reading the arena's Style wiring hands the run stats.
func _earn(stats: AshRunStats, rank: int) -> void:
	stats.observe_style({"rank_index": rank, "rank": RANKS[rank], "best_combo": 4})

func _rules() -> void:
	var rules: Resource = load(RULES_PATH)
	_check(rules.status == "PROVISIONAL", "the formula is labelled PROVISIONAL")
	_check(rules.aggregate([3]) == 3 and rules.aggregate([2, 4]) == 3 and rules.aggregate([2, 5]) == 3,
		"mean of the map ranks, rounded down")

func _store() -> void:
	_check(_style.read_state() == {"best": {}, "maps": {}}, "missing file loads empty")
	_write_text(_path, "[chapter_style\nnot a config \u0001")
	_check(_style.read_state() == {"best": {}, "maps": {}}, "corrupt file loads empty")
	var cfg := ConfigFile.new()
	cfg.set_value("chapter_style", "schema", 1)
	cfg.set_value("chapter_style", "revision", "Chapter Style R01")
	cfg.set_value("chapter_style", "serial", 1)
	cfg.set_value("chapter_style", "state", {"best": {"veyr_01": 99}, "maps": {}})
	cfg.save(_path)
	_check(_style.read_state() == {"best": {}, "maps": {}}, "out-of-range rank loads empty")
	cfg.set_value("chapter_style", "state", {"best": {"veyr_01": "S"}, "maps": {"veyr_01": [1]}})
	cfg.save(_path)
	_check(_style.read_state() == {"best": {}, "maps": {}}, "wrong types load empty")
	_wipe(_path)

## One map of a two-map chapter, the way the arena holds it: in the tree while played, freed on leaving.
func _visit(run: FakeRun, stage: int, rank: int) -> Node:
	var node: Node = _style.new(&"veyr_01", stage, run, _stats(rank))
	root.add_child(node)
	return node

func _two_maps() -> void:
	_wipe(_path)
	var run := FakeRun.new()
	var first := _visit(run, 1, 2)
	run.cleared_groups["01a"] = true
	first.free()
	_check(_map_rank(&"veyr_01", 1) == 2 and _best(&"veyr_01") == -1, "leaving a map keeps its rank, no best yet")
	_visit(run, 1, 2).free()
	_visit(run, 1, 0).free()
	_check(_map_rank(&"veyr_01", 1) == 2, "a revisit neither adds to nor lowers the map")
	var last := _visit(run, 2, 4)
	run.chapter_complete = true
	var summary := {"outcome": "VICTORY"}
	last.settle(summary)
	_check(summary.get("chapter_style", {}) == {"rank": "A", "best": "A", "is_new_best": true},
		"B and S maps make an A chapter: %s" % [summary.get("chapter_style")])
	# Replay resets the run before the won arena leaves the tree.
	run.chapter_complete = false
	run.cleared_groups.clear()
	last.free()
	var again := _visit(run, 1, 1)
	_check(_map_rank(&"veyr_01", 1) == -1 and _map_rank(&"veyr_01", 2) == -1 and _best(&"veyr_01") == 3,
		"a new run starts the maps over and keeps the best")
	run.cleared_groups["01a"] = true
	run.chapter_complete = true
	summary = {"outcome": "VICTORY"}
	again.settle(summary)
	_check(summary.get("chapter_style", {}) == {"rank": "C", "best": "A", "is_new_best": false},
		"a weaker replay keeps the best: %s" % [summary.get("chapter_style")])
	again.free()
	await process_frame

## F6 on a map scene: the chapter's own run has no file, so neither has its Style.
func _preview_keeps_nothing() -> void:
	_wipe(_path)
	var kept := FakeRun.new()
	var node := _visit(kept, 1, 3)
	kept.cleared_groups["01a"] = true
	node.free()
	var before := FileAccess.get_file_as_bytes(_path)
	for won: bool in [false, true]:
		var preview := VeyrChapter.Run.new()
		preview.chapter_complete = won
		var shown: Node = _style.new(&"veyr_01", 1, preview, _stats(5))
		root.add_child(shown)
		var summary := {"outcome": "VICTORY"}
		shown.settle(summary)
		shown.free()
		_check(not summary.has("chapter_style"), "a previewed map shows no chapter rank")
	_check(not before.is_empty() and FileAccess.get_file_as_bytes(_path) == before,
		"a preview neither clears nor writes the real record")
	_check(_style.standing(&"veyr_01") == {}, "no standing before a chapter is won")
	await process_frame

func _boot_foundry() -> Node:
	change_scene_to_file(BragorChapter.MAP)
	await scene_changed
	await _frames(10)
	return current_scene

func _results(arena: Node) -> AshResultsScreen:
	for i in 20:
		if arena.results.visible:
			break
		await process_frame
	await process_frame  # let the deferred focus grab land before the smoke leaves the screen
	return arena.results

func _clear_room(run: BragorChapter.Run, room: int) -> void:
	for i: int in run.ACTORS[room].size():
		_check(run.accept_actor(room, run.ACTORS[room][i], i == run.ACTORS[room].size() - 1), "fixture room credit")

func _arena_lifecycle() -> void:
	_wipe(_path)
	var old_save := BragorChapter.save_path
	BragorChapter.save_path = "user://chapter_style_foundry_%d.cfg" % OS.get_process_id()
	_wipe(BragorChapter.save_path)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.fixed_seed = 92
	CampaignBook.chapter = BragorChapter.ID
	BragorChapter.run = BragorChapter.Run.new(BragorChapter.save_path)
	_check(BragorChapter.run.start_new(), "isolated IV run")

	var arena := await _boot_foundry()
	_clear_room(BragorChapter.run, 0)
	_earn(arena.stats, 4)
	arena.restart()
	await scene_changed
	await _frames(10)
	arena = current_scene
	_check(_map_rank(BragorChapter.ID, 6) == 4 and _best(BragorChapter.ID) == -1, "Retry keeps the map's S, no best yet")

	_earn(arena.stats, 1)
	arena._on_player_died()
	var screen := await _results(arena)
	_check(screen.visible and not screen._chapter_style_row.visible, "death shows no chapter rank")
	arena.restart()
	await scene_changed
	await _frames(10)
	_check(_map_rank(BragorChapter.ID, 6) == 4 and _best(BragorChapter.ID) == -1, "death neither lowers nor banks")

	# Cold Continue: the arena and the in-memory run are gone, only the files remain.
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN  # picked again on the menu, which leaves for the Lab's mode
	CampaignBook.chapter = BragorChapter.ID
	BragorChapter.run = BragorChapter.peek()
	_check(BragorChapter.run.rooms == 1, "the run resumes with its cleared room")
	arena = await _boot_foundry()
	_check(arena.stats.best_rank_index == 0 and BragorChapter.run.rooms == 1, "a fresh meter on the saved run")
	_clear_room(BragorChapter.run, 1)
	_check(BragorChapter.run.inspect_mark() and BragorChapter.run.subdue() and BragorChapter.run.finish_ending(), "fixture ending")
	_earn(arena.stats, 2)
	arena._on_encounter_completed()
	screen = await _results(arena)
	_check(screen._chapter_style_row.visible and screen._chapter_rank_label.text == "S"
		and screen._chapter_best_label.text == "BEST S" and screen._chapter_new_best.visible,
		"the chapter's end shows its S as a new best")
	_check(not "Style" in screen._chapter_combat_note.text and "Best combo 4" in screen._chapter_combat_note.text,
		"one Style rank on the screen: %s" % screen._chapter_combat_note.text)
	_check(_best(BragorChapter.ID) == 4 and not screen._seal_col.visible and screen.economy_box.visible == false,
		"best persisted; no Lab seal and no reward")
	for dimensions: Vector2i in [Vector2i(1024, 576), Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = dimensions
		await process_frame
		await process_frame
		_check(root.get_visible_rect().encloses(screen._panel.get_global_rect()), "%s panel fits" % dimensions)

	# Replay, a weaker clear, then a second look at the finished run (quit during an ending).
	_check(CampaignBook.chapter == BragorChapter.ID and BragorChapter.run.start_new(), "replay")
	arena.restart()
	await scene_changed
	await _frames(10)
	arena = current_scene
	_check(_map_rank(BragorChapter.ID, 6) == -1 and _best(BragorChapter.ID) == 4, "Replay starts over, best kept")
	_clear_room(BragorChapter.run, 0)
	_clear_room(BragorChapter.run, 1)
	_check(BragorChapter.run.inspect_mark() and BragorChapter.run.subdue() and BragorChapter.run.finish_ending(), "fixture ending")
	_earn(arena.stats, 1)
	arena._on_encounter_completed()
	screen = await _results(arena)
	_check(screen._chapter_rank_label.text == "C" and screen._chapter_best_label.text == "BEST S"
		and not screen._chapter_new_best.visible, "a weaker replay shows C against the standing S")
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	_check(_map_rank(BragorChapter.ID, 6) == 1 and _best(BragorChapter.ID) == 4, "leaving Results changes nothing")

	_wipe(BragorChapter.save_path)
	BragorChapter.save_path = old_save
	BragorChapter.reset()
	CampaignBook.reset()

func _lab_writes_nothing() -> void:
	_wipe(_path)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	change_scene_to_file("res://game/playtest/playtest_arena.tscn")
	await scene_changed
	await _frames(10)
	_earn(current_scene.stats, 4)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	_check(not FileAccess.file_exists(_path), "the scored Lab writes no chapter record")
