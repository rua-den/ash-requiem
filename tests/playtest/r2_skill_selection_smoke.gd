extends "res://tests/playtest/support/r2_training_harness.gd"
## T7: actual buffered key/pad and weapon switching, plus isolated catalogue probes.

const CATALOG_PATH := "res://game/weapons/framework/r2_skill_catalog.gd"
const MASTERY_PATH := "user://r2_selection_mastery.cfg"
const SEED := 61
const IDS: Array[StringName] = [&"katana", &"gauntlets"]
const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
const MAP := {&"katana": [1, &"katana_epitaph_cut"], &"gauntlets": [1, &"gauntlets_anvil_gate"],
	&"twin_blades": [0, &"twin_blades_cross_weave"], &"chain_whip": [1, &"chain_whip_reave_line"], &"bow": [0, &"bow_twin_rail"]}
var _casts: Array[Dictionary] = []
var _swaps: Array[StringName] = []
var _denied: Array[Dictionary] = []

func _run() -> void:
	IsolatedUserConfig.begin("r2_skill_selection")
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"), "Kane fixture")
	_check(WeaponRegistry.save_loadout(IDS), "saved original loadout")
	var old_mastery := AshWeaponMastery.save_path
	AshWeaponMastery.save_path = MASTERY_PATH
	if FileAccess.file_exists(MASTERY_PATH):
		DirAccess.remove_absolute(MASTERY_PATH)
	var mastery := AshWeaponMastery.load_saved()
	var profile := SkillProfile.new()
	profile.cinders = 5000
	for id: StringName in IDS:
		mastery.add(id, 1000)
		_check(profile.upgrade(id) == "" and profile.upgrade(id) == "", "actual maximum upgrade for %s" % id)
	_check(mastery.save() == OK and profile.save() == OK, "save powered fixture")
	AshWeaponPower.invalidate()
	SkillRuntime.profile = null
	_catalog_checks()
	await _picker_wiring()
	await _registered_native_selections()
	await _clean_damage_comparison()
	for index: int in 2:
		for skill_first: bool in [true, false]:
			await _accepted_chord(index, skill_first)
	await _pad_chord()
	await _committed_switch()
	await _switch_cooldown_retains_press()
	await _locked_b()
	await _loadout_replacement()
	AshWeaponMastery.save_path = old_mastery
	AshWeaponPower.invalidate()
	IsolatedUserConfig.end()
	_finish("R2_SKILL_SELECTION_SMOKE")


func _catalog_checks() -> void:
	if not ResourceLoader.exists(CATALOG_PATH):
		_check(false, "approved alternate catalogue missing")
		return
	var catalog := load(CATALOG_PATH) as GDScript
	_check(catalog.alternate_slot(&"unknown") == -1 and catalog.alternate_id(&"unknown") == &"", "unknown weapon has no alternate")
	for id: StringName in MAP:
		var def := WeaponRegistry.get_def(id)
		var original := AshSkillSet.for_weapon(def)
		var slot: int = MAP[id][0]
		var expected: StringName = MAP[id][1]
		_check(catalog.alternate_slot(id) == slot and catalog.alternate_id(id) == expected, "exact approved map %s" % id)
		var fixture := original.list()[slot].duplicate(true) as AshSkillDef
		fixture.id = expected
		fixture.action.action_id = StringName(String(expected) + "_fixture")
		if fixture.follow_action != null:
			fixture.follow_action.action_id = StringName(String(expected) + "_follow_fixture")
		_check(catalog.resolve(def, slot, expected, fixture) == fixture, "valid detached fixture resolves %s" % id)
		_check(catalog.resolve(def, 1 - slot, expected, fixture) == original.list()[1-slot], "wrong slot remains original")
		_check(catalog.resolve(def, slot, &"unknown", fixture) == original.list()[slot], "wrong selection remains original")
		var invalid := fixture.duplicate(true) as AshSkillDef
		invalid.id = &"other_weapon"
		_check(catalog.resolve(def, slot, expected, invalid) == original.list()[slot], "wrong fixture ID rejected")
		invalid = fixture.duplicate(true) as AshSkillDef
		invalid.action.action_id = &"other_weapon_action"
		_check(catalog.resolve(def, slot, expected, invalid) == original.list()[slot], "wrong action prefix rejected")
		invalid = fixture.duplicate(true) as AshSkillDef
		invalid.action.active_seconds = -1.0
		_check(catalog.resolve(def, slot, expected, invalid) == original.list()[slot], "invalid action rejected")
		invalid = fixture.duplicate(true) as AshSkillDef
		invalid.action.action_id = original.list()[slot].action.action_id
		_check(catalog.resolve(def, slot, expected, invalid) == original.list()[slot], "duplicate original action ID rejected")
		_check(catalog.resolve(def, slot, &"", fixture) == original.list()[slot] and original.list().size() == 2, "original list unchanged")
		var loaded: AshSkillDef = catalog.load_alternate(def)
		var ids: Array[StringName] = [id]
		var choice: Dictionary = {id: expected}
		var admitted: bool = AshR2TrainingSession.begin(ids, choice)
		_check(admitted == (loaded != null), "admission requires exact available resource")
		if loaded == null:
			_check(catalog.resolve(def, slot, expected) == original.list()[slot], "missing asset fails closed")
		else:
			_check(catalog.resolve(def, slot, expected) == loaded, "registered asset resolves")
		AshR2TrainingSession.clear()
	_check(not AshR2TrainingSession.begin(IDS, {&"bow": &"bow_twin_rail"}), "choice cannot target unequipped weapon")


func _picker_wiring() -> void:
	var picker := AshR2TrainingPicker.new()
	root.add_child(picker)
	picker.open()
	await _frames(2)
	if not "_alternate_buttons" in picker:
		_check(false, "picker lacks explicit alternate row")
		picker.close()
		picker.queue_free()
		await _frames(2)
		return
	var catalog := load(CATALOG_PATH) as GDScript
	for id: StringName in MAP:
		_check(picker.choose_weapon(1, &"") and picker.choose_weapon(0, id), "picker selects catalogue weapon")
		var toggle: Button = picker._alternate_buttons[0]
		var candidate: AshSkillDef = catalog.load_alternate(WeaponRegistry.get_def(id))
		var selected: StringName = MAP[id][1]
		if candidate == null:
			_check(not toggle.visible and not picker.choose_alternate(id, selected), "missing alternate row stays hidden and unavailable")
		else:
			_check(toggle.visible and not toggle.disabled and picker._ring.has(toggle), "available alternate row participates in focus")
			toggle.grab_focus()
			toggle.pressed.emit()
			_check(picker.choices.get(id) == selected and candidate.display_name in picker.skill_lines[0].text, "toggle shows actual selected skill")
			toggle.pressed.emit()
			_check(not picker.choices.has(id), "toggle restores original selection")
	picker.close()
	picker.queue_free()
	await _frames(2)


func _registered_native_selections() -> void:
	var catalog := load(CATALOG_PATH) as GDScript
	for id: StringName in MAP:
		var def := WeaponRegistry.get_def(id)
		var alt: AshSkillDef = catalog.load_alternate(def)
		if alt == null:
			continue  # T7 precedes actual resource authoring, T9–13 reruns this path.
		var ids: Array[StringName] = [id]
		var slot: int = MAP[id][0]
		await _open_prototype(ids, {id: alt.id}, SEED, true)
		var original := AshSkillSet.for_weapon(def)
		_check(_player.skills.skill(slot).id == alt.id and _player.skills.skill(1-slot).id == original.list()[1-slot].id, "actual player resolves only chosen alternate and original other slot")
		_check(_player.action_runner.has_action(alt.action.action_id) and not _player.action_runner.has_action(original.list()[slot].action.action_id), "actual runner installs selected action only")
		_check(alt.display_name == _player.skills.hud_state()[slot].name and not _player.skills.is_plus(slot), "HUD resolves the same clean selected skill")
		await _close_arena()


func _clean_damage_comparison() -> void:
	# The same real original B hit in two arenas: prototype admission vs explicit
	# neutral legacy fixture. Receiver health includes matchup and reactions.
	await _open_clean()
	var target := _spawn_prototype_enemy(&"elite", Vector3(0, 0, -3.0))
	await _frames(3)
	var prototype_loss := await _measure_point(target)
	await _close_arena()
	await _open_arena(&"katana", SEED)
	_player.skills.power_source = AshR2TrainingSession.clean_power
	_player.skills.refresh_power()
	_place_player(Vector3.ZERO)
	target = _arena.spawn_enemy(&"elite", Vector3(0, 0, -3.0)) as Node3D
	target.set_physics_process(false)
	await _frames(3)
	var reference_loss := await _measure_point(target)
	_check(prototype_loss > 0.0 and is_equal_approx(prototype_loss, reference_loss), "prototype original actual HP loss matches explicit clean reference (%.2f / %.2f)" % [prototype_loss, reference_loss])
	await _close_arena()


func _measure_point(target: Node3D) -> float:
	var receiver: HitReceiver = target.get_node("HitReceiver")
	var before := receiver.health
	var origin: Vector3 = _player.motor.global_position
	var start: Vector3 = target.global_position
	_tap(KEY_P)
	for i: int in 70:
		await physics_frame
		receiver.drain_reactions(Callable(target, "_on_hit"))
	print("R2_DAMAGE_FIXTURE origin=", origin, " target=", start, " hits=", receiver.hit_count, " loss=", before - receiver.health)
	return before - receiver.health


func _bind() -> void:
	_casts.clear()
	_swaps.clear()
	_denied.clear()
	_player.skill_used.connect(func(slot: int, skill: AshSkillDef) -> void:
		_casts.append({"slot": slot, "id": skill.id, "weapon": _player.active_weapon().id, "cd": _player.skills.cooldown_left_ticks(slot)}))
	_player.weapon_switched.connect(func(_slot: int, def: WeaponDef, _cancel: bool) -> void: _swaps.append(def.id))
	_player.skill_denied.connect(func(slot: int, reason: String) -> void:
		_denied.append({"slot": slot, "reason": reason, "weapon": _player.active_weapon().id}))


func _open_clean() -> void:
	await _open_prototype(IDS, {}, SEED, true)
	_place_player(Vector3.ZERO)
	await _frames(4)
	_bind()
	_check(_player.skills.weapon_damage_mult() == 1.0 and not _player.skills.is_plus(0) and not _player.skills.is_plus(1), "saved power stays out of explicit prototype")


func _accepted_chord(index: int, skill_first: bool) -> void:
	await _open_clean()
	if skill_first:
		_tap(KEYS[index])
		_tap(KEY_TAB)
	else:
		_tap(KEY_TAB)
		_tap(KEYS[index])
	await _frames(2)
	print("R2_D5 index=", index, " skill_first=", skill_first, " same_tick_casts=", _casts, " swaps=", _swaps)
	_check(_swaps == [&"gauntlets"] and _casts.is_empty() and _player.skills._ready_tick.is_empty(), "accepted same-tick switch discards old-slot press")
	var n := _casts.size()
	_tap(KEYS[index])
	await _frames(3)
	var expected := AshSkillSet.for_weapon(WeaponRegistry.get_def(&"gauntlets")).list()[index]
	_check(_casts.size() == n + 1 and _casts.back().id == expected.id and _casts.back().cd == expected.cooldown_ticks, "next fresh key starts incoming slot and exact clean CD")
	await _close_arena()


func _stick(value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = JOY_AXIS_RIGHT_X
	ev.axis_value = value
	_player.collector.accept_input_event(ev)


func _pad_chord() -> void:
	await _open_clean()
	_stick(1.0)
	_tap(KEY_TAB)
	await _frames(2)
	_check(_swaps == [&"gauntlets"] and _casts.is_empty(), "pad same-tick swap cannot cast on the new weapon")
	_stick(0.9)
	await _frames(4)
	_check(_casts.is_empty(), "held stick does not generate a new edge after swap")
	_stick(0.0)
	_stick(1.0)
	await _frames(3)
	_check(_casts.size() == 1 and _casts[0].weapon == &"gauntlets" and _casts[0].slot == 1, "neutral then fresh stick press casts correct incoming B")
	_stick(0.0)
	await _close_arena()


func _committed_switch() -> void:
	await _open_clean()
	_tap(KEY_P)  # whiff, committed action with authored no-whiff-cancel
	await _frames(4)
	_check(_player.is_committed() and not _player._weapons.switch_legal(), "real skill commitment prevents swap")
	_tap(KEY_TAB)
	_tap(KEY_SEMICOLON)
	await _frames(2)
	_check(_swaps.is_empty() and _player.active_weapon().id == &"katana" and _player.skills._press_index == 0, "denied-by-commitment swap does not erase old A intent")
	await _frames(22)
	_check(_swaps.is_empty() and _casts.size() == 1, "old intent expires within existing committed action without new-slot cast")
	await _close_arena()


func _switch_cooldown_retains_press() -> void:
	await _open_clean()
	_tap(KEY_TAB)
	await _frames(2)
	_tap(KEY_TAB)
	_tap(KEY_P)
	await _frames(2)
	_check(_swaps == [&"gauntlets"] and _casts.size() == 1 and _casts[0].weapon == &"gauntlets", "switch cooldown blocks second swap but valid old skill still casts")
	await _close_arena()


func _locked_b() -> void:
	await _open_clean()
	# Explicit test-only locked power fixture, never production selection.
	_player.skills.power_source = func(_id: StringName) -> Dictionary:
		return {"skill_b": false, "a_plus": false, "b_plus": false, "damage_mult": 1.0, "cooldown_mult": 1.0}
	_tap(KEY_P)
	await _frames(3)
	_check(_casts.is_empty() and _denied.size() == 1 and _denied[0].reason == "locked", "locked B cannot cast")
	await _close_arena()


func _loadout_replacement() -> void:
	# Actual legacy Lab, no prototype token. Power and original IDs must stay normal.
	PlaytestSession.mode = PlaytestSession.Mode.LAB
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_player = _arena.player
	input_target = _player
	_arena.set_physics_process(false)
	for foe: Node in _arena.grunts.duplicate():
		_arena.despawn_enemy(foe)
	await _frames(12)
	_bind()
	var set_ := AshSkillSet.for_weapon(_player.active_weapon())
	_check(not AshR2TrainingSession.active_for(_arena) and _player.skills.skill(0).id == set_.a.id and _player.skills.skill(1).id == set_.b.id, "ordinary Lab uses only originals")
	_check(_player.skills.is_plus(0) and _player.skills.is_plus(1) and _player.skills.weapon_damage_mult() > 1.0, "ordinary Lab retains actual saved weapon power")
	_tap(KEY_P)
	await _frames(4)
	_tap(KEY_SEMICOLON)
	await _frames(2)
	_check(_player.skills._press_index == 0, "real skill buffer captured during commitment")
	var prior: Dictionary = _player.skills._ready_tick.duplicate()
	_check(_player.set_loadout(WeaponRegistry.load_loadout()), "real accepted loadout replacement")
	await _frames(3)
	_check(_casts.size() == 1 and _player.skills._ready_tick == prior, "loadout replacement drops pending intent without resetting cooldown")
	await _close_arena()
