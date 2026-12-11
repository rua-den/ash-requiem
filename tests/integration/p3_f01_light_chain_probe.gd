extends Node

const LAB_SCENE := "res://tests/scenarios/p3_f01_light_chain_lab.tscn"
const OPENER := preload("res://game/combat/light_chain/light_opener.tres")
const FOLLOW := preload("res://game/combat/light_chain/light_follow.tres")
const FINISH := preload("res://game/combat/light_chain/light_finish.tres")
const ANIMATIONS := preload("res://game/combat/light_chain/light_chain_animations.tres")

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear(); _assertions = 0; _case_assertions.clear()
	await _run_t01(); await _run_t02(); await _run_t03(); await _run_t04()
	var cases: Array[Dictionary] = []
	for case_id in ["P3-F01-T01", "P3-F01-T02", "P3-F01-T03", "P3-F01-T04"]:
		var rows: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id: rows.append(failure)
		cases.append({"id": case_id, "status": "PASS" if rows.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": rows})
	return {"id": "p3_f01_light_chain_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	_check("P3-F01-T01", OPENER.action_id == &"light_opener" and FOLLOW.action_id == &"light_follow" and FINISH.action_id == &"light_finish", "three authored light action identities load")
	_check("P3-F01-T01", [OPENER.payload[&"damage"], FOLLOW.payload[&"damage"], FINISH.payload[&"damage"]] == [10.0, 12.0, 16.0], "damage payload is exactly 10/12/16")
	_check("P3-F01-T01", OPENER.animation_key != FOLLOW.animation_key and FOLLOW.animation_key != FINISH.animation_key and ANIMATIONS.has_animation(OPENER.animation_key) and ANIMATIONS.has_animation(FOLLOW.animation_key) and ANIMATIONS.has_animation(FINISH.animation_key), "each step has a distinct authored animation")
	for action in [OPENER, FOLLOW, FINISH]:
		_check("P3-F01-T01", action.startup_seconds == 0.1 and action.active_seconds == 0.1 and action.recovery_seconds == 0.2 and action.hit_windows == [Vector2(0.1, 0.2)], "authored timing is 0.100/0.100/0.200 with half-open hit")
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var damages: Array[float] = []
	var styles: Array[StringName] = []
	var poses: Array[float] = []
	var hit_ticks: Array[int] = []
	var hold_ticks: Array[int] = []
	var before := receiver.hit_count
	# The next physics step is route tick 1 in the standalone replay.
	var route_origin_tick: int = player.physics_tick
	for tick in range(1, 121):
		_inject_route_tick(lab, tick)
		await get_tree().physics_frame
		var sample_tick: int = Engine.get_physics_frames() - 1
		if receiver.is_feedback_held(sample_tick): hold_ticks.append(player.physics_tick - route_origin_tick)
		if receiver.hit_count > before:
			for _new_hit in range(receiver.hit_count - before):
				hit_ticks.append(player.physics_tick - route_origin_tick)
				poses.append(player.get_node("Motor/SwingMarker").rotation.z)
				damages.append(float(receiver.last_event.get("damage", -1.0)))
				styles.append(StringName(receiver.last_event.get("style_event", &"")))
			before = receiver.hit_count
	_check("P3-F01-T01", damages == [10.0, 12.0, 16.0] and is_equal_approx(receiver.health, 62.0) and receiver.hit_count == 3, "real player chain deals exact damage and ends at health 62; got damages=%s health=%s hits=%s" % [damages, receiver.health, receiver.hit_count])
	_check("P3-F01-T01", styles.size() == 3 and styles[0] != styles[1] and styles[1] != styles[2] and poses.size() == 3 and poses[0] != poses[1] and poses[1] != poses[2], "three accepted hits expose distinct style events and event-tick poses; styles=%s poses=%s" % [styles, poses])
	_check("P3-F01-T01", hit_ticks == [36, 63, 90], "native W5..19/J30/49/76 route lands at exact contact ticks; got %s" % str(hit_ticks))
	_check("P3-F01-T01", hold_ticks == [37, 38, 39, 64, 65, 66, 91, 92, 93], "receiver feedback holds exactly three ticks after each accepted contact; got %s" % str(hold_ticks))
	lab.queue_free(); await get_tree().process_frame

func _run_t02() -> void:
	var boundary: Dictionary = {}
	for tick in [14, 15, 20, 21, 22]:
		boundary[tick] = await _queue_boundary_trial(tick)
	_check("P3-F01-T02", boundary[14].get("queued_destination", "") == "" and boundary[14].get("decision") == "reject", "queue press before authored start is rejected")
	_check("P3-F01-T02", boundary[15].get("queued_destination", "") == "light_follow" and boundary[20].get("queued_destination", "") == "light_follow", "first and last authored queue ticks reserve follow-up")
	_check("P3-F01-T02", boundary[21].get("queued_destination", "") == "" and boundary[21].get("decision") == "reject", "exact queue end is half-open and rejects")
	_check("P3-F01-T02", boundary[22].get("queued_destination", "") == "" and boundary[22].get("decision") == "reject", "late queue press is rejected")

	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var runner: ActionRunner = player.action_runner
	var collector: Node = player.collector
	runner.reset("t02", collector)
	_press_collector(collector); _step(runner, 0, collector, true)
	for tick in range(1, 15): _step(runner, tick, collector, true)
	_press_collector(collector); _step(runner, 15, collector, true)
	var echo := InputEventKey.new(); echo.physical_keycode = KEY_J; echo.pressed = true; echo.echo = true
	collector.accept_input_event(echo)
	var echo_result := _step(runner, 16, collector, true)
	_check("P3-F01-T02", echo_result.queued_destination == &"light_follow" and not collector.peek_edges().any(func(edge: Dictionary) -> bool: return edge.get("action", "") == "attack" and edge.get("edge", "") == "pressed"), "echo press is ignored and preserves the existing reservation")
	_press_collector(collector); var repeated := _step(runner, 17, collector, true)
	_check("P3-F01-T02", repeated.last_decision.reason == "queue_already_reserved", "mash press is consumed without a second reservation")
	for tick in range(18, 24): _step(runner, tick, collector, true)
	_press_collector(collector)
	var queued_tick := _step(runner, 24, collector, true)
	_check("P3-F01-T02", queued_tick.action_id == &"light_follow" and queued_tick.last_decision.reason == "one_start_per_tick", "press on queued-start tick is rejected exactly once")
	runner.reset("sticky", collector)
	_press_collector(collector); _step(runner, 0, collector, true)
	for tick in range(1, 15): _step(runner, tick, collector, true)
	_press_collector(collector); _step(runner, 15, collector, true)
	for tick in range(16, 40): _step(runner, tick, collector, true)
	_press_collector(collector)
	var later := _step(runner, 40, collector, true)
	_check("P3-F01-T02", later.queued_destination == &"light_finish" and later.last_decision.reason == "authored_follow_up", "later J after a quiet queued-start step is accepted despite prior queued telemetry")
	for tick in range(41, 50): _step(runner, tick, collector, true)
	_press_collector(collector)
	var finisher_extra := _step(runner, 50, collector, true)
	_check("P3-F01-T02", finisher_extra.action_id == &"light_finish" and finisher_extra.queued_destination == &"" and finisher_extra.last_decision.reason in ["queue_ineligible", "one_start_per_tick"], "finisher cannot silently reserve a fourth hit")
	lab.queue_free(); await get_tree().process_frame

func _run_t03() -> void:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var runner: ActionRunner = player.action_runner
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _tick in 18: await get_tree().physics_frame
	_check("P3-F01-T03", runner.snapshot().action_id == &"light_opener", "real key path owns the active opener before queue interrupt")
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _tick in 2: await get_tree().physics_frame
	_check("P3-F01-T03", runner.queued_destination == &"light_follow", "interrupt trial begins with an actual reserved follow-up")
	player._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("P3-F01-T03", runner.snapshot().action_id == &"" and runner.snapshot().queued_destination == &"" and not player.melee_hitbox.is_feedback_held(), "focus interrupt clears action queue and local hold")
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _tick in 18: await get_tree().physics_frame
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _tick in 2: await get_tree().physics_frame
	var queued_before_death: StringName = runner.queued_destination
	receiver.apply_damage({"damage": 1000.0})
	var death_start: int = player.physics_tick
	while player.physics_tick < death_start + 30: await get_tree().physics_frame
	_check("P3-F01-T03", queued_before_death == &"light_follow" and runner.queued_destination == &"" and runner.last_decision.reason == "queued_destination_ineligible" and receiver.health <= 0.0 and receiver.hit_count == 1, "actual receiver death drops reservation without stale follow-up damage")
	_press_real(KEY_R, true); await get_tree().physics_frame; _press_real(KEY_R, false)
	await get_tree().physics_frame
	var selected_after_reset: Dictionary = lab.get_node("TargetSelector").get_selection_snapshot()
	_check("P3-F01-T03", is_equal_approx(receiver.health, 100.0) and receiver.hit_count == 0 and selected_after_reset.get("selected_id", 0) in [0, 101], "actual R input resets receiver health/hits and player target binding")
	for tick in range(1, 121):
		_inject_route_tick(lab, tick)
		await get_tree().physics_frame
	_check("P3-F01-T03", runner.instance_id >= 3 and receiver.hit_count == 3 and is_equal_approx(receiver.health, 62.0), "same lab after R executes a complete fresh three-hit route; instance=%s hits=%s health=%s" % [runner.instance_id, receiver.hit_count, receiver.health])
	lab.queue_free(); await get_tree().process_frame

func _run_t04() -> void:
	_check("P3-F01-T04", OPENER.max_correction_degrees <= 15.0 and OPENER.turn_windows == [Vector2(0.0, 0.05)], "correction is bounded and only authored at action start")
	var off := await _run_t04_positive_trial(false)
	var on := await _run_t04_positive_trial(true)
	_check("P3-F01-T04", off["accepted"] and on["accepted"], "same real input callback accepts an eligible off-axis hit with overlay off/on")
	_check("P3-F01-T04", off["damage"] == 10.0 and on["damage"] == 10.0 and off["hits"] == 1 and on["hits"] == 1, "overlay does not change authoritative damage or hit count")
	_check("P3-F01-T04", off["direction"].is_finite() and on["direction"].is_finite() and off["angle"] > 0.0 and on["angle"] > 0.0 and off["angle"] <= 15.0001 and on["angle"] <= 15.0001, "accepted latch is nonzero corrected direction capped at 15 degrees")
	_check("P3-F01-T04", off["debug_direction"].is_finite() and on["debug_direction"].is_finite() and off["debug_direction"].dot(off["direction"]) > 0.999 and on["debug_direction"].dot(on["direction"]) > 0.999, "world debug sphere direction matches the accepted latched direction")
	_check("P3-F01-T04", off["direction"].dot(on["direction"]) > 0.999 and off["style"] == on["style"], "overlay off/on produces the same style event and event direction")
	var dead := await _run_t04_control_trial(false, false)
	_check("P3-F01-T04", dead["hits"] == 0 and dead["event_empty"] and dead["raw_sample"], "actual dead receiver rejects contact while active debug sample remains raw-facing")
	var far := await _run_t04_control_trial(true, true)
	_check("P3-F01-T04", far["hits"] == 0 and far["event_empty"] and far["raw_sample"], "actual out-of-range target rejects contact while active debug sample remains raw-facing")

func _run_t04_positive_trial(overlay_visible: bool) -> Dictionary:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var candidate: Node3D = lab.get_node("Dummy")
	var overlay: Node = lab.get_node_or_null("CombatDebugOverlay")
	if lab.has_method("reset_p3_lab"): lab.reset_p3_lab()
	if overlay != null and overlay.has_method("set_overlay_visible"): overlay.set_overlay_visible(overlay_visible)
	var bearing: Vector3 = Vector3.FORWARD.normalized()
	candidate.global_position = player.motor.global_position + bearing
	var raw: Vector3 = bearing.rotated(Vector3.UP, deg_to_rad(18.0)).normalized()
	player.motor.facing = raw
	await get_tree().physics_frame
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	await get_tree().physics_frame
	player.motor.facing = raw.rotated(Vector3.UP, deg_to_rad(-35.0)).normalized()
	for _tick in 20: await get_tree().physics_frame
	var event: Dictionary = receiver.last_event
	var direction: Vector3 = event.get("latched_direction", Vector3.ZERO) as Vector3
	var angle := rad_to_deg(acos(clampf(raw.dot(direction.normalized()), -1.0, 1.0))) if direction.is_finite() and direction.length_squared() > 0.000001 else 180.0
	var result := {"accepted": not event.is_empty(), "damage": float(event.get("damage", -1.0)), "hits": receiver.hit_count, "style": StringName(event.get("style_event", &"")), "direction": direction.normalized(), "angle": angle, "debug_direction": _t04_raw_debug_direction(player)}
	lab.queue_free(); await get_tree().process_frame
	return result

func _run_t04_control_trial(receiver_enabled: bool, far_target: bool) -> Dictionary:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var candidate: Node3D = lab.get_node("Dummy")
	if lab.has_method("reset_p3_lab"): lab.reset_p3_lab()
	var bearing: Vector3 = Vector3.FORWARD.normalized()
	candidate.global_position = player.motor.global_position + bearing * (100.0 if far_target else 1.0)
	receiver.enabled = receiver_enabled
	var raw: Vector3 = bearing.rotated(Vector3.UP, deg_to_rad(18.0)).normalized()
	player.motor.facing = raw
	await get_tree().physics_frame
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _tick in 20: await get_tree().physics_frame
	var debug_direction: Vector3 = _t04_raw_debug_direction(player)
	var result := {"hits": receiver.hit_count, "event_empty": receiver.last_event.is_empty(), "raw_sample": debug_direction.is_finite() and debug_direction.length_squared() > 0.99 and debug_direction.dot(raw) > 0.999}
	lab.queue_free(); await get_tree().process_frame
	return result

func _t04_raw_debug_direction(player: Node) -> Vector3:
	var delta: Vector3 = player.melee_hitbox.last_debug_sphere - player.motor.global_position
	return delta.normalized() if delta.is_finite() and delta.length_squared() > 0.000001 else Vector3.ZERO

func _spawn_lab() -> Node:
	var packed := load(LAB_SCENE) as PackedScene
	var lab := packed.instantiate()
	add_child(lab)
	await get_tree().process_frame
	await get_tree().physics_frame
	return lab

func _queue_boundary_trial(press_tick: int) -> Dictionary:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var runner: ActionRunner = player.action_runner
	var collector: Node = player.collector
	runner.reset("boundary", collector)
	_press_collector(collector)
	_step(runner, 0, collector, true)
	for tick in range(1, press_tick): _step(runner, tick, collector, true)
	_press_collector(collector)
	var result := _step(runner, press_tick, collector, true)
	var row := {"queued_destination": String(result.get("queued_destination", "")), "decision": String(result.get("last_decision", {}).get("decision", "")), "reason": String(result.get("last_decision", {}).get("reason", ""))}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _until_action_window(player: Node, start: float, end: float) -> void:
	for _guard in 300:
		var snapshot: Dictionary = player.action_runner.snapshot()
		var elapsed := float(snapshot.get("elapsed_seconds", 0.0))
		if elapsed >= start and elapsed < end: return
		await get_tree().physics_frame

func _press_collector(collector: Node) -> void:
	var down := InputEventKey.new(); down.physical_keycode = KEY_J; down.pressed = true
	collector.accept_input_event(down)
	var up := InputEventKey.new(); up.physical_keycode = KEY_J; up.pressed = false
	collector.accept_input_event(up)

func _step(runner: ActionRunner, tick: int, collector: Node, target_available: bool) -> Dictionary:
	collector.advance_collector_ticks()
	return runner.step(tick, true, collector, target_available)

func _inject_route_tick(lab: Node, tick: int) -> void:
	lab._inject_tick_input(tick)
	# Deliver fixture input on its scheduled physics tick even during render catch-up.
	Input.flush_buffered_events()

func _press_real(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = keycode; event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = int(_case_assertions.get(case_id, 0)) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
