extends Node

const LAB_SCENE := "res://tests/scenarios/p2_f10_combat_debug_lab.tscn"
const TRIAL_COUNT := 3
const MAX_TRIAL_TICKS := 180

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(seed_value: int) -> Dictionary:
	_failures.clear(); _assertions = 0; _case_assertions.clear()
	var checkpoints: Array[Dictionary] = []
	for trial_index in TRIAL_COUNT:
		checkpoints.append(await _run_trial(seed_value, trial_index))
	_run_repeatability(checkpoints)
	_check("P2-F11-T01", checkpoints.size() == TRIAL_COUNT, "canonical runner executed all three integrated F11 trials")
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F11-T01", "P2-F11-T02", "P2-F11-T03"]:
		var case_failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id: case_failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if case_failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": case_failures})
	return {"id": "p2_f11_core_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases, "checkpoints": checkpoints}

func _run_trial(seed_value: int, trial_index: int) -> Dictionary:
	var lab := (load(LAB_SCENE) as PackedScene).instantiate()
	add_child(lab)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var overlay: CombatDebugOverlay = lab.get_node("CombatDebugOverlay")
	var label: Label = lab.get_node("CombatDebugOverlay/Label")
	var selector: AshTargetSelector = lab.get_node("TargetSelector")
	var initial_position: Vector3 = player.motor.global_position
	_press(KEY_F1, true); _press(KEY_F1, false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_press_collector(player.collector, KEY_W, true)
	for _walk in 15: await get_tree().physics_frame
	_press_collector(player.collector, KEY_W, false)
	var moved: bool = player.motor.global_position.distance_to(initial_position) > 0.01
	_press_collector(player.collector, KEY_J, true); await get_tree().physics_frame; _press_collector(player.collector, KEY_J, false)
	var first_hit := false
	var buffered := false
	var held_checkpoint := false
	var first_instance := 0
	var second_instance := 0
	var count_during_hold := 0
	var fresh_follow_up_sent := false
	var buffered_sequence := -1
	var buffered_decision_sequence := -1
	var buffered_decision_reason := ""
	var buffered_instance := 0
	var buffered_elapsed_before := 0.0
	var buffered_elapsed_after := 0.0
	var buffered_query_anchor := ""
	for _tick in MAX_TRIAL_TICKS:
		await get_tree().physics_frame
		if receiver.hit_count == 1 and not first_hit:
			first_hit = true
			first_instance = int(player.action_runner.snapshot().get("instance_id", 0))
			count_during_hold = receiver.hit_count
		if first_hit and player.melee_hitbox.is_feedback_held() and not buffered:
			held_checkpoint = true
			buffered_instance = int(player.action_runner.snapshot().get("instance_id", 0))
			buffered_elapsed_before = float(player.action_runner.snapshot().get("elapsed_seconds", 0.0))
			_press_collector(player.collector, KEY_J, true)
			await get_tree().physics_frame
			for edge in player.collector.peek_edges():
				if edge["action"] == "attack" and edge["edge"] == "pressed": buffered_sequence = maxi(buffered_sequence, int(edge["sequence"]))
			_press_collector(player.collector, KEY_J, false)
			buffered = true
		if buffered and not fresh_follow_up_sent:
			for _settle in 25:
				await get_tree().physics_frame
				var resumed_action: Dictionary = player.action_runner.snapshot()
				var resumed_hit: Dictionary = player.melee_hitbox.snapshot()
				if buffered_decision_sequence < 0 and not player.melee_hitbox.is_feedback_held() and int(resumed_action.get("instance_id", 0)) == buffered_instance and float(resumed_action.get("elapsed_seconds", 0.0)) > buffered_elapsed_before and String(resumed_hit.get("last_reason", "")) != "held":
					buffered_decision_sequence = int(resumed_action.get("last_decision", {}).get("sequence", -1))
					buffered_decision_reason = String(resumed_action.get("last_decision", {}).get("reason", ""))
					buffered_elapsed_after = float(resumed_action.get("elapsed_seconds", 0.0))
					buffered_query_anchor = String(resumed_hit.get("last_reason", ""))
			if receiver.hit_count < 2:
				_press_collector(player.collector, KEY_J, true)
				await get_tree().physics_frame
				_press_collector(player.collector, KEY_J, false)
			fresh_follow_up_sent = true
		if buffered and receiver.hit_count >= 2:
			second_instance = int(player.action_runner.snapshot().get("instance_id", 0))
			break
	var selected := selector.get_selection_snapshot()
	var captured := overlay.last_sample
	_check("P2-F11-T02", moved and first_hit and receiver.hit_count == 2 and is_equal_approx(receiver.health, 80.0) and first_instance > 0 and buffered and held_checkpoint and second_instance > first_instance and count_during_hold == 1, "real trial moves, hits once per instance, buffers during local hold, then starts a fresh instance trial=%d" % trial_index)
	_check("P2-F11-T02", buffered_sequence > 0 and buffered_decision_sequence == buffered_sequence and buffered_decision_reason == "queue_ineligible" and buffered_instance == first_instance and buffered_elapsed_after > buffered_elapsed_before and buffered_query_anchor != "held", "held-time edge resumes on first unheld player tick with exact queue rejection trial=%d seq=%d decision=%d reason=%s elapsed=%.3f->%.3f anchor=%s" % [trial_index, buffered_sequence, buffered_decision_sequence, buffered_decision_reason, buffered_elapsed_before, buffered_elapsed_after, buffered_query_anchor])
	_check("P2-F11-T02", int(selected.get("selected_id", 0)) == 101 and is_finite(float(_selected_score(selected))) and captured.get("selection", {}).get("selected_id", 0) == 101 and label.text == overlay.last_label, "real selector target/score and overlay label are observed at the integrated checkpoint trial=%d" % trial_index)
	var registry_before_reset: int = int(player.melee_hitbox.snapshot().get("registry_size", -1))
	lab.reset_f09_lab()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("P2-F11-T02", receiver.hit_count == 0 and is_equal_approx(receiver.health, 100.0) and int(player.action_runner.snapshot().get("instance_id", 0)) == 0 and registry_before_reset > 0 and player.melee_hitbox.snapshot().get("registry_size", -1) == 0 and not player.melee_hitbox.is_feedback_held(), "actual lab reset clears both participants, registry and local hold trial=%d" % trial_index)
	await get_tree().physics_frame
	_press_collector(player.collector, KEY_W, true)
	for _fresh_walk in 15: await get_tree().physics_frame
	_press_collector(player.collector, KEY_W, false)
	_press_collector(player.collector, KEY_J, true)
	await get_tree().physics_frame
	_press_collector(player.collector, KEY_J, false)
	_press_collector(player.collector, KEY_J, false)
	var post_reset_instance := 0
	for _fresh in 80:
		await get_tree().physics_frame
		if receiver.hit_count == 1:
			post_reset_instance = int(player.action_runner.snapshot().get("instance_id", 0))
			break
	var post_reset_health: float = receiver.health
	for _terminal in 40: await get_tree().physics_frame
	var terminal_state: Dictionary = player.action_runner.snapshot()
	_check("P2-F11-T02", receiver.hit_count == 1 and is_equal_approx(post_reset_health, 90.0) and is_equal_approx(receiver.health, 90.0) and post_reset_instance > second_instance and String(terminal_state.get("action_id", "")) == "" and int(terminal_state.get("instance_id", 0)) == 0, "fresh post-reset attack deals exactly 10 damage, creates a newer instance, then reaches natural terminal without repeat damage trial=%d" % trial_index)
	var checkpoint := {"trial": trial_index, "position": player.motor.global_position, "first_instance": first_instance, "second_instance": second_instance, "selected_id": int(selected.get("selected_id", 0)), "score": float(_selected_score(selected)), "hit_count": receiver.hit_count, "health": receiver.health, "post_reset_instance": post_reset_instance, "label_parity": label.text == overlay.last_label}
	lab.queue_free()
	await get_tree().process_frame
	_check("P2-F11-T02", not is_instance_valid(lab), "trial scene is fully freed after reset trial=%d" % trial_index)
	return checkpoint

func _run_repeatability(checkpoints: Array[Dictionary]) -> void:
	if checkpoints.size() != TRIAL_COUNT: return
	var baseline := checkpoints[0]
	for index in range(1, checkpoints.size()):
		var current := checkpoints[index]
		_check("P2-F11-T03", current["selected_id"] == baseline["selected_id"] and current["hit_count"] == baseline["hit_count"] and is_equal_approx(float(current["health"]), float(baseline["health"])) and is_equal_approx(float(current["score"]), float(baseline["score"])) and current["label_parity"] and baseline["label_parity"] and current["position"].distance_to(baseline["position"]) <= 0.001, "fresh trial checkpoint is stable against trial 0 index=%d" % index)

func _selected_score(selection: Dictionary) -> float:
	for candidate in selection.get("candidates", []):
		if int(candidate.get("id", 0)) == int(selection.get("selected_id", 0)):
			return float(candidate.get("score", -1.0))
	return -1.0

func _press(keycode: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)

func _press_collector(collector: Node, keycode: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	collector.accept_input_event(event)

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1
	_case_assertions[case_id] = int(_case_assertions.get(case_id, 0)) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
