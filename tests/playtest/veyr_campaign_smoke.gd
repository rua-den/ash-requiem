extends SmokeBase
## F5 keyboard entry plus real authored encounter end/defeat transitions. The
## receiver fixture supplies decisive hits; this does not measure human run time.

const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
var _records_path := ""
var _profile_before: PackedByteArray
var _records_before: PackedByteArray
var _character_before: PackedByteArray
var _loadout_before: PackedByteArray

func _gui_key_event(code: Key, pressed: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)

func _gui_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		_gui_key_event(code, pressed)
		await process_frame
		await process_frame

## Drive Godot's focus notifications explicitly in headless; the OS never
## delivers the original key-up here. Only real GUI key events change a beat.
func _refocus_with_echo(code: Key, app: bool) -> void:
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT if app else Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await process_frame
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN if app else Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_gui_key_event(code, true, true)
	await process_frame
	await process_frame

func _scene(path: String, before_id: int = 0) -> Node:
	for i in 360:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != before_id and current_scene.scene_file_path == path:
			return current_scene
	return null

func _enter_intro(menu: Node) -> Node:
	var button: Button = menu.campaign_button
	var base_id := menu.get_instance_id()
	for i in menu.buttons.size():
		if root.gui_get_focus_owner() == button:
			break
		await _gui_key(KEY_S)
	_check(root.gui_get_focus_owner() == button, "Keyboard reaches the separate Campaign menu item")
	if root.gui_get_focus_owner() != button:
		return null
	await _gui_key(KEY_ENTER)
	# Seal I in the save: Campaign shows the chapter chooser, with Veyr CONTINUE focused.
	if current_scene == menu and menu.chapter_box != null and menu.chapter_box.visible:
		_check(root.gui_get_focus_owner() == menu.veyr_continue_button, "A Veyr run under way is the chooser's default")
		await _gui_key(KEY_ENTER)
	return await _scene(PlaytestSession.CAMPAIGN_INTRO_SCENE, base_id)

## Exercises stock delayed reactions instead of calling the arena's death signal directly.
func _clear_until(arena: Node, total: int) -> void:
	for i in 1600:
		if not is_instance_valid(arena) or int(arena.kills) >= total:
			return
		for enemy: Node in arena.grunts.duplicate():
			if is_instance_valid(enemy):
				var hp := enemy.get_node_or_null("HitReceiver") as HitReceiver
				if hp != null and hp.health > 0.0:
					hp.apply_damage({"damage": 9999.0, "style_event": "light_1"})
		await physics_frame

func _entry_snapshot(arena: Node) -> Array:
	var slots: Array[StringName] = []
	for weapon: WeaponDef in arena.player.weapon_loadout.slots:
		if weapon != null:
			slots.append(weapon.id)
	return [arena.encounter.id, arena.encounter.waves.size(), arena.player.health, arena.kills,
		arena.player.get_meta("character_id"), slots, SkillRuntime.active(), VowRun.ids()]

## The same entry once Seal I is in the save: its weapon joins Vesper in slot 2.
func _with_seal_weapon(entry: Array) -> Array:
	var out := entry.duplicate(true)
	out[5].append(AshStoryArsenal.RULES.seal_weapons["Veyr.Seal.I"])
	return out

func _still_unmodified() -> bool:
	return FileAccess.get_file_as_bytes(SkillProfile.config_path) == _profile_before \
		and FileAccess.get_file_as_bytes(RunRecords.config_path) == _records_before \
		and FileAccess.get_file_as_bytes(CharacterRegistry.config_path) == _character_before \
		and FileAccess.get_file_as_bytes(WeaponRegistry.config_path) == _loadout_before

func _chapter_hint_fits(results: AshResultsScreen, expected: String) -> bool:
	var hint := results.find_child("ChapterActionHint", true, false) as Label
	if hint == null or not hint.is_visible_in_tree() or hint.text != expected:
		return false
	var bounds := root.get_visible_rect()
	return hint.size.x > 0.0 and hint.size.y > 0.0 and bounds.encloses(hint.get_global_rect()) \
		and bounds.encloses(results.restart_button.get_global_rect()) and bounds.encloses(results.menu_button.get_global_rect())

func _run() -> void:
	root.size = Vector2i(1280, 720)
	IsolatedUserConfig.begin("veyr_campaign")
	GameSettings.set_tutorial_offered(true) # Campaign goes straight in; beta_polish_smoke covers the first-start offer
	VeyrChapter.save_path = "user://iso_veyr_campaign_%d.cfg" % OS.get_process_id()
	_records_path = RunRecords.config_path
	RunRecords.config_path = "user://iso_veyr_campaign_records.cfg"
	var profile := SkillProfile.new()
	profile.cinders = 73
	_check(profile.save() == OK, "Seed an existing profile")
	var records := RunRecords.new()
	records.submit(RunRecords.BOARD_LAB, {"rank": "A", "time": 89.0, "fighter": "ronin"})
	_check(records.save() == OK, "Seed an existing Lab record")
	_profile_before = FileAccess.get_file_as_bytes(SkillProfile.config_path)
	_records_before = FileAccess.get_file_as_bytes(RunRecords.config_path)
	var kane := CharacterRegistry.get_def(&"ronin")
	var kagari := CharacterRegistry.get_def(&"kagari")
	_check(SkinRegistry.select(kagari, &"kagari_r34")
		and CharacterRegistry.select(&"kagari") and WeaponRegistry.save_loadout([&"bow", &"gauntlets"]),
		"Seed the developer Lab fighter, skin and Bow/Moon slots")
	var character_config := ConfigFile.new()
	_check(character_config.load(CharacterRegistry.config_path) == OK, "Read the isolated Lab configuration")
	character_config.set_value(SkinRegistry.SECTION, String(kane.id), "ronin_chibi")
	character_config.set_value(SkinRegistry.UNLOCK_SECTION, "ronin_chibi", true)
	_check(character_config.save(CharacterRegistry.config_path) == OK
		and SkinRegistry.selected_id(kane) == &"kane_r4_graphite", "Old Kane skin preferences are retained and hidden before New Game+")
	_character_before = FileAccess.get_file_as_bytes(CharacterRegistry.config_path)
	_loadout_before = FileAccess.get_file_as_bytes(WeaponRegistry.config_path)
	# The campaign coach must not consume this first-time flag from the scored Lab.
	PlaytestSession.intro_seen = false
	PlaytestSession.fixed_seed = 27
	PlaytestSession.endless = true  # stale mode is discarded at Campaign entry.
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _scene(PlaytestSession.MENU_SCENE)
	if menu == null:
		_check(false, "F5 project menu loaded")
		_quit_clean()
		return
	var intro := await _enter_intro(menu)
	_check(intro != null and not PlaytestSession.endless, "Veyr plays as a distinct scene before the arena")
	if intro == null:
		_quit_clean()
		return
	await process_frame
	_check(root.gui_get_focus_owner() == intro.skip_button, "Skip has visible keyboard focus")
	await _gui_key(KEY_LEFT)
	_check(root.gui_get_focus_owner() == intro.replay_button, "Replay is keyboard reachable")
	_gui_key_event(KEY_ENTER, true)
	await process_frame
	await process_frame
	_check(is_instance_valid(intro) and current_scene == intro and intro.panel_index == 0, "Replay restarts intro without launching a second scene")
	var intro_id := intro.get_instance_id()
	await _refocus_with_echo(KEY_ENTER, true)
	_check(is_instance_valid(intro) and current_scene == intro and intro.beat == 0,
		"Application refocus does not turn a held Replay echo into a skip")
	await _gui_key(KEY_ESCAPE)
	_gui_key_event(KEY_ENTER, false)
	_check(is_instance_valid(intro) and current_scene == intro and intro.beat == 1
		and intro._chapter.text.contains("KANE AWAKENING"), "First fresh Escape after refocus advances only to Awakening")
	if not is_instance_valid(intro) or current_scene != intro or intro.beat != 1:
		_quit_clean()
		return
	intro._start_panels()
	intro._process(6.0)
	_check(intro.panel_index == 1 and intro._panel.texture != null, "Awakening fallback uses the public story illustrations")
	await _gui_key(KEY_LEFT)
	await _gui_key(KEY_ENTER)
	_check(current_scene == intro and intro.beat == 1 and intro.panel_index == 0, "Replay restarts only the active Awakening")
	await _gui_key(KEY_ESCAPE)
	var arena := await _scene(VeyrChapter.MAP_ONE_SCENE, intro_id)
	_check(arena != null and arena.ready_ok and PlaytestSession.is_campaign() and arena._campaign_route != null,
		"Skipping Awakening enters the real Stage 1 arena")
	if arena == null or arena._campaign_route == null:
		_quit_clean()
		return
	_check(arena.encounter.id == VeyrChapter.ID and arena.runner == null and arena._campaign_route.run.opening_complete
		and not arena.training and not SkillRuntime.active() and not PlaytestSession.intro_seen and VowRun.ids().is_empty(),
		"Chapter uses the authored group director without coach or ranked systems")
	var entry := _entry_snapshot(arena)
	var blade: WeaponDef = arena.player.weapon_loadout.slots[0]
	var body := arena.player.get_node_or_null("Motor/Body/CharModel") as SuperheroCharacterModel
	_check(arena.player.get_meta("character_id") == &"ronin"
		and body is KaneR4GraphiteModel and body.armor_variant == &"builtin_kane_r4"
		and VeyrChapter.skin().id == &"kane_r4_graphite"
		and blade.display_name == "Vesper" and blade == WeaponRegistry.get_def(&"katana")
		and arena.player.weapon_loadout.slots[1] == null,
		"Stage 1 uses Kane's current armor and exactly the live one-slot Vesper definition/rig")
	_check(WeaponRegistry.get_def(&"katana").display_name == "Vesper" and CharacterRegistry.selected() == &"ronin"
		and String(CharacterRegistry._load_cfg().get_value(CharacterRegistry.SECTION, "selected", "")) == "kagari"
		and SkinRegistry.selected_id(kane) == &"kane_r4_graphite" and _still_unmodified(),
		"Story overrides neither the global Vesper definition nor saved Lab fighter, skin and armory slots")
	# Kill as soon as the real receiver exists: a player with a powerful weapon may
	# clear simultaneous adds before authored delays. No missing spawns or false clears.
	arena._on_encounter_completed()
	_check(not arena.finished and arena.has_node("CampaignMapOne"), "The causeway cannot be cleared without enemy deaths")
	var journey := Journey.new(self, arena, _check)
	if not await journey.approach() or not await journey.branch("A") or not await journey.court():
		_quit_clean()
		return
	_check(arena.kills == 21 and not arena.results.visible and not arena.finished,
		"Map I waits for deliberate arch entry after the Heavy")
	if not await journey.use("map_exit"):
		_quit_clean()
		return
	var second_path := "res://game/campaign/maps/map_two.tscn"
	var second := await _scene(second_path)
	_check(second != null and second.ready_ok and second.campaign_stage == 2 and second.encounter.id == &"veyr_02"
		and second.has_node("CampaignMapTwo") and second.kills == 0, "New Map II scene, live combat and distinct art")
	if second == null:
		_quit_clean()
		return
	var second_entry := _entry_snapshot(second)
	journey = Journey.new(self, second, _check)
	if not await journey.forge(false):
		_quit_clean()
		return
	for i in 250:
		if not second.grunts.is_empty() and second.grunts[0].has_meta(&"campaign_boss_id"):
			break
		await physics_frame
	var boss: Node = second.grunts[0] if not second.grunts.is_empty() else null
	_check(boss is AshElite and boss.get_meta(&"campaign_boss_id", &"") == &"varkhan"
		and second.kills == 12 and not second.finished, "05e and manual red door precede the one named boss")
	if boss == null or not boss.has_meta(&"campaign_boss_id"):
		_quit_clean()
		return
	var boss_hp := boss.get_node("HitReceiver") as HitReceiver
	boss_hp.apply_damage({"damage": 1.0, "style_event": "light_1"})
	var hp_before_fall := boss_hp.health
	(boss as Node3D).global_position.y = -50.0
	second._enforce_bounds()
	_check(second.grunts.has(boss) and boss_hp.health == hp_before_fall and boss_hp.max_health == 560.0
		and (boss as Node3D).global_position.y > -1.0 and second.kills == 12 and not second.finished,
		"Boss ring-out recovers the same live opponent, never HP, kills or victory")
	await _clear_until(second, 13)
	_check(second._campaign_route.run.chapter_complete and not second.results.visible,
		"The real boss grants the seal before the skippable presentation")
	second._campaign_route._finish_outro()
	for i in 8: await process_frame
	_check(second.results.visible and second._last_summary.get("outcome") == "VICTORY"
		and second.results.title_label.text == AshUiTheme.spaced("CHAPTER COMPLETE") and second._last_summary.get("kills") == 34,
		"Only defeating Varkhan completes the chapter, with 34 unique kills across two maps")
	if not second.results.visible:
		_quit_clean()
		return
	_check(_chapter_hint_fits(second.results, "Replay restarts both films. Skip each, then try the other Causeway route."),
		"Visible victory card explains the two skippable films and the alternate route without clipping either button")
	_check(_still_unmodified() and not second._last_summary.has("record") and not second._last_summary.has("economy"),
		"Clearing a chapter cannot rewrite existing records or skill data")
	OS.delay_msec(650)
	_check(root.gui_get_focus_owner() == second.results.garden_button, "Victory offers the Garden first")
	await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	intro = await _scene(PlaytestSession.CAMPAIGN_INTRO_SCENE)
	_check(intro != null and intro.beat == 0, "Final Replay Chapter revisits Veyr, then Awakening")
	if intro == null:
		_quit_clean()
		return
	# Skip Veyr, omit its Escape key-up, and simulate losing window focus.
	_gui_key_event(KEY_ESCAPE, true)
	await process_frame
	await process_frame
	await _refocus_with_echo(KEY_ESCAPE, false)
	_check(is_instance_valid(intro) and current_scene == intro and intro.beat == 1,
		"Window refocus and a held Escape echo cannot skip Awakening")
	await _gui_key(KEY_J)
	arena = await _scene(VeyrChapter.MAP_ONE_SCENE)
	_gui_key_event(KEY_ESCAPE, false)
	_check(arena != null and _entry_snapshot(arena) == _with_seal_weapon(entry) and not arena.pause_menu.is_open()
		and arena.player.action_runner.current_action == null,
		"First fresh J after window refocus skips Awakening into clean first Map I without a latent attack or Pause")
	if arena == null:
		_quit_clean()
		return
	journey = Journey.new(self, arena, _check)
	if not await journey.cross():
		_quit_clean()
		return
	arena = await _scene(second_path)
	if arena == null:
		_check(false, "Replayed Map I crosses into the Bellfoundry")
		_quit_clean()
		return
	arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	for i in 5:
		await process_frame
	_check(arena.results.visible and arena._last_summary.get("outcome") == "DEFEAT"
		and arena.results.retry_button.text == "RETRY" and _still_unmodified(),
		"Defeat exposes Retry but records no awards")
	_check(arena.results.title_label.text == AshUiTheme.spaced("DEFEAT")
		and _chapter_hint_fits(arena.results, "Retry at Bellfoundry Gate in Map II: Bellfoundry with full health."),
		"Map II defeat explains this map's Retry and is not a chapter clear")
	if not arena.results.visible:
		_quit_clean()
		return
	var defeated_id := arena.get_instance_id()
	OS.delay_msec(650)
	# Campaign defeat now prioritizes recovery, unlike scored Lab defeat. A fresh
	# Enter on the default Retry should load the same authored checkpoint.
	_check(arena.results.accepting_input() and root.gui_get_focus_owner() == arena.results.retry_button,
		"Map II defeat focuses Retry after the real accept grace")
	await _gui_key(KEY_ENTER)
	arena = await _scene(second_path, defeated_id)
	_check(arena != null and _entry_snapshot(arena) == _with_seal_weapon(second_entry), "Map II defeat retries the Map II entry with fresh health and zero stage kills")
	if arena == null:
		_quit_clean()
		return
	arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	for i in 5:
		await process_frame
	OS.delay_msec(650)
	_check(arena.results.accepting_input() and root.gui_get_focus_owner() == arena.results.retry_button,
		"Repeated Map II defeat still focuses Retry")
	await _gui_key(KEY_S)
	_check(root.gui_get_focus_owner() == arena.results.restart_button and arena.results.restart_button.text == "MAIN MENU",
		"Mapped Down explicitly selects Main Menu on Campaign defeat")
	await _gui_key(KEY_ENTER)
	menu = await _scene(PlaytestSession.MENU_SCENE)
	_check(menu != null and menu.play_button.text == "ENTER LAB" and not menu.character_select.visible,
		"Results Main Menu returns without hijacking Lab or forcing another chapter")
	if menu == null:
		_quit_clean()
		return
	# The menu restores the last committed region. A fresh fixture exercises both fallback movies.
	menu._on_campaign()
	_check(menu.chapter_box.visible and root.gui_get_focus_owner() == menu.veyr_continue_button,
		"With Seal I, Campaign offers the chapters and defaults to the Veyr run under way")
	await _gui_key(KEY_ENTER)
	var resumed := await _scene(second_path)
	_check(resumed != null and resumed._campaign_route.run.current_map == 2
		and resumed._campaign_route.run.checkpoint == "CP1", "Menu resumes Bellfoundry after a new load")
	if resumed == null:
		_quit_clean()
		return
	_check(VeyrChapter.replay(), "Clean replay fixture retains entitlements")
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	menu = await _scene(PlaytestSession.MENU_SCENE)
	intro = await _enter_intro(menu)
	if intro == null:
		_quit_clean()
		return
	# Observe the actual presentation/timer completion path without waiting 72s of video wall time.
	intro._start_panels()
	_check(not intro.using_video and intro._panel.texture != null and not intro._caption.text.is_empty(),
		"Missing/unplayable video has a real illustrated Veyr fallback")
	intro._process(6.0)
	_check(intro.panel_index == 1 and intro._panel.texture != null, "Fallback advances to the next in-repo plate")
	intro_id = intro.get_instance_id()
	intro._process(67.0)
	await process_frame
	await process_frame
	_check(is_instance_valid(intro) and current_scene == intro and intro.beat == 1,
		"Watching Veyr to completion starts Awakening, not the fight")
	if not is_instance_valid(intro) or current_scene != intro:
		_quit_clean()
		return
	# Simulate a truncated video ending after just one second of decoded frames.
	intro._video.stop()
	intro._video.stream = null
	intro._video_time = 1.0
	intro.using_video = true
	intro._on_video_finished()
	_check(not intro.using_video and intro.beat == 1 and intro._panel.texture != null
		and intro._caption.text.contains("Kane"), "Premature decoder finish falls back without skipping Awakening")
	intro._process(19.0)
	arena = await _scene(VeyrChapter.MAP_ONE_SCENE, intro_id)
	_check(arena != null and _entry_snapshot(arena) == _with_seal_weapon(entry) and _still_unmodified(),
		"Watching both fallbacks starts the identical Stage 1 as skipping both")
	if arena == null:
		_quit_clean()
		return
	arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	for i in 5:
		await process_frame
	_check(arena.results.visible and arena.results.title_label.text == AshUiTheme.spaced("DEFEAT")
		and _chapter_hint_fits(arena.results, "Retry at Ash Field in Map I: Veyr Causeway with full health."),
		"Map I defeat explains this map's Retry without marking a win")
	OS.delay_msec(650)
	_check(arena.results.accepting_input() and root.gui_get_focus_owner() == arena.results.retry_button,
		"Map I defeat also defaults to Retry after the accept grace")
	await _gui_key(KEY_S)
	_check(root.gui_get_focus_owner() == arena.results.restart_button and arena.results.restart_button.text == "MAIN MENU",
		"Map I defeat can deliberately select Main Menu before returning to Lab")
	await _gui_key(KEY_ENTER)
	menu = await _scene(PlaytestSession.MENU_SCENE)
	if menu == null:
		_check(false, "Return from a second Campaign to the main menu")
		_quit_clean()
		return
	for i in menu.buttons.size():
		if root.gui_get_focus_owner() == menu.play_button:
			break
		await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	arena = await _scene(PlaytestSession.ARENA_SCENE, menu.get_instance_id() if is_instance_valid(menu) else 0)
	if arena != null:
		var lab_slots: Array[WeaponDef] = arena.player.weapon_loadout.slots
		_check(PlaytestSession.is_lab() and arena.runner == null and arena.player.get_meta("character_id") == &"kagari"
			and arena.player.get_node_or_null("Motor/Body/CharModel") is KagariR34Model
			and lab_slots[0].id == &"bow" and lab_slots[1].id == &"gauntlets" and _still_unmodified(),
			"Actual return to Lab still plays the saved Kagari/R34 and Bow/Moon, with all four data files unchanged")
	else:
		_check(false, "Lab remains accessible after Campaign")
	_quit_clean()

func _quit_clean() -> void:
	if FileAccess.file_exists(VeyrChapter.save_path):
		DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	if FileAccess.file_exists(RunRecords.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunRecords.config_path))
	RunRecords.config_path = _records_path
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("VEYR_CAMPAIGN_SMOKE")
