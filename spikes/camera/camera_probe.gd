extends SceneTree

const SPIKE_SCENE := preload("res://spikes/camera/camera_spike.tscn")
const STEP := 1.0 / 60.0
const SETTLE_STEPS := 60
const REST_STEPS := 120
const MOTION_STEPS := 240
const OCCLUSION_OFF := "OFF"
const OCCLUSION_BOOM := "BOOM_SHORTEN"
const MOTION_SCENARIO := "CAM-S06-MOTION"
const OCCLUSION_SCENARIO := "CAM-S05-OCCLUSION"
const EXPECTED_CASES := 56

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var spike = SPIKE_SCENE.instantiate()
	root.add_child(spike)
	await process_frame
	await physics_frame
	spike.set_probe_mode(true)
	spike.set_motion_paused(true)

	var case_count := 0
	for scenario_id in spike.get_scenario_ids():
		var expected_world_key := ""
		for variant in spike.get_base_variants():
			var result_a: Dictionary = await _run_case(spike, String(scenario_id), variant)
			var result_b: Dictionary = await _run_case(spike, String(scenario_id), variant)
			case_count += 1
			_validate_case(result_a, result_b)
			if expected_world_key.is_empty():
				expected_world_key = String(result_a["world_key"])
			elif String(result_a["world_key"]) != expected_world_key:
				_fail("world-state mismatch across camera variants for %s" % scenario_id)
			print("AR_P1_F01_CAMERA_METRIC %s" % JSON.stringify(result_a))

			if scenario_id == OCCLUSION_SCENARIO:
				var boom_variant: Dictionary = variant.duplicate(true)
				boom_variant["occlusion_mode"] = OCCLUSION_BOOM
				var boom_a: Dictionary = await _run_case(spike, String(scenario_id), boom_variant)
				var boom_b: Dictionary = await _run_case(spike, String(scenario_id), boom_variant)
				case_count += 1
				_validate_case(boom_a, boom_b)
				if String(boom_a["world_key"]) != expected_world_key:
					_fail("occlusion mode changed world state for %s" % scenario_id)
				if not bool(boom_a["occlusion_hit"]):
					_fail("boom-shortening variant did not observe occluder")
				if float(boom_a["min_camera_distance"]) < 5.0 - 0.001 or float(boom_a["max_camera_distance"]) > 26.1 + 0.001:
					_fail("boom-shortening camera distance escaped bounds")
				if float(boom_a["min_occlusion_margin"]) < 0.349:
					_fail("boom-shortening camera crossed occlusion buffer")
				print("AR_P1_F01_CAMERA_METRIC %s" % JSON.stringify(boom_a))

	_validate_yaw_extremes(spike)

	spike.queue_free()
	await process_frame
	if case_count != EXPECTED_CASES:
		_fail("unexpected case count: %d != %d" % [case_count, EXPECTED_CASES])
	if _failures.is_empty():
		print("AR_P1_F01_AUTOMATED_SUMMARY PASS cases=%d" % case_count)
		quit(0)
	else:
		for failure in _failures:
			push_error("P1-F01 probe: %s" % failure)
		print("AR_P1_F01_AUTOMATED_SUMMARY FAIL cases=%d failures=%d" % [case_count, _failures.size()])
		quit(1)


func _validate_yaw_extremes(spike) -> void:
	var failures_before := _failures.size()
	spike.set_variant("ORTHO", "LIMITED", "DYNAMIC", OCCLUSION_OFF)
	spike.set_scenario("CAM-S01-CENTER")
	spike.set_motion_paused(true)

	# CAM-S01 settles naturally at the positive clamp. Drive all the way to the
	# negative clamp first so rate limiting is exercised across the full range.
	spike.set_probe_yaw_request_deg(-999.0)
	var previous: Dictionary = spike.get_camera_snapshot()
	for _step in range(60):
		spike.step_simulation(STEP)
		var current: Dictionary = spike.get_camera_snapshot()
		var yaw_step: float = abs(float(current["yaw_offset_deg"]) - float(previous["yaw_offset_deg"]))
		if yaw_step > 0.51 + 0.000001:
			_fail("negative yaw override exceeded rate guardrail: %s" % yaw_step)
		previous = current
	var negative_yaw := float(spike.get_camera_snapshot()["yaw_offset_deg"])
	if abs(negative_yaw + 12.0) > 0.001:
		_fail("negative yaw override did not clamp at -12 deg: %s" % negative_yaw)

	# Reverse across the full range to prove the positive clamp and the same
	# per-step rate guardrail in the opposite direction.
	spike.set_probe_yaw_request_deg(999.0)
	previous = spike.get_camera_snapshot()
	for _step in range(60):
		spike.step_simulation(STEP)
		var current: Dictionary = spike.get_camera_snapshot()
		var yaw_step: float = abs(float(current["yaw_offset_deg"]) - float(previous["yaw_offset_deg"]))
		if yaw_step > 0.51 + 0.000001:
			_fail("positive yaw override exceeded rate guardrail: %s" % yaw_step)
		previous = current
	var positive_yaw := float(spike.get_camera_snapshot()["yaw_offset_deg"])
	if abs(positive_yaw - 12.0) > 0.001:
		_fail("positive yaw override did not clamp at +12 deg: %s" % positive_yaw)

	spike.clear_probe_yaw_request()
	if _failures.size() == failures_before:
		print("AR_P1_F01_YAW_EXTREMES PASS negative=%0.2f positive=%0.2f" % [negative_yaw, positive_yaw])


func _run_case(spike, scenario_id: String, variant: Dictionary) -> Dictionary:
	spike.set_variant(
		String(variant["projection"]),
		String(variant["yaw_mode"]),
		String(variant["framing_mode"]),
		String(variant.get("occlusion_mode", OCCLUSION_OFF))
	)
	spike.set_scenario(scenario_id)
	spike.set_motion_paused(true)
	await physics_frame
	for _step in range(SETTLE_STEPS):
		spike.step_simulation(STEP)

	var world_key: String = spike.get_world_state_key()
	var previous: Dictionary = spike.get_camera_snapshot()
	var max_position_delta := 0.0
	var max_angular_delta_deg := 0.0
	var max_yaw_step_deg := 0.0
	var max_abs_yaw_offset_deg := 0.0
	var player_on := 0
	var subject_on := 0
	var player_safe := 0
	var subject_safe := 0
	var behind_count := 0
	var invalid_numeric_samples := 0
	var min_player_x := 1e20
	var max_player_x := -1e20
	var min_player_y := 1e20
	var max_player_y := -1e20
	var min_subject_x := 1e20
	var max_subject_x := -1e20
	var min_subject_y := 1e20
	var max_subject_y := -1e20
	var min_camera_distance := 1e20
	var max_camera_distance := -1e20
	var min_occlusion_margin := 1e20
	var observed_occlusion := false

	var steps := MOTION_STEPS if scenario_id == MOTION_SCENARIO else REST_STEPS
	spike.set_motion_paused(scenario_id != MOTION_SCENARIO)
	for _index in range(steps):
		spike.step_simulation(STEP)
		var sample: Dictionary = spike.get_metric_sample()
		var camera: Dictionary = sample["camera"]
		if not _sample_is_finite(sample):
			invalid_numeric_samples += 1
		var position_delta := _distance3(previous["position"], camera["position"])
		var angular_delta := _rotation_delta_deg(previous["rotation_deg"], camera["rotation_deg"])
		var yaw_step: float = abs(float(camera["yaw_offset_deg"]) - float(previous["yaw_offset_deg"]))
		max_position_delta = max(max_position_delta, position_delta)
		max_angular_delta_deg = max(max_angular_delta_deg, angular_delta)
		max_yaw_step_deg = max(max_yaw_step_deg, yaw_step)
		max_abs_yaw_offset_deg = max(max_abs_yaw_offset_deg, abs(float(camera["yaw_offset_deg"])))
		min_camera_distance = min(min_camera_distance, float(camera["camera_distance"]))
		max_camera_distance = max(max_camera_distance, float(camera["camera_distance"]))
		if bool(camera["occlusion_hit"]):
			observed_occlusion = true
			min_occlusion_margin = min(
				min_occlusion_margin,
				float(camera["occlusion_hit_distance"]) - float(camera["camera_distance"])
			)
		var player: Dictionary = sample["player"]
		var subject: Dictionary = sample["subject"]
		player_on += 1 if bool(player["on_screen"]) else 0
		subject_on += 1 if bool(subject["on_screen"]) else 0
		player_safe += 1 if bool(player["safe"]) else 0
		subject_safe += 1 if bool(subject["safe"]) else 0
		behind_count += 1 if bool(player["behind"]) or bool(subject["behind"]) else 0
		min_player_x = min(min_player_x, float(player["x"]))
		max_player_x = max(max_player_x, float(player["x"]))
		min_player_y = min(min_player_y, float(player["y"]))
		max_player_y = max(max_player_y, float(player["y"]))
		min_subject_x = min(min_subject_x, float(subject["x"]))
		max_subject_x = max(max_subject_x, float(subject["x"]))
		min_subject_y = min(min_subject_y, float(subject["y"]))
		max_subject_y = max(max_subject_y, float(subject["y"]))
		previous = camera

	if not observed_occlusion:
		min_occlusion_margin = 0.0

	var result := {
		"scenario": scenario_id,
		"variant": spike.get_variant_id(),
		"camera_parameters": spike.get_camera_parameters(),
		"world_key": world_key,
		"world_state_hash": hash(world_key),
		"samples": steps,
		"player_on_screen_ratio": _ratio(player_on, steps),
		"subject_on_screen_ratio": _ratio(subject_on, steps),
		"player_safe_ratio": _ratio(player_safe, steps),
		"subject_safe_ratio": _ratio(subject_safe, steps),
		"behind_samples": behind_count,
		"invalid_numeric_samples": invalid_numeric_samples,
		"player_bounds": _bounds(min_player_x, max_player_x, min_player_y, max_player_y),
		"subject_bounds": _bounds(min_subject_x, max_subject_x, min_subject_y, max_subject_y),
		"max_position_delta": _round6(max_position_delta),
		"max_angular_delta_deg": _round6(max_angular_delta_deg),
		"max_yaw_step_deg": _round6(max_yaw_step_deg),
		"max_abs_yaw_offset_deg": _round6(max_abs_yaw_offset_deg),
		"min_camera_distance": _round6(min_camera_distance),
		"max_camera_distance": _round6(max_camera_distance),
		"occlusion_hit": observed_occlusion,
		"min_occlusion_margin": _round6(min_occlusion_margin),
	}
	var canonical := JSON.stringify(result)
	result["metric_hash"] = hash(canonical)
	result["metric_key"] = canonical
	return result


func _validate_case(first: Dictionary, second: Dictionary) -> void:
	if String(first["metric_key"]) != String(second["metric_key"]):
		_fail("non-deterministic metric for %s %s" % [first["scenario"], first["variant"]])
	if int(first["invalid_numeric_samples"]) > 0:
		_fail("non-finite metric for %s %s" % [first["scenario"], first["variant"]])
	if int(first["behind_samples"]) > 0:
		_fail("required anchor behind camera for %s %s" % [first["scenario"], first["variant"]])
	if String(first["scenario"]) != MOTION_SCENARIO:
		if float(first["max_position_delta"]) > 0.0001 + 0.000001:
			_fail("rest position jitter exceeded for %s %s: %s" % [first["scenario"], first["variant"], first["max_position_delta"]])
		if float(first["max_angular_delta_deg"]) > 0.01 + 0.000001:
			_fail("rest angular jitter exceeded for %s %s: %s" % [first["scenario"], first["variant"], first["max_angular_delta_deg"]])
	else:
		if float(first["max_position_delta"]) > 0.25 + 0.000001:
			_fail("motion camera step exceeded for %s: %s" % [first["variant"], first["max_position_delta"]])
	if "/LIMITED/" in String(first["variant"]):
		if float(first["max_abs_yaw_offset_deg"]) > 12.1:
			_fail("limited yaw clamp exceeded for %s: %s" % [first["variant"], first["max_abs_yaw_offset_deg"]])
		if float(first["max_yaw_step_deg"]) > 0.51 + 0.000001:
			_fail("limited yaw rate exceeded for %s: %s" % [first["variant"], first["max_yaw_step_deg"]])


func _sample_is_finite(sample: Dictionary) -> bool:
	var camera: Dictionary = sample["camera"]
	var player: Dictionary = sample["player"]
	var subject: Dictionary = sample["subject"]
	for value in camera["position"]:
		if not is_finite(float(value)):
			return false
	for value in camera["rotation_deg"]:
		if not is_finite(float(value)):
			return false
	for value in camera["focus"]:
		if not is_finite(float(value)):
			return false
	for value in [
		camera["yaw_offset_deg"], camera["camera_distance"], camera["occlusion_hit_distance"],
		player["x"], player["y"], subject["x"], subject["y"],
	]:
		if not is_finite(float(value)):
			return false
	return true


func _fail(message: String) -> void:
	_failures.append(message)


func _distance3(a: Array, b: Array) -> float:
	var va := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var vb := Vector3(float(b[0]), float(b[1]), float(b[2]))
	return va.distance_to(vb)


func _rotation_delta_deg(a: Array, b: Array) -> float:
	var delta := Vector3(float(b[0]) - float(a[0]), float(b[1]) - float(a[1]), float(b[2]) - float(a[2]))
	return max(abs(delta.x), abs(delta.y), abs(delta.z))


func _ratio(count: int, total: int) -> float:
	return _round6(float(count) / float(total)) if total > 0 else 0.0


func _bounds(min_x: float, max_x: float, min_y: float, max_y: float) -> Dictionary:
	return {"min_x": _round6(min_x), "max_x": _round6(max_x), "min_y": _round6(min_y), "max_y": _round6(max_y)}


func _round6(value: float) -> float:
	return snappedf(value, 0.000001)
