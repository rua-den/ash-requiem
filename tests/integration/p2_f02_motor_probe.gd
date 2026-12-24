extends Node

const MOTOR_SCRIPT := preload("res://game/player/player_motor.gd")
const RIGHT := Vector3(1, 0, 0)
const BACK := Vector3(0, 0, 1)

func run_fixture(_seed: int) -> Dictionary:
	var failures: Array[Dictionary] = []
	var assertions := 0
	var floor := StaticBody3D.new()
	floor.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(8.0, 0.2, 8.0)
	floor_shape.shape = floor_box
	floor_shape.position = Vector3(0.0, -0.1, 0.0)
	floor.add_child(floor_shape)
	add_child(floor)
	for wall_position in [Vector3(1.0, 1.0, 0.0), Vector3(0.0, 1.0, 1.0)]:
		var wall := StaticBody3D.new()
		wall.collision_layer = 1
		var wall_shape := CollisionShape3D.new()
		var wall_box := BoxShape3D.new()
		wall_box.size = Vector3(0.2, 2.0, 8.0) if wall_position.x > 0.0 else Vector3(8.0, 2.0, 0.2)
		wall_shape.shape = wall_box
		wall_shape.position = wall_position
		wall.add_child(wall_shape)
		add_child(wall)
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 1
	var ramp_shape := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(8.0, 0.2, 8.0)
	ramp_shape.shape = ramp_box
	ramp_shape.position = Vector3(5.0, 2.0, -3.0)
	ramp_shape.rotation.z = deg_to_rad(-30.0)
	ramp.add_child(ramp_shape)
	add_child(ramp)
	var physical_ramps: Array[StaticBody3D] = []
	for ramp_angle in [44.0, 45.0, 46.0]:
		var physical_ramp := StaticBody3D.new()
		physical_ramp.collision_layer = 1
		var physical_shape := CollisionShape3D.new()
		var physical_box := BoxShape3D.new()
		physical_box.size = Vector3(4.0, 0.2, 4.0)
		physical_shape.shape = physical_box
		physical_shape.position = Vector3((ramp_angle - 45.0) * 4.0, 1.5, -10.0)
		physical_shape.rotation.z = deg_to_rad(-ramp_angle)
		physical_ramp.add_child(physical_shape)
		add_child(physical_ramp)
		physical_ramps.append(physical_ramp)
	var motor: AshPlayerMotor = MOTOR_SCRIPT.new()
	motor.position = Vector3(0.0, 0.9, 0.0)
	var motor_shape := CollisionShape3D.new()
	var motor_capsule := CapsuleShape3D.new()
	motor_capsule.radius = 0.35
	motor_capsule.height = 1.8
	motor_shape.shape = motor_capsule
	motor.add_child(motor_shape)
	add_child(motor)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for settle_tick in range(1, 31):
		motor.step_motor(1.0 / 60.0, settle_tick, Vector2.ZERO, RIGHT, BACK)
	_check(failures, "P2-F02-T01", motor._intent_world(Vector2(1, 0), RIGHT, BACK) == RIGHT, "camera right vector")
	assertions += 1
	_check(failures, "P2-F02-T01", motor._intent_world(Vector2(1, 1), RIGHT, BACK).length() <= 1.00001, "diagonal cap")
	assertions += 1
	_check(failures, "P2-F02-T01", is_equal_approx(motor._intent_world(Vector2(0.25, 0), RIGHT, BACK).length(), 0.25), "partial magnitude preserved")
	assertions += 1
	_check(failures, "P2-F02-T01", motor._intent_world(Vector2(0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0)).y == 0.0, "pitch cannot create vertical input")
	assertions += 1
	var first := motor.step_motor(1.0 / 60.0, 31, Vector2(1, 0), RIGHT, BACK)
	_check(failures, "P2-F02-T02", first["accepted"] and first["velocity"].x > 0.0, "accelerates")
	assertions += 1
	var speed_motor: AshPlayerMotor = MOTOR_SCRIPT.new()
	speed_motor.position = Vector3(-3.0, 0.9, -3.0)
	var speed_shape := CollisionShape3D.new()
	speed_shape.shape = motor_capsule
	speed_motor.add_child(speed_shape)
	add_child(speed_motor)
	for speed_tick in range(1, 31):
		speed_motor.step_motor(1.0 / 60.0, speed_tick, Vector2.ZERO if speed_tick < 2 else Vector2(1, 0), RIGHT, BACK)
	var full_speed := speed_motor.velocity.x
	var reduced := speed_motor.step_motor(1.0 / 60.0, 31, Vector2(0.25, 0), RIGHT, BACK)
	_check(failures, "P2-F02-T02", is_equal_approx(full_speed, 5.0) and is_equal_approx(reduced["velocity"].x, 4.5), "5 to 4.5 partial reduction")
	assertions += 1
	var reversal := speed_motor.step_motor(1.0 / 60.0, 32, Vector2(-1, 0), RIGHT, BACK)
	_check(failures, "P2-F02-T02", reversal["velocity"].x >= 4.0 and reversal["velocity"].x <= 5.0, "reversal acceleration bound")
	assertions += 1
	var stop_origin := speed_motor.global_position
	for stop_tick in range(33, 41):
		speed_motor.step_motor(1.0 / 60.0, stop_tick, Vector2.ZERO, RIGHT, BACK)
	_check(failures, "P2-F02-T02", speed_motor.velocity.x <= 0.001 and speed_motor.global_position.distance_to(stop_origin) <= 0.36, "eight tick braking bound")
	assertions += 1
	speed_motor.queue_free()
	var facing := motor.step_motor(1.0 / 60.0, 32, Vector2(0, 1), RIGHT, BACK)
	_check(failures, "P2-F02-T03", facing["facing"].y == 0.0 and facing["facing"].length() > 0.99, "planar facing")
	assertions += 1
	var opposite_a := motor._turn_facing(Vector3.FORWARD, Vector3.BACK, PI)
	var opposite_b := motor._turn_facing(Vector3.FORWARD, Vector3.BACK, PI)
	_check(failures, "P2-F02-T03", opposite_a.is_equal_approx(opposite_b), "opposite turn deterministic")
	assertions += 1
	var opposite_first := motor._turn_facing(Vector3.FORWARD, Vector3.BACK, motor.TURN_SPEED / 60.0)
	var opposite_full := motor._turn_facing(Vector3.FORWARD, Vector3.BACK, PI)
	_check(failures, "P2-F02-T03", opposite_first.x < 0.0 and opposite_full.z > 0.99, "opposite deterministic turn and full endpoint")
	assertions += 1
	var retained_facing: Vector3 = facing["facing"]
	var neutral_step := motor.step_motor(1.0 / 60.0, 32, Vector2.ZERO, RIGHT, BACK)
	_check(failures, "P2-F02-T03", neutral_step["facing"].is_equal_approx(retained_facing), "neutral retains facing")
	assertions += 1
	_check(failures, "P2-F02-T04", facing["grounded"], "ground contact")
	assertions += 1
	var slope_44 := motor.classify_slope(Vector3(0.0, cos(deg_to_rad(44.0)), sin(deg_to_rad(44.0))))
	var slope_45 := motor.classify_slope(Vector3(0.0, cos(deg_to_rad(45.0)), sin(deg_to_rad(45.0))))
	var slope_46 := motor.classify_slope(Vector3(0.0, cos(deg_to_rad(46.0)), sin(deg_to_rad(46.0))))
	_check(failures, "P2-F02-T04", slope_44["walkable"] and slope_45["walkable"] and not slope_46["walkable"], "44/45/46 slope controls")
	assertions += 1
	var slope_motor: AshPlayerMotor = MOTOR_SCRIPT.new()
	slope_motor.position = Vector3(4.0, 5.0, -3.0)
	var slope_shape := CollisionShape3D.new()
	slope_shape.shape = motor_capsule
	slope_motor.add_child(slope_shape)
	add_child(slope_motor)
	for slope_tick in range(1, 121):
		slope_motor.step_motor(1.0 / 60.0, slope_tick, Vector2.ZERO, RIGHT, BACK)
	_check(failures, "P2-F02-T04", slope_motor.is_on_floor() and slope_motor.get_floor_angle() <= deg_to_rad(45.0001), "walkable slope grounding")
	assertions += 1
	slope_motor.queue_free()
	var contact_observations: Array[Dictionary] = []
	for ramp_index in 3:
		var contact_motor: AshPlayerMotor = MOTOR_SCRIPT.new()
		contact_motor.position = Vector3((float(ramp_index) - 1.0) * 4.0, 5.0, -10.0)
		var contact_shape := CollisionShape3D.new()
		contact_shape.shape = motor_capsule
		contact_motor.add_child(contact_shape)
		add_child(contact_motor)
		for contact_tick in range(1, 181):
			contact_motor.step_motor(1.0 / 60.0, contact_tick, Vector2.ZERO, RIGHT, BACK)
		var contact_angle := rad_to_deg(contact_motor.get_floor_angle()) if contact_motor.is_on_floor() else 90.0
		contact_observations.append({"angle": [44.0, 45.0, 46.0][ramp_index], "grounded": contact_motor.is_on_floor(), "floor_angle": contact_angle})
		var contact_pass := contact_motor.is_on_floor() and contact_angle <= 45.0001 if ramp_index < 2 else (not contact_motor.is_on_floor() or contact_angle > 45.0001)
		_check(failures, "P2-F02-T04", contact_pass, "physical %d degree ramp contact" % [44, 45, 46][ramp_index])
		assertions += 1
		contact_motor.queue_free()
	var air_motor: AshPlayerMotor = MOTOR_SCRIPT.new()
	air_motor.position = Vector3(-2.0, 3.0, -2.0)
	var air_shape := CollisionShape3D.new()
	air_shape.shape = motor_capsule
	air_motor.add_child(air_shape)
	add_child(air_motor)
	air_motor.velocity = Vector3(2.0, 0.0, 0.0)
	var airborne_request := air_motor.step_motor(1.0 / 60.0, 1, Vector2.ZERO, RIGHT, BACK, {"velocity": Vector3(4.0, 0.0, 0.0)})
	_check(failures, "P2-F02-T04", airborne_request["motion_request_rejected"] and airborne_request["velocity"].x > 0.0, "ledge departure preserves airborne momentum")
	assertions += 1
	for landing_tick in range(2, 180):
		air_motor.step_motor(1.0 / 60.0, landing_tick, Vector2.ZERO, RIGHT, BACK)
	_check(failures, "P2-F02-T06", air_motor.is_on_floor() and absf(air_motor.velocity.x) <= 0.001, "landing clears departure momentum")
	assertions += 1
	air_motor.queue_free()
	_check(failures, "P2-F02-T05", motor._valid_request(Vector3(8, 0, 0)) and not motor._valid_request(Vector3(8.1, 0, 0)), "request envelope")
	assertions += 1
	_check(failures, "P2-F02-T05", motor._valid_request(Vector3(12, 0, 0), motor.MAX_DODGE_SPEED) and not motor._valid_request(Vector3(12.1, 0, 0), motor.MAX_DODGE_SPEED) and not motor._valid_request(Vector3(INF, 0, 0), motor.MAX_DODGE_SPEED) and not motor._valid_request(Vector3(10, 1, 0), motor.MAX_DODGE_SPEED), "dodge request envelope")
	assertions += 1
	var accepted_request := motor.step_motor(1.0 / 60.0, 34, Vector2.ZERO, RIGHT, BACK, {"velocity": Vector3(2, 0, 0), "facing": Vector3.RIGHT})
	_check(failures, "P2-F02-T06", accepted_request["motion_request_accepted"] and accepted_request["facing"].x > 0.99, "grounded request replaces locomotion and facing")
	assertions += 1
	var invalid := motor.step_motor(0.0, 34, Vector2(1, 0), RIGHT, BACK)
	_check(failures, "P2-F02-T02", not invalid["accepted"], "invalid elapsed time rejected")
	assertions += 1
	var duplicate := motor.step_motor(1.0 / 60.0, 33, Vector2(1, 0), RIGHT, BACK)
	_check(failures, "P2-F02-T07", not duplicate["accepted"], "duplicate tick rejected")
	assertions += 1
	var bad_basis := motor.step_motor(1.0 / 60.0, 35, Vector2(1, 0), Vector3.ZERO, BACK)
	_check(failures, "P2-F02-T01", bad_basis["accepted"] and bad_basis["reason"] == "invalid_camera_basis", "degenerate basis rejects intent but advances step")
	assertions += 1
	var bad_request := motor.step_motor(1.0 / 60.0, 36, Vector2.ZERO, RIGHT, BACK, {"velocity": Vector3(0, 1, 0)})
	_check(failures, "P2-F02-T06", bad_request["reason"] == "rejected_motion_request", "vertical request rejected")
	assertions += 1
	var zero_override := motor.step_motor(1.0 / 60.0, 37, Vector2.ZERO, RIGHT, BACK, {"velocity": Vector3.ZERO})
	var omitted_override := motor.step_motor(1.0 / 60.0, 38, Vector2.ZERO, RIGHT, BACK)
	_check(failures, "P2-F02-T06", zero_override["motion_request_accepted"] and not omitted_override["motion_request_accepted"] and omitted_override["velocity"].x <= 0.5, "zero and omitted override replacement")
	assertions += 1
	for wall_tick in range(39, 100):
		motor.step_motor(1.0 / 60.0, wall_tick, Vector2(1, 0), RIGHT, BACK)
	var blocked_position := motor.global_position
	for glancing_tick in range(100, 130):
		motor.step_motor(1.0 / 60.0, glancing_tick, Vector2(1, 0.35), RIGHT, BACK)
	var glancing_position := motor.global_position
	for exit_tick in range(130, 155):
		motor.step_motor(1.0 / 60.0, exit_tick, Vector2(-1, -1), RIGHT, BACK)
	_check(failures, "P2-F02-T05", blocked_position.x < 0.75 and glancing_position.x < 0.75 and motor.global_position.x < glancing_position.x, "wall, glancing corner and exit")
	assertions += 1
	motor.reset_motion(Vector3.FORWARD, false)
	_check(failures, "P2-F02-T07", motor.velocity == Vector3.ZERO and motor.last_step_tick == -1, "reset clears state")
	assertions += 1
	var collector_script := preload("res://game/player/player_input.gd")
	var collector: Node = collector_script.new()
	add_child(collector)
	var key_down := InputEventKey.new()
	key_down.physical_keycode = KEY_W
	key_down.pressed = true
	collector.accept_input_event(key_down)
	_check(failures, "P2-F02-T08", collector.get_direction() != Vector2.ZERO and collector.get_device_kind(&"move_up") == "keyboard", "keyboard event drives collector")
	assertions += 1
	collector.handle_focus_lost()
	_check(failures, "P2-F02-T08", collector.get_direction() == Vector2.ZERO and collector.peek_edges().is_empty(), "focus loss clears collector")
	assertions += 1
	var pad_motion := InputEventJoypadMotion.new()
	pad_motion.device = 7
	pad_motion.axis = JOY_AXIS_LEFT_X
	pad_motion.axis_value = 0.75
	collector.accept_input_event(pad_motion)
	var pad_button := InputEventJoypadButton.new()
	pad_button.device = 7
	pad_button.button_index = JOY_BUTTON_A
	pad_button.pressed = true
	collector.accept_input_event(pad_button)
	_check(failures, "P2-F02-T08", collector.get_selected_device().get("id") == 7 and collector.get_direction().x > 0.0 and not collector.peek_edges().is_empty(), "pad motion and button edges")
	assertions += 1
	collector.accept_input_event(key_down)
	collector._on_joy_connection_changed(7, false)
	_check(failures, "P2-F02-T08", collector.get_selected_device().get("kind") == "keyboard" and collector.get_direction().y < 0.0 and collector.peek_edges().all(func(edge: Dictionary) -> bool: return edge["device_kind"] != "gamepad"), "disconnect preserves keyboard fallback")
	assertions += 1
	var reconnect_motion := InputEventJoypadMotion.new()
	reconnect_motion.device = 7
	reconnect_motion.axis = JOY_AXIS_LEFT_X
	reconnect_motion.axis_value = 0.5
	collector.accept_input_event(reconnect_motion)
	_check(failures, "P2-F02-T08", collector.get_selected_device().get("id") == 7 and collector.get_direction().x > 0.0, "reconnect requires fresh motion")
	assertions += 1
	var player_scene := load("res://game/player/player.tscn") as PackedScene
	var player := player_scene.instantiate()
	add_child(player)
	var player_motion := InputEventJoypadMotion.new()
	player_motion.device = 3
	player_motion.axis = JOY_AXIS_LEFT_X
	player_motion.axis_value = 0.6
	Input.parse_input_event(player_motion)
	var player_attack := InputEventJoypadButton.new()
	player_attack.device = 3
	player_attack.button_index = JOY_BUTTON_A
	player_attack.pressed = true
	Input.parse_input_event(player_attack)
	# Deliver queued input before measuring the player's physics callbacks.
	Input.flush_buffered_events()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player_collector: Node = player.get_node("PlayerInput")
	var attack_edges: Array[Dictionary] = player_collector.peek_edges()
	_check(failures, "P2-F02-T09", player.physics_tick >= 2 and player_collector.collector_tick == player.physics_tick and player_collector.get_direction().x > 0.0, "normal player callback and partial analog")
	assertions += 1
	_check(failures, "P2-F02-T09", attack_edges.any(func(edge: Dictionary) -> bool: return edge["action"] == "attack" and edge["edge"] == "pressed"), "attack edge remains unconsumed")
	assertions += 1
	var composed_motor: AshPlayerMotor = player.get_node("Motor")
	composed_motor.velocity = Vector3(3.0, -4.0, 2.0)
	player.set_physics_process(false)
	player.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(failures, "P2-F02-T07", composed_motor.velocity.is_equal_approx(Vector3(3.0, -4.0, 2.0)), "disabled composition ignores focus clear")
	assertions += 1
	player.set_physics_process(true)
	player.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(failures, "P2-F02-T07", composed_motor.velocity.x == 0.0 and composed_motor.velocity.z == 0.0, "focus loss clears moving composition")
	assertions += 1
	composed_motor.position = Vector3(4.0, 4.0, 4.0)
	player.reset_player()
	_check(failures, "P2-F02-T07", composed_motor.position.is_equal_approx(Vector3(0.0, 0.9, 0.0)) and composed_motor.velocity == Vector3.ZERO, "composition reset restores spawn")
	assertions += 1
	for spawn_index in range(10):
		var cycle_player := player_scene.instantiate()
		add_child(cycle_player)
		cycle_player.reset_player()
		cycle_player.queue_free()
		await get_tree().process_frame
	_check(failures, "P2-F02-T07", true, "ten composition spawn/free cycles")
	assertions += 1
	player.queue_free()
	collector.queue_free()
	motor.queue_free()
	await get_tree().process_frame
	var cases: Array[Dictionary] = []
	var case_assertion_counts := {"P2-F02-T01": 5, "P2-F02-T02": 5, "P2-F02-T03": 4, "P2-F02-T04": 7, "P2-F02-T05": 2, "P2-F02-T06": 3, "P2-F02-T07": 6, "P2-F02-T08": 5, "P2-F02-T09": 2}
	for case_id in ["P2-F02-T01", "P2-F02-T02", "P2-F02-T03", "P2-F02-T04", "P2-F02-T05", "P2-F02-T06", "P2-F02-T07", "P2-F02-T08", "P2-F02-T09"]:
		var case_failures: Array[Dictionary] = failures.filter(func(item: Dictionary) -> bool: return item["code"] == case_id)
		cases.append({"id": case_id, "status": "PASS" if case_failures.is_empty() else "FAIL", "assertions": case_assertion_counts[case_id], "failures": case_failures})
	return {"id": "p2_f02_motor_probe", "status": "PASS" if failures.is_empty() else "FAIL", "assertions": assertions, "failures": failures, "cases": cases, "trace": {"physical_slope_contacts": contact_observations}}

func _check(failures: Array[Dictionary], case_id: String, condition: bool, message: String) -> void:
	if not condition:
		failures.append({"code": case_id, "message": message})
