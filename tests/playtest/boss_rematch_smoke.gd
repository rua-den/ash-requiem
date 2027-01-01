extends SmokeBase
## R05-08 boss rematch. Every boss is started from the title screen with real key, pad or mouse events, walked to until
## it is live, ended, and left through the choice it offers. No non-engine user:// file may change during any rematch.
## I–III complete and replay via save transactions. Varkhan's win/loss are real input-driven fights;
## the remaining bosses use fixture outcomes. Campaign Continue is separate from the byte-for-byte rematch check.

const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const Corruption := preload("res://game/progression/corruption/corruption.gd")
const DIR := "user://rematch_smoke"
## Engine-owned folders of user://, written by Godot itself.
const ENGINE_DIRS: Array[String] = ["logs", "shader_cache", "vulkan"]
## Chapters started with the pad instead of the keyboard.
const PAD_CHAPTERS: Array[StringName] = [GardenChapter.ID]
## Driven with mouse clicks only; and left from the choice with Back instead of its BOSS LIST row.
const MOUSE_CHAPTER := MorthisChapter.ID
const CANCEL_CHAPTER := BragorChapter.ID

var _owners: Array[GDScript] = []
var _old: Array[String] = []
var _old_paths := {}
var _before: Dictionary = {}
var _replays: Dictionary = {}
var _arena: Node3D
var _held := {}

func _run() -> void:
	IsolatedUserConfig.begin("boss_rematch")
	InputSettings.reset_to_defaults()
	PlaytestSession.fixed_seed = 17
	seed(17)
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_KEYBOARD
	_redirect()
	await _rematches()
	_restore()
	IsolatedUserConfig.end()
	_finish("BOSS_REMATCH_SMOKE")

func _redirect() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_wipe(DIR)
	for path: String in Gate.ADAPTERS + ["res://game/campaign/throne/throne_chapter.gd"]:
		var owner := load(path) as GDScript
		_owners.append(owner)
		_old.append(owner.save_path)
		owner.save_path = "%s/slot%d.cfg" % [DIR, _owners.size()]
	_old_paths = {"style": ChapterStyle.save_path, "mastery": AshWeaponMastery.save_path, "records": RunRecords.config_path,
		"arsenal": AshStoryArsenal.choice_path, "logs": PlaytestLogger.log_dir, "corruption": Corruption.save_path}
	ChapterStyle.save_path = DIR + "/style.cfg"
	AshWeaponMastery.save_path = DIR + "/mastery.cfg"
	RunRecords.config_path = DIR + "/records.cfg"
	AshStoryArsenal.choice_path = DIR + "/arsenal.cfg"
	Corruption.save_path = DIR + "/corruption.cfg"
	PlaytestLogger.log_dir = DIR + "/logs"

func _restore() -> void:
	CampaignBook.reset()
	for i: int in _owners.size():
		_owners[i].save_path = _old[i]
	ChapterStyle.save_path = _old_paths.style
	AshWeaponMastery.save_path = _old_paths.mastery
	RunRecords.config_path = _old_paths.records
	AshStoryArsenal.choice_path = _old_paths.arsenal
	Corruption.save_path = _old_paths.corruption
	PlaytestLogger.log_dir = _old_paths.logs
	_wipe(DIR)

func _wipe(folder: String) -> void:
	for sub: String in DirAccess.get_directories_at(folder):
		_wipe(folder.path_join(sub))
		DirAccess.remove_absolute(folder.path_join(sub))
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))

# ---- fixtures ------------------------------------------------------------------

## Credit authored encounter actors through the same progression transactions as the field.
func _groups(run: Variant, ids: Array) -> void:
	for id: String in ids:
		if not run.activate(id):
			_check(false, "fixture cannot activate " + id)
			return
		for actor: Dictionary in run.actors(id):
			_check(run.register_spawn(actor.id, run.active_attempt)
				and run.record_death(actor.id, run.active_attempt).accepted, "fixture credits " + String(actor.id))

## An earned seal in a different, unfinished replay, not a seal patched into a blank slot.
func _seed_replay(slot: int) -> void:
	var run: Variant = _owners[slot].Run.new(_owners[slot].save_path)
	_check(run.start_new(), "start first clear")
	match slot:
		0:
			_check(run.complete_opening(), "opening")
			_groups(run, ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b"])
			_check(run.operate_court_winch(), "court winch")
			_groups(run, ["04c"])
			_check(run.change_map(2), "Veyr second map")
			_groups(run, ["05a", "05b"])
			_check(run.stop_machine(), "machine")
			_groups(run, ["05c", "05d", "05e"])
			_check(run.open_red_door(), "red door")
			_groups(run, ["06"])
			_check(run.mark_outro_seen(), "Veyr ending")
		1:
			_groups(run, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
			_check(run.change_map(4), "Garden second map")
			_groups(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
			_check(run.finish_rebirth(), "Garden ending")
		2:
			_groups(run, ["10a", "10b", "10c", "10d", "10e", "10f", "10z"])
			_check(run.finish_ending(), "Morthis ending")
	_check(run.chapter_complete and run.has_entitlement(Gate.IDS[slot]), "earned seal")
	if slot == 0:
		_seed_paid_clear(run)
	var first: String = run.run_id
	_check(run.start_new(), "start replay")
	if slot == 0:
		_check(run.complete_opening(), "replay past films")
	_groups(run, [["01a", "01b", "02a", "02b"], ["07a", "07b", "07c"], ["10a", "10b", "10c"]][slot])
	_check(run.run_id != first and not run.chapter_complete and run.has_entitlement(Gate.IDS[slot]),
		"unfinished replay still grants the rematch")
	_replays[slot] = {"map": run.current_map, "checkpoint": run.local_checkpoint(), "id": run.run_id,
		"cleared": run.cleared_groups.duplicate(), "store": _owners[slot].save_path}

## Settle a real recorder on the completed Veyr fixture before Replay. One XP in each system unlocks no modifier.
func _seed_paid_clear(run: VeyrChapter.Run) -> void:
	var profile := SkillRuntime.current_profile()
	profile.add_mastery_xp(SkillNode.Style.EDGE, 1, SkillTree.shared())
	var stats := AshRunStats.new()
	stats.observe_style({"rank_index": 3, "rank": "A", "best_combo": 4})
	var recorder := ChapterStyle.new(VeyrChapter.ID, run.current_map, run, stats)
	root.add_child(recorder)
	var result := {"outcome": "VICTORY"}
	recorder.settle(result)
	recorder.free()
	var mastery := AshWeaponMastery.load_saved()
	mastery.add(&"katana", 1)
	_check(mastery.save() == OK and AshWeaponMastery.load_saved().xp_of(&"katana") == 1, "fixture already has Vesper XP")
	var paid := SkillProfile.load_profile()
	_check(result.get("chapter_style", {}).get("cinders") == 20 and paid.cinders == 20 and paid.mastery_xp == {"edge": 1}
		and paid.chapter_rewards.get(String(VeyrChapter.ID)) == 20 and ChapterStyle.standing(VeyrChapter.ID).get("best") == "A",
		"fixture already has a paid rank, its balance, reward ledger and Edge XP")

func _seed(slot: int) -> void:
	if slot < 3:
		_seed_replay(slot)
		return
	var run: RefCounted = _owners[slot].Run.new(_owners[slot].save_path)
	var state: Dictionary = run.call("_snapshot")
	if slot < 8:
		state.seal = true
		state.ending_ack = true
	else:
		state.withdrawal_ordered = true
		state.cradle_released = true
		state.part_i_complete = true
	_check(run.get("_store").write(state) == OK, "fixture: save %d" % slot)

func _snapshot(folder: String = "user://") -> Dictionary:
	var found := {}
	for file: String in DirAccess.get_files_at(folder):
		found[folder.path_join(file)] = FileAccess.get_sha256(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		if not (folder == "user://" and sub in ENGINE_DIRS):
			found.merge(_snapshot(folder.path_join(sub)))
	return found

func _unchanged(label: String) -> void:
	var now := _snapshot()
	var differs: Array[String] = []
	for path: String in now:
		if _before.get(path, "") != now[path]:
			differs.append(path)
	for path: String in _before:
		if not now.has(path):
			differs.append("removed " + path)
	_check(differs.is_empty(), "%s: user:// is byte-identical: %s" % [label, differs])
	_before = now

# ---- the flow ------------------------------------------------------------------

func _rematches() -> void:
	var menu: Variant = await _title()
	_check(menu.rematch_button == null and BossRematch.beaten().is_empty(), "no boss beaten: no rematch entry")

	_seed(0)
	menu = await _title()
	_check(menu.rematch_button != null and BossRematch.beaten() == [VeyrChapter.ID], "only Varkhan beaten: one boss")
	menu.rematch_button.pressed.emit()
	await _frames(3)
	_check(_labels_of(menu.rematch_list.choices) == ["VARKHAN  ·  Veyr", "BACK"], "the list holds the beaten boss")

	for slot: int in range(1, _owners.size()):
		_seed(slot)
	menu = await _title()
	_check(BossRematch.beaten() == Array(BossRematch.BOSSES.keys(), TYPE_STRING_NAME, &"", null),
		"nine bosses beaten: %s" % str(BossRematch.beaten()))
	await _close_kagari_notice(menu)
	await _check_ten_rows_fit(menu)
	var high: RefCounted = Corruption.load_saved()
	high.join(_replays[0].id)
	for i: int in Corruption.rules.max_level:
		high.add_death()
	_check(high.flush() == OK and Corruption.load_saved().level == Corruption.rules.max_level
		and AshCompanionBond.chapters_cleared() >= 5, "real save has max Corruption and enough seals for Bond III")
	var blocked := UserConfig.blocked_count
	_before = _snapshot()
	print("REMATCH_BEFORE snapshot_sha256=", JSON.stringify(_before).sha256_text())
	_check(_before.size() >= 9 and _before.has(SkillProfile.config_path) and _before.has(ChapterStyle.save_path)
		and _before.has(AshWeaponMastery.save_path), "snapshot covers the saves and all three populated progression files")

	var index := 0
	for id: StringName in BossRematch.BOSSES:
		if not await _rematch(id, index):
			return
		if index < 3:
			if not await _quit_midfight(id, index) or not await _continue_replay(index):
				return
		index += 1

	_check(UserConfig.blocked_count == blocked, "no write to a real config was even tried")
	await _preview_replay()

func _rematch(id: StringName, index: int) -> bool:
	var label := BossRematch.boss_name(id)
	var pad := id in PAD_CHAPTERS
	var menu: Variant = current_scene
	var mouse := id == MOUSE_CHAPTER
	if mouse:
		await _click(menu.rematch_button)
		_check(menu.rematch_list != null and menu.rematch_list.visible, label + ": a click opens the list")
		await _click(menu.rematch_list.choices[index])
	else:
		for i in 14:
			if root.gui_get_focus_owner() == menu.rematch_button:
				break
			await _press_down(pad)
		_check(root.gui_get_focus_owner() == menu.rematch_button, label + ": the menu entry takes focus")
		await _accept(pad)
		_check(menu.rematch_list != null and menu.rematch_list.visible, label + ": the list opens")
		for i in index:
			await _press_down(pad)
		var chosen := root.gui_get_focus_owner() as Button
		_check(chosen != null and chosen.text == BossRematch.title(id), label + ": focus reaches the boss")
		await _accept(pad)
	if not await _arena_up():
		_check(false, label + ": the arena opens")
		return false
	if not await _reach_boss(id):
		_check(false, label + ": the live boss is reached")
		return false
	_check_kit(label)
	# The beaten saves earn a Bond; the first clear of this boss did not have that much.
	_check(AshCompanionKagari.card_tier == 0, label + ": Kagari brings no Bond")
	_unchanged(label + " fight")

	if index == 0:
		if not await _live_veyr(true):
			return false
	else:
		_win(id)
	if not await _choice():
		_check(false, label + ": the win offers a choice")
		return false
	_check(_says(BossRematch.boss_name(id) + " BEATEN"), label + ": it names the beaten boss")
	await _frames(60)
	_check(_find(_arena, func(node: Node) -> bool: return node.name in [&"Ending", &"Rebirth"]) == null
		and current_scene == _arena, label + ": no ending or results follow")
	_unchanged(label + " win")

	if index < 3 or id == ThroneChapter.ID:
		await _accept(pad)  # RETRY holds the focus
		if not await _arena_up():
			_check(false, label + ": retry reloads")
			return false
		if not await _reach_boss(id):
			_check(false, label + ": the boss stands again after retry")
			return false
		if index == 0:
			if not await _live_veyr(false):
				return false
		else:
			_arena.player.died.emit()
		if not await _choice():
			_check(false, label + ": the loss offers a choice")
			return false
		_check(_says("YOU FELL"), label + ": it says the player fell")
		_unchanged(label + " loss")
	if mouse:
		await _click(_arena.get("_rematch").dialog.choices[1])
	elif id == CANCEL_CHAPTER:
		await _back(pad)
	else:
		await _press_down(pad)
		await _accept(pad)  # BOSS LIST
	if not await _until(_on_boss_list, 1200):
		_check(false, label + ": back to the boss list")
		return false
	await _frames(5)
	_check(not BossRematch.active() and PlaytestSession.mode == PlaytestSession.Mode.PLAY and not paused,
		label + ": the rematch is over")
	if mouse:
		await _click(current_scene.rematch_list.choices.back())
	else:
		await _back(pad)
	await _frames(3)
	_check(not current_scene.rematch_list.visible and root.gui_get_focus_owner() == current_scene.rematch_button,
		label + ": back closes the list onto the menu entry")
	_unchanged(label + " menu")
	return true

## Leaving through the pause menu ends the rematch too: the next Campaign reads the real saves again.
func _quit_midfight(id: StringName, index: int) -> bool:
	var menu: Variant = current_scene
	await _click(menu.rematch_button)
	await _click(menu.rematch_list.choices[index])
	if not await _arena_up() or not await _reach_boss(id):
		_check(false, "mid-fight quit: the fight starts")
		return false
	await _tap_key(KEY_ESCAPE)
	var button := _find(_arena, func(node: Node) -> bool: return node is Button and node.text == "MAIN MENU" and node.is_visible_in_tree())
	if button == null:
		_check(false, "mid-fight quit: the pause menu offers Main Menu")
		return false
	(button as Button).grab_focus()
	await _accept(false)
	if not await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == PlaytestSession.MENU_SCENE, 1200):
		_check(false, "mid-fight quit: the title opens")
		return false
	await _frames(5)
	_check(not BossRematch.active() and not paused and _owners[index].run == null
		and (current_scene.rematch_list == null or not current_scene.rematch_list.visible),
		"mid-fight quit: the memory run is dropped")
	_unchanged("mid-fight quit")
	return true

## Select Continue on the real chooser. Snapshot before this: a real campaign is *supposed* to log.
func _continue_replay(slot: int) -> bool:
	var menu: Variant = current_scene
	await _click(menu.campaign_button)
	var button: Button = [menu.veyr_continue_button, menu.garden_continue_button, menu.morthis_continue_button][slot]
	if button == null or not button.is_visible_in_tree() or button.disabled:
		_check(false, "earned replay Continue not offered: %s" % slot)
		return false
	button.grab_focus()
	if not await _until(func() -> bool: return menu._chapter_visible(button), 120):
		_check(false, "Continue focus did not scroll into view: rect=%s viewport=%s focus=%s" % [
			button.get_global_rect(), menu._chapter_scroll.get_global_rect(), root.gui_get_focus_owner()])
		return false
	await _accept(false)
	if not await _arena_up():
		_check(false, "Continue did not open the native arena for slot %s" % slot)
		return false
	var run: Variant = _arena.get("_campaign_route").run
	var want: Dictionary = _replays[slot]
	_check(_arena.campaign_stage == want.map and run.current_map == want.map and run.local_checkpoint() == want.checkpoint
		and run.run_id == want.id and run.cleared_groups == want.cleared and run._store._path == want.store
		and not BossRematch.active(), "real Continue restores map, checkpoint, groups, replay ID and durable store: %s" % slot)
	var corruption: RefCounted = _arena.get("_corruption")
	var fighter := CharacterRegistry.get_def(CharacterRegistry.campaign_fighter())
	_check(corruption != null and corruption.level == Corruption.rules.max_level
		and is_equal_approx(_arena.player.max_health, roundf(fighter.max_health * corruption.vitality_scale(AshDifficulty.current().id)))
		and is_equal_approx(_arena.player.demon_energy.gain_scale, corruption.demon_gain_scale()),
		"Continue reapplies the real campaign's high Corruption, unlike the rematch")
	print("REMATCH_CONTINUE chapter=", CampaignBook.chapter, " map=", run.current_map, " cp=", run.local_checkpoint(),
		" groups=", run.cleared_groups.size(), " replay_id_preserved=", run.run_id == want.id, " store=", run._store._path)
	await _title()
	_before = _snapshot()  # new reference after legitimate gameplay
	return true

## F6 on a late map, then Replay on its Results: the replay keeps to memory.
func _preview_replay() -> void:
	CampaignBook.reset()
	var entry := AshLateChapters.by_id(NerissaChapter.ID)
	NerissaChapter.for_map()
	_check(entry.enter(true) == OK and NerissaChapter.for_map().save_error == OK, "a preview replays")
	_check(String(NerissaChapter.for_map().get("_store").get("_path")).is_empty(), "its run still has no file")
	_unchanged("preview replay")
	NerissaChapter.reset()

# ---- the arena -----------------------------------------------------------------

func _title() -> Node:
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _frames(8)
	return current_scene

func _on_boss_list() -> bool:
	return current_scene != null and current_scene.scene_file_path == PlaytestSession.MENU_SCENE \
		and current_scene.get("rematch_list") != null and current_scene.rematch_list.visible

## Kane's seal II also announces Kagari on the title; it takes input only after a short grace by the wall clock.
func _close_kagari_notice(menu: Node) -> void:
	var found := _find(menu, func(node: Node) -> bool: return node is AshKagariNotice)
	if found == null:
		return
	var notice := found as AshKagariNotice
	while not notice.armed():
		await process_frame
	await _tap_key(KEY_ENTER)
	await _frames(10)

## The tenth title row still leaves the column on screen and clear of the footer, whichever description shows.
func _check_ten_rows_fit(menu: Variant) -> void:
	_check(menu.buttons.size() == 10, "ten title rows (%d)" % menu.buttons.size())
	for button: Button in menu.buttons:
		button.grab_focus()
		await _frames(2)
		var column: Rect2 = menu._box.get_global_rect()
		var line: Label = menu.description_line
		_check(root.get_visible_rect().encloses(column) and not column.intersects(menu._footer.get_global_rect())
			and line.get_line_height() * line.get_line_count() <= line.size.y + 1, "ten rows fit at " + button.text)

func _arena_up() -> bool:
	var old := _arena.get_instance_id() if is_instance_valid(_arena) else 0  # the node itself is freed by then
	if not await _until(func() -> bool:
			return current_scene != null and current_scene.get_instance_id() != old and current_scene.get("ready_ok") == true, 2400):
		return false
	_arena = current_scene as Node3D
	await _frames(20)
	return true

## The campaign's fighter and story weapons, and none of the recorders.
func _check_kit(label: String) -> void:
	var fighter := CharacterRegistry.get_def(CharacterRegistry.campaign_fighter())
	_check(_arena.get("_corruption") == null and is_equal_approx(_arena.player.max_health, fighter.max_health)
		and is_equal_approx(_arena.player.demon_energy.gain_scale, 1.0), label + ": unmodified vitality and Demon gain")
	var expected := AshStoryArsenal.loadout().slots.map(func(def: WeaponDef) -> StringName: return def.id if def else &"")
	var held: Array = _arena.player.weapon_loadout.slots.map(func(def: WeaponDef) -> StringName: return def.id if def else &"")
	_check(held == expected, "%s: story weapons %s" % [label, held])
	_check(_arena.player.get_meta(&"character_id", &"") == CharacterRegistry.campaign_fighter(), label + ": campaign fighter")
	_check(_arena.get_node_or_null(^"WeaponMastery") == null and _arena.get("_chapter_style") == null
		and not _arena.logger.is_inside_tree(), label + ": no Mastery, Style or play log")

func _live_boss(id: StringName) -> Node:
	var route: Variant = _arena.get("_campaign_route")
	var boss: Variant = null
	match id:
		VeyrChapter.ID, GardenChapter.ID, MorthisChapter.ID:
			boss = route.field.boss
		NoctharChapter.ID:
			return route.watch if route.watch.active and not route.watch.finished else null
		_:
			boss = route.boss
	return boss if is_instance_valid(boss) and boss.is_inside_tree() else null

## Waypoints from the start spot to the boss's own trigger.
func _road(id: StringName) -> Array[Vector3]:
	var route: Variant = _arena.get("_campaign_route")
	match id:
		VeyrChapter.ID:
			return [route.layout.point("06") + Vector3(0, 0, -1.5)]
		GardenChapter.ID:
			return [Vector3(-0.5, 0, -122.5), Vector3(-0.3, 0, -124.5), Vector3(0, 0, -127), route.layout.point("09") + Vector3(0, 0, -1.5)]
		MorthisChapter.ID:
			return [route.layout.point("10z") + Vector3(0, 0, -1.5)]
		BragorChapter.ID:
			return [Vector3(0, 0, -41)]
		NerissaChapter.ID:
			return [Vector3(0, 0, -41)]
		GharothChapter.ID:
			return []
		ThroneChapter.ID:
			return [Vector3(0, 0, -30)]
	return [Vector3(0, 0, -37)]

func _reach_boss(id: StringName) -> bool:
	var start: Vector3 = _arena.player.motor.global_position
	var reached := false
	for target: Vector3 in _road(id):
		for tick in 900:
			if _live_boss(id) != null or _arena.player.is_dead():
				break
			var offset: Vector3 = target - _arena.player.motor.global_position
			offset.y = 0.0
			if offset.length() < 0.35:
				break
			_steer(offset)
			await physics_frame
	_steer(Vector3.ZERO)
	reached = await _until(func() -> bool: return _live_boss(id) != null, 300)
	print("BOSS_REMATCH ", id, " from=", start, " at=", _arena.player.motor.global_position, " live=", reached)
	await _frames(10)
	return reached and not _arena.player.is_dead() and not _arena.finished

## WASD as the camera sees them.
func _steer(world: Vector3) -> void:
	var dir := world.normalized()
	var x := dir.dot(_arena.player.camera_right)
	var y := dir.dot(_arena.player.camera_back)
	for pair: Array in [[KEY_D, x > 0.38], [KEY_A, x < -0.38], [KEY_S, y > 0.38], [KEY_W, y < -0.38]]:
		if _held.get(pair[0], false) != pair[1]:
			_held[pair[0]] = pair[1]
			_send_key(pair[0], pair[1])

## Drive the native Varkhan with the same physical keys used to reach him. Never set health, move a body or emit a result.
func _live_veyr(attack: bool) -> bool:
	var boss := _live_boss(VeyrChapter.ID) as AshElite
	var hits := 0
	var damage := [0.0]
	_arena.player.damaged.connect(func(event: Dictionary) -> void: damage[0] += float(event.damage))
	var ticks := 0
	var guarding := false
	var last_dodge := -60
	while ticks < 5400 and is_instance_valid(boss) and not _arena.finished:
		var off: Vector3 = (boss.global_position - _arena.player.motor.global_position) * Vector3(1, 0, 1)
		var threat := boss.get_threat()
		var impending := attack and bool(threat.get("threatening", false)) and float(threat.get("seconds_to_strike", 1)) < 0.16
		var block := impending and not bool(threat.get("unblockable", false))
		if block != guarding:
			_send_key(KEY_L, block)
			guarding = block
		if impending and not block and ticks - last_dodge > 24:
			_steer(-off)
			_send_key(KEY_F, true)
			_send_key(KEY_F, false)
			last_dodge = ticks
		else:
			_steer(off if off.length() > 1.55 or _arena.player.motor.facing.dot(off.normalized()) < 0.5 else Vector3.ZERO)
			if attack and not impending and off.length() < 2.35 and ticks % 14 == 0:
				var key := KEY_K if ticks % 56 == 0 else KEY_J
				_send_key(key, true)
				_send_key(key, false)
		hits = maxi(hits, boss.receiver.hit_count)
		ticks += 1
		await physics_frame
	_steer(Vector3.ZERO)
	if guarding:
		_send_key(KEY_L, false)
	var won := BossRematch.won()
	var passed: bool = _arena.finished and ((won and hits > 0) if attack else (_arena.player.is_dead() and damage[0] > 0))
	var label := "native Varkhan attack=%s won=%s ticks=%d hits=%d damage_taken=%.1f HP=%.1f difficulty=%s weapon=%s snapshot_sha256=%s" % [
		attack, won, ticks, hits, damage[0], _arena.player.health, AshDifficulty.current().id, _arena.player.weapon_loadout.slots[0].id,
		JSON.stringify(_snapshot()).sha256_text()]
	print(label)
	_check(passed, label)
	return passed

func _win(id: StringName) -> void:
	var route: Variant = _arena.get("_campaign_route")
	match id:
		VeyrChapter.ID:
			_arena._on_grunt_died(route.field.boss)
		GardenChapter.ID, MorthisChapter.ID:
			route.field.boss.emit_signal(&"subdued", route.field.boss)
		BragorChapter.ID:
			route.boss.yielded = true
		NerissaChapter.ID:
			route.run.subdue()
		GharothChapter.ID:
			route.run._next_room(3)
			route.run.subdue()
		NoctharChapter.ID:
			route.watch.yielded.emit()
		AzrakarChapter.ID:
			route.boss.surrendered.emit(route.boss)
		ThroneChapter.ID:
			route.boss.stone.emit(route.boss)
			route.boss.submitted_crown.emit(route.boss)

func _choice() -> bool:
	return await _until(func() -> bool:
		var rematch: Variant = _arena.get("_rematch")
		return rematch.dialog != null and rematch.dialog.visible and paused, 600)

func _says(text: String) -> bool:
	return _find(_arena.get("_rematch").dialog, func(node: Node) -> bool: return node is Label and node.text == text) != null

func _find(from: Node, test: Callable) -> Node:
	if test.call(from):
		return from
	for child: Node in from.get_children():
		var found := _find(child, test)
		if found != null:
			return found
	return null

func _labels_of(buttons: Array) -> Array:
	return buttons.map(func(button: Button) -> String: return button.text)

# ---- input ---------------------------------------------------------------------

func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _tap_key(code: Key) -> void:
	_send_key(code, true)
	await process_frame
	_send_key(code, false)
	await _frames(2)

func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await _frames(2)

func _press_down(pad: bool) -> void:
	if pad:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	else:
		await _tap_key(KEY_DOWN)

func _accept(pad: bool) -> void:
	if pad:
		await _pad(JOY_BUTTON_A)
	else:
		await _tap_key(KEY_ENTER)

func _back(pad: bool) -> void:
	if pad:
		await _pad(JOY_BUTTON_B)
	else:
		await _tap_key(KEY_ESCAPE)

func _click(control: Control) -> void:
	var at := control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		root.push_input(event, true)
		await process_frame
	await _frames(2)

func _until(test: Callable, ticks: int) -> bool:
	for i in ticks:
		if test.call():
			return true
		await physics_frame
	return test.call()
