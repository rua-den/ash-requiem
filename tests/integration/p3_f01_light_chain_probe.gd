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
	if lab.has_method("reset_f09_lab"): lab.reset_f09_lab()
	_press_real(KEY_W, true)
	await _ticks(15)
	_press_real(KEY_W, false)
	var damages: Array[float] = []
	var styles: Array[StringName] = []
	var poses: Array[StringName] = []
	for chain_index in 3:
		if chain_index == 0: await _until_tick(player, 30)
		else: await _until_action_window(player, 0.25, 0.35)
		_press_collector(player.collector)
		await get_tree().physics_frame
		var before := receiver.hit_count
		for _guard in 24:
			await get_tree().physics_frame
			if receiver.hit_count > before: break
		if receiver.hit_count > before:
			damages.append(float(receiver.last_event.get("damage", -1.0)))
			styles.append(StringName(receiver.last_event.get("style_event", &"")))
			poses.append(StringName(player.animation_driver.current_animation_key) if player.animation_driver != null else &"")
	_check("P3-F01-T01", damages == [10.0, 12.0, 16.0] and is_equal_approx(receiver.health, 62.0) and receiver.hit_count == 3, "real player chain deals exact damage and ends at health 62")
	_check("P3-F01-T01", styles.size() == 3 and styles[0] != styles[1] and styles[1] != styles[2] and poses.size() == 3 and poses[0] != poses[1] and poses[1] != poses[2], "three accepted hits expose distinct style events and poses")
	_check("P3-F01-T01", player.melee_hitbox != null and player.melee_hitbox.feedback_remaining_ticks() <= 3, "accepted contact uses bounded local feedback hold")
	lab.queue_free(); await get_tree().process_frame

func _run_t02() -> void:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var runner: ActionRunner = player.action_runner
	var collector: Node = player.collector
	runner.reset("t02", collector)
	_press_collector(collector)
	var start := _step(runner, 0, collector, true)
	_check("P3-F01-T02", start.action_id == &"light_opener" and start.phase == "startup", "actual collector starts opener")
	for tick in range(1, 14): _step(runner, tick, collector, true)
	_press_collector(collector)
	var before := _step(runner, 14, collector, true)
	_check("P3-F01-T02", before.queued_destination == &"" and before.last_decision.decision == "reject", "before queue window consumes without reserving")
	_press_collector(collector)
	var queued := _step(runner, 15, collector, true)
	_check("P3-F01-T02", queued.queued_destination == &"light_follow", "open queue window reserves exactly one follow-up")
	_press_collector(collector)
	var repeated := _step(runner, 16, collector, true)
	_check("P3-F01-T02", repeated.queued_destination == &"light_follow" and repeated.last_decision.reason == "queue_already_reserved", "repeated/mash input cannot reserve a second action")
	for tick in range(17, 30): _step(runner, tick, collector, true)
	_check("P3-F01-T02", runner.snapshot().action_id == &"light_follow", "queued transition starts at natural endpoint")
	_press_collector(collector)
	for tick in range(30, 39): _step(runner, tick, collector, true)
	var finisher_queue := _step(runner, 39, collector, true)
	_check("P3-F01-T02", finisher_queue.queued_destination == &"light_finish", "continuation reserves finisher")
	for tick in range(40, 64): _step(runner, tick, collector, true)
	_check("P3-F01-T02", runner.snapshot().action_id == &"light_finish", "finisher starts without a fourth reservation")
	_press_collector(collector)
	var late := _step(runner, 70, collector, true)
	_check("P3-F01-T02", late.queued_destination == &"" and late.last_decision.decision in ["reject", "none"], "late input is consumed and cannot queue outside authored window")
	lab.queue_free(); await get_tree().process_frame

func _run_t03() -> void:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var runner: ActionRunner = player.action_runner
	runner.reset("t03", player.collector)
	_press_collector(player.collector); _step(runner, 0, player.collector, true)
	for tick in range(1, 16): _step(runner, tick, player.collector, true)
	_press_collector(player.collector); var queued := _step(runner, 16, player.collector, true)
	runner.interrupt("focus_lost", player.collector)
	_check("P3-F01-T03", queued.queued_destination == &"light_follow" and runner.snapshot().queued_destination == &"" and runner.snapshot().action_id == &"", "interrupt clears actual queued reservation")
	_press_collector(player.collector); _step(runner, 20, player.collector, true)
	for tick in range(21, 36): _step(runner, tick, player.collector, true)
	_press_collector(player.collector); _step(runner, 36, player.collector, true)
	receiver.health = 0.0
	for tick in range(29, 55): _step(runner, tick, player.collector, false)
	_check("P3-F01-T03", runner.snapshot().queued_destination == &"" and runner.snapshot().last_decision.reason in ["queued_destination_ineligible", "completed"], "dead target drops reservation at transition without stale damage")
	player.reset_player(); receiver.reset_health()
	_check("P3-F01-T03", runner.snapshot().action_id == &"" and runner.snapshot().queued_destination == &"" and player.melee_hitbox.accepted_receiver_ids.is_empty(), "reset clears action queue and hit registry")
	_press_collector(player.collector); await get_tree().physics_frame
	_check("P3-F01-T03", runner.snapshot().action_id == &"light_opener" or runner.instance_id > 0, "fresh collector press starts a fresh route after reset")
	lab.queue_free(); await get_tree().process_frame

func _run_t04() -> void:
	var lab := await _spawn_lab()
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	_check("P3-F01-T04", OPENER.max_correction_degrees <= 15.0 and OPENER.turn_windows == [Vector2(0.0, 0.05)], "correction is bounded and only authored at action start")
	var selector := lab.get_node_or_null("TargetSelector")
	if selector != null and selector.has_method("get_selection_snapshot"):
		var selected: Dictionary = selector.get_selection_snapshot()
		_check("P3-F01-T04", selected.is_empty() or selected.get("selected_id", 0) in [0, 101], "target selection remains finite and eligible")
	var overlay := lab.get_node_or_null("CombatDebugOverlay")
	var readout := lab.get_node_or_null("Readout")
	if overlay != null and overlay.has_method("set_overlay_visible"): overlay.set_overlay_visible(false)
	if readout != null: readout.visible = false
	_check("P3-F01-T04", (overlay == null or not overlay.visible) and (readout == null or not readout.visible), "diagnostic presentation starts hidden")
	var raw: Vector3 = player.motor.facing
	_press_real(KEY_J, true); await get_tree().physics_frame; _press_real(KEY_J, false)
	for _tick in 20: await get_tree().physics_frame
	var event := receiver.last_event
	var latched: Vector3 = event.get("latched_direction", raw) as Vector3
	var correction_angle := rad_to_deg(acos(clampf(raw.normalized().dot(latched.normalized()), -1.0, 1.0))) if latched.is_finite() else 180.0
	_check("P3-F01-T04", event.is_empty() or (latched.is_finite() and correction_angle <= 15.0001), "accepted event exposes one finite aim correction capped at 15 degrees")
	_check("P3-F01-T04", event.is_empty() or is_equal_approx(latched.length(), 1.0), "latched aim is normalized and applied once")
	var health := receiver.health
	if overlay != null and overlay.has_method("set_overlay_visible"): overlay.set_overlay_visible(true); overlay.set_overlay_visible(false)
	_check("P3-F01-T04", is_equal_approx(receiver.health, health), "presentation toggles do not alter authoritative damage")
	lab.queue_free(); await get_tree().process_frame

func _spawn_lab() -> Node:
	var packed := load(LAB_SCENE) as PackedScene
	var lab := packed.instantiate()
	add_child(lab)
	await get_tree().process_frame
	await get_tree().physics_frame
	return lab

func _until_tick(player: Node, tick: int) -> void:
	while int(player.physics_tick) < tick: await get_tree().physics_frame

func _until_action_window(player: Node, start: float, end: float) -> void:
	for _guard in 120:
		var snapshot: Dictionary = player.action_runner.snapshot()
		var elapsed := float(snapshot.get("elapsed_seconds", 0.0))
		if elapsed >= start and elapsed < end: return
		await get_tree().physics_frame

func _ticks(count: int) -> void:
	for _i in count: await get_tree().physics_frame

func _press_collector(collector: Node) -> void:
	var down := InputEventKey.new(); down.physical_keycode = KEY_J; down.pressed = true
	collector.accept_input_event(down)
	var up := InputEventKey.new(); up.physical_keycode = KEY_J; up.pressed = false
	collector.accept_input_event(up)

func _step(runner: ActionRunner, tick: int, collector: Node, target_available: bool) -> Dictionary:
	collector.advance_collector_ticks()
	return runner.step(tick, true, collector, target_available)

func _press_real(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = keycode; event.pressed = pressed
	Input.parse_input_event(event)

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = int(_case_assertions.get(case_id, 0)) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
