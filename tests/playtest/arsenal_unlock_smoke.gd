extends "res://tests/playtest/garden_save_base.gd"
## Story weapon unlocks: the reward table, the two campaign slots derived from boss seals, and a real campaign
## arena that equips them without writing a chapter save or the Combat Lab loadout.
##   godot --headless --path . --script res://tests/playtest/arsenal_unlock_smoke.gd

const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	IsolatedUserConfig.begin("arsenal_unlock")
	PlaytestLogger.log_dir = "user://iso_arsenal_unlock_logs"
	_setup("arsenal_unlock")
	var stem := _save_path.trim_suffix("_garden.cfg")
	VeyrChapter.save_path = stem + "_none_veyr.cfg"
	GardenChapter.save_path = _save_path
	MorthisChapter.save_path = stem + "_morthis.cfg"
	BragorChapter.save_path = stem + "_bragor.cfg"
	NerissaChapter.save_path = stem + "_nerissa.cfg"
	GharothChapter.save_path = stem + "_gharoth.cfg"
	NoctharChapter.save_path = stem + "_nocthar.cfg"
	AzrakarChapter.save_path = stem + "_azrakar.cfg"
	_table()
	_slots()
	_from_saves(stem)
	await _campaign_arena()
	CampaignBook.reset()
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	MorthisChapter.save_path = MorthisChapter.Run.DEFAULT_SAVE_PATH
	BragorChapter.save_path = BragorChapter.Run.DEFAULT_SAVE_PATH
	NerissaChapter.save_path = NerissaChapter.Run.DEFAULT_SAVE_PATH
	GharothChapter.save_path = GharothChapter.Run.DEFAULT_SAVE_PATH
	NoctharChapter.save_path = NoctharChapter.Run.DEFAULT_SAVE_PATH
	AzrakarChapter.save_path = AzrakarChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("ARSENAL_UNLOCK_SMOKE")

func _table() -> void:
	var rules := AshStoryArsenal.RULES
	_check(rules.note.begins_with("PROVISIONAL"), "the table is labelled PROVISIONAL")
	var seen: Array[StringName] = []
	for seal: String in rules.seal_weapons:
		var id: StringName = rules.seal_weapons[seal]
		_check(seal in Gate.IDS, "%s is a real boss seal" % seal)
		_check(WeaponRegistry.is_available(id) and id != WeaponRegistry.DEFAULT_ID and not seen.has(id), "%s unlocks its own available weapon (%s)" % [seal, id])
		seen.append(id)
	_check(rules.xp_per_hit > 0, "a hit earns XP")
	var previous := 0
	for threshold in rules.rank_thresholds:
		_check(threshold > previous, "rank thresholds ascend at %d" % threshold)
		previous = threshold
	var first := rules.rank_thresholds[0]
	_check(rules.rank_for(0) == 0 and rules.rank_for(first - 1) == 0 and rules.rank_for(first) == 1, "rank 1 starts at the first threshold")
	_check(rules.rank_for(previous + 1000) == rules.rank_thresholds.size(), "rank stops at the last threshold")

func _slots() -> void:
	var rules := AshArsenalRules.new()
	rules.seal_weapons = {Gate.IDS[0]: &"gauntlets", Gate.IDS[2]: &"bow", Gate.IDS[4]: &"no_such_weapon"}
	var vesper := WeaponRegistry.DEFAULT_ID
	var none: Array[String] = []
	_check(AshStoryArsenal.slot_ids(none, rules) == [vesper], "no seal: Vesper only")
	var first: Array[String] = [Gate.IDS[0]]
	_check(AshStoryArsenal.slot_ids(first, rules) == [vesper, &"gauntlets"], "Seal I adds its weapon")
	var no_row: Array[String] = [Gate.IDS[1]]
	_check(AshStoryArsenal.slot_ids(no_row, rules) == [vesper], "a seal without a row adds none")
	var later: Array[String] = [Gate.IDS[4], Gate.IDS[2], Gate.IDS[0]]
	_check(AshStoryArsenal.unlocked_weapons(later, rules) == [vesper, &"gauntlets", &"bow"], "unlocks follow seal order, unavailable weapons skipped")
	_check(AshStoryArsenal.slot_ids(later, rules) == [vesper, &"bow"], "two slots: Vesper and the latest unlock")

func _from_saves(stem: String) -> void:
	_check(AshStoryArsenal.loadout().ids() == [WeaponRegistry.DEFAULT_ID], "no chapter save: Vesper only")
	VeyrChapter.save_path = _veyr_path
	var expected: Array[StringName] = [WeaponRegistry.DEFAULT_ID, AshStoryArsenal.RULES.seal_weapons[Gate.IDS[0]]]
	_check(AshStoryArsenal.loadout().ids() == expected, "a real completed Veyr save unlocks Seal I's weapon")
	_veyr_untouched("reading the unlocks")
	_check(not FileAccess.file_exists(GardenChapter.save_path) and not FileAccess.file_exists(MorthisChapter.save_path), "reading creates no chapter save")
	var broken := stem + "_broken_veyr.cfg"
	_store_text(broken, "not a save [[[")
	VeyrChapter.save_path = broken
	_check(AshStoryArsenal.loadout().ids() == [WeaponRegistry.DEFAULT_ID], "an unreadable save unlocks nothing")
	VeyrChapter.save_path = _veyr_path

func _campaign_arena() -> void:
	var lab: Array = ["bow", "chain_whip"]
	_check(WeaponRegistry.save_loadout(lab), "a Lab loadout is saved")
	var lab_sha := FileAccess.get_sha256(WeaponRegistry.config_path)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = VeyrChapter.ID
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "a Veyr replay starts and keeps Seal I")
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
	var second: StringName = AshStoryArsenal.RULES.seal_weapons[Gate.IDS[0]]
	var expected: Array[StringName] = [WeaponRegistry.DEFAULT_ID, second]
	_check(player.weapon_loadout.ids() == expected and player.weapon_loadout.active_def().id == WeaponRegistry.DEFAULT_ID, "the campaign arena starts on Vesper with the unlock in slot 2 (%s)" % str(player.weapon_loadout.ids()))
	input_target = player
	_tap(KEY_TAB)
	await _frames(12)
	_check(player.weapon_loadout.active_def().id == second, "the switch key reaches the unlocked weapon")
	_check(arena.get_node_or_null("WeaponMastery") != null, "a campaign run tracks Mastery")
	_check(FileAccess.get_sha256(WeaponRegistry.config_path) == lab_sha, "the Lab loadout file is unchanged")
