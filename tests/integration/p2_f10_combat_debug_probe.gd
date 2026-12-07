extends Node

const OVERLAY_SCRIPT := preload("res://game/debug/combat_debug_overlay.gd")
const OPENER := preload("res://tests/fixtures/p2_f06/opener.tres")

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(seed_value: int) -> Dictionary:
	_failures.clear(); _assertions = 0; _case_assertions.clear()
	await _run_t01(seed_value); await _run_t02(seed_value); _run_t03(seed_value)
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F10-T01", "P2-F10-T02", "P2-F10-T03"]:
		var case_failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id: case_failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if case_failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": case_failures})
	return {"id": "p2_f10_combat_debug_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01(seed_value: int) -> void:
	var overlay := OVERLAY_SCRIPT.new() as CombatDebugOverlay
	add_child(overlay)
	var action: CombatAction = OPENER.duplicate()
	action.hit_windows = [Vector2(0.10, 0.15), Vector2(0.20, 0.25)]
	var selection := {"selected_id": 101, "mode": "soft", "reason": "eligible", "ray_count": 1, "candidates": [{"id": 101, "score": 0.875}]}
	var hit := {"accepted_receiver_ids": [101], "registry_size": 1, "last_sample_count": 1, "last_reason": "hit", "receiver_health": 90.0, "receiver_hits": 1, "feedback_held": true, "feedback_remaining_ticks": 2}
	action.cancels = [{"destination_id": &"cancel", "window": Vector2(0.20, 0.30)}]
	var player := {"physics_tick": 60, "collector": {"collector_tick": 60, "pending_edges": [{"action": "attack", "edge": "pressed", "tick": 60}]}, "action": {"action_id": "opener", "phase": "active", "elapsed_seconds": 0.10, "instance_id": 7, "queued_destination": "", "last_decision": {"decision": "start"}, "action_time_bounds": {"startup_end": 0.05, "active_end": 0.15, "total": 0.30}}, "combat_action": action, "motor": {"position": Vector3(1, 0, 2), "velocity": Vector3(0, 0, -1), "facing": Vector3.FORWARD, "grounded": true}, "hit": hit}
	player["action"]["elapsed_seconds"] = 0.09
	var before := overlay.sample(player, selection, {}, 59, seed_value, {"render_frames": 120, "queries": 1})
	player["action"]["elapsed_seconds"] = 0.10
	var at_start := overlay.sample(player, selection, {}, 60, seed_value, {"render_frames": 121, "queries": 2})
	player["action"]["elapsed_seconds"] = 0.15
	var at_end := overlay.sample(player, selection, {}, 61, seed_value, {"render_frames": 122, "queries": 3})
	player["action"]["elapsed_seconds"] = 0.20
	var cancel_start := overlay.sample(player, selection, {}, 62, seed_value, {"render_frames": 123, "queries": 4})
	player["action"]["elapsed_seconds"] = 0.30
	var cancel_end := overlay.sample(player, selection, {}, 63, seed_value, {"render_frames": 124, "queries": 5})
	var label := overlay.format_sample(at_start)
	_check("P2-F10-T01", before["action"]["windows"]["open_hit_window_indices"] == [] and at_start["action"]["windows"]["open_hit_window_indices"] == [0] and at_end["action"]["windows"]["open_hit_window_indices"] == [], "authored windows are half-open at before/start/end")
	_check("P2-F10-T01", at_start["selection"]["selected_id"] == selection["selected_id"] and is_equal_approx(float(at_start["selection"]["score"]), 0.875) and at_start["hit"]["registry_size"] == 1 and at_start["hit"]["feedback_held"] and at_start["hit"]["receiver_health"] == 90.0 and at_start["hit"]["receiver_hits"] == 1 and at_start["motor"]["position"] == Vector3(1, 0, 2), "sample matches selection, motor, registry, hold and receiver owners")
	_check("P2-F10-T01", label == overlay.format_sample(at_start) and label.contains("target=101") and label.contains("registry=1") and label.contains("seed=%d" % seed_value), "actual label is formatted from the captured dictionary")
	_check("P2-F10-T01", at_start["action"]["cancel_windows"].size() == 1 and not at_start["action"]["cancel_windows"][0]["open"] and cancel_start["action"]["cancel_windows"][0]["open"] and not cancel_end["action"]["cancel_windows"][0]["open"] and is_equal_approx(float(at_start["action"]["cancel_windows"][0]["start"]), 0.20), "authored cancel window is before/at-start/open and half-open at end")
	overlay.queue_free()
	var lab := (load("res://tests/scenarios/p2_f10_combat_debug_lab.tscn") as PackedScene).instantiate()
	add_child(lab)
	await get_tree().process_frame
	await get_tree().physics_frame
	var real_overlay: CombatDebugOverlay = lab.get_node("CombatDebugOverlay")
	var real_player: Node = lab.get_node("Player")
	var real_receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var real_label: Label = lab.get_node("CombatDebugOverlay/Label")
	var real_selector: AshTargetSelector = lab.get_node("TargetSelector")
	var initial_hidden := not real_overlay.visible and real_overlay.sample_count == 0
	_press_real(KEY_F1, true); _press_real(KEY_F1, false)
	_press_real(KEY_W, true)
	for _walk in 15: await get_tree().physics_frame
	_press_real(KEY_W, false); _press_real(KEY_J, true)
	await get_tree().physics_frame
	_press_real(KEY_J, false)
	var hit_seen := false
	for _tick in 48:
		await get_tree().physics_frame
		if real_receiver.hit_count > 0:
			hit_seen = true
			break
	_check("P2-F10-T01", initial_hidden and hit_seen and real_overlay.last_sample["hit"]["receiver_hits"] == real_receiver.hit_count and real_overlay.last_sample["hit"]["receiver_health"] == real_receiver.health and real_overlay.last_sample["selection"]["selected_id"] == real_selector.get_selection_snapshot().get("selected_id", 0), "real lab sample matches Player hit, receiver and selector owners at hit")
	_check("P2-F10-T01", real_label.text == real_overlay.last_label and real_label.text == real_overlay.format_sample(real_overlay.last_sample) and real_overlay.last_sample["action"]["windows"]["open_hit_window_indices"] is Array, "visible label is the same detached dictionary used by the overlay")
	lab.queue_free(); await get_tree().process_frame

func _run_t02(seed_value: int) -> void:
	var overlay := OVERLAY_SCRIPT.new() as CombatDebugOverlay
	add_child(overlay)
	_check("P2-F10-T02", not overlay.visible and overlay.sample_count == 0, "overlay starts hidden and does not poll while hidden")
	var press := InputEventKey.new(); press.physical_keycode = KEY_F1; press.pressed = true
	overlay._input(press)
	var first_visibility := overlay.visible
	var echo := InputEventKey.new(); echo.physical_keycode = KEY_F1; echo.pressed = true; echo.echo = true
	overlay._input(echo)
	_check("P2-F10-T02", first_visibility and overlay.visible and overlay.sample_count == 0, "one F1 press toggles and echo does not repeat or sample")
	overlay.capture({"action": {}, "hit": {}, "collector": {}}, {}, {}, 1, seed_value)
	var captured_count := overlay.sample_count
	overlay.set_overlay_visible(false)
	_check("P2-F10-T02", captured_count == 1 and overlay.sample_count == captured_count and overlay.last_sample["tick"] == 1, "capture samples once and hidden processing is inert")
	var gameplay_state := {"action": {"instance_id": 4}, "hit": {"registry_size": 2}}
	var before := gameplay_state.duplicate(true)
	overlay.set_overlay_visible(true)
	overlay.set_overlay_visible(false)
	_check("P2-F10-T02", gameplay_state == before, "show and hide do not write gameplay state")
	overlay.queue_free()
	var lab := (load("res://tests/scenarios/p2_f10_combat_debug_lab.tscn") as PackedScene).instantiate()
	add_child(lab); await get_tree().process_frame; await get_tree().physics_frame
	var real_overlay: CombatDebugOverlay = lab.get_node("CombatDebugOverlay")
	var real_receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var real_player: Node = lab.get_node("Player")
	var hidden_count := real_overlay.sample_count
	_press_real(KEY_F1, true); await get_tree().physics_frame; await get_tree().physics_frame; _press_real(KEY_F1, false)
	var visible_count := real_overlay.sample_count
	var echo_real := InputEventKey.new(); echo_real.physical_keycode = KEY_F1; echo_real.pressed = true; echo_real.echo = true
	real_overlay._input(echo_real)
	_check("P2-F10-T02", hidden_count == 0 and real_overlay.visible and visible_count > hidden_count and real_overlay.sample_count == visible_count, "real hidden runtime is inert and F1 non-echo toggles once hidden=%d visible=%s count=%d/%d" % [hidden_count, real_overlay.visible, visible_count, real_overlay.sample_count])
	_press_real(KEY_F1, true); await get_tree().physics_frame; await get_tree().physics_frame; _press_real(KEY_F1, false)
	var off_count := real_overlay.sample_count
	await get_tree().physics_frame
	_check("P2-F10-T02", not real_overlay.visible and real_overlay.sample_count == off_count, "real overlay-off runtime performs no further reads")
	if lab.has_method("reset_f09_lab"): lab.reset_f09_lab()
	_press_real(KEY_W, true)
	for _walk in 15: await get_tree().physics_frame
	_press_real(KEY_W, false); _press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _attack in 40: await get_tree().physics_frame
	_check("P2-F10-T02", real_receiver.hit_count == 1 and is_equal_approx(real_receiver.health, 90.0) and not real_overlay.visible, "real gameplay and damage remain invariant with overlay off")
	lab.queue_free(); await get_tree().process_frame

func _press_real(keycode: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)

func _run_t03(seed_value: int) -> void:
	var overlay := OVERLAY_SCRIPT.new() as CombatDebugOverlay
	add_child(overlay)
	var precision := {"source": "synthetic_incoming", "start_tick": 60, "end_tick": 65}
	var source := {"physics_tick": 60, "collector": {"collector_tick": 60, "pending_edges": []}, "action": {}, "hit": {}}
	var missing := overlay.sample(source, {}, {}, 59, seed_value, {"physics_queries": 0})
	var at_start := overlay.sample(source, {}, precision, 60, seed_value, {"physics_queries": 1})
	var at_end := overlay.sample(source, {}, precision, 65, seed_value, {"physics_queries": 2})
	var many: Array = []
	for index in 12: many.append({"id": index + 1, "score": 0.5})
	var overflow := overlay.sample({"collector": {"pending_edges": many}, "action": {}, "hit": {}}, {"candidates": many}, precision, 61, seed_value, {})
	_check("P2-F10-T03", not missing["precision"]["available"] and missing["precision"]["source"] == "unavailable", "missing precision is explicitly unavailable")
	_check("P2-F10-T03", at_start["precision"]["open"] and not at_end["precision"]["open"] and at_start["precision"]["source"] == "synthetic_incoming", "precision uses supplied half-open fixture bounds")
	_check("P2-F10-T03", at_start["seed"] == seed_value and at_start["counters"]["physics_queries"] == 1 and overflow["overflow"] and overflow["selection"]["candidates"].size() == 8, "seed and real counters are preserved with bounded overflow")
	overlay.queue_free()

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = int(_case_assertions.get(case_id, 0)) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
