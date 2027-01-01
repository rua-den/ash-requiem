extends SmokeBase
## Real title entry / retry / death / exit plus native ordinary-mode probes.
## The save fixture is isolated. A separate direct process invocation with
## --r2-mode-cold-check verifies the previous --r2-mode-keep-fixture receipt.

const E := &"katana_epitaph_cut"
const R := &"chain_whip_reave_line"
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const TAG := "r2_alternates_mode_isolation"
const MASTERY := "user://r2_alternates_isolation_mastery.cfg"
const RECORDS := "user://r2_alternates_isolation_records.cfg"
const VEYR := "user://r2_alternates_isolation_veyr.cfg"
const STYLE := "user://r2_alternates_isolation_style.cfg"
const SAVED: Array[StringName] = [&"bow", &"chain_whip"]
const PROTOTYPE: Array[StringName] = [&"katana", &"chain_whip"]
var _checkpoint: Dictionary = {}
var _old: Array[String] = []
var _blocked := 0

func _settle(n: int = 8) -> void:
	for _i: int in n:
		await process_frame

func _click(button: Button) -> void:
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		_check(false, "requested visible enabled pointer button")
		return
	var at := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _accept(button: Button) -> void:
	button.grab_focus()
	await _settle()
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER
		ev.physical_keycode = KEY_ENTER
		ev.pressed = down
		root.push_input(ev, true)
		await process_frame
	await _settle()

func _snapshot(folder: String = "user://") -> Dictionary:
	var out := {}
	for name_: String in DirAccess.get_files_at(folder):
		var path := folder.path_join(name_)
		out[path] = FileAccess.get_sha256(path)
	for sub: String in DirAccess.get_directories_at(folder):
		if folder == "user://" and sub in ["logs", "playtest_logs", "shader_cache", "vulkan"]:
			continue
		out.merge(_snapshot(folder.path_join(sub)))
	return out

func _wait_scene(path: String, previous: int = -1) -> bool:
	for _i: int in 700:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path and current_scene.get_instance_id() != previous:
			await _settle(10)
			return true
		await process_frame
	return false

func _paths() -> void:
	_old = [AshWeaponMastery.save_path, RunRecords.config_path, VeyrChapter.save_path, ChapterStyle.save_path]
	AshWeaponMastery.save_path = MASTERY
	RunRecords.config_path = RECORDS
	VeyrChapter.save_path = VEYR
	ChapterStyle.save_path = STYLE

func _groups(run: VeyrChapter.Run, ids: Array[String]) -> void:
	for id: String in ids:
		var ok := run.activate(id)
		_check(ok, "seed real group " + id)
		if not ok:
			return
		for actor: Dictionary in run.actors(id):
			_check(run.register_spawn(actor.id, run.active_attempt) and run.record_death(actor.id, run.active_attempt).accepted, "seed authored actor")

func _seed() -> void:
	for path: String in [MASTERY, RECORDS, VEYR, STYLE]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"kagari"), "seed distinctly different saved fighter (debug test roster)")
	_check(WeaponRegistry.save_loadout(SAVED), "seed distinctly different saved loadout")
	var profile := SkillProfile.new()
	profile.cinders = 2000
	for weapon: StringName in [&"katana", &"chain_whip", &"bow"]:
		_check(profile.upgrade(weapon) == "" and profile.upgrade(weapon) == "", "seed actual " + String(weapon) + " upgrades")
	profile.add_mastery_xp(SkillNode.Style.EDGE, 100, SkillTree.shared())
	_check(profile.save() == OK, "seed progression")
	SkillRuntime.profile = null
	var mastery := AshWeaponMastery.load_saved()
	for weapon: StringName in [&"katana", &"chain_whip", &"bow"]:
		mastery.add(weapon, 1000)
	_check(mastery.save() == OK, "seed mastery")
	_check(not RunRecords.settle(RunRecords.BOARD_LAB, {"outcome": "VICTORY", "rank": "A", "time": 120.0}, "ronin").is_empty(), "seed record")
	AshWeaponPower.invalidate()
	# Authoritative Veyr clear then unfinished checkpoint; not a mocked token.
	var run := VeyrChapter.Run.new(VEYR)
	_check(run.start_new() and run.complete_opening(), "seed Veyr opening")
	_groups(run, ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b"])
	_check(run.operate_court_winch(), "seed winch")
	_groups(run, ["04c"])
	_check(run.change_map(2), "seed second map")
	_groups(run, ["05a", "05b"])
	_check(run.stop_machine(), "seed machine")
	_groups(run, ["05c", "05d", "05e"])
	_check(run.open_red_door(), "seed red door")
	_groups(run, ["06"])
	_check(run.mark_outro_seen() and run.has_entitlement(VeyrChapter.Run.SEAL_I), "seed actual earned seal")
	var stats := AshRunStats.new()
	stats.observe_style({"rank_index": 3, "rank": "A", "best_combo": 4})
	var recorder := ChapterStyle.new(VeyrChapter.ID, run.current_map, run, stats)
	root.add_child(recorder)
	var result := {"outcome": "VICTORY"}
	recorder.settle(result)
	recorder.free()
	_check(SkillProfile.load_profile().chapter_rewards.get(String(VeyrChapter.ID)) == 20 and ChapterStyle.standing(VeyrChapter.ID).get("best") == "A", "paid chapter Style ledger exists")
	_check(run.start_new() and run.complete_opening(), "seed unfinished replay retaining seal")
	_groups(run, ["01a", "01b", "02a", "02b"])
	_record_checkpoint(run)
	_check(not run.chapter_complete and run.has_entitlement(VeyrChapter.Run.SEAL_I), "unfinished replay retains rematch unlock")
	CampaignBook.reset()

func _record_checkpoint(run: VeyrChapter.Run) -> void:
	_checkpoint = {"map": run.current_map, "cp": run.local_checkpoint(), "id": run.run_id, "groups": run.cleared_groups.duplicate(true)}

func _assert_original(player: Node, label: String) -> void:
	_check(not AshR2TrainingSession.active_for_player(player), label)
	var active := AshSkillSet.for_weapon(player.active_weapon())
	_check(player.skills.skill(0).id == active.a.id and player.skills.skill(1).id == active.b.id, "ordinary active slots originals")
	_check(player.skills.hud_state()[0].name.begins_with(active.a.display_name) and player.skills.hud_state()[1].name.begins_with(active.b.display_name), "ordinary HUD originals")
	for slot: Variant in player._weapons.slots:
		if slot == null:
			continue
		var def: WeaponDef = slot.def
		var original := AshSkillSet.for_weapon(def)
		var alt := AshR2SkillCatalog.load_alternate(def)
		_check(alt != null and slot.runner.has_action(original.a.action.action_id) and slot.runner.has_action(original.b.action.action_id)
			and not slot.runner.has_action(alt.action.action_id) and AshR2TrainingSession.chosen_for(player, def.id) == &"", "ordinary runner excludes alternate for " + String(def.id))
	_check(not player.melee_hitbox._r2_prepare.is_valid() and not player.melee_hitbox._r2_accepted.is_valid(), "ordinary player has no prototype hit hooks")

func _assert_saved_power(player: Node) -> void:
	_check(player.weapon_loadout.ids() == SAVED and player.get_meta("character_id") == &"kagari", "ordinary saved fighter/loadout restored")
	_check(player.skills.weapon_damage_mult() > 1.0 and (player.skills.is_plus(0) or player.skills.is_plus(1)), "actual old saved power stays applied")

func _pending() -> bool:
	return AshR2TrainingSession.begin([&"katana"], {&"katana": E})

func _prototype() -> bool:
	var menu := current_scene
	await _click(menu.training_button)
	var picker := menu.training_picker as AshR2TrainingPicker
	_check(picker != null and picker.visible, "actual native prototype picker opens")
	if picker == null or not picker.visible:
		return false
	await _click(picker.weapon_buttons[1][&"chain_whip"])
	_check(picker.ids == PROTOTYPE, "native two weapon choices")
	await _click(picker._alternate_buttons[0])
	await _click(picker._alternate_buttons[1])
	_check(picker.choices == {&"katana": E, &"chain_whip": R}, "actual pointer toggles both real alternates")
	for size: Vector2i in [Vector2i(1024,768), Vector2i(1280,720), Vector2i(1920,1080)]:
		root.size = size
		await _settle()
		_check(root.get_visible_rect().encloses(picker.confirm_button.get_global_rect()) and root.get_visible_rect().encloses(picker._alternate_buttons[0].get_global_rect())
			and root.get_visible_rect().encloses(picker._alternate_buttons[1].get_global_rect()), "available alt rows fit " + str(size))
	root.size = Vector2i(1280,720)
	await _settle()
	await _click(picker.confirm_button)
	if not await _wait_scene(PlaytestSession.ARENA_SCENE):
		_check(false, "real title confirm enters arena")
		return false
	var arena := current_scene
	var player: Node = arena.player
	input_target = player
	_check(AshR2TrainingSession.active_for_player(player) and player.skills.skill(1).id == E and not player.skills.is_plus(1)
		and player.get_meta("character_id") == &"ronin" and CharacterRegistry.selected() == &"kagari", "native selected clean Epitaph, runtime Kane not saved fighter")
	_check(player.melee_hitbox._r2_prepare.is_valid() and player.melee_hitbox._r2_accepted.is_valid(), "native automatic binder installed")
	_check(not arena._settlement.banks_progress and not arena.has_node("WeaponMastery") and not arena.pause_menu.can_edit_loadout()
		and arena.pause_menu.loadout_picker == null, "no award observer or mid-arena loadout")
	# Kill a real ordinary caster with actual chosen B + ordinary follow-up.
	# Disable wave refill only; actual native actors/receiver remain.
	arena.set_physics_process(false)
	for foe: Node in arena.grunts.duplicate():
		arena.despawn_enemy(foe)
	player.motor.global_position = Vector3(0, player.motor.global_position.y, 0)
	player.motor.velocity = Vector3.ZERO
	player.motor.facing = Vector3.FORWARD
	var caster: Node = arena.spawn_enemy(&"caster", Vector3(0,0,-1.5))
	caster.practice_stationary = true
	caster.set_physics_process(false)
	await _frames(3)
	_tap(KEY_P)
	await _frames(4)
	var cd: int = player.skills.cooldown_left_ticks(1)
	_check(cd > 0 and cd >= player.skills.skill(1).cooldown_ticks - 4 and player.skills.weapon_damage_mult() == 1.0, "actual clean Epitaph cooldown")
	var receiver: HitReceiver = caster.get_node("HitReceiver")
	for i: int in 65:
		await physics_frame
		receiver.drain_reactions(Callable(caster, "_on_hit"))
	_check(receiver.health < receiver.max_health, "actual alternate landed")
	_tap(KEY_J)
	for i: int in 45:
		await physics_frame
		receiver.drain_reactions(Callable(caster, "_on_hit"))
	_check(caster.is_dead() and arena.kills == 1 and not arena.souls.rules.souls.is_empty(), "actual kill and local soul without reward bank")
	var absorbed: Array[int] = []
	arena.souls.absorbed.connect(func(count: int, _heal: float) -> void: absorbed.append(count))
	var absorb_key := InputSettings.current_key("absorb_souls")
	_key(absorb_key, true)
	await _frames(60)
	_key(absorb_key, false)
	await _frames(20)
	_check(absorbed == [1] and arena.souls.rules.souls.is_empty(), "actual absorb earns local soul without persistent reward")
	_tap(KEY_TAB)
	await _frames(10)
	_check(player.active_weapon().id == &"chain_whip" and player.skills.skill(1).id == R, "native switch selected Reave")
	# Real live opponents, no synthetic damage or actor HP edits; bounded death probe.
	for position_: Vector3 in [Vector3(0,0,-1.8), Vector3(1.5,0,0), Vector3(-1.5,0,0)]:
		arena.spawn_enemy(&"elite", position_)
	var actual_damage := 0.0
	for i: int in 1600:
		await physics_frame
		actual_damage = maxf(actual_damage, player.max_health - player.health)
		if player.is_dead():
			break
	_check(player.is_dead() and actual_damage > 0.0, "native live threats actually kill prototype player")
	_check(not player.melee_hitbox._r2_prepare.is_valid() and not player.melee_hitbox._r2_accepted.is_valid()
		and player.skills.r2_seam_snapshot().is_empty(), "actual death clears prototype hit hooks and seam")
	print("R2_MODE_PLAYER_DEATH hp=", player.health, " actual_damage=", actual_damage)
	var old_id := arena.get_instance_id()
	arena.pause_menu.open()
	arena.pause_menu._restart()
	if not await _wait_scene(PlaytestSession.ARENA_SCENE, old_id):
		_check(false, "genuine prototype retry loads fresh arena")
		return false
	arena = current_scene
	player = arena.player
	_check(AshR2TrainingSession.chosen_for(player, &"katana") == E and AshR2TrainingSession.chosen_for(player, &"chain_whip") == R
		and player.skills.cooldown_left_ticks(1) == 0 and player.health == player.max_health, "retry retains only RAM choices, resets CD and health")
	_check(player.melee_hitbox._r2_prepare.is_valid() and player.melee_hitbox._r2_accepted.is_valid(), "retry binds new player only")
	arena.pause_menu.open()
	arena.pause_menu._menu()
	_check(await _wait_scene(PlaytestSession.MENU_SCENE), "prototype exit title")
	input_target = null
	return true

func _ordinary() -> void:
	for row: Array in [[PlaytestSession.Mode.TRAINING, false, false, "direct F6 legacy Training"],
			[PlaytestSession.Mode.TRAINING, true, false, "Tutorial"], [PlaytestSession.Mode.LAB, false, false, "Lab"],
			[PlaytestSession.Mode.PLAY, false, false, "scored PLAY"], [PlaytestSession.Mode.PLAY, false, true, "Endless"]]:
		if row[3] != "direct F6 legacy Training":
			_check(_pending(), "valid pending alternate for " + String(row[3]))
		PlaytestSession.mode = row[0]
		PlaytestSession.tutorial = row[1]
		PlaytestSession.endless = row[2]
		change_scene_to_file(PlaytestSession.ARENA_SCENE)
		await scene_changed
		await _settle()
		var arena := current_scene
		_assert_original(arena.player, "native ordinary " + String(row[3]) + " refuses selected alternate")
		if row[1]:
			_check(arena.tutorial != null and arena.player.skills.weapon_damage_mult() == 1.0, "tutorial original guided and plain power unchanged")
		else:
			_assert_saved_power(arena.player)
		var unused := ARENA.instantiate()
		_check(not AshR2TrainingSession.claim(unused), "rejected token not reusable")
		unused.free()
		# Ordinary scored/Endless exit without settling an actual run (not an award probe).
		change_scene_to_file(PlaytestSession.MENU_SCENE)
		await scene_changed
		await _settle()

func _story_continue(label: String) -> void:
	var title := current_scene
	_check(_pending(), "valid pending alternate for " + label)
	await _click(title.campaign_button)
	if is_instance_valid(title) and title == current_scene and title.veyr_continue_button != null and title.veyr_continue_button.is_visible_in_tree():
		await _accept(title.veyr_continue_button)
	if not await _wait_scene(VeyrChapter.MAP_ONE_SCENE):
		_check(false, "actual Story Continue reaches saved chapter")
		return
	var arena := current_scene
	_assert_original(arena.player, label + " refuses token")
	var run: VeyrChapter.Run = arena._campaign_route.run
	_check(run.current_map == _checkpoint.map and run.local_checkpoint() == _checkpoint.cp and run.run_id == _checkpoint.id
		and run.cleared_groups == _checkpoint.groups and run._store._path == VEYR and not BossRematch.active(), label + " real Continue restored map/checkpoint/groups/run ID/durable store")
	print("R2_ALT_CONTINUE ", label, " map=", run.current_map, " checkpoint=", run.local_checkpoint(), " id_preserved=", run.run_id == _checkpoint.id)
	arena._to_menu()
	await _wait_scene(PlaytestSession.MENU_SCENE)

func _rematch() -> void:
	var title := current_scene
	_check(_pending(), "valid pending alternate for real rematch")
	await _click(title.rematch_button)
	if title.rematch_list == null:
		_check(false, "real rematch list present")
		return
	await _click(title.rematch_list.choices[0])
	if not await _wait_scene(VeyrChapter.MAP_TWO_SCENE):
		_check(false, "real rematch entered boss map")
		return
	var arena := current_scene
	_assert_original(arena.player, "rematch refuses selected alternate")
	_check(BossRematch.active() and arena._campaign_route.run._store._path.is_empty() and not arena.has_node("WeaponMastery"), "real memory-only rematch")
	arena._to_menu()
	await _wait_scene(PlaytestSession.MENU_SCENE)

func _authored_f6() -> void:
	_check(_pending(), "valid pending alternate before authored map F6")
	change_scene_to_file(VeyrChapter.MAP_TWO_SCENE)
	await scene_changed
	await _settle()
	var arena := current_scene
	_assert_original(arena.player, "authored map F6 forces ordinary campaign and discards stale token")
	_check(PlaytestSession.is_campaign() and arena.campaign_stage == 2 and arena._campaign_route.run._store._path.is_empty(), "authored F6 remains a memory-only standalone map")
	arena._to_menu()
	await _wait_scene(PlaytestSession.MENU_SCENE)


func _cold() -> void:
	# Fresh OS process using files retained by the preceding direct invocation.
	InputSettings.config_path = "user://iso_" + TAG + "_input.cfg"
	WeaponRegistry.config_path = "user://iso_" + TAG + "_loadout.cfg"
	CharacterRegistry.config_path = "user://iso_" + TAG + "_character.cfg"
	SkillProfile.config_path = "user://iso_" + TAG + "_skills.cfg"
	GameSettings.reload()
	_paths()
	var before := _snapshot()
	print("R2_ALT_COLD_PID ", OS.get_process_id())
	print("R2_ALT_SAVE_COLD_BEFORE ", JSON.stringify(before))
	_check(before.has(WeaponRegistry.config_path) and before.has(VEYR) and before.has(STYLE), "fresh process reads prior seeded files")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	PlaytestSession.fixed_seed = 61
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	await _settle()
	_assert_original(current_scene.player, "fresh process direct Training cannot resurrect RAM token")
	_assert_saved_power(current_scene.player)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	var after := _snapshot()
	_check(after == before, "fresh process left authoritative saves byte-identical")
	print("R2_ALT_SAVE_COLD_AFTER ", JSON.stringify(after))
	_finish("R2_ALTERNATES_COLD_PROCESS_SMOKE")

func _run() -> void:
	if "--r2-mode-cold-check" in OS.get_cmdline_user_args():
		await _cold()
		return
	IsolatedUserConfig.begin(TAG)
	_paths()
	_seed()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 61
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	_blocked = UserConfig.blocked_count
	var initial := _snapshot()
	print("R2_ALT_SAVE_BEFORE ", JSON.stringify(initial))
	if not await _prototype():
		_finish("R2_ALTERNATES_MODE_ISOLATION_SMOKE")
		return
	_check(_snapshot() == initial, "selected-alt entry/kill/death/retry/exit leave saves identical")
	await _ordinary()
	await _story_continue("Story")
	await _rematch()
	await _authored_f6()
	var after := _snapshot()
	_check(after == initial, "ordinary probes and real Story/rematch preserve seeded save bytes")
	print("R2_ALT_SAVE_AFTER ", JSON.stringify(after))
	# Explicit isolated NEW GAME+ save fixture through validated run API, not proof of a full Finale clear.
	var ng := VeyrChapter.Run.new(VEYR)
	_check(ng.load_save() == OK and ng.start_new(true) and ng.complete_opening(), "create isolated NG+ replay via real run API")
	_groups(ng, ["01a", "01b"])
	_record_checkpoint(ng)
	_check(CampaignBook.new_game_plus_active(), "saved NG+ flag active")
	var ng_before := _snapshot()
	await _story_continue("NG+")
	var ng_after := _snapshot()
	_check(ng_before == ng_after, "NG+ Continue preserves saved replay checkpoint and other files")
	_check(not AshR2TrainingSession.begin([&"bow"], {&"katana": E}), "wrong selected weapon refused")
	_check(UserConfig.blocked_count == _blocked, "no attempted protected-save writes")
	AshR2TrainingSession.clear()
	print("R2_ALT_WARM_PID ", OS.get_process_id())
	print("R2_ALT_SAVE_COLD_READY ", JSON.stringify(ng_after))
	if not "--r2-mode-keep-fixture" in OS.get_cmdline_user_args():
		AshWeaponMastery.save_path = _old[0]
		RunRecords.config_path = _old[1]
		VeyrChapter.save_path = _old[2]
		ChapterStyle.save_path = _old[3]
		AshWeaponPower.invalidate()
		IsolatedUserConfig.end()
	_finish("R2_ALTERNATES_MODE_ISOLATION_SMOKE")
