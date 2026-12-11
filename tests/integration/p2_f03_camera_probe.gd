extends Node

const CAMERA_SCENE := "res://game/camera/combat_camera.tscn"
const DT := 1.0 / 60.0

func run_fixture(_seed: int) -> Dictionary:
	var failures: Array[Dictionary] = []
	var assertions := 0
	var camera: Node = load(CAMERA_SCENE).instantiate()
	var player := Node3D.new()
	var subject := Node3D.new()
	add_child(player)
	add_child(subject)
	add_child(camera)
	camera.set_physics_process(false)
	player.position = Vector3(0.0, 0.9, 0.0)
	subject.position = Vector3(4.0, 3.5, -2.0)
	await get_tree().physics_frame

	camera.bind_anchors(player)
	var base: Dictionary = camera.get_camera_snapshot()
	_check(failures, "P2-F03-T01", camera.camera.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(float(base["ortho_size"]), GameSettings.camera_zoom()), "orthographic reset pose")
	assertions += 1
	_check(failures, "P2-F03-T01", is_equal_approx(float(base["yaw_deg"]), 45.0) and is_equal_approx(float(base["pitch_deg"]), 52.0) and is_equal_approx(float(base["requested_boom"]), 26.1), "accepted basis and boom")
	assertions += 1

	camera.bind_anchors(player, subject)
	var framed: Dictionary = camera.get_camera_snapshot()
	var focus := framed["focus"] as Vector3
	_check(failures, "P2-F03-T02", is_equal_approx(focus.x, 1.6) and is_equal_approx(focus.z, -0.8) and is_equal_approx(focus.y, 2.425), "60/40 focus and subject height")
	assertions += 1
	camera.clear_subject()
	for settle in 30:
		camera.step_camera(DT)
	_check(failures, "P2-F03-T02", absf((camera.get_camera_snapshot()["focus"] as Vector3).y - 1.2) <= 0.03, "player-only fallback y=%.4f" % (camera.get_camera_snapshot()["focus"] as Vector3).y)
	assertions += 1

	camera.bind_anchors(player)
	var previous: Dictionary = camera.get_camera_snapshot()
	var basis_before: Basis = camera.camera.global_basis
	player.position = Vector3(8.0, 0.9, -4.0)
	var largest_step := 0.0
	for tick in 8:
		var current: Dictionary = camera.step_camera(DT)
		largest_step = maxf(largest_step, (current["position"] as Vector3).distance_to(previous["position"] as Vector3))
		previous = current
	_check(failures, "P2-F03-T03", largest_step <= 0.250001, "ordinary motion step bound")
	assertions += 1
	_check(failures, "P2-F03-T03", is_equal_approx(float(previous["yaw_deg"]), 45.0), "fixed yaw")
	assertions += 1
	var basis_after: Basis = camera.camera.global_basis
	_check(failures, "P2-F03-T03", basis_before.x.distance_to(basis_after.x) <= 0.000001 and basis_before.y.distance_to(basis_after.y) <= 0.000001 and basis_before.z.distance_to(basis_after.z) <= 0.000001, "actual camera basis remains fixed")
	assertions += 1
	var viewport_sample: Dictionary = camera.get_viewport_observation(player.global_position)
	_check(failures, "P2-F03-T02", viewport_sample.has("normalized") and viewport_sample.has("on_screen") and (viewport_sample["normalized"] as Vector2).is_finite(), "viewport projection observation")
	assertions += 1

	player.position = Vector3.ZERO
	camera.bind_anchors(player)
	for settle in 120:
		camera.step_camera(DT)
	var clear: Dictionary = camera.get_camera_snapshot()
	var direction := ((clear["position"] as Vector3) - (clear["focus"] as Vector3)).normalized()
	var world_blocker := _box(1, Vector3(2.0, 2.0, 2.0), (clear["focus"] as Vector3) + direction * 18.0)
	var non_world := _box(2, Vector3(2.0, 2.0, 2.0), (clear["focus"] as Vector3) + direction * 10.0)
	await get_tree().physics_frame
	var blocked: Dictionary = camera.step_camera(DT)
	_check(failures, "P2-F03-T04", bool(blocked["occlusion_hit"]) and float(blocked["actual_boom"]) >= 5.0 and float(blocked["actual_boom"]) < 26.1, "world-only boom shortening")
	assertions += 1
	_check(failures, "P2-F03-T04", float(blocked["clearance"]) >= 0.349 and float(blocked["clearance"]) <= 0.351, "supported clearance buffer")
	assertions += 1
	var moving_clearance_ok := true
	for tick in 5:
		player.position = Vector3(float(tick + 1) * 0.05, 0.9, 0.0)
		await get_tree().physics_frame
		var moving_blocked: Dictionary = camera.step_camera(DT)
		moving_clearance_ok = moving_clearance_ok and bool(moving_blocked["occlusion_hit"]) and absf(float(moving_blocked["clearance"]) - 0.35) <= 0.0001
	_check(failures, "P2-F03-T04", moving_clearance_ok, "moving focus obstruction keeps clearance")
	assertions += 1
	var shortened_position := camera.get_camera_snapshot()["position"] as Vector3
	camera.reset_pose()
	var reset_shortened: Dictionary = camera.get_camera_snapshot()
	_check(failures, "P2-F03-T04", (reset_shortened["position"] as Vector3).distance_to(shortened_position) <= 0.000001 and is_equal_approx(float(reset_shortened["actual_boom"]), float(blocked["actual_boom"])), "reset preserves shortened verified display")
	assertions += 1
	non_world.queue_free()
	world_blocker.queue_free()
	await get_tree().physics_frame
	camera.bind_anchors(player)
	var non_world_clear: Dictionary = camera.get_camera_snapshot()
	var non_world_direction := ((non_world_clear["position"] as Vector3) - (non_world_clear["focus"] as Vector3)).normalized()
	var non_world_only := _box(2, Vector3(2.0, 2.0, 2.0), (non_world_clear["focus"] as Vector3) + non_world_direction * 10.0)
	await get_tree().physics_frame
	var ignored: Dictionary = camera.step_camera(DT)
	_check(failures, "P2-F03-T04", not bool(ignored["occlusion_hit"]) and float(ignored["actual_boom"]) <= 26.1001, "non-world blocker ignored")
	assertions += 1
	non_world_only.queue_free()
	player.position = Vector3.ZERO
	camera.bind_anchors(player)
	await get_tree().physics_frame
	var accepted_before_invalid: Dictionary = camera.step_camera(DT)
	var invalid_position := accepted_before_invalid["position"] as Vector3
	var invalid_focus := accepted_before_invalid["focus"] as Vector3
	var invalid_direction := ((accepted_before_invalid["position"] as Vector3) - (accepted_before_invalid["focus"] as Vector3)).normalized()
	var invalid_blocker := _box(1, Vector3(4.0, 4.0, 4.0), (accepted_before_invalid["focus"] as Vector3) + invalid_direction * 5.0)
	var requested_changed := false
	var invalid_position_step := 0.0
	for tick in 5:
		player.position = Vector3(float(tick + 1) * 0.05, 0.9, 0.0)
		await get_tree().physics_frame
		var invalid_sample: Dictionary = camera.step_camera(DT)
		invalid_position_step = maxf(invalid_position_step, (invalid_sample["position"] as Vector3).distance_to(invalid_position))
		requested_changed = requested_changed or (invalid_sample["requested_focus"] as Vector3).distance_to(invalid_focus) > 0.001
	_check(failures, "P2-F03-T04", invalid_position_step <= 0.000001 and requested_changed, "unsupported ticks retain accepted pose while requested focus advances")
	assertions += 1
	invalid_blocker.queue_free()
	await get_tree().physics_frame
	var restored: Dictionary = camera.step_camera(DT)
	_check(failures, "P2-F03-T04", (restored["position"] as Vector3).distance_to(invalid_position) <= 0.250001, "unsupported re-entry remains ordinary-step bounded")
	assertions += 1

	for distance in [5.34, 5.3498, 5.35, 5.36]:
		camera.bind_anchors(player)
		for settle in 120:
			camera.step_camera(DT)
		await get_tree().physics_frame
		camera.step_camera(DT)
		var reset: Dictionary = camera.get_camera_snapshot()
		var valid_position := reset["position"] as Vector3
		var ray_direction := ((reset["position"] as Vector3) - (reset["focus"] as Vector3)).normalized()
		var blocker := _box(1, Vector3(0.001, 0.001, 0.001), (reset["focus"] as Vector3) + ray_direction * (distance + 0.00063))
		await get_tree().physics_frame
		var boundary: Dictionary = camera.step_camera(DT)
		if distance < 5.35:
			_check(failures, "P2-F03-T05", not bool(boundary["pose_valid"]) and (boundary["position"] as Vector3).distance_to(valid_position) <= 0.000001, "unsupported %.2f retains last valid pose" % distance)
		else:
			var expected_boom := maxf(5.0, distance - 0.35)
			_check(failures, "P2-F03-T05", bool(boundary["pose_valid"]) and absf(float(boundary["actual_boom"]) - expected_boom) <= 0.0001 and absf(float(boundary["clearance"]) - 0.35) <= 0.0001, "supported %.2f exact boom/clearance actual=%.5f clear=%.5f hit=%.5f" % [distance, float(boundary["actual_boom"]), float(boundary["clearance"]), float(boundary["first_hit_distance"])])
		assertions += 1
		blocker.queue_free()
		await get_tree().physics_frame

	for layout in [Vector3(-6.0, 0.9, 3.0), Vector3(7.0, 0.9, 5.0), Vector3(0.0, 3.5, 2.0), Vector3.ZERO]:
		player.position = layout
		camera.reset_pose()
		var sample: Dictionary = camera.step_camera(DT)
		_check(failures, "P2-F03-T06", _finite(sample["position"]) and _finite(sample["focus"]), "reference layout finite")
		assertions += 1

	player.position = Vector3.ZERO
	camera.bind_anchors(player)
	for settle in 120:
		camera.step_camera(DT)
	var first: Array[Vector3] = []
	for tick in 12:
		player.position = Vector3(float(tick) * 0.1, 0.9, float(tick) * -0.05)
		first.append(camera.step_camera(DT)["position"] as Vector3)
	player.position = Vector3.ZERO
	camera.bind_anchors(player)
	for settle in 120:
		camera.step_camera(DT)
	var second: Array[Vector3] = []
	for tick in 12:
		player.position = Vector3(float(tick) * 0.1, 0.9, float(tick) * -0.05)
		second.append(camera.step_camera(DT)["position"] as Vector3)
	var same := true
	for index in first.size():
		if first[index].distance_to(second[index]) > 0.01: same = false
	_check(failures, "P2-F03-T07", same, "repeatable 60 Hz trace")
	assertions += 1

	_check(failures, "P2-F03-T09", ResourceLoader.exists(CAMERA_SCENE) and ResourceLoader.exists("res://tests/integration/p2_f03_camera_probe.gd"), "production/test resources present")
	assertions += 1
	camera.queue_free()
	player.queue_free()
	subject.queue_free()
	return {"id": "p2_f03_camera_probe", "status": "PASS" if failures.is_empty() else "FAIL", "assertions": assertions, "failures": failures}

func _box(layer: int, size: Vector3, position: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.position = position
	var shape := CollisionShape3D.new()
	var resource := BoxShape3D.new()
	resource.size = size
	shape.shape = resource
	body.add_child(shape)
	add_child(body)
	return body

func _finite(value: Variant) -> bool:
	return value is Vector3 and (value as Vector3).is_finite()

func _check(failures: Array[Dictionary], case_id: String, condition: bool, message: String) -> void:
	if not condition:
		failures.append({"case_id": case_id, "message": message})
