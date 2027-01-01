extends SmokeBase
## R01-04 Corruption (PROVISIONAL): one level per campaign death up to 5, less vitality and more Demon Energy per
## level, no vitality penalty on Story, cleared by winning a chapter or starting Chapter I over, kept across quit and
## reload, nothing in practice, Endless or memory-only runs, and an unreadable file is never written over.
## Deaths are a lethal strike on the real arena's player; chapter wins are fixtures, no fight is played.

const Corruption := preload("res://game/progression/corruption/corruption.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const MAP_ONE := "res://game/campaign/maps/map_one.tscn"

class FakeRun extends RefCounted:
	var chapter_complete := false
	var ending_pending := false

var _path := ""
var _base_health := 0.0

func _run() -> void:
	IsolatedUserConfig.begin("corruption")
	var pid := OS.get_process_id()
	var old := [Corruption.save_path, VeyrChapter.save_path, BragorChapter.save_path, ChapterStyle.save_path]
	_path = "user://corruption_smoke_%d.cfg" % pid
	Corruption.save_path = _path
	VeyrChapter.save_path = "user://corruption_veyr_%d.cfg" % pid
	BragorChapter.save_path = "user://corruption_bragor_%d.cfg" % pid
	ChapterStyle.save_path = "user://corruption_style_%d.cfg" % pid
	var files: Array[String] = [_path, VeyrChapter.save_path, BragorChapter.save_path, ChapterStyle.save_path]
	for file: String in files:
		_wipe(file)
	PlaytestSession.fixed_seed = 104
	PlaytestSession.intro_seen = true

	_rules()
	_store()
	await _campaign()
	await _story_difficulty()
	await _chapter_win()
	await _new_game()
	await _later_chapter()
	await _excluded()
	await _rematch_excluded()
	await _switched_off()

	for file: String in files:
		_wipe(file)
	Corruption.save_path = old[0]
	VeyrChapter.save_path = old[1]
	BragorChapter.save_path = old[2]
	ChapterStyle.save_path = old[3]
	VeyrChapter.reset_opening()
	BragorChapter.reset()
	IsolatedUserConfig.end()
	_finish("CORRUPTION_SMOKE")

func _wipe(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _level() -> int:
	return Corruption.load_saved().level

## A level already gathered in the current Chapter I run.
func _seed_level(level: int) -> void:
	var store: RefCounted = Corruption.load_saved()
	var first := VeyrChapter.saved_run()
	if first.load_save() == OK:
		store.join(first.run_id)
	store.chapter_won()
	for i in level:
		store.add_death()
	_check(store.flush() == OK and _level() == level, "fixture level %d" % level)

func _rules() -> void:
	var rules: AshCorruptionRules = Corruption.rules
	_check(rules.status.begins_with("PROVISIONAL") and rules.enabled, "the rule is on and labelled PROVISIONAL")
	_check(rules.max_level == 5 and rules.levels_per_death == 1 and is_equal_approx(rules.vitality_loss_per_level, 0.04)
		and is_equal_approx(rules.demon_gain_per_level, 0.08), "1 level a death, 5 at most, -4% and +8% a level")
	var energy := AshDemonEnergy.new()
	energy.gain_scale = 1.4
	energy.on_souls(1)
	var gained := energy.value
	energy.reset()
	_check(is_equal_approx(gained, energy.tuning.energy_per_soul * 1.4) and energy.gain_scale == 1.4,
		"the bonus applies to a gain and survives a reset")

func _store() -> void:
	_wipe(_path)
	var store: RefCounted = Corruption.load_saved()
	_check(store.level == 0 and not store.unreadable and store.hud_text() == "" and store.pause_text(&"normal") == "",
		"a missing file loads as 0 and says nothing")
	_check(store.flush() == OK and not FileAccess.file_exists(_path), "nothing to save, no file")
	for i in 7:
		store.add_death()
		store.flush()
	_check(store.level == 5 and _level() == 5, "the level stops at 5 and is rewritten in place")
	_check(is_equal_approx(store.vitality_scale(&"normal"), 0.8) and is_equal_approx(store.vitality_scale(&"hard"), 0.8)
		and store.vitality_scale(&"story") == 1.0 and is_equal_approx(store.demon_gain_scale(), 1.4), "level 5 effects")
	_check(store.hud_text() == "CORRUPTION 5 / 5" and "20% less vitality" in store.pause_text(&"normal")
		and "40% more Demon Energy" in store.pause_text(&"normal") and not "less vitality" in store.pause_text(&"story")
		and "Winning a chapter clears it." in store.pause_text(&"story"), "plain words: %s" % store.pause_text(&"story"))
	store.chapter_won()
	_check(store.flush() == OK and _level() == 0, "cleared level is saved")
	var head := "[corruption]\n\n"
	for text: String in ["[corruption\nnot a config \u0001", head + "version=2\nlevel=3\ncampaign=\"\"\n",
			head + "version=1\nlevel=\"3\"\ncampaign=\"\"\n", head + "version=1\nlevel=-1\ncampaign=\"\"\n",
			head + "version=1\nlevel=3\n"]:
		_write_text(_path, text)
		var before := FileAccess.get_file_as_bytes(_path)
		store = Corruption.load_saved()
		var empty: bool = store.unreadable and store.level == 0
		store.add_death()
		store.flush()
		_check(empty and FileAccess.get_file_as_bytes(_path) == before, "unreadable loads 0 and is kept: %s" % text.c_escape())
	# A level already won when the arena opened is not cleared again on the way out; one won inside it is.
	_wipe(_path)
	var run := FakeRun.new()
	run.chapter_complete = true
	store = Corruption.load_saved()
	store._run = run
	store._won_at_start = true
	store.add_death()
	store.arena_left()
	_check(_level() == 1, "leaving a chapter that was already won keeps the level")
	store._won_at_start = false
	run.chapter_complete = false
	run.ending_pending = true
	store.arena_left()
	_check(_level() == 0, "the finale's pending ending clears it on leaving")
	var real: RefCounted = Corruption.load_saved(Corruption.DEFAULT_PATH)
	real.level = 0
	real.add_death()
	_check(real.flush() in [ERR_UNAUTHORIZED, ERR_FILE_CORRUPT], "a test run never writes the player's own file")
	_wipe(_path)

## The Chapter I arena the way the menu opens it: saved run, campaign mode. `fresh` starts the chapter over.
func _boot_veyr(fresh := false) -> Node:
	await _to_menu()
	VeyrChapter.reset_opening()
	_check(VeyrChapter.resume() and (not fresh or VeyrChapter.replay()), "Chapter I run")
	VeyrChapter.run.complete_opening()
	CampaignBook.chapter = VeyrChapter.ID
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	return await _boot(MAP_ONE)

func _boot(scene: String) -> Node:
	change_scene_to_file(scene)
	await scene_changed
	await _frames(10)
	return current_scene

func _to_menu() -> void:
	paused = false
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await process_frame

## A lethal strike, then the frames the arena takes to settle and save.
func _die(arena: Node) -> void:
	var motor: Node3D = arena.player.get_node("Motor")
	for i in 240:
		arena.player.receive_enemy_attack({"damage": 100000.0, "unblockable": true,
			"attacker_position": motor.global_position + Vector3.FORWARD, "attacker_id": 1})
		if arena.dead:
			break
		await physics_frame
	_check(arena.dead, "the player died")
	for i in 6:
		await process_frame

func _retry(arena: Node) -> Node:
	arena.restart()
	await scene_changed
	await _frames(10)
	return current_scene

func _shows(arena: Node, level: int, label: String) -> void:
	var line := "" if level == 0 else "CORRUPTION %d / 5" % level
	_check(arena.hud.corruption_label.visible == (level > 0) and arena.hud.corruption_label.text == line,
		"%s: HUD '%s'" % [label, arena.hud.corruption_label.text])
	_check(arena.pause_menu.corruption_note.visible == (level > 0)
		and (level == 0 or line in arena.pause_menu.corruption_note.text), "%s: pause note" % label)

func _weakened(arena: Node, level: int, label: String, vitality := true) -> void:
	var expected := roundf(_base_health * (1.0 - 0.04 * level)) if vitality else _base_health
	_check(arena.player.max_health == expected and arena.player.health == expected,
		"%s: vitality %s, expected %s" % [label, arena.player.max_health, expected])
	_check(is_equal_approx(arena.player.demon_energy.gain_scale, 1.0 + 0.08 * level), "%s: Demon Energy gain" % label)
	_shows(arena, level, label)

## A filtered sequence from this arena's JSONL, in on-disk order. Never read a different session.
func _events(path: String) -> Array:
	var events := []
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var row: Variant = JSON.parse_string(line)
		if row is Dictionary and row.get("event") == "corruption":
			# Godot JSON numbers are floats; preserve malformed values so an exact sequence still fails.
			var level: Variant = row.get("level")
			if level is float and level == floorf(level):
				level = int(level)
			events.append([row.get("reason"), level])
	return events

func _expect_log(arena: Node, expected: Array, label: String) -> void:
	arena.logger.flush_now()
	var events := _events(arena.logger.log_path)
	_check(events == expected, "%s: Corruption JSONL %s (expected %s)" % [label, events, expected])

func _campaign() -> void:
	GameSettings.set_difficulty(&"normal")
	var arena := await _boot_veyr(true)
	_base_health = arena.player.max_health
	_weakened(arena, 0, "first spawn")
	_expect_log(arena, [["arena_start", 0]], "first spawn")
	await _die(arena)
	_check(_level() == 1, "a death saves level 1: %d" % _level())
	_shows(arena, 1, "at the death")
	arena.player.died.emit()  # a second report of the same death
	for i in 4:
		await process_frame
	_check(_level() == 1, "one death counts once")
	_expect_log(arena, [["arena_start", 0], ["death", 1]], "one death counts once")
	arena = await _retry(arena)
	_check(_level() == 1, "Retry adds nothing")
	_weakened(arena, 1, "retry")
	_expect_log(arena, [["arena_start", 1]], "new retry session")
	await _die(arena)
	arena = await _retry(arena)
	_weakened(arena, 2, "second death")
	# Quit and Continue: only the files are left.
	arena = await _boot_veyr()
	_check(_level() == 2, "quit and reload keep the level")
	_weakened(arena, 2, "reload")

func _story_difficulty() -> void:
	GameSettings.set_difficulty(&"story")
	var arena := await _boot_veyr()
	_weakened(arena, 2, "Story", false)
	_check(not "less vitality" in arena.pause_menu.corruption_note.text, "Story promises no vitality loss")
	GameSettings.set_difficulty(&"normal")

func _chapter_win() -> void:
	var arena := await _boot_veyr()
	arena._finish("VICTORY")
	for i in 6:
		await process_frame
	_check(_level() == 0, "winning a chapter clears it")
	_shows(arena, 0, "after the win")
	var won_path: String = arena.logger.log_path
	_expect_log(arena, [["arena_start", 2], ["chapter_win", 0]], "Results win")
	# A chapter that becomes won without reaching Results (the finale) clears on leaving.
	_seed_level(3)
	arena = await _boot_veyr()
	_check(_events(won_path) == [["arena_start", 2], ["chapter_win", 0]], "closing Results adds no second win")
	VeyrChapter.run.chapter_complete = true
	await _to_menu()
	_check(_level() == 0, "a chapter won without Results clears it on leaving")

func _new_game() -> void:
	await _boot_veyr(true)
	_seed_level(3)
	var arena := await _boot_veyr(true)
	_check(_level() == 3, "the file is rewritten only when the new run's arena is left or a death lands")
	_weakened(arena, 0, "Chapter I started over")
	_expect_log(arena, [["arena_start", 0]], "new campaign applied zero despite saved three")
	await _to_menu()
	_check(_level() == 0, "and the old level is dropped from the file")

func _later_chapter() -> void:
	_seed_level(1)
	await _to_menu()
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = BragorChapter.ID
	BragorChapter.run = BragorChapter.Run.new(BragorChapter.save_path)
	_check(BragorChapter.run.start_new(), "isolated IV run")
	var arena := await _boot(BragorChapter.MAP)
	_weakened(arena, 1, "Chapter IV")
	await _die(arena)
	_check(_level() == 2, "a death in a later chapter counts")

func _excluded() -> void:
	_seed_level(3)
	var before := FileAccess.get_file_as_bytes(_path)
	for mode: String in ["training", "tutorial", "lab", "endless", "the scored Lab", "F6 preview"]:
		await _to_menu()
		PlaytestSession.mode = PlaytestSession.Mode.PLAY
		PlaytestSession.endless = mode == "endless"
		PlaytestSession.tutorial = mode == "tutorial"
		if mode in ["training", "tutorial"]:
			PlaytestSession.mode = PlaytestSession.Mode.TRAINING
		elif mode == "lab":
			PlaytestSession.mode = PlaytestSession.Mode.LAB
		elif mode == "F6 preview":
			CampaignBook.reset()
		var arena := await _boot(MAP_ONE if mode == "F6 preview" else PlaytestSession.ARENA_SCENE)
		_weakened(arena, 0, mode)
		await _die(arena)
		_check(FileAccess.get_file_as_bytes(_path) == before, "%s: a death counts nothing" % mode)
		arena._finish("VICTORY")
		for i in 6:
			await process_frame
		_check(FileAccess.get_file_as_bytes(_path) == before, "%s: a win clears nothing" % mode)
		_expect_log(arena, [], mode)
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false

func _rematch_excluded() -> void:
	await _to_menu()
	var files := DirAccess.get_files_at(PlaytestLogger.log_dir)
	var before := FileAccess.get_file_as_bytes(_path)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	BossRematch.chapter = VeyrChapter.ID
	CampaignBook.chapter = VeyrChapter.ID
	var arena := await _boot("res://game/campaign/maps/map_two.tscn")
	_weakened(arena, 0, "boss rematch")
	await _die(arena)
	_check(arena.logger.log_path.is_empty(), "boss rematch never opens a session log")
	await _to_menu()
	_check(DirAccess.get_files_at(PlaytestLogger.log_dir) == files and FileAccess.get_file_as_bytes(_path) == before,
		"boss rematch death and exit add no log or Corruption save")

func _switched_off() -> void:
	var rules: AshCorruptionRules = Corruption.rules
	rules.enabled = false
	var before := FileAccess.get_file_as_bytes(_path)
	var arena := await _boot_veyr()
	_weakened(arena, 0, "switched off")
	await _die(arena)
	_check(FileAccess.get_file_as_bytes(_path) == before, "switched off: the file is left alone")
	_expect_log(arena, [], "switched off")
	rules.enabled = true
	await _to_menu()
