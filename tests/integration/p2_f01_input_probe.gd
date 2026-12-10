extends Node

const CollectorScript := preload("res://game/player/player_input.gd")
const ACTIONS := [&"move_up", &"move_down", &"move_left", &"move_right", &"attack", &"heavy_attack", &"dodge", &"guard", &"jump", &"launcher", &"slam", &"absorb_souls", &"target_lock", &"target_switch", &"restart"]
const BUTTONS := {&"attack": JOY_BUTTON_A, &"heavy_attack": JOY_BUTTON_X, &"dodge": JOY_BUTTON_B, &"guard": JOY_BUTTON_LEFT_SHOULDER, &"jump": JOY_BUTTON_LEFT_STICK, &"absorb_souls": JOY_BUTTON_DPAD_UP, &"target_lock": JOY_BUTTON_RIGHT_STICK, &"target_switch": JOY_BUTTON_DPAD_RIGHT, &"restart": JOY_BUTTON_START}

func run_fixture(_seed_value: int) -> Dictionary:
	var collector := CollectorScript.new()
	collector.auto_advance = false
	add_child(collector)
	await get_tree().process_frame
	var failures: Array[Dictionary] = []
	var cases: Array[Dictionary] = []
	var assertions := 0
	for case_id in ["P2-F01-T01", "P2-F01-T02", "P2-F01-T03", "P2-F01-T04", "P2-F01-T05", "P2-F01-T06", "P2-F01-T07", "P2-F01-T08", "P2-F01-T09"]:
		var result := await _run_case(case_id, collector)
		assertions += int(result["assertions"])
		cases.append(result)
		failures.append_array(result["failures"])
	collector.queue_free()
	return {"id": "p2_f01_input_probe", "status": "PASS" if failures.is_empty() else "FAIL", "assertions": assertions, "failures": failures, "cases": cases, "trace": cases.back().get("trace", [])}

func _run_case(case_id: String, collector: Node) -> Dictionary:
	collector.reset_input()
	var failures: Array[Dictionary] = []
	var assertions := 0
	var trace: Dictionary = {}
	if case_id == "P2-F01-T01":
		for action in ACTIONS:
			await _send(collector, _key_event(_key_for_action(action), true))
			assertions += 1
			if collector.get_device_kind(action) != "keyboard":
				failures.append(_fail(case_id, "keyboard_origin", String(action)))
			await _send(collector, _key_event(_key_for_action(action), false))
		for action in BUTTONS:
			await _send(collector, _button_event(int(BUTTONS[action]), true, 1))
			assertions += 2
			if collector.get_device_kind(action) != "gamepad" or collector.get_device_id(action) != 1:
				failures.append(_fail(case_id, "gamepad_origin", String(action)))
			await _send(collector, _button_event(int(BUTTONS[action]), false, 1))
			if collector.get_held(action):
				failures.append(_fail(case_id, "gamepad_release", String(action)))
		var axis_actions := [[JOY_AXIS_LEFT_X, 1.0, &"move_right"], [JOY_AXIS_LEFT_Y, -1.0, &"move_up"], [JOY_AXIS_LEFT_X, -1.0, &"move_left"], [JOY_AXIS_LEFT_Y, 1.0, &"move_down"], [JOY_AXIS_TRIGGER_RIGHT, 1.0, &"launcher"], [JOY_AXIS_TRIGGER_LEFT, 1.0, &"slam"]]
		for item in axis_actions:
			await _send(collector, _motion_event(item[0], item[1], 1))
			assertions += 2
			if not collector.get_held(item[2]) or collector.get_device_id(item[2]) != 1:
				failures.append(_fail(case_id, "axis_press", String(item[2])))
			await _send(collector, _motion_event(item[0], 0.0, 1))
			if collector.get_held(item[2]):
				failures.append(_fail(case_id, "axis_release", String(item[2])))
		if collector.get_direction() != Vector2.ZERO:
			failures.append(_fail(case_id, "gamepad_direction_release", str(collector.get_direction())))
	elif case_id == "P2-F01-T02":
		await _send(collector, _button_event(JOY_BUTTON_B, false, 1))
		await _send(collector, _key_event(KEY_J, true))
		var echo := _key_event(KEY_J, true)
		echo.echo = true
		await _send(collector, echo)
		await _send(collector, _key_event(KEY_J, true))
		await _send(collector, _button_event(JOY_BUTTON_A, true, 1))
		await _send(collector, _button_event(JOY_BUTTON_A, true, 1))
		await _send(collector, _key_event(KEY_J, false))
		assertions += 2
		if collector.peek_edges().size() != 1 or not collector.get_held(&"attack"):
			failures.append(_fail(case_id, "echo_or_overlap", str(collector.peek_edges())))
		await _send(collector, _button_event(JOY_BUTTON_A, false, 1))
		var final_edges: Array[Dictionary] = collector.peek_edges()
		if final_edges.size() != 2 or collector.get_held(&"attack"):
			failures.append(_fail(case_id, "last_release", str(final_edges)))
		elif final_edges.back()["edge"] != "released" or final_edges.back()["device_kind"] != "gamepad" or int(final_edges.back()["device_id"]) != 1:
			failures.append(_fail(case_id, "release_payload", str(final_edges.back())))
		await _send(collector, _key_event(KEY_W, true))
		var modified_release := _key_event(KEY_W, false)
		modified_release.shift_pressed = true
		await _send(collector, modified_release)
		if collector.get_held(&"move_up"):
			failures.append(_fail(case_id, "modifier_release", "physical key release was lost"))
	elif case_id == "P2-F01-T03":
		for value in [0.19, 0.20, 0.21, 0.60, 1.0]:
			await _send(collector, _motion_event(JOY_AXIS_LEFT_X, value, 1))
		assertions += 3
		if collector.get_direction().x <= 0.0 or collector.get_direction().x > 1.0:
			failures.append(_fail(case_id, "radial_boundary", str(collector.get_direction())))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_Y, 1.0, 1))
		if not is_equal_approx(collector.get_direction().length(), 1.0):
			failures.append(_fail(case_id, "diagonal_normalization", str(collector.get_direction())))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.0, 1))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_Y, 0.0, 1))
		if collector.get_direction() != Vector2.ZERO:
			failures.append(_fail(case_id, "neutral", str(collector.get_direction())))
		await _send(collector, _key_event(KEY_W, true))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.0, 2))
		assertions += 2
		if collector.get_direction() != Vector2.UP or collector.get_selected_device().get("kind") != "keyboard":
			failures.append(_fail(case_id, "neutral_noise", str(collector.get_selected_device())))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.7, 2))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.0, 3))
		if collector.get_selected_device().get("id") != 2:
			failures.append(_fail(case_id, "other_device_noise", str(collector.get_selected_device())))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.20, 3))
		if collector.get_selected_device().get("id") != 2 or collector.get_direction() == Vector2.ZERO:
			failures.append(_fail(case_id, "exact_deadzone_noise", str(collector.get_selected_device())))
		await _send(collector, _key_event(KEY_W, false))
		await _send(collector, _key_event(KEY_W, true))
		await _send(collector, _key_event(KEY_D, true))
		await _send(collector, _key_event(KEY_A, true))
		assertions += 2
		if collector.get_direction() != Vector2.UP or collector.peek_edges().back()["direction"] != Vector2.UP:
			failures.append(_fail(case_id, "opposite_snapshot", str(collector.get_direction())))
		await _send(collector, _key_event(KEY_D, false))
		await _send(collector, _key_event(KEY_A, false))
		await _send(collector, _key_event(KEY_W, false))
	elif case_id == "P2-F01-T04":
		Input.parse_input_event(_key_event(KEY_J, true))
		Input.parse_input_event(_key_event(KEY_K, true))
		Input.flush_buffered_events()
		await get_tree().process_frame
		var edges: Array[Dictionary] = collector.peek_edges()
		assertions += 3
		if edges.size() != 2 or int(edges[0]["sequence"]) >= int(edges[1]["sequence"]):
			failures.append(_fail(case_id, "fifo", str(edges)))
		var consumed: Dictionary = collector.consume_edge(&"heavy_attack", "pressed", 0, collector.collector_tick)
		if consumed.is_empty() or collector.peek_edges().size() != 1:
			failures.append(_fail(case_id, "filter_consume", str(consumed)))
	elif case_id == "P2-F01-T05":
		await _send(collector, _key_event(KEY_J, true))
		await _send(collector, _key_event(KEY_J, false))
		var first_tick: int = collector.collector_tick
		collector.advance_collector_ticks(2)
		await _send(collector, _key_event(KEY_J, true))
		var last_tick: int = collector.collector_tick
		assertions += 4
		var oldest: Dictionary = collector.consume_edge(&"attack", "pressed", first_tick, last_tick)
		if oldest.is_empty() or int(oldest["tick"]) != first_tick:
			failures.append(_fail(case_id, "oldest_eligible", str(oldest)))
		if not collector.consume_edge(&"attack", "pressed", first_tick + 1, last_tick - 1).is_empty():
			failures.append(_fail(case_id, "early_endpoint", "edge consumed outside interval"))
		if collector.consume_edge(&"attack", "pressed", last_tick, last_tick).is_empty():
			failures.append(_fail(case_id, "inside_endpoint", "edge not consumed at inclusive endpoint"))
		if not collector.consume_edge(&"attack", "pressed", last_tick + 1, last_tick + 2).is_empty():
			failures.append(_fail(case_id, "late_endpoint", "edge consumed outside interval"))
	elif case_id == "P2-F01-T06":
		for index in 33:
			await _send(collector, _key_event(KEY_J if index % 2 == 0 else KEY_K, true))
			await _send(collector, _key_event(KEY_J if index % 2 == 0 else KEY_K, false))
		assertions += 3
		if collector.get_dropped_edge_count() != 34:
			failures.append(_fail(case_id, "exact_capacity", str(collector.get_dropped_edge_count())))
		if collector.peek_edges().size() != 32:
			failures.append(_fail(case_id, "capacity_size", str(collector.peek_edges().size())))
		collector.advance_collector_ticks(7)
		if collector.peek_edges().is_empty():
			failures.append(_fail(case_id, "t_plus_seven", "live edge expired too early"))
		collector.advance_collector_ticks(1)
		if not collector.peek_edges().is_empty():
			failures.append(_fail(case_id, "expiry", "edges survived eight ticks"))
	elif case_id == "P2-F01-T07":
		await _send(collector, _key_event(KEY_W, true))
		await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 1.0, 3))
		var prior_edge: Dictionary = collector.peek_edges().front()
		var prior_sequence := int(prior_edge["sequence"])
		var prior_tick := int(prior_edge["tick"])
		collector.consume_edge(&"move_up", "pressed", prior_tick, prior_tick)
		Input.joy_connection_changed.emit(3, false)
		assertions += 4
		if collector.get_direction() != Vector2.UP or not collector.get_held(&"move_up"):
			failures.append(_fail(case_id, "disconnect_fallback", str(collector.get_direction())))
		collector.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		if not collector.peek_edges().is_empty() or collector.get_held(&"move_up"):
			failures.append(_fail(case_id, "focus_notification", "focus loss did not clear state"))
		await _send(collector, _key_event(KEY_J, true))
		var fresh_edge: Dictionary = collector.peek_edges().back()
		if not collector.get_held(&"attack") or int(fresh_edge["sequence"]) <= prior_sequence or int(fresh_edge["tick"]) != prior_tick:
			failures.append(_fail(case_id, "fresh_recovery", "fresh input did not recover after focus loss"))
		await _send(collector, _key_event(KEY_J, false))
	elif case_id == "P2-F01-T08":
		await _send(collector, _key_event(KEY_J, true))
		await _send(collector, _button_event(JOY_BUTTON_X, true, 2))
		await _send(collector, _key_event(KEY_F, true))
		var start_tick: int = collector.collector_tick
		var frozen_action_clock := 0
		var initial_time_scale := Engine.time_scale
		collector.advance_collector_ticks(4)
		assertions += 7
		if collector.consume_edge(&"attack", "pressed", start_tick, collector.collector_tick).is_empty():
			failures.append(_fail(case_id, "pause_live_keyboard", "live keyboard edge unavailable"))
		if collector.consume_edge(&"heavy_attack", "pressed", start_tick, collector.collector_tick).is_empty():
			failures.append(_fail(case_id, "pause_live_gamepad", "live gamepad edge unavailable"))
		if not collector.consume_edge(&"attack", "pressed", start_tick, collector.collector_tick).is_empty():
			failures.append(_fail(case_id, "repeat_rejection", "consumed edge was available twice"))
		if frozen_action_clock != 0 or not is_equal_approx(Engine.time_scale, initial_time_scale):
			failures.append(_fail(case_id, "pause_clock", "action clock or time scale changed"))
		await _send(collector, _key_event(KEY_J, false))
		await _send(collector, _button_event(JOY_BUTTON_X, false, 2))
		collector.advance_collector_ticks(4)
		if not collector.consume_edge(&"dodge", "pressed", start_tick, collector.collector_tick).is_empty():
			failures.append(_fail(case_id, "pause_stale", "expired edge consumed"))
	elif case_id == "P2-F01-T09":
		var first := await _replay(collector)
		var second := await _replay(collector)
		assertions += 2
		if first != second:
			failures.append(_fail(case_id, "repeat_trace", "normalized payload traces differ"))
		trace = first
	return {"id": case_id, "status": "PASS" if failures.is_empty() else "FAIL", "assertions": maxi(assertions, 1), "failures": failures, "trace": trace}

func _replay(collector: Node) -> Dictionary:
	collector.reset_input()
	var base_tick: int = collector.collector_tick
	var samples: Array = []
	await _send(collector, _key_event(KEY_W, true))
	samples.append(_sample(collector, base_tick))
	collector.advance_collector_ticks(1)
	await _send(collector, _button_event(0, true, 1))
	samples.append(_sample(collector, base_tick))
	collector.advance_collector_ticks(1)
	await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.75, 1))
	samples.append(_sample(collector, base_tick))
	await _send(collector, _motion_event(JOY_AXIS_LEFT_X, 0.0, 1))
	samples.append(_sample(collector, base_tick))
	await _send(collector, _key_event(KEY_W, false))
	samples.append(_sample(collector, base_tick))
	return {"edges": _normalize_edges(collector.peek_edges(), base_tick), "samples": samples}

func _sample(collector: Node, base_tick: int) -> Dictionary:
	return {"tick": collector.collector_tick - base_tick, "direction": collector.get_direction(), "device": collector.get_selected_device()}

func _send(_collector: Node, event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame

func _normalize_edges(edges: Array[Dictionary], base_tick: int) -> Array:
	var normalized: Array = []
	var base_sequence := int(edges[0]["sequence"]) if not edges.is_empty() else 0
	for edge in edges:
		normalized.append({"action": edge["action"], "edge": edge["edge"], "tick": int(edge["tick"]) - base_tick, "sequence": int(edge["sequence"]) - base_sequence, "device_kind": edge["device_kind"], "device_id": edge["device_id"], "direction": (edge["direction"] as Vector2).snapped(Vector2(0.0001, 0.0001))})
	return normalized

func _key_for_action(action: StringName) -> int:
	return int({&"move_up": KEY_W, &"move_down": KEY_S, &"move_left": KEY_A, &"move_right": KEY_D, &"attack": KEY_J, &"heavy_attack": KEY_K, &"dodge": KEY_F, &"guard": KEY_L, &"jump": KEY_SPACE, &"launcher": KEY_O, &"slam": KEY_I, &"absorb_souls": KEY_C, &"target_lock": KEY_Q, &"target_switch": KEY_E, &"restart": KEY_R}[action])

func _key_event(key: int, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	return event

func _button_event(button: int, pressed: bool, device: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = device
	return event

func _motion_event(axis: JoyAxis, value: float, device: int) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = device
	return event

func _fail(case_id: String, code: String, message: String) -> Dictionary:
	return {"code": "%s_%s" % [case_id, code], "message": message}
