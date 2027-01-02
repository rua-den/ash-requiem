extends "res://tests/playtest/support/issen_arena_harness.gd"
## The ten weapon Active Skills in the real Combat Lab arena, cast by real key and right-stick input.
##   godot --headless --path . --script res://tests/playtest/weapon_skills_smoke.gd

const SEED := 61
const PAD_AXIS := JOY_AXIS_RIGHT_X
const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]

## What the progression stand-in answers; each check sets what it needs.
var _power := {}
var _used: Array = []
var _denied: Array = []


func _run() -> void:
	IsolatedUserConfig.begin("weapon_skills")
	_reset_power()
	_check_data()
	await _open()
	await _check_ten_by_key_and_pad()
	await _check_right_stick()
	await _check_effects()
	await _check_riposte()
	await _check_cooldowns_and_switch()
	await _check_reset_and_death()
	await _check_power()
	await _check_ultimate_unchanged()
	var first := await _trace()
	await _close_arena()
	await _open()
	await _check_ten_by_key_and_pad(false)
	await _check_effects(false)
	var second := await _trace()
	_check(first == second and not first.is_empty(), "the same seed gives the same result\n%s\n%s" % [first, second])
	await _check_subtitles_clear_of_cards()
	await _close_arena()
	IsolatedUserConfig.end()
	_finish("WEAPON_SKILLS_SMOKE")


func _open() -> void:
	await _open_arena(&"katana", SEED)
	_player.skills.power_source = func(_id: StringName) -> Dictionary: return _power.duplicate()
	_player.skill_used.connect(func(index: int, skill: AshSkillDef) -> void: _used.append([index, skill.id]))
	_player.skill_denied.connect(func(index: int, reason: String) -> void: _denied.append([index, reason]))


func _reset_power() -> void:
	_power = {"skill_b": true, "a_plus": false, "b_plus": false, "cooldown_mult": 1.0, "damage_mult": 1.0}


# ---------------------------------------------------------------- helpers

func _equip(weapons: Array) -> void:
	var ids: Array[StringName] = []
	ids.assign(weapons)
	_player.call("set_loadout", WeaponRegistry.build_loadout(ids))
	await _fresh()


## A settled player at the centre facing forward, no enemies, no cooldowns.
func _fresh() -> void:
	for enemy: Node in (_arena.get("grunts") as Array).duplicate():
		_arena.call("despawn_enemy", enemy)
	_player.reset_player()
	_place_player(Vector3.ZERO)
	await _frames(10)
	_used.clear()
	_denied.clear()


## Offset is from the player; -Z is forward.
func _spawn(kind: StringName, offset: Vector3) -> Node3D:
	var origin: Vector3 = _player.motor.global_position
	var enemy := _arena.call("spawn_enemy", kind, Vector3(origin.x + offset.x, 0.0, origin.z + offset.z)) as Node3D
	enemy.set_physics_process(false)
	return enemy


func _receiver(enemy: Node) -> HitReceiver:
	return enemy.get_node("HitReceiver") as HitReceiver


func _lost(enemy: Node) -> float:
	var receiver := _receiver(enemy)
	return receiver.max_health - receiver.health


## One enemy tick, so its queued hit reactions (posture, status, flinch) are applied.
func _react(enemies: Array) -> void:
	for enemy: Node in enemies:
		enemy.set_physics_process(true)
	await _frames(1)
	for enemy: Node in enemies:
		enemy.set_physics_process(false)


func _press(index: int, pad := false) -> void:
	if not pad:
		_tap(KEYS[index])
		return
	_stick(PAD_AXIS, -1.0 if index == 0 else 1.0)
	_stick(PAD_AXIS, 0.0)


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	input_target.collector.accept_input_event(event)


func _action_id() -> StringName:
	var runner: ActionRunner = _player.action_runner
	return runner.current_action.action_id if runner.current_action != null else &""


## Frames until the runner is idle again.
func _settle(limit := 120) -> void:
	for i in limit:
		if _action_id() == &"":
			return
		await physics_frame


func _cast(index: int, pad := false) -> void:
	_press(index, pad)
	await _frames(3)


func _skill(index: int) -> AshSkillDef:
	return _player.skills.skill(index)


# ---------------------------------------------------------------- checks

func _check_data() -> void:
	var names := {}
	for id in WEAPONS:
		var def := WeaponRegistry.get_def(id)
		var skills := AshSkillSet.for_weapon(def)
		var alternate := AshR2SkillCatalog.load_alternate(def)
		_check(alternate != null and alternate.cooldown_ticks == 120, "%s alternate has a two-second base cooldown" % id)
		_check(skills != null and skills.a != null and skills.b != null, "%s has two skills" % id)
		if skills == null:
			continue
		for skill in skills.list():
			names[skill.display_name] = true
			_check(skill.action != null and skill.action.tags.has(&"skill") and skill.cooldown_ticks == 120, "%s is a skill action with a two-second base cooldown" % skill.id)
			_check(String(skill.action.action_id).begins_with("%s_" % id), "%s action id carries its weapon" % skill.id)
	_check(names.size() == 10, "ten differently named skills (%d)" % names.size())
	for row in [["skill_1", KEY_SEMICOLON, -1.0], ["skill_2", KEY_P, 1.0]]:
		var keys := 0
		var axes := 0
		for event in InputMap.action_get_events(row[0]):
			if event is InputEventKey and event.physical_keycode == row[1]:
				keys += 1
			if event is InputEventJoypadMotion and event.axis == PAD_AXIS and event.axis_value == row[2]:
				axes += 1
		_check(keys == 1 and axes == 1, "%s is bound to its key and stick direction" % row[0])
	_check(InputSettings.get_binding_text("skill_1") == ";", "the key cap reads ; (%s)" % InputSettings.get_binding_text("skill_1"))


func _check_ten_by_key_and_pad(with_pad := true) -> void:
	var started := 0
	var validator := CombatActionValidator.new()
	for id in WEAPONS:
		await _equip([id])
		var slot: Dictionary = _player._weapons.slots[_player._active_slot]
		var errors := validator.validate(slot.actions, WeaponRegistry.get_def(id).animation_library)
		_check(errors.is_empty(), "%s action set with skills is valid: %s" % [id, errors])
		for pad in ([false, true] if with_pad else [false]):
			for index in 2:
				await _fresh()
				var skill := _skill(index)
				var instance: int = _player.action_runner.instance_id
				await _cast(index, pad)
				var ok: bool = _action_id() == skill.action.action_id and _player.action_runner.instance_id == instance + 1 \
						and _used == [[index, skill.id]] and _player.skills.cooldown_left_ticks(index) > skill.cooldown_ticks - 10
				_check(ok, "%s casts by %s as one attack instance (%s)" % [skill.id, "pad" if pad else "key", _action_id()])
				started += 1 if ok else 0
				await _settle()
				_check(_action_id() == &"", "%s ends" % skill.id)
	_check(started == (20 if with_pad else 10), "every cast started (%d)" % started)


func _check_right_stick() -> void:
	await _equip([&"katana"])
	# Mostly vertical: camera zoom territory, no skill.
	_stick(JOY_AXIS_RIGHT_Y, 0.95)
	_stick(PAD_AXIS, 0.7)
	await _frames(4)
	_check(_used.is_empty() and _action_id() == &"", "a mostly vertical push casts nothing")
	_stick(PAD_AXIS, 0.0)
	_stick(JOY_AXIS_RIGHT_Y, 0.0)
	_stick(PAD_AXIS, -0.4)
	await _frames(4)
	_check(_used.is_empty(), "a push inside the deadzone casts nothing")
	_stick(PAD_AXIS, -0.9)
	await _frames(3)
	_check(_used.size() == 1, "a sideways push casts once (%s)" % [_used])
	await _settle()
	_stick(PAD_AXIS, -1.0)
	_stick(JOY_AXIS_RIGHT_Y, -0.9)
	_stick(PAD_AXIS, -0.8)
	await _frames(4)
	_check(_used.size() == 1 and _denied.is_empty(), "holding the stick presses once (%s %s)" % [_used, _denied])
	_stick(PAD_AXIS, 0.0)
	_stick(JOY_AXIS_RIGHT_Y, 0.0)


func _check_effects(all := true) -> void:
	# Vesper B: the lunge carries the thrust to an enemy out of blade reach.
	await _equip([&"katana"])
	var far := _spawn(&"elite", Vector3(0, 0, -3.8))
	var aside := _spawn(&"elite", Vector3(2.4, 0, -3.5))
	await _frames(3)
	await _cast(1)
	await _settle()
	_check(is_equal_approx(_lost(far), 50.0) and _lost(aside) == 0.0, "Single Point hits 50 down a narrow line (%.0f, %.0f aside)" % [_lost(far), _lost(aside)])
	_check(-_player.motor.global_position.z > 1.5, "Single Point lunges forward (%.1f m)" % -_player.motor.global_position.z)

	# Moon A: a heavy punch that crushes posture and ends a brace.
	await _equip([&"gauntlets"])
	var elite := _spawn(&"elite", Vector3(0, 0, -1.6))
	await _frames(3)
	await _cast(0)
	await _settle()
	var dealt := _lost(elite)
	await _react([elite])
	_check(is_equal_approx(dealt, 30.0) and is_equal_approx(float(elite.get("posture")), 70.0), "Armor Break deals 30 damage and 70 posture (%.0f, %.0f)" % [dealt, elite.get("posture")])
	await _fresh()
	var braced := _spawn(&"grunt", Vector3(0, 0, -1.6))
	await _frames(3)
	braced.set("_brace_left", 5.0)
	await _cast(0)
	await _settle()
	await _react([braced])
	_check(_lost(braced) > 0.0 and float(braced.get("_brace_left")) == 0.0, "Armor Break breaks a braced guard")

	# Moon B: everything within 3 m, once; nothing beyond.
	await _fresh()
	var ring: Array = [_spawn(&"elite", Vector3(0, 0, -2.4)), _spawn(&"elite", Vector3(0, 0, 2.4)), _spawn(&"elite", Vector3(-2.4, 0, 0))]
	var outside := _spawn(&"elite", Vector3(5.0, 0, 0))
	await _frames(3)
	await _cast(1)
	await _settle()
	for enemy: Node in ring:
		_check(is_equal_approx(_lost(enemy), 25.0), "Quake hits 25 all around (%.0f)" % _lost(enemy))
		_check(float(_receiver(enemy).last_event.get("hitstun_seconds", 0.0)) >= 0.9, "Quake stuns for 0.9 s")
	_check(_lost(outside) == 0.0, "Quake stops at 3 m")

	# Twin A: dash, fire then ice, and the ice shatters.
	await _equip([&"twin_blades"])
	var cut := _spawn(&"elite", Vector3(0, 0, -2.2))
	await _frames(3)
	var hits := _receiver(cut).hit_count
	await _cast(0)
	var styles: Array = []
	var damages: Array = []
	var seen := hits
	for i in 50:
		if _receiver(cut).hit_count != seen:
			seen = _receiver(cut).hit_count
			styles.append(String(_receiver(cut).last_event.get("style_event", "")))
			damages.append(float(_receiver(cut).last_event.get("damage", 0.0)))
			await _react([cut])
		else:
			await physics_frame
	var status: EnemyStatus = cut.get("status")
	_check(styles.has("twin_blades_skill_pass_fire_hit") and styles.has("twin_blades_skill_pass_ice_hit"), "Twin Pass cuts with fire then ice (%s)" % [styles])
	_check(status != null and status.shatter_count == 1 and damages.count(18.0) == 2 and damages.has(EnemyStatus.SHATTER_DAMAGE), "both cuts deal 18 and the second shatters (%s)" % [damages])

	# Twin B: a full circle that leaves both statuses.
	await _fresh()
	var circle: Array = [_spawn(&"elite", Vector3(0, 0, -1.8)), _spawn(&"elite", Vector3(0, 0, 1.8))]
	await _frames(3)
	await _cast(1)
	await _settle()
	var ring_dealt: Array = circle.map(func(enemy: Node) -> float: return _lost(enemy))
	await _react(circle)
	for i in circle.size():
		var state: EnemyStatus = circle[i].get("status")
		_check(is_equal_approx(ring_dealt[i], 35.0) and state.is_burning() and state.is_chilled(), "Ash-Frost Ring hits 35 and leaves ember and rime (%.0f)" % ring_dealt[i])

	# Mars A: the chain reaches 5 m and closes the gap.
	await _equip([&"chain_whip"])
	var hooked := _spawn(&"elite", Vector3(0, 0, -5.2))
	await _frames(3)
	await _cast(0)
	await _settle()
	await _frames(20)
	await _react([hooked])
	var gap: float = _offset(hooked).length()
	_check(is_equal_approx(_lost(hooked), 16.0) and gap < 3.5, "Hook Pull catches at 5 m and closes the gap (%.0f lost, %.1f m left)" % [_lost(hooked), gap])
	_check(float(hooked.get("posture")) >= 30.0, "Hook Pull deals posture (%.0f)" % hooked.get("posture"))

	# Mars B: 360 degrees, 4 m, knockback.
	await _fresh()
	var swept: Array = [_spawn(&"elite", Vector3(0, 0, -3.4)), _spawn(&"elite", Vector3(0, 0, 3.4)), _spawn(&"elite", Vector3(3.4, 0, 0))]
	await _frames(3)
	await _cast(1)
	await _settle()
	for enemy: Node in swept:
		_check(is_equal_approx(_lost(enemy), 30.0) and float(_receiver(enemy).last_event.get("knockback_speed_mps", 0.0)) >= 5.0, "Chain Cyclone hits 30 all around and throws back (%.0f)" % _lost(enemy))

	# Jupiter A: five arrows.
	await _equip([&"bow"])
	var target := _spawn(&"elite", Vector3(0, 0, -3.0))
	await _frames(3)
	var shooter := _shooter()
	var fired := shooter.arrows_fired
	await _cast(0)
	await _frames(60)
	_check(shooter.arrows_fired == fired + 5, "Scatter Arrows fires five (%d)" % (shooter.arrows_fired - fired))
	_check(_lost(target) >= 12.0, "the fan hits (%.0f)" % _lost(target))

	# Jupiter B: through four enemies, not a fifth.
	await _fresh()
	var line: Array = []
	for i in 5:
		line.append(_spawn(&"elite", Vector3(0, 0, -2.5 - 1.5 * i)))
	await _frames(3)
	fired = shooter.arrows_fired
	await _cast(1)
	await _frames(70)
	var through := 0
	for enemy: Node in line:
		through += 1 if is_equal_approx(_lost(enemy), 55.0) else 0
	_check(shooter.arrows_fired == fired + 1 and through == 4 and _lost(line[4]) == 0.0, "Piercing Arrow passes through four (%d, fifth lost %.0f)" % [through, _lost(line[4])])
	if not all:
		return

	# Skills are ground only.
	await _equip([&"katana"])
	_tap(KEY_SPACE)
	await _frames(8)
	_check(not _player.motor.is_on_floor(), "the player is airborne")
	await _cast(1)
	await _frames(60)
	_check(_used.is_empty() and _player.skills.cooldown_left_ticks(1) == 0, "an air press casts nothing and costs nothing")


func _shooter() -> BowShooter:
	return _player._weapons.slots[_player._active_slot].rig.shooter


func _light() -> void:
	_tap(KEY_J)
	await _frames(3)
	await _settle()


func _strike(from: Vector3, unblockable := false) -> String:
	var origin: Vector3 = _player.motor.global_position
	return _player.receive_enemy_attack({"damage": 20.0, "attacker_position": origin + from, "unblockable": unblockable})


func _check_riposte() -> void:
	await _equip([&"katana"])
	var attacker := _spawn(&"elite", Vector3(0, 0, -1.8))
	await _frames(3)
	var health: float = _player.health
	await _cast(0)
	await _frames(10)
	_check(_player.skills.parrying() and _player.get_state_label() == "guard", "the stance is up (%s)" % _player.get_state_label())
	var outcome := _strike(Vector3(0, 0, -1.8))
	_check(outcome == "guard" and _player.health == health, "a frontal strike in the window does nothing (%s)" % outcome)
	await _frames(2)
	_check(_action_id() == &"katana_skill_riposte_answer", "it is answered (%s)" % _action_id())
	await _settle()
	var answered := _lost(attacker)
	await _react([attacker])
	_check(is_equal_approx(answered, 45.0) and is_equal_approx(float(attacker.get("posture")), 50.0), "the answer deals 45 damage and 50 posture (%.0f, %.0f)" % [answered, attacker.get("posture")])

	# Too late: the window closed.
	await _fresh()
	await _cast(0)
	await _frames(32)
	health = _player.health
	outcome = _strike(Vector3(0, 0, -1.8))
	_check(outcome == "hit" and _player.health < health, "a late strike lands (%s)" % outcome)
	await _frames(3)
	_check(_action_id() != &"katana_skill_riposte_answer", "no answer after the window")

	# From behind, and unblockable.
	for row in [[Vector3(0, 0, 1.8), false, "from behind"], [Vector3(0, 0, -1.8), true, "unblockable"]]:
		await _fresh()
		await _cast(0)
		await _frames(5)
		health = _player.health
		outcome = _strike(row[0], row[1])
		_check(outcome == "hit" and _player.health < health, "a strike %s lands (%s)" % [row[2], outcome])
		await _frames(3)
		_check(_action_id() != &"katana_skill_riposte_answer", "no answer to a strike %s" % row[2])

	# No strike: the stance just ends.
	await _fresh()
	await _cast(0)
	await _settle()
	_check(not _player.skills.parrying() and _action_id() == &"", "an unused stance ends")


func _check_cooldowns_and_switch() -> void:
	await _equip([&"katana", &"gauntlets"])
	await _cast(1)
	await _settle()
	var instance: int = _player.action_runner.instance_id
	await _cast(1)
	_check(_action_id() == &"" and _player.action_runner.instance_id == instance and _denied == [[1, "cooldown"]], "a skill on cooldown is refused (%s)" % [_denied])
	var katana_left: int = _player.skills.cooldown_left_ticks(1)
	_tap(KEY_TAB)
	await _frames(20)
	_check(_player.active_weapon().id == &"gauntlets" and _skill(1).id == &"gauntlets_quake", "switching weapon switches the skills")
	_check(_player.skills.cooldown_left_ticks(1) == 0, "the other weapon's cooldown is its own")
	_tap(KEY_TAB)
	await _frames(20)
	var now: int = _player.skills.cooldown_left_ticks(1)
	_check(_player.active_weapon().id == &"katana" and now > 0 and now < katana_left - 30, "a stowed weapon's cooldown keeps running (%d -> %d)" % [katana_left, now])
	await _frames(now + 2)
	_denied.clear()
	await _cast(1)
	_check(_action_id() == &"katana_skill_point_heavy" and _denied.is_empty(), "it casts again once the cooldown is over")
	await _settle()
	_tap(KEY_TAB)
	await _frames(20)
	await _cast(1)
	_check(_action_id() == &"gauntlets_skill_quake_heavy", "and the other weapon can cast during it (%s)" % _action_id())
	await _settle()


func _check_reset_and_death() -> void:
	await _equip([&"katana"])
	await _cast(1)
	await _settle()
	_check(_player.skills.cooldown_left_ticks(1) > 0, "cooling down")
	_player.reset_player()
	_check(_player.skills.cooldown_left_ticks(1) == 0, "a reset clears cooldowns")
	await _fresh()
	await _cast(1)
	await _settle()
	_player.receive_enemy_attack({"damage": 100000.0})
	_check(_player.is_dead() and _player.skills.cooldown_left_ticks(1) == 0, "death clears cooldowns")
	_used.clear()
	await _cast(0)
	_check(_used.is_empty(), "the dead cast nothing")
	_player.reset_player()


func _check_power() -> void:
	# Locked Skill B.
	_power["skill_b"] = false
	await _equip([&"katana"])
	await _cast(1)
	_check(_used.is_empty() and _denied == [[1, "locked"]], "a locked skill is refused (%s)" % [_denied])
	_check(_player.skills.hud_state()[1].locked, "the HUD is told it is locked")
	_reset_power()

	# Cooldown multiplier.
	_power["cooldown_mult"] = 0.5
	await _fresh()
	await _cast(0)
	var left: int = _player.skills.cooldown_left_ticks(0)
	_check(left <= 60 and left > 50, "cooldown_mult halves the cooldown (%d)" % left)
	await _settle()
	_reset_power()

	# Damage multiplier: skills and normal attacks.
	_power["damage_mult"] = 2.0
	await _equip([&"katana"])
	var enemy := _spawn(&"elite", Vector3(0, 0, -1.6))
	await _frames(3)
	await _light()
	var light := _lost(enemy)
	_reset_power()
	await _equip([&"katana"])
	enemy = _spawn(&"elite", Vector3(0, 0, -1.6))
	await _frames(3)
	await _light()
	_check(light > 0.0 and is_equal_approx(light, _lost(enemy) * 2.0), "damage_mult doubles a normal attack (%.0f vs %.0f)" % [light, _lost(enemy)])
	_power["damage_mult"] = 1.5
	await _fresh()
	enemy = _spawn(&"elite", Vector3(0, 0, -3.0))
	await _frames(3)
	await _cast(1)
	await _settle()
	_check(is_equal_approx(_lost(enemy), 75.0), "damage_mult applies to a skill (%.0f)" % _lost(enemy))
	_reset_power()

	# "+" versions.
	_power["b_plus"] = true
	await _fresh()
	enemy = _spawn(&"elite", Vector3(0, 0, -3.0))
	await _frames(3)
	await _cast(1)
	await _settle()
	_check(is_equal_approx(_lost(enemy), 62.5), "Single Point+ deals 25%% more (%.1f)" % _lost(enemy))
	_check(_player.skills.hud_state()[1].name == "Single Point+", "the HUD names the + version")
	_reset_power()
	_power["a_plus"] = true
	await _equip([&"gauntlets"])
	enemy = _spawn(&"elite", Vector3(0, 0, -1.6))
	await _frames(3)
	await _cast(0)
	await _settle()
	var plus_dealt := _lost(enemy)
	await _react([enemy])
	_check(is_equal_approx(plus_dealt, 37.5) and is_equal_approx(float(enemy.get("posture")), 87.5), "Armor Break+ scales damage and posture (%.1f, %.1f)" % [plus_dealt, enemy.get("posture")])
	await _equip([&"bow"])
	var shooter := _shooter()
	var fired := shooter.arrows_fired
	await _cast(0)
	await _frames(40)
	_check(shooter.arrows_fired == fired + 6, "Scatter Arrows+ fires one more (%d)" % (shooter.arrows_fired - fired))
	_reset_power()
	_power["b_plus"] = true
	await _equip([&"gauntlets"])
	enemy = _spawn(&"elite", Vector3(0, 0, -3.5))
	await _frames(3)
	await _cast(1)
	await _settle()
	_check(is_equal_approx(_lost(enemy), 31.25), "Quake+ reaches further (%.2f)" % _lost(enemy))
	_reset_power()


func _check_ultimate_unchanged() -> void:
	_power["damage_mult"] = 3.0
	await _equip([&"katana"])
	var enemy := _spawn(&"elite", Vector3(0, 0, -2.0))
	await _frames(3)
	var expected := 0.0
	_player.demon_energy.add(1000.0)
	_tap(KEY_V)
	await _frames(3)
	var action: CombatAction = _player.action_runner.current_action
	_check(action != null and action.tags.has(&"ultimate") and _player.demon_energy.value == 0.0, "the Ultimate still runs on Demon Energy")
	expected = float(action.payload.get(&"damage", 0.0)) * float(_player.damage_mult) if action != null else -1.0
	await _settle(200)
	_check(is_equal_approx(_lost(enemy), expected), "the weapon multiplier leaves the Ultimate alone (%.1f, expected %.1f)" % [_lost(enemy), expected])
	_check(_player.skills.cooldown_left_ticks(0) == 0 and _player.skills.cooldown_left_ticks(1) == 0, "it costs no skill cooldown")
	_reset_power()


## A short fixed script of casts: positions and damage, for the same-seed comparison.
func _trace() -> Array:
	var out: Array = []
	for row in [[&"katana", 1], [&"gauntlets", 1], [&"twin_blades", 0], [&"chain_whip", 1]]:
		await _equip([row[0]])
		var enemies: Array = [_spawn(&"elite", Vector3(0, 0, -2.2)), _spawn(&"elite", Vector3(1.5, 0, -1.0))]
		await _frames(3)
		await _cast(row[1])
		await _settle()
		await _react(enemies)
		var at: Vector3 = _player.motor.global_position
		out.append([row[0], snappedf(at.x, 0.001), snappedf(at.z, 0.001), _lost(enemies[0]), _lost(enemies[1])])
	return out


## A campaign line must not run under the weapon skill cards at the bottom left: Skill B locked and open, at both
## window sizes and after going back. A short line stays centred.
func _check_subtitles_clear_of_cards() -> void:
	var hud: Node = _arena.get("hud")
	var cards: Control = hud.skill_slots
	var subs := AshCampaignSubtitles.new()
	_arena.add_child(subs)
	subs.avoid(_player.motor)
	var presence := AshGardenKagariPresence.new()
	_arena.add_child(presence)
	var window: Vector2i = root.size
	for open in [false, true]:
		_power["skill_b"] = open
		await _equip([&"katana"])
		for size: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1280, 720)]:
			root.size = size
			await _frames(3)
			var at := "at %s, skill B %s" % [size, "open" if open else "locked"]
			var screen := root.get_visible_rect()
			# The widest line any story says.
			subs.clear()
			subs.say("KAGARI", "I know the sword in your hand. What about the one below?")
			await _frames(3)
			var box := subs.box()
			_check(box.has_area() and screen.encloses(box) and cards.is_visible_in_tree() and not box.intersects(cards.get_global_rect()),
					"a long line clears the skill cards %s (%s, cards %s)" % [at, box, cards.get_global_rect()])
			for other: Control in [hud.controls_hint, hud.absorb_prompt]:
				_check(not box.intersects(other.get_global_rect()), "and the %s band %s" % [other.get_global_rect(), at])
			subs.clear()
			subs.say("KANE", "I only want the war to stop.")
			await _frames(3)
			_check(absf(subs.box().get_center().x - screen.get_center().x) <= 1.0, "a short line stays centred %s (%s)" % [at, subs.box()])
			# Kagari's own line in the Garden shares the band.
			presence.say("You can still move in my time?", 60.0)
			await _frames(3)
			var label: Label = presence._label
			var width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
			var words := Rect2(label.get_global_rect().get_center().x - width * 0.5, label.get_global_rect().position.y, width, label.size.y)
			_check(screen.encloses(words) and not words.intersects(cards.get_global_rect()), "Kagari's line clears the skill cards %s (%s)" % [at, words])
	root.size = window
	_reset_power()
	subs.queue_free()
	presence.queue_free()
