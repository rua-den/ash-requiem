extends SmokeBase
## Actual Training entry point and input, both playable skeleton families. Not image scoring.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

func _run() -> void:
	IsolatedUserConfig.begin("launcher_pose")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.fixed_seed = 23
	CharacterRegistry.select(&"ronin")
	for id: StringName in WeaponRegistry.available_ids():
		await _trial(id)
	# An actual switch into Slot 2; an empty swing must still animate upward and clear at neutral.
	await _trial(&"bow", true)
	# The alternate selectable body family must also lift and mount its weapon.
	SkinRegistry.select(CharacterRegistry.get_def(&"ronin"), &"ronin_chibi")
	await _trial(&"katana")
	# Protected Elite accepts the ordinary hit but never enters the airborne response.
	await _trial(&"katana", false, true)
	IsolatedUserConfig.end()
	_finish("launcher_pose")

func _trial(id: StringName, whiff := false, protected_elite := false) -> void:
	var arena: Node3D = ARENA.instantiate()
	root.add_child(arena)
	var player: Node3D = arena.get("player") as Node3D
	input_target = player
	var loadout := WeaponRegistry.build_loadout([&"katana", id] if whiff else [id])
	_check(player.call("set_loadout", loadout), "%s equips the requested loadout" % id)
	for enemy: Node in arena.get("grunts").duplicate():
		arena.call("despawn_enemy", enemy)
	var motor := player.get("motor") as AshPlayerMotor
	motor.global_position = Vector3.ZERO
	motor.reset_motion(Vector3.FORWARD)
	var victim: AshGrunt
	if not whiff:
		victim = arena.call("_spawn_grunt", ELITE if protected_elite else null, Vector3(0.0, 0.1, -1.3)) as AshGrunt
	var victim_anim: AshEnemyAnimator
	var original_hp := 0.0
	if victim != null:
		victim_anim = (victim.get_node("Body/Model") as AshEnemyModel).animator
		original_hp = victim.receiver.health
	await _frames(9)
	if whiff:
		_tap(KEY_TAB)
		await _frames(10)
	var weapon: WeaponDef = player.call("active_weapon") as WeaponDef
	_check(weapon.id == id, "%s is actually active%s" % [id, " in Slot 2" if whiff else ""])
	var anim := player.find_child("SkeletalAnimator", true, false) as SkeletalAnimator
	var model := anim.get_parent() as SkeletalCharacterModel
	var main_hand_before := model.palm_position(false).y
	var off_hand_before := model.palm_position(true).y
	var main_rise := -1.0
	var off_rise := -1.0
	var max_height := 0.0
	var saw_air_recoil := false
	var saw_suspended := false
	var body_attacked := false
	var saw_ground_frame := false
	var hit_tick := -1
	var apex_v := 0.0
	var right_tip_y := -1.0
	var left_tip_y := -1.0
	var sword := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	var bow: BowRig
	var main_rig: WeaponRig
	var off_rig: WeaponRig
	for child: Node in sword.get_children():
		if child is WeaponRig and (child as WeaponRig).visible:
			main_rig = child
			bow = child as BowRig
	for child: Node in player.get_node("Motor/OffhandMount").get_children():
		if child is WeaponRig and (child as WeaponRig).visible:
			off_rig = child
	var runner := player.get("action_runner") as ActionRunner
	_tap(KEY_O)
	for tick in 57:
		await physics_frame
		var active: bool = runner.current_action_id == &"launcher" and runner.snapshot().phase == "active"
		if active:
			saw_ground_frame = saw_ground_frame or motor.is_on_floor()
			body_attacked = body_attacked or (anim.current_kind == SkeletalAnimator.K_ATTACK)
			main_rise = maxf(main_rise, model.palm_position(false).y - main_hand_before)
			off_rise = maxf(off_rise, model.palm_position(true).y - off_hand_before)
			right_tip_y = maxf(right_tip_y, _tip_delta_y(main_rig))
			left_tip_y = maxf(left_tip_y, _tip_delta_y(off_rig))
		if not is_instance_valid(victim):
			continue
		if hit_tick < 0 and victim.receiver.health < original_hp:
			hit_tick = tick
		if victim.is_airborne():
			saw_air_recoil = saw_air_recoil or victim_anim.current_clip == SkeletalAnimator.HIT
			saw_suspended = saw_suspended or victim_anim.current_clip == SkeletalAnimator.AIR
			apex_v = maxf(apex_v, victim.air.vy)
			max_height = maxf(max_height, victim.global_position.y)
	print("LAUNCH_POSE %s right=%.3f left=%.3f tip=%.3f off_tip=%.3f hit_tick=%d max_height=%.3f vy=%.3f" 		% [id, main_rise, off_rise, right_tip_y, left_tip_y, hit_tick, max_height, apex_v])
	_check(body_attacked and main_rise > 0.45 and saw_ground_frame, "%s body makes a grounded rising attack%s" % [id, " even on whiff" if whiff else ""])
	_check(runner.current_action_id != &"launcher" and anim.current_state != "attack:launcher", "%s clears the launcher override after recovery" % id)
	if id in [&"katana", &"twin_blades", &"chain_whip"]:
		_check(right_tip_y > 0.35, "%s visible tip is above the grip at contact" % id)
	if id == &"twin_blades":
		_check(off_rise > 0.45 and left_tip_y > 0.2, "twin blades lift both visible tips and both hands")
	if id == &"gauntlets":
		_check(main_rise > off_rise + 0.1, "the gauntlet has a leading fist and a lower guard fist")
	if whiff:
		_check(hit_tick < 0 and is_zero_approx(max_height), "whiff produces no victim motion")
	elif protected_elite:
		_check(hit_tick >= 0 and victim.air.launches == 0 and not saw_air_recoil, "protected elite is hit but not launched")
	else:
		_check(hit_tick in [7, 8] and is_equal_approx(victim.receiver.health, original_hp - 12.0), "%s retains first contact tick and one exact hit" % id)
		_check(victim.air.launches == 1 and max_height > 1.5 and is_equal_approx(apex_v, 9.0), "%s retains its measured launch speed, height, and count" % id)
		_check(saw_air_recoil and saw_suspended, "%s hit visibly recoils, then suspends the actual victim" % id)
	if bow != null:
		_check(bow.shooter.arrows_fired == 0, "bow launch remains a close-range free-hand action, no phantom arrow")
		if whiff:
			_key(KEY_L, true)
			await _frames(8)
			_check(player.call("get_state_label") == "guard" and anim.current_kind == SkeletalAnimator.K_GUARD, "bow guard still resolves normally")
			_key(KEY_L, false)
			await _frames(6)
			_tap(KEY_J)
			await _frames(40)
			_check(bow.shooter.arrows_fired == 1, "bow's ordinary shot still fires one arrow")
	arena.queue_free()
	await _frames(2)

static func _tip_delta_y(rig: WeaponRig) -> float:
	if rig == null or rig.trail_tip.is_empty():
		return -1.0
	var tip := rig.get_node_or_null(rig.trail_tip) as Node3D
	if tip == null:
		return -1.0
	var origin := rig as Node3D
	# Offhand weapon roots are mounted to the body; measure the blade from its own grip.
	var hand := rig.find_child("LHand", true, false) as Node3D
	if hand != null and hand.is_ancestor_of(tip):
		origin = hand
	return tip.global_position.y - origin.global_position.y
