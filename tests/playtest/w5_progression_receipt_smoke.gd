extends SmokeBase
## Real title, Veyr maps, blocked Varkhan transaction and Results. Journey controls positioning
## and feeds decisive receiver hits; the explicit confirmed-hit feed isolates mastery bookkeeping.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
const StyleStore := preload("res://game/style/chapter/chapter_style.gd")

func _scene(path: String) -> Node:
	for i in 900:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			return current_scene
	return null

func _hits(arena: Node, n: int) -> void:
	var events: Array[Dictionary] = []
	for i in n:
		events.append({"health_before": 50.0, "health_after": 49.0})
	arena.player.melee_hits_confirmed.emit(null, events)

func _run() -> void:
	IsolatedUserConfig.begin("w5_progression")
	VeyrChapter.save_path = "user://w5_veyr.cfg"
	AshWeaponMastery.save_path = "user://w5_weapon.cfg"
	StyleStore.save_path = "user://w5_style.cfg"
	PlaytestSession.fixed_seed = 92
	GameSettings.set_tutorial_offered(true)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _scene(PlaytestSession.MENU_SCENE)
	menu.campaign_button.pressed.emit()
	var intro := await _scene(PlaytestSession.CAMPAIGN_INTRO_SCENE)
	_check(intro != null, "real title opened Veyr")
	if intro != null:
		intro.skip_button.pressed.emit()
		await _frames(3)
		intro.skip_button.pressed.emit()
		var map := await _scene(VeyrChapter.MAP_ONE_SCENE)
		if map != null:
			await _story(map)
		else:
			_check(false, "title reached map one")
	await Journey.cleanup(self)
	paused = false
	await _failed_mastery()
	await _future_board()
	IsolatedUserConfig.end()
	_finish("W5_PROGRESSION_RECEIPT")

func _story(map: Node) -> void:
	_check(map.player.weapon_loadout.ids() == [&"katana"], "fresh Story has only Vesper")
	var seed := AshWeaponMastery.load_saved()
	seed.add(&"katana", 56)
	_check(seed.save() == OK, "disposable profile at 56 XP")
	map.stats.max_combo = 3
	map.stats.best_rank_index = 4
	map.stats.best_rank = "S"
	_hits(map, 3)
	if not await Journey.new(self, map, _check).cross():
		_check(false, "actual map crossing")
		return
	map = await _scene(VeyrChapter.MAP_TWO_SCENE)
	var journey := Journey.new(self, map, _check)
	if not await journey.forge(false):
		_check(false, "actual route reaches Varkhan")
		return
	map.stats.max_combo = 4
	map.stats.best_rank_index = 4
	map.stats.best_rank = "S"
	var wallet_before := SkillRuntime.current_profile().cinders
	_hits(map, 4)
	var route: RefCounted = journey.route
	var staging: String = route.run._store._staging_path
	DirAccess.make_dir_absolute(staging)
	var boss: Node = route.field.boss
	boss.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _frames(80)
	_check(not route._pending.is_empty() and not route.run.chapter_complete and not map.results.visible, "blocked Varkhan death is pending, no unlock/Results")
	DirAccess.remove_absolute(staging)
	route._retry_write()
	await _frames(3)
	_check(route._subdual != null and AshStoryArsenal.loadout().ids().has(&"gauntlets"), "successful retry commits Moon before outro")
	route._finish_outro()
	await _frames(8)
	var summary: Dictionary = map._last_summary
	var receipt: Dictionary = summary.get("progression_receipt", {})
	_check(map.results.visible and not receipt.is_empty(), "Results receives a frozen receipt")
	_check(receipt.get("weapon_unlocks", []) == [&"gauntlets"], "only first committed Seal I announces Moon")
	_check(receipt.get("run_id", "") == route.run.run_id and receipt.get("chapter", "") == VeyrChapter.ID, "receipt identifies this chapter run")
	var row: Dictionary = receipt.get("weapon_mastery", {}).get(&"katana", {})
	_check(row == {"xp_before": 56, "xp_after": 63, "xp_delta": 7, "rank_before": 0, "rank_after": 1}, "both maps' actual mastery transitions: %s" % row)
	_check(receipt.is_read_only() and row.is_read_only(), "nested receipt cannot be changed")
	var paid := SkillProfile.load_profile().cinders - wallet_before
	_check(paid == 40 and receipt.get("chapter_cinders", -1) == paid and receipt.get("chapter_best", {}).get("best", "") == "S" and receipt.get("has_delta", false), "chapter receipt matches actual saved S reward")
	var saved := FileAccess.get_sha256(AshWeaponMastery.save_path)
	map.results.show_results(summary)
	map.results.show_results(summary)
	map._flush_settlement()
	await _frames(3) # deliver deferred focus before leaving this screen
	_check(saved == FileAccess.get_sha256(AshWeaponMastery.save_path) and summary.get("progression_receipt", {}) == receipt, "double Results and flush do not change receipt or saved XP")
	# The same first clear, now through the actual Results action. Keep the map alive for the
	# cold-replay check below; its real route handler is exercised after the cold re-entry.
	var screen: AshResultsScreen = map.results
	screen.garden_requested.disconnect(map._continue_to_garden)
	var routes := [0]
	screen.garden_requested.connect(func() -> void: routes[0] += 1)
	while not screen.accepting_input():
		await process_frame
	screen.garden_button.pressed.emit()
	await _frames(3)
	var page := screen.get_node_or_null("Progression") as Control
	_check(page != null and page.is_visible_in_tree() and routes[0] == 0,
		"first Varkhan Continue opens dedicated progression before route; no Results overlap")
	if page != null and page.is_visible_in_tree():
		var words := ""
		for label: Label in page.find_children("*", "Label", true, false):
			words += label.text + "|"
		_check("WEAPON UNLOCKED · MOON (Gauntlets)" in words and "Varkhan" in words and "Seal I" in words
			and "Campaign → Weapons" in words and "56 → 63 XP" in words and "+40 Cinders" in words,
			"real committed unlock, source, armory and actual XP/Cinders reach the player's screen")
	_check(saved == FileAccess.get_sha256(AshWeaponMastery.save_path), "opening the receipt never re-saves XP")
	# Re-enter the same final map with its genuinely earned Seal: replayed outro is not a new unlock.
	paused = false
	reload_current_scene()
	await scene_changed
	var repeat := current_scene
	repeat._campaign_route._finish_outro()
	await _frames(8)
	var replay_receipt: Dictionary = repeat._last_summary.get("progression_receipt", {})
	_check(replay_receipt.get("chapter_cinders", -1) == 0 and not replay_receipt.get("has_delta", true), "previous chapter reward is not a fresh payout")
	_check(not replay_receipt.is_empty() and replay_receipt.get("weapon_unlocks", []).is_empty() and replay_receipt.get("weapon_mastery", {}).is_empty(), "earned Seal/cold outro do not fabricate new gains")

	# Re-present the original frozen first-clear receipt (not the cold replay's empty one)
	# through the real arena wiring. A Garden write failure must return to a usable Results.
	screen = repeat.results
	var garden_path := GardenChapter.save_path
	GardenChapter.save_path = "user://w5_missing_dir/garden.cfg"
	screen.show_results(summary)
	await _open_then_continue(screen)
	_check(screen.title_label.is_visible_in_tree() and screen.garden_button.has_focus()
		and screen._chapter_action_hint.is_visible_in_tree() and "GARDEN SAVE ERROR" in screen._chapter_action_hint.text,
		"real failed Garden route stays on Results, correct focus and actionable notice")
	GardenChapter.save_path = garden_path
	await _open_then_continue(screen)
	var garden := await _scene(GardenChapter.MAP_THREE_SCENE)
	_check(garden != null and CampaignBook.in_garden(), "the selected route really arrives on Garden map III")
	_check(saved == FileAccess.get_sha256(AshWeaponMastery.save_path), "two UI confirmations and retry never pay XP twice")

func _open_then_continue(screen: AshResultsScreen) -> void:
	var deadline := Time.get_ticks_msec() + 1800
	while not screen.accepting_input() and Time.get_ticks_msec() < deadline:
		await process_frame
	screen.garden_button.pressed.emit()
	await _frames(2)
	var page := screen.get_node_or_null("Progression") as Control
	_check(page != null and page.is_visible_in_tree() and not screen.title_label.is_visible_in_tree(),
		"real route first enters distinct saved progression")
	if page == null or not page.is_visible_in_tree():
		return
	deadline = Time.get_ticks_msec() + 1800
	while not screen.accepting_input() and Time.get_ticks_msec() < deadline:
		await process_frame
	(page.get("advance") as Button).pressed.emit()
	await _frames(3)

func _failed_mastery() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	var arena := await _scene(PlaytestSession.ARENA_SCENE)
	_check(arena != null, "real ordinary Lab loads")
	_check(arena.player.weapon_loadout.ids().has(&"gauntlets"), "ordinary Lab starts with Moon independently of Story")
	AshWeaponMastery.save_path = "user://missing_parent/w5_weapon.cfg"
	_hits(arena, 5)
	var observer: Node = arena.get_node("WeaponMastery")
	var screen: Node = arena.results
	screen.show_results({"outcome": "DEFEAT"})
	_check(observer.pending_xp(&"katana") == 5, "reading Results cannot consume pending mastery")
	paused = false
	arena._finish("DEFEAT")
	await _frames(8)
	var receipt: Dictionary = arena._last_summary.get("progression_receipt", {})
	_check(receipt.get("failed", []).has(&"weapon_mastery") and receipt.get("weapon_mastery", {}).is_empty(), "failed durable write becomes failure, not a successful delta")
	AshWeaponMastery.save_path = "user://w5_weapon.cfg"
	var before := AshWeaponMastery.load_saved().xp_of(&"katana")
	screen.show_results(arena._last_summary)
	_check(observer.pending_xp(&"katana") == 5 and AshWeaponMastery.load_saved().xp_of(&"katana") == before, "rendering a failed receipt must not retry persistence")
	observer.flush()
	_check(AshWeaponMastery.load_saved().xp_of(&"katana") == before + 5 and receipt.get("weapon_mastery", {}).is_empty(), "later retry commits exactly once; previous receipt stays frozen")
	await Journey.cleanup(self)

## The future Lab board is deliberately unreadable by this revision, but still retained verbatim.
func _future_board() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	SkillRuntime.profile = null
	RunRecords.config_path = "user://w5_future_board.cfg"
	var revision := RunRecords.current_lab_revision() + 1
	var row := RunRecords.entry_from_summary({"rank": "SS", "time": 42.0}, "older-hero")
	var cfg := ConfigFile.new()
	cfg.set_value("records", "version", 1)
	cfg.set_value("records", "lab_revision", revision)
	cfg.set_value("records", "lab", [row])
	cfg.set_value("records", "endless", [])
	_check(cfg.save(RunRecords.config_path) == OK, "future board fixture saved")
	var original := FileAccess.get_sha256(RunRecords.config_path)
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	var arena := current_scene
	await _frames(4)
	arena._finish("VICTORY")
	await _frames(8)
	var receipt: Dictionary = arena._last_summary.get("progression_receipt", {})
	var board: Dictionary = arena._last_summary.get("record", {})
	_check(receipt.get("record", {}).is_empty() and not receipt.get("has_delta", true), "protected future Lab board cannot create a delta")
	_check(board.get("place", -1) == 0 and not board.get("is_new_best", true) and board.get("best", {}).is_empty() and receipt.get("failed", []).is_empty(), "protected board has no fabricated place, best or failure")
	_check(FileAccess.get_sha256(RunRecords.config_path) == original, "protected Lab board remains byte identical")
	await Journey.cleanup(self)
	paused = false
	# The protection applies only to the incompatible Lab board, not a qualifying Endless run.
	PlaytestSession.endless = true
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	arena = current_scene
	await _frames(4)
	arena.wave = 3
	arena._finish("DEFEAT")
	await _frames(8)
	receipt = arena._last_summary.get("progression_receipt", {})
	var after := ConfigFile.new()
	_check(after.load(RunRecords.config_path) == OK and after.get_value("records", "lab_revision") == revision and after.get_value("records", "lab") == [row], "Endless update preserves future Lab rows")
	_check(receipt.get("record", {}).get("place", 0) > 0 and (after.get_value("records", "endless") as Array).size() == 1, "Endless still receives a persisted board placement")
	await Journey.cleanup(self)
	paused = false
	PlaytestSession.endless = false
