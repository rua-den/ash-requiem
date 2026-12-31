extends SmokeBase
## Isolated menu/Results fixture. Real input progression is an independent test.
const Home := preload("res://tests/playtest/support/throne_home_fixture.gd")
const Menu := preload("res://game/ui/main_menu.tscn")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Store := preload("res://game/campaign/veyr/logic/run_store.gd")

class FailedPublication extends Store:
	func _publish(_staged: String) -> Error:
		DirAccess.remove_absolute(_path)
		return ERR_FILE_CANT_WRITE

func _run() -> void:
	IsolatedUserConfig.begin("throne_chooser")
	var home := Home.new()
	_check(home.setup(), "eight isolated validated owner files")
	var legacy := ConfigFile.new()
	legacy.set_value(SkinRegistry.SECTION, "ronin", "ronin_chibi")
	legacy.set_value(SkinRegistry.UNLOCK_SECTION, "ashcroft_plate", true)
	_check(legacy.save(CharacterRegistry.config_path) == OK, "fixture retains old Kane skin preferences")
	CharacterRegistry.mark_kagari_announced() # the one-time notice has its own smoke
	var saved := ThroneChapter.save_path
	ThroneChapter.save_path = "user://throne-chooser-%d.cfg" % Time.get_ticks_usec()
	var menu: Variant = Menu.instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_campaign()
	_check(menu.veyr_replay_button.text == "REPLAY" and not CampaignBook.start_new_game_plus()
		and _standard_kane_only(), "eight seals without a validated finale leave the standard Veyr replay and appearance")
	var final_entry := AshLateChapters.after(AzrakarChapter.ID)
	_check(final_entry != null and final_entry.stage == 11 and final_entry.id == ThroneChapter.ID, "VIII leads to a finale, not Seal IX")
	var row: Dictionary = menu._late_rows[ThroneChapter.ID]
	_check(menu._default_chapter_button() == row.resume and not row.resume.disabled, "normal title offers the eight-seal finale without scrolling down eight replay rows")
	var early := InputEventKey.new()
	early.keycode = KEY_ENTER
	early.physical_keycode = KEY_ENTER
	early.pressed = true
	Input.parse_input_event(early)
	Input.flush_buffered_events()
	early = early.duplicate()
	early.pressed = false
	Input.parse_input_event(early)
	Input.flush_buffered_events()
	_check(not FileAccess.file_exists(ThroneChapter.save_path), "Enter before first layout cannot start a hidden row")
	await _check_ring(menu, row.resume)
	var results := AshResultsScreen.new()
	root.add_child(results)
	results.show_results({"outcome":"VICTORY","chapter":AzrakarChapter.ID})
	await process_frame
	_check(results.bragor_button.visible and results.bragor_button.text == "CONTINUE TO THE ASH THRONE", "normal VIII Results offer the finale")
	_check(not FileAccess.file_exists(ThroneChapter.save_path), "browsing eight grooves cannot mint a crown")
	var current := ThroneChapter.Run.new(ThroneChapter.save_path)
	_check(current.start_new() and current.pass_gate() and current.break_stone() and current.take_crown(), "isolated unissued order fixture")
	menu._refresh_chapters()
	_check("your order" in row.status.text and not row.resume.disabled and row.replay.disabled,
		"before the order the title offers continuation, never replacement")
	_check(current.order_withdrawal(), "isolated already-issued order fixture")
	menu._refresh_chapters()
	_check("withdrawal has begun" in row.status.text and row.replay.disabled, "epilogue is distinct from a still-pending order")
	_check(menu.veyr_replay_button.text == "REPLAY" and not CampaignBook.start_new_game_plus()
		and _standard_kane_only(), "first pending epilogue cannot offer or activate New Game+")
	_check(current.finish_ending(), "acknowledged finale fixture")
	menu._refresh_chapters()
	_check("Part I complete" in row.status.text and row.resume.disabled and not row.replay.disabled, "clear finite finish and only deliberate replay")
	_check(menu.veyr_replay_button.text == "NEW GAME+" and _standard_kane_only(), "acknowledgement offers New Game+ without granting archived skins")
	_check(CampaignBook.replay_saved_veyr() and VeyrChapter.replay() and _standard_kane_only(),
		"ordinary saved and chapter replays never activate the offer")
	menu._close_chapters()
	menu._on_campaign()
	await _check_ring(menu, menu._default_chapter_button())
	menu.free()
	results.free()
	menu = Menu.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	_check(menu.campaign_button.has_focus(), "finished Part I lands on Campaign even with tutorial unfinished")
	_check(menu._part_i_heading.text == "PART I COMPLETE" and not menu.new_tag.visible,
		"completed title acknowledges the achievement rather than advertising a new tutorial")
	menu.free()
	var sixth_save: PackedByteArray = FileAccess.get_file_as_bytes(home.paths[5])
	var damaged := FileAccess.open(home.paths[5], FileAccess.WRITE)
	damaged.store_string("this is not a valid chapter save")
	damaged.close()
	var before := FileAccess.get_sha256(home.paths[5])
	menu = Menu.instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_campaign()
	_check(not menu._late_rows.has(ThroneChapter.ID) and menu._locked_throne_hint != null and "Restore the unreadable VI Gharoth save." in menu._locked_throne_hint.text,
		"damaged owner reads name the correct repair without offering a bypass")
	_check(menu.veyr_replay_button.text == "REPLAY" and not CampaignBook.start_new_game_plus()
		and _standard_kane_only(), "a damaged owner blocks New Game+ despite the acknowledged Throne save")
	_check(FileAccess.get_sha256(home.paths[5]) == before, "recovery hint never rewrites the damaged save")
	menu.free()
	var repaired := FileAccess.open(home.paths[5], FileAccess.WRITE)
	repaired.store_buffer(sixth_save)
	repaired.close()
	_check_failed_publication()
	await _enter_new_game_plus(home.paths)
	DirAccess.remove_absolute(ThroneChapter.save_path)
	ThroneChapter.save_path = saved
	home.close()
	CampaignBook.reset()
	IsolatedUserConfig.end()
	_finish("THRONE_CHOOSER_SMOKE")

func _standard_kane_only() -> bool:
	var kane := CharacterRegistry.get_def(VeyrChapter.FIGHTER_ID)
	return (not CampaignBook.new_game_plus_active() and _offered_skins(kane) == [&"kane_r4_graphite"]
		and VeyrChapter.skin().id == &"kane_r4_graphite" and not SkinRegistry.select(kane, &"ronin_chibi"))

func _offered_skins(def: CharacterDef) -> Array[StringName]:
	var ids: Array[StringName] = []
	for skin: SkinDef in SkinRegistry.skins_for(def):
		ids.append(skin.id)
	return ids

func _check_failed_publication() -> void:
	var run := Run.new(VeyrChapter.save_path)
	var raw: Dictionary = run._store.read()["state"]
	raw["entitlements"][Run.CHEST_REWARDS["T01"]] = true
	_check(run._store.write(raw) == OK and run.load_save() == OK and run.complete_opening(),
		"fixture has a Veyr checkpoint and a previously earned chest reward")
	var snapshot: Dictionary = run._snapshot()
	var before: String = FileAccess.get_sha256(VeyrChapter.save_path)
	run._store = FailedPublication.new(VeyrChapter.save_path)
	_check(not run.start_new(true) and run.save_error == ERR_FILE_CANT_WRITE and run._snapshot() == snapshot,
		"failed replacement rolls back the new run and entitlement in memory")
	_check(_standard_kane_only() and FileAccess.get_sha256(VeyrChapter.save_path) == before,
		"after destination loss, a cold read recovers the previous save and never grants the archive")

func _enter_new_game_plus(chapter_paths: Array[String]) -> void:
	var other_saves: Dictionary[String, String] = {}
	for path: String in chapter_paths.slice(1) + [ThroneChapter.save_path]:
		other_saves[path] = FileAccess.get_sha256(path)
	var previous := Run.new(VeyrChapter.save_path)
	_check(previous.load_save() == OK, "previous Veyr run was preserved before entry")
	var menu: Variant = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_campaign()
	var button: Button = menu.veyr_replay_button
	button.grab_focus()
	await process_frame
	await process_frame
	_check(button.text == "NEW GAME+" and button.has_focus()
		and "Restart Veyr with earned rewards" in menu.chapter_line.text,
		"focused New Game+ button explains the restart and retained rewards")
	await _gui_key(KEY_ENTER)
	var select: CharacterSelect = menu.character_select
	_check(select.visible and Run.new(VeyrChapter.save_path).load_save() == OK and not CampaignBook.new_game_plus_active(),
		"New Game+ asks who plays before it writes")
	await _gui_key(KEY_ENTER) # pick the focused Kane card
	await _gui_key(KEY_ENTER) # Continue
	var intro := await _scene(PlaytestSession.CAMPAIGN_INTRO_SCENE)
	var cold := Run.new(VeyrChapter.save_path)
	_check(intro != null and PlaytestSession.is_campaign() and cold.load_save() == OK
		and cold.current_map == 1 and cold.run_id != previous.run_id and cold.opening_films == 0
		and cold.has_entitlement(Run.NEW_GAME_PLUS) and cold.has_entitlement(Run.SEAL_I)
		and cold.has_entitlement(Run.CHEST_REWARDS["T01"]), "real chooser acceptance starts the Veyr opening and commits all entitlements together")
	var kane := CharacterRegistry.get_def(VeyrChapter.FIGHTER_ID)
	_check(CampaignBook.new_game_plus_active() and _offered_skins(kane) == [&"kane_r4_graphite", &"ashcroft_plate", &"ronin_chibi"]
		and VeyrChapter.skin().id == &"ronin_chibi", "cold activation offers both archives and resolves the saved preference for Veyr")
	if intro != null:
		await _gui_key(KEY_ESCAPE)
		await _gui_key(KEY_ESCAPE)
		var arena := await _scene(VeyrChapter.MAP_ONE_SCENE)
		var model: Node = arena.player.get_node_or_null("Motor/Body/CharModel") if arena != null else null
		_check(model != null and model.scene_file_path == VeyrChapter.skin().model_scene.resource_path,
			"the real New Game+ arena applies the selected archived outfit")
	for path: String in other_saves:
		_check(FileAccess.get_sha256(path) == other_saves[path], "Veyr entry leaves %s unchanged" % path.get_file())
	CampaignBook.reset()
	_check(CampaignBook.new_game_plus_active() and CampaignBook.replay_saved_veyr() and CampaignBook.new_game_plus_active(),
		"clearing runtime state and replaying Veyr preserve the saved entitlement")
	_check(SkinRegistry.select(kane, &"ashcroft_plate") and VeyrChapter.skin().id == &"ashcroft_plate",
		"Veyr resolves the other archive outfit after the player selects it")
	var raw: Dictionary = cold._store.read()["state"]
	raw["map"] = "invalid"
	_check(cold._store.write(raw) == OK and _standard_kane_only(),
		"a damaged Veyr snapshot fails closed even when it contains the entitlement")

func _gui_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _scene(path: String) -> Node:
	for frame: int in 360:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			return current_scene
	return null

func _check_ring(menu: Variant, first: Button) -> void:
	for frame: int in 4:
		await process_frame
	var scroll: ScrollContainer = menu._chapter_scroll
	_check(first.has_focus() and scroll.get_global_rect().encloses(first.get_global_rect()), "initial focus %s inside %s at %s, current %s" % [first.text, scroll.get_global_rect(), first.get_global_rect(), root.gui_get_focus_owner()])
	var original: Vector2i = root.size
	for resolution: Vector2i in [Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		for button: Button in menu._chapter_ring:
			button.grab_focus()
			await process_frame
			await process_frame
			if scroll.is_ancestor_of(button):
				_check(scroll.get_global_rect().grow(0.5).encloses(button.get_global_rect()),
					"%s visible at %s" % [button.text, resolution])
	root.size = original
