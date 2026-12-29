extends SmokeBase
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")

func _send_action(action: StringName, down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = InputSettings.current_key(action)
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	VeyrChapter.save_path = ""
	VeyrChapter.replay()
	VeyrChapter.run.complete_opening()
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	var arena := current_scene
	var j := Journey.new(self, arena, _check)
	await j.at("A2", Vector3(0, 0, 2))
	await _frames(5)
	var motor: AshPlayerMotor = arena.player.motor
	var aerial: AshPlayerAerial = arena.player._aerial
	var y0 := motor.global_position.y
	_send_action(&"jump", true)
	await _frames(14)
	var jump_y := motor.global_position.y
	var reported := aerial.height()
	_send_action(&"slam", true)
	await _frames(2)
	_send_action(&"slam", false)
	await _frames(38)
	_send_action(&"jump", false)
	print("AQUEDUCT floor_origin=", y0, " jump_y=", jump_y, " local_separation=", jump_y-y0, " reported=", reported, " slams=", aerial.slams)
	_check(jump_y-y0 > 0.35 and is_equal_approx(reported, jump_y-y0) and aerial.slams == 1, "Local-height Aqueduct slam")
	var origin: Vector3 = j.route.layout.point("A2") + Vector3.UP * 0.9
	print("AQUEDUCT TRUE ISSEN origin=", origin, " destination=", arena.player._issen_destination("true", origin, 2.0, Vector3.FORWARD))
	_check(arena.player._issen_destination("true", origin, 2.0, Vector3.FORWARD).z < -58.0, "True Issen passes the target")
	await j.at("B2")
	await _frames(6)
	_check(aerial.height() < 0.02, "Grounded on the high deck")
	_send_action(&"jump", true)
	await _frames(14)
	_send_action(&"slam", true)
	await _frames(2)
	_send_action(&"slam", false)
	_send_action(&"jump", false)
	await _frames(42)
	_check(aerial.slams == 2 and motor.is_on_floor(), "Weir slam and landing")
	await j.at("CP0")
	if not await j.approach() or not await j.clear("A1"):
		_finish("qa_motion setup failed")
		return
	await j.enter("A2")
	await j.at("A2", Vector3(0, 0, -2.2))
	arena.player.grant_invulnerability(10000)
	var peak_threat := 0
	for frame in range(850):
		await physics_frame
		var threats := 0
		var names := []
		for e in arena.grunts:
			var label: String = e.get_state_label()
			# Caster active is the release animation. Only its bolt can still hit.
			if e is AshCaster and label == "active":
				continue
			if label.begins_with("windup") or label in ["active", "link"]:
				threats += 1
				names.append("%s=%s" % [e.get_meta(&"veyr_actor"), label])
		for child in arena.get_children():
			if child is AshCasterBolt and not child.is_queued_for_deletion() and not child._spent:
				threats += 1
				names.append("bolt")
		if threats > peak_threat:
			peak_threat = threats
			print("A2 peak at ", frame, "=", threats, " ", names)
		if peak_threat >= 3:
			break
	_check(peak_threat > 0 and peak_threat <= 2, "A2 threat budget")
	await Journey.cleanup(self)
	_finish("VEYR_MOTION_SMOKE")
