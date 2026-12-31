extends SmokeBase
# Gauntlet light chain and chain skills: J J J = left punch, right punch, high kick (J again = spin-kick finisher);
# H out of light_2 = rising combo uppercut, H out of light_3 = axe kick, dash attack + J = light_2.
#   godot --headless --path . --script res://tests/playtest/gauntlet_chain_smoke.gd

const PLAYER := preload("res://game/player/player_combat.tscn")
const KEY_H_HEAVY := 75
const LIGHTS: Array[StringName] = [&"gauntlets_light_1", &"gauntlets_light_2", &"gauntlets_light_3", &"gauntlets_light_4"]
const LEG_PREFIX := "Motor/OffhandMount/GauntletRig/Greave"

var _player: Node3D


func _run() -> void:
	IsolatedUserConfig.begin("gauntlet_chain")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_static_checks()
	await _runtime_checks()
	IsolatedUserConfig.end()
	_finish("GAUNTLET_CHAIN_SMOKE")


func _static_checks() -> void:
	var def := WeaponRegistry.get_def(&"gauntlets")
	_check(def != null and def.light_chain == LIGHTS, "light chain order is light_1..light_4")
	if def == null:
		return
	_check(def.validate().is_empty() and CombatActionValidator.new().validate(def.actions, def.animation_library).is_empty(), "def and actions validate")
	for i in 3:
		var action := def.find_action(LIGHTS[i])
		_check(_follows(action, [LIGHTS[i + 1]]), "%s follows into %s on J" % [LIGHTS[i], LIGHTS[i + 1]])
	var lib := def.animation_library
	# identity of each step from the animated tracks: 1 = left arm only, 2 = right fist only, 3/4 = leg
	var left_arm_track := "Motor/OffhandMount/GauntletRig/LArm:rotation"
	_check(_track_moves(lib, "gauntlets_light_1_anim", left_arm_track) and not _has_leg(lib, "gauntlets_light_1_anim"), "light_1 is a left punch (left arm animated, no leg)")
	_check(not _track_moves(lib, "gauntlets_light_2_anim", left_arm_track) and not _has_leg(lib, "gauntlets_light_2_anim"), "light_2 is a right punch (left arm still, no leg)")
	_check(_leg_peak(lib, "gauntlets_light_3_anim", "R") >= 1.9 and _leg_peak(lib, "gauntlets_light_3_anim", "L") == 0.0, "light_3 is a right-leg high kick (peak >= 1.9 rad)")
	_check(_leg_peak(lib, "gauntlets_light_4_anim", "L") >= 1.5, "light_4 finisher kicks with the left leg")
	# chain skills
	var l2 := def.find_action(&"gauntlets_light_2")
	var l3 := def.find_action(&"gauntlets_light_3")
	_check(l2.cancels.size() == 1 and l2.cancels[0][&"destination_id"] == &"gauntlets_chain_uppercut", "light_2 + H cancels into the rising combo uppercut")
	_check(l3.cancels.size() == 1 and l3.cancels[0][&"destination_id"] == &"gauntlets_chain_axe_kick", "light_3 + H cancels into the axe kick")
	for id in [&"gauntlets_light_1", &"gauntlets_light_4"]:
		_check(def.find_action(id).cancels[0][&"destination_id"] == &"gauntlets_heavy_charge", "%s + H still starts the charge" % id)
	var upper := def.find_action(&"gauntlets_chain_uppercut")
	var axe := def.find_action(&"gauntlets_chain_axe_kick")
	_check(upper != null and (upper.payload[&"launch_velocity_mps"] as Vector3).y > 3.0, "chain uppercut launches")
	_check(axe != null and float(axe.payload[&"damage"]) > float(def.find_action(&"gauntlets_light_4").payload[&"damage"]), "axe kick out-damages the light finisher")
	_check(_follows(def.find_action(&"gauntlets_dash_attack"), [&"gauntlets_light_2"]), "dash attack + J follows into the second light")
	for id in [&"gauntlets_chain_uppercut", &"gauntlets_chain_axe_kick"]:
		_check(lib.has_animation(String(id) + "_anim") and def.status_profiles.has(String(def.find_action(id).payload[&"style_event"])), "%s has a clip and a status profile" % id)


func _follows(action: CombatAction, ids: Array) -> bool:
	return action.follow_up_ids.size() == ids.size() and action.follow_up_ids[0] == ids[0]


func _track_moves(lib: AnimationLibrary, clip_name: String, path: String) -> bool:
	var clip := lib.get_animation(clip_name)
	var track := clip.find_track(NodePath(path), Animation.TYPE_VALUE)
	if track < 0:
		return false
	var first: Vector3 = clip.track_get_key_value(track, 0)
	for i in clip.track_get_key_count(track):
		if (clip.track_get_key_value(track, i) as Vector3).distance_to(first) > 0.3:
			return true
	return false


func _leg_track(clip: Animation, side: String) -> int:
	for i in clip.get_track_count():
		if String(clip.track_get_path(i)).begins_with(LEG_PREFIX + side) and clip.track_get_type(i) in [Animation.TYPE_ROTATION_3D, Animation.TYPE_VALUE]:
			if String(clip.track_get_path(i)).ends_with("rotation") or clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				return i
	return -1


func _has_leg(lib: AnimationLibrary, clip_name: String) -> bool:
	return _leg_track(lib.get_animation(clip_name), "R") >= 0 or _leg_track(lib.get_animation(clip_name), "L") >= 0


## Largest leg pitch (radians) the clip reaches on one greave.
func _leg_peak(lib: AnimationLibrary, clip_name: String, side: String) -> float:
	var clip := lib.get_animation(clip_name)
	var track := _leg_track(clip, side)
	if track < 0:
		return 0.0
	var peak := 0.0
	for i in clip.track_get_key_count(track):
		var key: Variant = clip.track_get_key_value(track, i)
		var angle := 0.0
		if key is Quaternion:
			angle = (key as Quaternion).get_euler().x
		elif key is Vector3:
			angle = (key as Vector3).x
		peak = maxf(peak, absf(angle))
	return peak


func _runtime_checks() -> void:
	# J J J J: each press queues the next light, in authored order
	await _spawn()
	var seen: Array[StringName] = []
	for id in LIGHTS:
		_tap(KEY_J)
		var started := await _wait_for_strike(id)
		_check(started > 0, "J press runs %s" % id)
		if started == 0:
			break
		seen.append(id)
	_check(seen == LIGHTS, "four J presses run light_1..4 in order %s" % str(seen))
	# light_2 + H -> uppercut
	await _spawn()
	_tap(KEY_J)
	await _wait_for_strike(&"gauntlets_light_1")
	_tap(KEY_J)
	await _wait_for_strike(&"gauntlets_light_2")
	_tap(KEY_H_HEAVY)
	_check(await _wait_for_strike(&"gauntlets_chain_uppercut") > 0, "J J H runs the chain uppercut")
	# light_3 + H -> axe kick
	await _spawn()
	for id in [&"gauntlets_light_1", &"gauntlets_light_2", &"gauntlets_light_3"]:
		_tap(KEY_J)
		await _wait_for_strike(id)
	_tap(KEY_H_HEAVY)
	_check(await _wait_for_strike(&"gauntlets_chain_axe_kick") > 0, "J J J H runs the axe kick")


func _spawn() -> void:
	if _player != null:
		_player.queue_free()
		await process_frame
		await _frames(30)
	_player = PLAYER.instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout([&"gauntlets", &"katana"]))
	input_target = _player
	await _frames(12)


func _wait_for_strike(action_id: StringName) -> int:
	for i in 60:
		await physics_frame
		var runner: ActionRunner = _player.action_runner
		var action := runner.current_action
		if action != null and action.action_id == action_id:
			var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			if elapsed >= action.startup_seconds + action.active_seconds * 0.5:
				return runner.instance_id
	return 0
