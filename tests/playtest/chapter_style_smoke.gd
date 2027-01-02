extends SmokeBase
## R02-05 chapter Style Rank: retry, death, cold Continue and replay never count a map twice, the best rank persists,
## the store survives a corrupt file, and the scored Lab writes nothing. The chapter reward is paid once, a better rank
## pays only the difference, previews and practice pay nothing and an unreadable profile is left alone. Run states are
## fixtures made through the chapters' own save calls; no fight is played.

const VeyrJourney := preload("res://tests/playtest/support/veyr_journey.gd")
const STYLE_PATH := "res://game/style/chapter/chapter_style.gd"
const RULES_PATH := "res://game/style/chapter/chapter_style_rules.tres"
const RANKS: Array[String] = ["D", "C", "B", "A", "S", "SS"]

class FakeRun extends RefCounted:
	var cleared_groups: Dictionary = {}
	var chapter_complete := false
	var ending_pending := false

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
	await _old_profile()
	await _rewards()
	await _unreadable_profile()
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
	_check(range(RANKS.size()).map(func(rank: int) -> int: return rules.cinder_reward(rank)) == [0, 0, 0, 20, 40, 80],
		"only the top three ranks pay, cumulatively")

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
	_check(summary.get("chapter_style", {}) == {"rank": "A", "best": "A", "is_new_best": true, "cinders": 20,
		"reward_unsaved": false},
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
	_check(summary.get("chapter_style", {}) == {"rank": "C", "best": "A", "is_new_best": false, "cinders": 0,
		"reward_unsaved": false},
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
	_fresh_profile()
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
	_check(not FileAccess.file_exists(SkillProfile.config_path) and _balance() == 0, "a preview pays nothing")
	_check(_style.standing(&"veyr_01") == {}, "no standing before a chapter is won")
	await process_frame

func _fresh_profile() -> void:
	_wipe(SkillProfile.config_path)
	SkillRuntime.profile = null

## Cinders as a new session would read them.
func _balance() -> int:
	return SkillProfile.load_profile().cinders

## A new one-map run of `chapter` won at `rank`, shown on Results. Returns what Results are handed.
func _win(rank: int, chapter: StringName = &"veyr_01") -> Dictionary:
	var run := FakeRun.new()
	var node: Node = _style.new(chapter, 1, run, _stats(rank))
	root.add_child(node)
	run.cleared_groups["01a"] = true
	run.chapter_complete = true
	var summary := {"outcome": "VICTORY"}
	node.settle(summary)
	node.free()
	return summary.get("chapter_style", {})

## A profile written before chapter rewards existed.
func _old_profile() -> void:
	_fresh_profile()
	var cfg := ConfigFile.new()
	cfg.set_value("skills", "version", 1)
	cfg.set_value("skills", "cinders", 137)
	cfg.set_value("skills", "unlocked", {})
	cfg.set_value("skills", "mastery_xp", {"edge": 12})
	cfg.set_value("skills", "presets", {"kane": {"0": {}}})
	cfg.set_value("skills", "weapon_levels", {"vesper": 2})
	cfg.save(SkillProfile.config_path)
	var before := FileAccess.get_file_as_bytes(SkillProfile.config_path)
	var profile := SkillProfile.load_profile()
	_check(profile.cinders == 137 and profile.mastery_xp == {"edge": 12} and profile.weapon_levels == {"vesper": 2}
		and profile.presets == {"kane": {"0": {}}} and profile.chapter_rewards.is_empty(), "an old profile loads unchanged")
	_check(FileAccess.get_file_as_bytes(SkillProfile.config_path) == before, "loading writes nothing")
	_check(_win(1).get("cinders") == 0 and FileAccess.get_file_as_bytes(SkillProfile.config_path) == before,
		"a rank that pays nothing leaves the profile alone")
	_wipe(_path)
	_check(_win(3).get("cinders") == 20, "an old profile is paid")
	var paid := SkillProfile.load_profile()
	_check(paid.cinders == 157 and paid.chapter_rewards == {"veyr_01": 20} and paid.mastery_xp == {"edge": 12}
		and paid.weapon_levels == {"vesper": 2} and paid.presets == {"kane": {"0": {}}},
		"paying keeps everything else")

	_check(_win(4).get("cinders") == 20, "old profile: improving from A to S pays only 20")
	_check(_intact(SkillProfile.load_profile()), "S leaves 177 and a 40-Cinder ledger")
	await _profile_through_modes()

func _intact(profile: SkillProfile) -> bool:
	return profile.cinders == 177 and profile.chapter_rewards == {"veyr_01": 40} \
		and profile.weapon_levels == {"vesper": 2} and profile.presets == {"kane": {"0": {}}} \
		and profile.mastery_xp.get("edge") == 12 and profile.mastery_xp.get("vigil", 0) == 0 and profile.mastery_xp.get("pyre", 0) == 0

## Exercise the real UI profile readers and a scored Lab writer before cold-resuming Veyr.
## A zero-soul defeat intentionally pays zero; its deferred profile write must keep the campaign rewards.
func _profile_through_modes() -> void:
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _frames(3)
	var menu: Variant = current_scene
	menu._armory_button.pressed.emit()
	await _frames(2)
	_check(menu.armory.visible and _intact(menu.armory.progress.profile), "Armory opens with paid balance and upgrades")
	menu.armory.close()
	menu._skill_button.pressed.emit()
	await _frames(2)
	_check(menu.skill_tree.visible and _intact(menu.skill_tree.profile), "Skill Tree opens the same saved economy")
	menu.skill_tree.close()
	PlaytestSession.intro_seen = true
	menu.challenge_button.pressed.emit()
	await _frames(2)
	menu.character_select.continue_button.pressed.emit()
	await _frames(2)
	menu.loadout_picker._confirm.pressed.emit()
	if not await _wait_scene(PlaytestSession.ARENA_SCENE):
		_check(false, "loadout confirmation opens the scored Lab")
		return
	var lab: Variant = current_scene
	_check(PlaytestSession.mode == PlaytestSession.Mode.PLAY and not PlaytestSession.endless, "scored Lab")
	lab._on_player_died()  # settlement fixture, no souls absorbed or mastery earned
	var screen := await _results(lab)
	var report: Dictionary = lab._last_summary.get("economy", {})
	_check(screen.visible and report.get("cinders", {}).get("total", -1) == 0 and _intact(SkillProfile.load_profile()),
		"Lab settlement paid zero and kept the balance, ledger, Mastery, upgrade and preset")
	var expires := Time.get_ticks_msec() + 3000
	while not screen.accepting_input() and Time.get_ticks_msec() < expires:
		await process_frame
	_check(screen.accepting_input() and screen.restart_button.text == "MAIN MENU", "result offers Main Menu after grace")
	screen.restart_button.pressed.emit()
	if not await _wait_scene(PlaytestSession.MENU_SCENE):
		_check(false, "Lab results return to title")
		return
	var before: String = VeyrChapter.save_path
	VeyrChapter.save_path = "user://chapter_style_replay_%d.cfg" % OS.get_process_id()
	_wipe(VeyrChapter.save_path)
	var parked := VeyrChapter.Run.new(VeyrChapter.save_path)
	_check(parked.start_new() and parked.complete_opening(), "park Veyr beyond the films")
	CampaignBook.reset()
	SkillRuntime.profile = null
	_style._paid_now.clear()  # emulate a cold process; no in-memory payout or skill profile
	current_scene.campaign_button.pressed.emit()
	if await _wait_scene(VeyrChapter.MAP_ONE_SCENE):
		_check(VeyrChapter.run.run_id == parked.run_id and _intact(SkillRuntime.current_profile()),
			"cold Campaign opens the saved replay and skill profile")
		await _cold_veyr_clear()
	else:
		_check(false, "cold Campaign reopens Veyr")
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	_wipe(VeyrChapter.save_path)
	VeyrChapter.save_path = before
	_check(_win(1).get("cinders") == 0 and _intact(SkillProfile.load_profile()), "lower rank pays zero too")

## Use the existing encounter fixture to give a cold, real two-map replay S on both maps.
func _cold_veyr_clear() -> void:
	var arena: Variant = current_scene
	_earn(arena.stats, 4)
	var journey := VeyrJourney.new(self, arena, _check)
	if not await journey.cross() or not await _wait_scene(VeyrChapter.MAP_TWO_SCENE):
		_check(false, "fixture crossed to map II")
		return
	arena = current_scene
	_earn(arena.stats, 4)
	journey = VeyrJourney.new(self, arena, _check)
	if not await journey.forge(false):
		_check(false, "fixture reached Varkhan")
		return
	journey.route.field.boss.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _frames(5)
	journey.route._finish_outro()
	var screen := await _results(arena)
	var rank: Dictionary = arena._last_summary.get("chapter_style", {})
	_check(screen.visible and rank.get("rank") == "S" and rank.get("cinders") == 0 and not screen._chapter_reward.visible
		and _intact(SkillProfile.load_profile()), "cold replay S Results: no further payout and profile intact: %s" % rank)

func _wait_scene(path: String) -> bool:
	for tick in 2400:
		if current_scene != null and current_scene.scene_file_path == path \
				and (path == PlaytestSession.MENU_SCENE or current_scene.get("ready_ok") == true):
			await _frames(3)
			return true
		await physics_frame
	return false

func _rewards() -> void:
	_wipe(_path)
	_fresh_profile()
	_check(_win(2).get("cinders") == 0 and _balance() == 0, "B pays nothing")
	_check(_win(3).get("cinders") == 20 and _balance() == 20, "first A pays 20")
	_check(_win(3).get("cinders") == 0 and _balance() == 20, "replaying the A pays nothing")
	SkillRuntime.profile = null
	_check(_win(3).get("cinders") == 0 and _balance() == 20, "nor after a reload")
	_check(_win(4).get("cinders") == 20 and _balance() == 40, "improving to S pays the difference")
	_check(_win(5).get("cinders") == 40 and _balance() == 80, "SS pays the rest")
	_check(_win(5).get("cinders") == 0 and _win(0).get("cinders") == 0 and _balance() == 80, "never more than 80")
	_wipe(_path)
	_check(_win(5).get("cinders") == 0 and _balance() == 80, "a lost style file cannot pay again")
	_check(_win(4, &"garden").get("cinders") == 40 and _balance() == 120, "each chapter pays its own")

	# A best kept from before rewards existed is owed on the next clear, whatever its rank.
	_fresh_profile()
	_style._write({"best": {"veyr_01": 4}, "maps": {}})
	_check(_win(1).get("cinders") == 40 and _balance() == 40, "the standing best pays")

	# Finale: no Results. Leaving the arena with the ending pending pays, and the epilogue can say how much.
	_wipe(_path)
	_fresh_profile()
	var run := FakeRun.new()
	var node := _visit(run, 1, 4)
	run.cleared_groups["01a"] = true
	run.ending_pending = true
	node.free()
	_check(_balance() == 40 and _style.standing(&"veyr_01") == {"rank": "S", "best": "S", "cinders": 40},
		"a chapter that ends without Results is paid: %s" % [_style.standing(&"veyr_01")])
	_check(_style.standing(&"veyr_01").cinders == 40 and _balance() == 40, "reading the standing pays nothing")
	var again := _visit(run, 1, 4)
	again.record()
	again.free()
	_check(_balance() == 40, "recording the same finished run again pays nothing")
	await process_frame

func _unreadable_profile() -> void:
	for text: String in ["[skills\nnot a config \u0001", "[skills]\n\nversion=99\ncinders=5\n"]:
		_wipe(_path)
		_fresh_profile()
		_write_text(SkillProfile.config_path, text)
		var before := FileAccess.get_file_as_bytes(SkillProfile.config_path)
		var result := _win(4)
		_check(result.get("reward_unsaved") == true and result.get("cinders") == 0, "an unreadable profile is not paid")
		_check(FileAccess.get_file_as_bytes(SkillProfile.config_path) == before, "and is not overwritten")

	# A save that fails leaves the reward owed for the next clear.
	_wipe(_path)
	_fresh_profile()
	var old_path := SkillProfile.config_path
	SkillProfile.config_path = "user://chapter_style_no_such_dir/skills.cfg"
	var failed := _win(4)
	_check(failed.get("reward_unsaved") == true and SkillRuntime.current_profile().cinders == 0
		and SkillRuntime.current_profile().chapter_rewards.is_empty(), "a failed save pays nothing in memory either")
	SkillProfile.config_path = old_path
	_check(_win(1).get("cinders") == 40 and _balance() == 40, "the next clear pays it")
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
	_fresh_profile()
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
		and screen._chapter_best_label.text == "BEST S", "Results still shows chapter rank and standing best")
	while not screen.accepting_input():
		await process_frame
	var chosen := screen.bragor_button if screen.bragor_button.visible else screen.review_button
	chosen.pressed.emit()
	await _frames(2)
	var shown := ""
	for label: Label in screen.progression.body.find_children("*", "Label", true, false):
		shown += label.text + "|"
	_check(screen.progression.visible and "New chapter best · S" in shown and "+40 Cinders" in shown and _balance() == 40,
		"the dedicated progression page shows the actual new best and the reward already paid")
	while not screen.accepting_input():
		await process_frame
	screen.progression.back.pressed.emit()
	_check(chosen.has_focus() and not screen._chapter_reward.visible, "Back restores Results without a duplicate award")
	_check(not "Style" in screen._chapter_combat_note.text and "Best combo 4" in screen._chapter_combat_note.text,
		"one Style rank on the screen: %s" % screen._chapter_combat_note.text)
	_check(_best(BragorChapter.ID) == 4 and not screen._seal_col.visible and screen.economy_box.visible == false,
		"best persisted; no Lab seal and no run income")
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
		and not screen.review_button.visible, "a weaker replay shows C against the standing S, without a new award")
	_check(not screen._chapter_reward.visible and _balance() == 40, "a replay pays and shows nothing")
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

	_fresh_profile()
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	change_scene_to_file("res://game/playtest/playtest_arena.tscn")
	await scene_changed
	await _frames(10)
	_earn(current_scene.stats, 5)
	current_scene._on_encounter_completed()
	await _results(current_scene)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	_check(not FileAccess.file_exists(_path) and not FileAccess.file_exists(SkillProfile.config_path),
		"practice records and pays nothing")
