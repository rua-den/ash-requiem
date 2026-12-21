extends SmokeBase
## F5 keyboard entry plus real authored encounter end/defeat transitions. The
## receiver fixture supplies decisive hits; this does not measure human run time.

var _records_path := ""
var _profile_before: PackedByteArray
var _records_before: PackedByteArray
var _character_before: PackedByteArray
var _loadout_before: PackedByteArray

func _gui_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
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
	return await _scene(PlaytestSession.CAMPAIGN_INTRO_SCENE, base_id)

func _entry_snapshot(arena: Node) -> Array:
	var slots: Array[StringName] = []
	for weapon: WeaponDef in arena.player.weapon_loadout.slots:
		if weapon != null:
			slots.append(weapon.id)
	return [arena.encounter.id, arena.encounter.waves.size(), arena.player.health, arena.kills,
		arena.player.get_meta("character_id"), slots, SkillRuntime.active(), VowRun.ids()]

func _still_unmodified() -> bool:
	return FileAccess.get_file_as_bytes(SkillProfile.config_path) == _profile_before \
		and FileAccess.get_file_as_bytes(RunRecords.config_path) == _records_before \
		and FileAccess.get_file_as_bytes(CharacterRegistry.config_path) == _character_before \
		and FileAccess.get_file_as_bytes(WeaponRegistry.config_path) == _loadout_before

func _run() -> void:
	IsolatedUserConfig.begin("veyr_campaign")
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
	_check(SkinRegistry.select(kane, &"ronin_chibi") and SkinRegistry.select(kagari, &"kagari_r34")
		and CharacterRegistry.select(&"kagari") and WeaponRegistry.save_loadout([&"bow", &"gauntlets"]),
		"Seed a different saved Lab fighter, both skins and Bow/Moon slots")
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
	await _gui_key(KEY_ENTER)
	_check(is_instance_valid(intro) and current_scene == intro and intro.panel_index == 0, "Replay restarts intro without launching a second scene")
	var intro_id := intro.get_instance_id()
	await _gui_key(KEY_ESCAPE)
	_check(is_instance_valid(intro) and current_scene == intro and intro.beat == 1
		and intro._chapter.text.contains("KANE AWAKENING"), "Veyr Skip advances only to Kane Awakening")
	if not is_instance_valid(intro) or current_scene != intro:
		_quit_clean()
		return
	intro._start_panels()
	intro._process(6.0)
	_check(intro.panel_index == 1 and intro._panel.texture != null, "Awakening fallback uses the public story illustrations")
	await _gui_key(KEY_LEFT)
	await _gui_key(KEY_ENTER)
	_check(current_scene == intro and intro.beat == 1 and intro.panel_index == 0, "Replay restarts only the active Awakening")
	await _gui_key(KEY_ESCAPE)
	var arena := await _scene(PlaytestSession.ARENA_SCENE, intro_id)
	_check(arena != null and arena.ready_ok and PlaytestSession.is_campaign() and arena.runner != null,
		"Skipping Awakening enters the real Stage 1 arena")
	if arena == null or arena.runner == null:
		_quit_clean()
		return
	_check(arena.encounter.id == VeyrChapter.ID and arena.encounter.waves.size() == 1
		and not arena.training and not SkillRuntime.active() and not PlaytestSession.intro_seen and VowRun.ids().is_empty(),
		"Chapter reuses one authored wave without coach or ranked systems")
	var entry := _entry_snapshot(arena)
	var blade: WeaponDef = arena.player.weapon_loadout.slots[0]
	var body := arena.player.get_node_or_null("Motor/Body/CharModel") as SuperheroCharacterModel
	_check(arena.player.get_meta("character_id") == &"ronin"
		and body is KaneR4GraphiteModel and body.armor_variant == &"builtin_kane_r4"
		and VeyrChapter.skin().id == &"kane_r4_graphite"
		and blade.display_name == "Vesper" and blade == WeaponRegistry.get_def(&"katana")
		and arena.player.weapon_loadout.slots[1] == null,
		"Stage 1 uses Kane JawPinned and exactly the live one-slot Vesper definition/rig")
	_check(WeaponRegistry.get_def(&"katana").display_name == "Vesper" and CharacterRegistry.selected() == &"kagari"
		and SkinRegistry.selected_id(kane) == &"ronin_chibi" and _still_unmodified(),
		"Story overrides neither the global Vesper definition nor saved Lab fighter, skin and armory slots")
	for i in 1600:
		if arena.finished:
			break
		for enemy: Node in arena.grunts.duplicate():
			if is_instance_valid(enemy):
				var receiver: HitReceiver = enemy.get_node_or_null("HitReceiver") as HitReceiver
				if receiver != null and receiver.health > 0.0:
					receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
		await physics_frame
	for i in 4:
		await process_frame
	_check(arena.results.visible and arena.kills == 3 and arena._last_summary.get("outcome") == "VICTORY"
		and arena.results.title_label.text == AshUiTheme.spaced("CHAPTER COMPLETE"),
		"Clearing three authored opponents shows the actual chapter ending")
	if not arena.results.visible:
		_quit_clean()
		return
	_check(_still_unmodified() and not arena._last_summary.has("record") and not arena._last_summary.has("economy"),
		"Clearing a chapter cannot rewrite existing records or skill data")
	var cleared_id := arena.get_instance_id()
	OS.delay_msec(650)
	await _gui_key(KEY_ENTER)
	arena = await _scene(PlaytestSession.ARENA_SCENE, cleared_id)
	_check(arena != null and arena.runner != null and _entry_snapshot(arena) == entry,
		"Replay restarts fresh fight with the same fighter/loadout without intro")
	if arena == null or arena.runner == null:
		_quit_clean()
		return
	arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	for i in 5:
		await process_frame
	_check(arena.results.visible and arena._last_summary.get("outcome") == "DEFEAT"
		and arena.results.retry_button.text == "RETRY" and _still_unmodified(),
		"Defeat exposes Retry but records no awards")
	if not arena.results.visible:
		_quit_clean()
		return
	var defeated_id := arena.get_instance_id()
	OS.delay_msec(650)
	await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	arena = await _scene(PlaytestSession.ARENA_SCENE, defeated_id)
	_check(arena != null and _entry_snapshot(arena) == entry, "Keyboard Retry also starts a fresh chapter, not the intro")
	if arena == null:
		_quit_clean()
		return
	arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	for i in 5:
		await process_frame
	OS.delay_msec(650)
	await _gui_key(KEY_ENTER)
	menu = await _scene(PlaytestSession.MENU_SCENE)
	_check(menu != null and menu.play_button.text == "ENTER LAB" and not menu.character_select.visible,
		"Results Main Menu returns without hijacking Lab or forcing another chapter")
	if menu == null:
		_quit_clean()
		return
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
	arena = await _scene(PlaytestSession.ARENA_SCENE, intro_id)
	_check(arena != null and _entry_snapshot(arena) == entry and _still_unmodified(),
		"Watching both fallbacks starts the identical Stage 1 as skipping both")
	if arena == null:
		_quit_clean()
		return
	arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	for i in 5:
		await process_frame
	OS.delay_msec(650)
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
	if FileAccess.file_exists(RunRecords.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunRecords.config_path))
	RunRecords.config_path = _records_path
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("VEYR_CAMPAIGN_SMOKE")
