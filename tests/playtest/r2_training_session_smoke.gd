extends "res://tests/playtest/support/r2_training_harness.gd"
## Common T6 admission and lifecycle. Native title/picker input is the UI lane.
## All seeded files are isolated and compared byte-for-byte.

const TAG := "r2_training_session"
const MASTERY_PATH := "user://r2_training_session_mastery.cfg"
const RECORDS_PATH := "user://r2_training_session_records.cfg"
var _session: GDScript
var _before: Dictionary
var _blocked_before := 0

func _run() -> void:
	# A missing new interface is an explicit RED, not a parser failure or timeout.
	if not ResourceLoader.exists(R2_SESSION_PATH):
		_check(false, "explicit R2 session admission is not implemented")
		_finish("R2_TRAINING_SESSION_SMOKE")
		return
	_session = load(R2_SESSION_PATH) as GDScript
	IsolatedUserConfig.begin(TAG)
	var old_mastery := AshWeaponMastery.save_path
	var old_records := RunRecords.config_path
	AshWeaponMastery.save_path = MASTERY_PATH
	RunRecords.config_path = RECORDS_PATH
	_seed_saved()
	_before = _snapshot()
	print("R2_SAVE_HASHES_BEFORE ", JSON.stringify(_before))
	_blocked_before = UserConfig.blocked_count
	_gate_checks()
	await _native_session()
	await _ordinary_modes()
	var after := _snapshot()
	print("R2_SAVE_HASHES_AFTER ", JSON.stringify(after))
	_check(after == _before, "all saved data remains byte-identical and no unexpected file created")
	_check(UserConfig.blocked_count == _blocked_before, "no attempt to write protected real user data")
	_session.clear()
	AshWeaponMastery.save_path = old_mastery
	RunRecords.config_path = old_records
	AshWeaponPower.invalidate()
	IsolatedUserConfig.end()
	_finish("R2_TRAINING_SESSION_SMOKE")


func _seed_saved() -> void:
	for path: String in [MASTERY_PATH, RECORDS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"kagari"), "different saved fighter")
	_check(WeaponRegistry.save_loadout([&"bow", &"chain_whip"]), "different saved loadout")
	var profile := SkillProfile.new()
	profile.cinders = 1000
	_check(profile.upgrade(&"katana") == "" and profile.upgrade(&"katana") == "", "actual weapon upgrades")
	profile.add_mastery_xp(SkillNode.Style.EDGE, 100, SkillTree.shared())
	_check(profile.save() == OK, "seeded Cinders and progression file")
	SkillRuntime.profile = null
	var mastery := AshWeaponMastery.load_saved()
	mastery.add(&"katana", 1000)
	mastery.add(&"bow", 1000)
	_check(mastery.save() == OK, "seeded Mastery file")
	_check(not RunRecords.settle(RunRecords.BOARD_LAB, {"outcome": "VICTORY", "rank": "A", "time": 120.0}, "ronin").is_empty(), "seeded actual record")
	_check(FileAccess.file_exists(RECORDS_PATH), "record file exists")


func _snapshot(folder: String = "user://") -> Dictionary:
	var seen := {}
	for name: String in DirAccess.get_files_at(folder):
		var path := folder.path_join(name)
		seen[path] = FileAccess.get_sha256(path)
	for sub: String in DirAccess.get_directories_at(folder):
		if folder == "user://" and sub in ["logs", "playtest_logs", "shader_cache", "vulkan"]:
			continue
		seen.merge(_snapshot(folder.path_join(sub)))
	return seen

func _gate_checks() -> void:
	_session.clear()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	var ids: Array[StringName] = [&"katana"]
	var scratch := ARENA.instantiate() as Node3D
	for raw: Array in [[], [&"katana", &"katana"], [&"unknown"], [&"katana", &"bow", &"gauntlets"]]:
		var invalid: Array[StringName] = []
		invalid.assign(raw)
		_check(not _session.begin(invalid, {}) and PlaytestSession.mode == PlaytestSession.Mode.PLAY, "bad IDs do not change mode")
	_check(not _session.begin(ids, {&"bow": &"bow_twin_rail"}) and PlaytestSession.mode == PlaytestSession.Mode.PLAY, "choice of other weapon rejected")
	_check(_session.begin(ids, {}) and not _session.begin(ids, {}), "begin issues only one pending token")
	_check(_session.claim(scratch) and _session.active_for(scratch) and not _session.claim(scratch), "claim consumes token once")
	ids[0] = &"bow"
	_check(_session.loadout_for(scratch).ids() == [&"katana"], "input IDs defensively copied")
	var rebuilt: WeaponLoadout = _session.loadout_for(scratch)
	rebuilt.slots.clear()
	_check(_session.loadout_for(scratch).ids() == [&"katana"], "loadout is a fresh RAM object")
	_check(not _session.begin(ids, {}), "active session cannot be re-equipped")
	_session.release(scratch)
	_check(not _session.active_for(scratch) and _session.loadout_for(scratch) == null and not _session.claim(scratch), "normal release discards selection")
	for condition: String in ["lab", "tutorial", "endless", "rematch", "play"]:
		_session.clear()
		_check(_session.begin(ids, {}), "new token for invalid-mode probe")
		match condition:
			"lab": PlaytestSession.mode = PlaytestSession.Mode.LAB
			"tutorial": PlaytestSession.tutorial = true
			"endless": PlaytestSession.endless = true
			"rematch":
				PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
				BossRematch.chapter = VeyrChapter.ID
			"play": PlaytestSession.mode = PlaytestSession.Mode.PLAY
		_check(not _session.claim(scratch), "%s cannot claim prototype" % condition)
		BossRematch.leave()
		PlaytestSession.mode = PlaytestSession.Mode.TRAINING
		PlaytestSession.tutorial = false
		PlaytestSession.endless = false
		_check(not _session.claim(scratch), "%s rejection consumed token" % condition)
	# A stale rematch marker is invalid even if the current mode no longer
	# reports BossRematch.active() (which requires CAMPAIGN).
	BossRematch.chapter = VeyrChapter.ID
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(not _session.begin(ids, {}) and PlaytestSession.mode == PlaytestSession.Mode.PLAY, "stale rematch marker rejects entry")
	BossRematch.leave()
	_session.clear()
	_check(_session.begin(ids, {}), "valid entry after rematch marker reset")
	BossRematch.chapter = VeyrChapter.ID
	_check(not _session.claim(scratch), "stale rematch marker rejects pending claim")
	BossRematch.leave()
	_check(not _session.claim(scratch), "stale rematch claim consumed the token")
	_session.release(scratch)  # keep later native probes independent even if this gate test is red
	_session.clear()
	var wrong := Node.new()
	_check(_session.begin(ids, {}), "token for unrelated node probe")
	_check(not _session.claim(wrong), "unrelated scene cannot claim prototype")
	_check(not _session.claim(scratch), "unrelated-scene rejection consumes token")
	_session.clear()
	wrong.free()
	scratch.free()


func _native_session() -> void:
	var ids: Array[StringName] = [&"katana", &"gauntlets"]
	await _open_prototype(ids, {}, 61, true)
	if not is_instance_valid(_arena) or not is_instance_valid(_player):
		return  # helper already records the failed native admission
	_check(_initial_prototype_roster == 5 and _arena._lab_range != null, "explicit Training uses native Lab practice lineup")
	_check(PlaytestSession.mode == PlaytestSession.Mode.TRAINING and not PlaytestSession.is_lab(), "never LAB mode")
	_check(_player.get_meta("character_id") == &"ronin" and CharacterRegistry.selected() == &"kagari", "Kane runtime, saved fighter unchanged")
	_check(not _player.skills.is_plus(0) and not _player.skills.is_plus(1) and _player.skills.weapon_damage_mult() == 1.0, "seeded upgrades and Mastery not applied")
	_check(not _arena._settlement.banks_progress and _arena.get_node_or_null("WeaponMastery") == null, "no economy observer or bank")
	_check(not _arena.pause_menu.can_edit_loadout() and _arena.pause_menu.loadout_picker == null, "no in-arena loadout picker")
	_place_player(Vector3.ZERO)
	var foe := _spawn_prototype_enemy(&"elite", Vector3(0, 0, -3.0))
	await _frames(5)
	_tap(KEY_P)
	await _frames(5)
	_check(_player.skills.cooldown_left_ticks(1) > 0, "actual skill key sets cooldown")
	var original_cd: int = _player.skills.skill(1).cooldown_ticks
	_check(_player.skills.cooldown_left_ticks(1) >= original_cd - 5, "clean cooldown multiplier")
	_check(is_instance_valid(foe), "native actor fixture")
	var first_arena_id := _arena.get_instance_id()
	_arena.pause_menu.open()
	_arena.pause_menu._restart()
	await scene_changed
	await _frames(5)
	_arena = current_scene
	_player = _arena.player
	input_target = _player
	_check(_arena.get_instance_id() != first_arena_id and _session.active_for(_arena), "real pause reload claims a fresh arena")
	_check(_player.weapon_loadout.ids() == ids and _player.skills.cooldown_left_ticks(1) == 0, "same RAM loadout, clean retry cooldown")
	_check(_player.skills.weapon_damage_mult() == 1.0 and not _arena.pause_menu.can_edit_loadout(), "retry preserves clean boundary")
	_check(_snapshot() == _before, "no persistent writes through arena and retry")
	_arena.pause_menu.open()
	_arena.pause_menu._menu()
	await scene_changed
	await _frames(3)
	_check(not _session.active_for(current_scene) and not _session.claim(current_scene), "actual pause-to-title clears prototype")
	_arena = null
	_player = null
	input_target = null


func _ordinary_modes() -> void:
	for fixture: Array in [[PlaytestSession.Mode.LAB, false], [PlaytestSession.Mode.TRAINING, true],
			[PlaytestSession.Mode.TRAINING, false], [PlaytestSession.Mode.PLAY, false]]:
		var mode: int = fixture[0]
		PlaytestSession.mode = mode
		PlaytestSession.tutorial = fixture[1]
		PlaytestSession.endless = false
		change_scene_to_file(PlaytestSession.ARENA_SCENE)
		await scene_changed
		await _frames(4)
		_arena = current_scene
		_player = _arena.player
		_check(not _session.active_for(_arena) and _player.weapon_loadout.ids() == [&"bow", &"chain_whip"], "ordinary mode uses saved selection")
		if mode == PlaytestSession.Mode.LAB:
			_check(_arena._lab_range != null and _arena.pause_menu.can_edit_loadout(), "ordinary Lab range and editor unchanged")
			_check(_player.skills.is_plus(0) or _player.skills.is_plus(1), "ordinary Lab retains prior Mastery power")
		elif PlaytestSession.tutorial:
			_check(_arena.tutorial != null and not _arena.pause_menu.can_edit_loadout(), "ordinary Tutorial remains guided")
		elif mode == PlaytestSession.Mode.TRAINING:
			_check(_arena._lab_range == null and _arena.pause_menu.can_edit_loadout(), "direct standalone Training without token is legacy practice")
		else:
			_check(_arena.runner != null and (_player.skills.is_plus(0) or _player.skills.is_plus(1)), "ordinary scored PLAY retains original power")
		change_scene_to_file(PlaytestSession.MENU_SCENE)
		await scene_changed
		await _frames(2)
