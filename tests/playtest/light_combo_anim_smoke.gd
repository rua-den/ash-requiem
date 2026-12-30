extends SmokeBase

const PLAYER := preload("res://game/player/player_combat.tscn")
const MEASURE := preload("res://tests/tools/diagnostics/measure_strike_frames.gd")
const BLADE_ACTIONS: Array[StringName] = [&"light_opener", &"light_follow", &"light_finish"]
const BLADE_CLIPS: Array[String] = ["Sword_Attack", "Sword_Return_Cut", "Sword_Finishing_Cut"]
const KAGARI_BLADE_CLIPS: Array[String] = ["KGR_Slash_Diag_LR_V1", "KGR_Slash_Diag_RL_V1", KagariR34Animator.VESPER_DOWN_CLIP]
const KANE_TWIN_NATIVE := "Kane_Ember_Rime_Blade_Native"
const TWIN_ACTIONS: Array[StringName] = [&"twin_blades_light_1", &"twin_blades_light_2", &"twin_blades_light_3"]

var _player: Node3D
var _model: SuperheroCharacterModel


func _run() -> void:
	IsolatedUserConfig.begin("light_combo_anim")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)

	await _spawn(&"katana")
	await _light_chain("generic katana", BLADE_ACTIONS, ["light_opener_anim", "light_follow_anim", "light_finish_anim"])

	for fighter: StringName in CharacterRegistry.ids():
		await _spawn(&"katana", fighter)
		_check(_player.get_meta(&"character_id") == fighter and _model != null and _model.animator is SuperheroAnimator, "%s default skeletal skin" % fighter)
		var clips := KAGARI_BLADE_CLIPS if fighter == &"kagari" else BLADE_CLIPS
		await _light_chain("%s katana" % fighter, BLADE_ACTIONS, clips)
		var archive: StringName = &"kagari_hood" if fighter == &"kagari" else &"ashcroft_plate"
		await _spawn(&"katana", fighter, SkinRegistry.get_skin(archive))
		await _light_chain("%s katana" % archive, BLADE_ACTIONS, BLADE_CLIPS)
		if _model != null:
			_blade_arcs(archive)

	await _spawn(&"twin_blades", &"ronin")
	await _light_chain("Kane twin blades", TWIN_ACTIONS, [KANE_TWIN_NATIVE, KANE_TWIN_NATIVE, KANE_TWIN_NATIVE])
	await _spawn(&"twin_blades", &"ronin", SkinRegistry.get_skin(&"ashcroft_plate"))
	await _light_chain("archived twin blades", TWIN_ACTIONS, ["Sword_Attack", "Punch_Jab", "Sword_Finishing_Cut"])
	await _spawn(&"gauntlets", &"ronin")
	# light_3 is the high kick: the body is posed through the launcher layer on the Idle base (gauntlet_body_smoke checks the leg)
	await _light_chain("gauntlets", [&"gauntlets_light_1", &"gauntlets_light_2", &"gauntlets_light_3"], ["Punch_Jab", "Punch_Cross", "Idle"])
	await _spawn(&"chain_whip", &"ronin")
	await _light_chain("chain whip", [&"chain_whip_light_1", &"chain_whip_light_2", &"chain_whip_light_3"], BLADE_CLIPS)
	await _bow_shots()
	IsolatedUserConfig.end()
	_finish("LIGHT_COMBO_ANIM_SMOKE")


func _spawn(weapon: StringName, fighter: StringName = &"", skin: SkinDef = null) -> void:
	if _player != null:
		_player.queue_free()
		await process_frame
	_player = PLAYER.instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout([weapon, &"bow" if weapon == &"katana" else &"katana"]))
	if fighter != &"":
		CharacterRegistry.apply_to(_player, fighter, skin)
	input_target = _player
	_model = _player.get_node_or_null("Motor/Body/CharModel") as SuperheroCharacterModel
	await _frames(12)


func _light_chain(label: String, actions: Array[StringName], clips: Array[String]) -> void:
	var previous := 0
	for i in actions.size():
		_tap(KEY_J)
		var instance := await _wait_for_strike(actions[i])
		_check(instance > previous, "%s press %d starts %s as a new action" % [label, i + 1, actions[i]])
		if instance <= previous:
			return
		var current := _model.animator.current_clip if _model != null else String(_player.animation_driver.current_animation_key)
		_check(current == clips[i], "%s press %d plays %s (got %s)" % [label, i + 1, clips[i], current])
		previous = instance


func _wait_for_strike(action_id: StringName) -> int:
	for i in 60:
		await physics_frame
		await process_frame
		var runner: ActionRunner = _player.action_runner
		var action := runner.current_action
		if action != null and action.action_id == action_id:
			var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			if elapsed >= action.startup_seconds + action.active_seconds * 0.5:
				return runner.instance_id
	return 0


func _blade_arcs(fighter: StringName) -> void:
	var opener := _tip_at(BLADE_CLIPS[0], 0.32) - _tip_at(BLADE_CLIPS[0], 0.22)
	var follow := _tip_at(BLADE_CLIPS[1], 0.68) - _tip_at(BLADE_CLIPS[1], 0.31)
	var finish := _tip_at(BLADE_CLIPS[2], 0.72) - _tip_at(BLADE_CLIPS[2], 0.35)
	print("%s blade travel opener=%s follow=%s finish=%s" % [fighter, opener, follow, finish])
	_check(opener.x > 0.5 and follow.x < -0.5 and finish.x > 0.5, "%s blade tip alternates across the body" % fighter)
	var low_guard := _tip_at(BLADE_CLIPS[2], 0.75)
	var final_pose := _tip_at(BLADE_CLIPS[2], 1.0)
	var opener_recovery := _tip_at(BLADE_CLIPS[0], SuperheroAnimator.OPENING_CUT[2])
	var follow_recovery := _tip_at(BLADE_CLIPS[1], SuperheroAnimator.RETURN_CUT[2])
	_check(opener_recovery.distance_to(_tip_at(BLADE_CLIPS[1], 0.0)) < 0.02 and follow_recovery.distance_to(_tip_at(BLADE_CLIPS[2], 0.0)) < 0.02, "%s follow-up poses carry through between cuts" % fighter)
	_check(finish.y < -0.5 and final_pose.distance_to(low_guard) < 0.02 and final_pose.y < opener_recovery.y - 0.35, "%s finisher cuts down and holds a low blade through recovery" % fighter)


func _tip_at(clip_name: String, fraction: float) -> Vector3:
	var clip := _model.animation_player.get_animation(clip_name)
	MEASURE.pose_at(_model.skeleton, clip, clip.length * fraction)
	var pose := _model.skeleton.get_bone_global_pose(_model.skeleton.find_bone("hand_r"))
	var grip := Basis.from_euler(_model.grip_rotation_degrees * (PI / 180.0))
	return pose.origin + pose.basis * (grip * Vector3.RIGHT)


func _bow_shots() -> void:
	await _spawn(&"bow", &"ronin")
	var rig := _player.find_child("BowRig", true, false) as BowRig
	_check(rig != null and _model != null and _model.bow_pose != null, "bow keeps its archery rig and skeletal IK")
	if rig == null or _model == null:
		return
	var previous := 0
	for shot in range(1, 4):
		_tap(KEY_J)
		var instance := await _wait_for_strike(&"bow_light")
		_check(instance > previous and _model.animator.current_clip == SuperheroAnimator.S_IDLE, "bow J %d repeats the single light shot under its rig pose" % shot)
		_check(rig.shooter.arrows_fired == shot, "bow J %d releases exactly one arrow" % shot)
		previous = instance
		await _frames(24)
