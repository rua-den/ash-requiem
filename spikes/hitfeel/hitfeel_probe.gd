extends SceneTree

const SPIKE_SCENE := preload("res://spikes/hitfeel/hitfeel_spike.tscn")
const STEP := 1.0 / 60.0
const EXPECTED_CASES := 8

var _failures: Array[String] = []
var _result_summary: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var spike = SPIKE_SCENE.instantiate()
	root.add_child(spike)
	await process_frame
	await physics_frame
	spike.set_probe_mode(true)

	await _case_t01_contract(spike)
	await _case_t02_phase_timing(spike)
	await _case_t03_repeat_100(spike)
	await _case_t04_receiver_identity(spike)
	await _case_t05_high_speed(spike)
	await _case_t06_hit_whiff(spike)
	await _case_t07_displacement_reset(spike)
	await _case_t08_presentation_clock(spike)

	var render_cap: int = _render_cap_tag()
	var canonical: String = JSON.stringify(_result_summary)
	var result_hash: int = hash(canonical)
	print("AR_P1_F03_RENDER_RESULT %s" % JSON.stringify({
		"render_cap": render_cap,
		"result_hash": result_hash,
		"result_key": canonical,
	}))

	spike.queue_free()
	await process_frame

	if _failures.is_empty():
		print("AR_P1_F03_PROBE_SUMMARY PASS cases=%d" % EXPECTED_CASES)
		quit(0)
		return

	for failure in _failures:
		push_error("P1-F03 probe: %s" % failure)
	print("AR_P1_F03_PROBE_SUMMARY FAIL cases=%d failures=%d" % [EXPECTED_CASES, _failures.size()])
	quit(1)


func _case_t01_contract(spike) -> void:
	var before: int = _failures.size()
	var contract: Dictionary = spike.get_contract_snapshot()
	_expect(_near(float(contract["startup_seconds"]), 0.100), "T01 startup contract mismatch")
	_expect(_near(float(contract["active_seconds"]), 0.100), "T01 active contract mismatch")
	_expect(_near(float(contract["recovery_seconds"]), 0.200), "T01 recovery contract mismatch")
	_expect(_near(float(contract["attack_displacement"]), 0.90), "T01 displacement mismatch")
	_expect(_near(float(contract["sweep_radius"]), 0.55), "T01 sweep radius mismatch")
	_expect(_near(float(contract["max_sweep_spacing"]), 0.25), "T01 sweep spacing mismatch")
	_expect(int(contract["max_sweep_points"]) == 17, "T01 sweep-point cap mismatch")
	_expect(int(contract["max_query_results"]) == 16, "T01 query-result cap mismatch")
	_expect(int(contract["hurtbox_mask"]) == 16, "T01 enemy_hurtbox mask mismatch")
	_expect(String(ProjectSettings.get_setting("layer_names/3d_physics/layer_5", "")) == "enemy_hurtbox", "T01 project collision layer 5 is not enemy_hurtbox")
	_expect(InputMap.has_action("attack"), "T01 project attack action is missing")
	_expect(_near(float(contract["hitstop_seconds"]), 0.050), "T01 hitstop mismatch")
	_expect(_near(float(contract["camera_impulse_seconds"]), 0.120), "T01 camera impulse duration mismatch")
	_expect(_near(float(contract["camera_impulse_amplitude"]), 0.18), "T01 camera impulse amplitude mismatch")
	_expect(_near(float(contract["target_reaction_seconds"]), 0.120), "T01 target reaction duration mismatch")
	_expect(_near(float(contract["target_reaction_distance"]), 0.40), "T01 target reaction distance mismatch")
	_expect(_near(float(contract["engine_time_scale"]), 1.0), "T01 global time scale must remain 1")
	_expect(spike.get_scenario_ids().size() == 7, "T01 scenario count mismatch")
	_result_summary["contract"] = contract
	_finish_case("P1-F03-T01", before)


func _case_t02_phase_timing(spike) -> void:
	var before: int = _failures.size()
	spike.set_scenario("HIT-S01-CENTER")
	spike.set_presentation_enabled(false)
	await physics_frame
	_expect(spike.start_attack(), "T02 attack did not start")
	_expect(not spike.start_attack(), "T02 attack re-entered while STARTUP was active")

	var counts := {
		"STARTUP": 0,
		"ACTIVE": 0,
		"RECOVERY": 0,
	}
	for _step in range(24):
		var phase: String = spike.get_phase()
		if counts.has(phase):
			counts[phase] = int(counts[phase]) + 1
		else:
			_fail("T02 unexpected phase before step: %s" % phase)
		spike.step_simulation(STEP)

	_expect(int(counts["STARTUP"]) == 6, "T02 startup steps != 6: %s" % counts)
	_expect(int(counts["ACTIVE"]) == 6, "T02 active steps != 6: %s" % counts)
	_expect(int(counts["RECOVERY"]) == 12, "T02 recovery steps != 12: %s" % counts)
	_expect(spike.is_idle(), "T02 attack did not terminate in IDLE after 24 simulation steps")
	var snapshot: Dictionary = spike.get_snapshot()
	_expect(_near(float(snapshot["action_time"]), 0.4), "T02 terminal action time != 0.4")
	_result_summary["phase_counts"] = counts
	_finish_case("P1-F03-T02", before)


func _case_t03_repeat_100(spike) -> void:
	var before: int = _failures.size()
	spike.set_scenario("HIT-S07-REPEAT")
	spike.set_presentation_enabled(false)
	await physics_frame

	for attack_index in range(100):
		spike.prepare_repeat()
		await physics_frame
		var before_start: Dictionary = spike.get_snapshot()
		var before_registry: Array = before_start["registry"]
		if attack_index > 0:
			_expect(before_registry == ["primary"], "T03 prepare_repeat cleared prior instance registry before new attack")
		_expect(spike.start_attack(), "T03 attack start rejected during 100-hit soak")
		var after_start: Dictionary = spike.get_snapshot()
		var after_registry: Array = after_start["registry"]
		_expect(after_registry.is_empty(), "T03 new attack instance did not clear receiver registry")
		var steps: int = 0
		while not spike.is_idle() and steps < 64:
			spike.step_simulation(STEP)
			steps += 1
		_expect(spike.is_idle(), "T03 attack failed to complete during 100-hit soak")
		_expect(steps > 0, "T03 attack used zero simulation steps")

	var events: Array[Dictionary] = spike.get_hit_events()
	var unique_instances: Dictionary = {}
	var per_instance_receiver: Dictionary = {}
	for event_record in events:
		var attack_id: int = int(event_record["attack_instance_id"])
		var receiver_id: String = String(event_record["receiver_id"])
		unique_instances[attack_id] = true
		var pair_key := "%d:%s" % [attack_id, receiver_id]
		per_instance_receiver[pair_key] = int(per_instance_receiver.get(pair_key, 0)) + 1

	_expect(events.size() == 100, "T03 expected 100 hit events, got %d" % events.size())
	_expect(unique_instances.size() == 100, "T03 expected 100 unique attack IDs, got %d" % unique_instances.size())
	for pair_key_value in per_instance_receiver.keys():
		var pair_key := String(pair_key_value)
		_expect(int(per_instance_receiver[pair_key]) == 1, "T03 duplicate receiver hit within attack instance: %s" % pair_key)
	var primary: Dictionary = spike.get_receiver_snapshot("primary")
	_expect(int(primary["logical_hits"]) == 100, "T03 primary logical hit count != 100")
	_result_summary["repeat_100"] = {
		"events": events.size(),
		"unique_instances": unique_instances.size(),
		"primary_hits": int(primary["logical_hits"]),
	}
	_finish_case("P1-F03-T03", before)


func _case_t04_receiver_identity(spike) -> void:
	var before: int = _failures.size()

	spike.set_scenario("HIT-S04-DUAL-HURTBOX")
	spike.set_presentation_enabled(false)
	await physics_frame
	_run_attack_to_idle(spike, 64)
	var dual_events: Array[Dictionary] = spike.get_hit_events()
	var dual_primary: Dictionary = spike.get_receiver_snapshot("primary")
	var dual_snapshot: Dictionary = spike.get_snapshot()
	_expect(dual_events.size() == 1, "T04 dual-hurtbox receiver should get one logical hit")
	_expect(int(dual_primary["logical_hits"]) == 1, "T04 dual-hurtbox primary hit count != 1")
	_expect(int(dual_snapshot["max_distinct_collider_count"]) >= 2, "T04 dual-hurtbox query did not observe two distinct colliders")

	spike.set_scenario("HIT-S05-TWO-RECEIVERS")
	spike.set_presentation_enabled(false)
	await physics_frame
	_run_attack_to_idle(spike, 64)
	var two_events: Array[Dictionary] = spike.get_hit_events()
	var primary: Dictionary = spike.get_receiver_snapshot("primary")
	var secondary: Dictionary = spike.get_receiver_snapshot("secondary")
	_expect(two_events.size() == 2, "T04 two-receiver swing should emit two logical hits, got %d" % two_events.size())
	_expect(int(primary["logical_hits"]) == 1, "T04 primary did not receive exactly one hit")
	_expect(int(secondary["logical_hits"]) == 1, "T04 secondary did not receive exactly one hit")
	_result_summary["receiver_identity"] = {
		"dual_events": dual_events.size(),
		"dual_raw_candidates": int(dual_snapshot["max_raw_candidate_count"]),
		"dual_distinct_colliders": int(dual_snapshot["max_distinct_collider_count"]),
		"two_receiver_events": two_events.size(),
	}
	_finish_case("P1-F03-T04", before)


func _case_t05_high_speed(spike) -> void:
	var before: int = _failures.size()
	spike.set_scenario("HIT-S03-HIGH-SPEED")
	spike.set_presentation_enabled(false)
	await physics_frame

	var from_point := Vector3(-2.0, 1.0, 0.0)
	var to_point := Vector3(2.0, 1.0, 0.0)
	var endpoint_ids: Array[String] = spike.probe_query_receivers(from_point, to_point, false)
	var swept_ids: Array[String] = spike.probe_query_receivers(from_point, to_point, true)
	_expect(endpoint_ids.is_empty(), "T05 endpoint-only negative control unexpectedly hit: %s" % str(endpoint_ids))
	_expect(swept_ids == ["primary"], "T05 swept query did not catch exactly primary: %s" % str(swept_ids))
	_expect(spike.probe_apply_swept_attack(from_point, to_point), "T05 probe sweep attack could not start")
	var events: Array[Dictionary] = spike.get_hit_events()
	var snapshot: Dictionary = spike.get_snapshot()
	var primary: Dictionary = spike.get_receiver_snapshot("primary")
	_expect(events.size() == 1, "T05 high-speed swept attack should emit exactly one hit")
	_expect(int(primary["logical_hits"]) == 1, "T05 high-speed swept attack should damage primary once")
	_expect(int(snapshot["accepted_hit_count"]) == 1, "T05 high-speed registry accepted count != 1")
	_expect(int(snapshot["last_sweep_sample_count"]) == 17, "T05 4m sweep should use exactly 17 sample points")
	_expect(not bool(snapshot["sweep_overflow_detected"]), "T05 exact 4m sweep incorrectly overflowed locked sample bound")
	_result_summary["high_speed"] = {
		"endpoint_ids": endpoint_ids,
		"swept_ids": swept_ids,
		"logical_events": events.size(),
		"sample_points": int(snapshot["last_sweep_sample_count"]),
	}
	_finish_case("P1-F03-T05", before)


func _case_t06_hit_whiff(spike) -> void:
	var before: int = _failures.size()

	spike.set_scenario("HIT-S01-CENTER")
	spike.set_presentation_enabled(true)
	await physics_frame
	_run_attack_to_idle(spike, 64)
	var hit_events: Array[Dictionary] = spike.get_hit_events()
	var hit_snapshot: Dictionary = spike.get_snapshot()
	_expect(hit_events.size() == 1, "T06 normal contact should create one hit")
	_expect(String(hit_snapshot["last_attack_outcome"]) == "HIT", "T06 normal contact outcome != HIT")
	_expect(int(hit_snapshot["hitstop_started_count"]) == 1, "T06 hit did not start exactly one hitstop")
	_expect(int(hit_snapshot["camera_impulse_started_count"]) == 1, "T06 hit did not start exactly one camera impulse")
	var hit_primary: Dictionary = spike.get_receiver_snapshot("primary")
	_expect(float(hit_primary["max_reaction_offset"]) >= 0.399, "T06 target reaction never reached ~0.40m peak")
	_expect(float(hit_primary["max_reaction_offset"]) <= 0.400001, "T06 target reaction exceeded 0.40m bound")
	var hit_position: Array = hit_primary["position"]
	_expect(_near(float(hit_position[0]), 0.10), "T06 target did not return to deterministic base X after reaction")

	spike.set_scenario("HIT-S02-WHIFF")
	spike.set_presentation_enabled(true)
	await physics_frame
	_run_attack_to_idle(spike, 64)
	var whiff_events: Array[Dictionary] = spike.get_hit_events()
	var whiff_snapshot: Dictionary = spike.get_snapshot()
	_expect(whiff_events.is_empty(), "T06 whiff created a logical hit")
	_expect(String(whiff_snapshot["last_attack_outcome"]) == "WHIFF", "T06 whiff outcome != WHIFF")
	_expect(int(whiff_snapshot["hitstop_started_count"]) == 0, "T06 whiff started hitstop")
	_expect(int(whiff_snapshot["camera_impulse_started_count"]) == 0, "T06 whiff started camera impulse")
	var whiff_primary: Dictionary = spike.get_receiver_snapshot("primary")
	_expect(_near(float(whiff_primary["max_reaction_offset"]), 0.0), "T06 whiff moved target reaction")

	_result_summary["hit_whiff"] = {
		"hit_events": hit_events.size(),
		"whiff_events": whiff_events.size(),
		"hit_outcome": String(hit_snapshot["last_attack_outcome"]),
		"whiff_outcome": String(whiff_snapshot["last_attack_outcome"]),
	}
	_finish_case("P1-F03-T06", before)


func _case_t07_displacement_reset(spike) -> void:
	var before: int = _failures.size()
	spike.set_scenario("HIT-S01-CENTER")
	spike.set_presentation_enabled(false)
	await physics_frame
	_run_attack_to_idle(spike, 64)
	var finished: Dictionary = spike.get_snapshot()
	var finished_position: Array = finished["attacker_position"]
	_expect(_near(float(finished_position[0]), -1.10), "T07 final attacker X should be -1.10")
	_expect(_near(float(finished_position[1]), 0.0), "T07 final attacker Y drifted")
	_expect(_near(float(finished_position[2]), 0.0), "T07 final attacker Z drifted")

	spike.reset_lab()
	var reset: Dictionary = spike.get_snapshot()
	var reset_position: Array = reset["attacker_position"]
	_expect(_near(float(reset_position[0]), -2.0), "T07 reset attacker X should be -2.0")
	_expect(String(reset["phase"]) == "IDLE", "T07 reset phase != IDLE")
	var reset_registry: Array = reset["registry"]
	_expect(reset_registry.is_empty(), "T07 reset registry was not cleared")
	_result_summary["displacement"] = {
		"finished_position": finished_position,
		"reset_position": reset_position,
	}
	_finish_case("P1-F03-T07", before)


func _case_t08_presentation_clock(spike) -> void:
	var before: int = _failures.size()

	spike.set_scenario("HIT-S06-PRESENTATION")
	spike.set_presentation_enabled(true)
	await physics_frame
	_expect(spike.start_attack(), "T08 presentation ON attack did not start")
	var on_steps: int = 0
	var hitstop_seen := false
	var hitstop_position: Array = []
	while not spike.is_idle() and on_steps < 64:
		spike.step_simulation(STEP)
		on_steps += 1
		var loop_snapshot: Dictionary = spike.get_snapshot()
		if float(loop_snapshot["hitstop_remaining"]) > 0.0:
			var during_hitstop: Dictionary = spike.get_receiver_snapshot("primary")
			var current_position: Array = during_hitstop["position"]
			if not hitstop_seen:
				hitstop_position = current_position.duplicate()
				hitstop_seen = true
			else:
				_expect(current_position == hitstop_position, "T08 receiver reaction advanced during local hitstop")
	_expect(spike.is_idle(), "T08 presentation ON attack did not return to IDLE")
	_expect(hitstop_seen, "T08 presentation ON never entered local hitstop")
	var on_events: Array[Dictionary] = spike.get_hit_events()
	var on_snapshot: Dictionary = spike.get_snapshot()
	_expect(on_events.size() == 1, "T08 presentation ON expected one hit")
	var on_event: Dictionary = on_events[0].duplicate(true) if on_events.size() == 1 else {}

	spike.set_scenario("HIT-S06-PRESENTATION")
	spike.set_presentation_enabled(false)
	await physics_frame
	var off_steps: int = _run_attack_to_idle(spike, 64)
	var off_events: Array[Dictionary] = spike.get_hit_events()
	var off_snapshot: Dictionary = spike.get_snapshot()
	_expect(off_events.size() == 1, "T08 presentation OFF expected one hit")
	var off_event: Dictionary = off_events[0].duplicate(true) if off_events.size() == 1 else {}

	_expect(JSON.stringify(on_event) == JSON.stringify(off_event), "T08 logical hit event changed with presentation toggle")
	_expect(int(on_snapshot["hitstop_pause_steps"]) == 3, "T08 presentation ON should pause exactly 3 fixed steps")
	_expect(int(off_snapshot["hitstop_pause_steps"]) == 0, "T08 presentation OFF should not pause")
	_expect(int(on_snapshot["camera_impulse_started_count"]) == 1, "T08 presentation ON camera impulse missing")
	_expect(int(off_snapshot["camera_impulse_started_count"]) == 0, "T08 presentation OFF camera impulse should be absent")
	_expect(float(on_snapshot["max_camera_impulse_offset_observed"]) > 0.0, "T08 presentation ON camera impulse never moved camera")
	_expect(float(on_snapshot["max_camera_impulse_offset_observed"]) <= 0.180001, "T08 camera impulse exceeded 0.18m bound")
	_expect(_near(float(off_snapshot["max_camera_impulse_offset_observed"]), 0.0), "T08 presentation OFF moved camera")
	_expect(on_steps == off_steps + 3, "T08 ON wall-step count should equal OFF + 3: on=%d off=%d" % [on_steps, off_steps])
	_expect(_near(float(on_snapshot["engine_time_scale"]), 1.0), "T08 ON changed Engine.time_scale")
	_expect(_near(float(off_snapshot["engine_time_scale"]), 1.0), "T08 OFF changed Engine.time_scale")

	_result_summary["presentation"] = {
		"logical_event": on_event,
		"on_steps": on_steps,
		"off_steps": off_steps,
		"on_pause_steps": int(on_snapshot["hitstop_pause_steps"]),
		"off_pause_steps": int(off_snapshot["hitstop_pause_steps"]),
	}
	_finish_case("P1-F03-T08", before)


func _run_attack_to_idle(spike, max_steps: int) -> int:
	if not spike.start_attack():
		_fail("attack start rejected while test expected IDLE")
		return 0
	var steps := 0
	while not spike.is_idle() and steps < max_steps:
		spike.step_simulation(STEP)
		steps += 1
	if not spike.is_idle():
		_fail("attack failed to reach IDLE within %d steps" % max_steps)
	return steps


func _render_cap_tag() -> int:
	for arg in OS.get_cmdline_user_args():
		var text := String(arg)
		if text.begins_with("--ar-render-cap="):
			return int(text.trim_prefix("--ar-render-cap="))
	return 0


func _finish_case(case_id: String, failures_before: int) -> void:
	if _failures.size() == failures_before:
		print("AR_P1_F03_CASE %s PASS" % case_id)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)


func _near(a: float, b: float, tolerance: float = 0.00001) -> bool:
	return absf(a - b) <= tolerance
