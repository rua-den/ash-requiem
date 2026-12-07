extends Node

const CLOCK_SCRIPT := preload("res://game/combat/local_hitstop.gd")
const HITBOX_SCRIPT := preload("res://game/combat/melee_hitbox.gd")
const HURTBOX_SCRIPT := preload("res://game/combat/hurtbox.gd")
const RECEIVER_SCRIPT := preload("res://game/combat/hit_receiver.gd")
const INPUT_SCRIPT := preload("res://game/player/player_input.gd")
const OPENER := preload("res://tests/fixtures/p2_f08/dummy_opener.tres")
const LAB_SCENE := preload("res://tests/scenarios/p2_f09_hitstop_lab.tscn")

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear(); _assertions = 0; _case_assertions.clear()
	await _run_t01(); await _run_t02(); await _run_t03(); await _run_t04()
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F09-T01", "P2-F09-T02", "P2-F09-T03", "P2-F09-T04"]:
		var failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id: failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": failures})
	return {"id": "p2_f09_hitstop_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	var tick := 100
	var invalid := CLOCK_SCRIPT.new()
	_check("P2-F09-T01", not invalid.is_held(0) and not invalid.request(0.0, tick) and not invalid.request(-0.1, tick) and not invalid.request(NAN, tick), "idle zero and invalid durations do not request feedback")
	_check("P2-F09-T01", invalid.request(0.025, tick) and invalid.deadline_tick == 102, "fractional duration rounds up to whole fixed ticks")
	var exact := CLOCK_SCRIPT.new()
	_check("P2-F09-T01", exact.request(0.05, tick) and exact.deadline_tick == 103 and not exact.is_held(tick) and exact.is_held(101) and exact.is_held(103) and not exact.is_held(104), "50 ms starts after contact and holds exactly three subsequent ticks")
	var overlap := CLOCK_SCRIPT.new()
	overlap.request(0.05, tick)
	var active_before := overlap.is_held(tick + 1)
	overlap.request(0.1, tick + 1)
	var active_after := overlap.is_held(tick + 1)
	_check("P2-F09-T01", active_before and active_after and overlap.deadline_tick == 107 and overlap.deadline_tick < tick + 3 + 6, "later positive requests extend to max deadline rather than summing durations")
	var reverse := CLOCK_SCRIPT.new()
	var reversed := CLOCK_SCRIPT.new()
	reverse.request(0.1, tick)
	reverse.request(0.05, tick)
	reversed.request(0.05, tick)
	reversed.request(0.1, tick)
	_check("P2-F09-T01", reverse.deadline_tick == reversed.deadline_tick and reverse.start_tick == reversed.start_tick, "same-tick request start and deadline order commutes")
	reverse.reset()
	_check("P2-F09-T01", not reverse.is_held(101) and reverse.deadline_tick == 0, "clock reset clears deadline")

func _run_t02() -> void:
	var setup := await _setup(Vector3.ZERO)
	var unrelated := _add_target(setup.root, 202, Vector3(5, 0, 0))
	await get_tree().physics_frame
	var action: CombatAction = OPENER.duplicate()
	action.payload = action.payload.duplicate(true)
	action.payload["hitstop_seconds"] = 0.05
	var events: Array[Dictionary] = setup.hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	await get_tree().physics_frame
	_check("P2-F09-T02", events.size() == 1 and setup.receiver.health == 90.0 and setup.hitbox.is_feedback_held() and setup.receiver.is_feedback_held() and not unrelated.is_feedback_held() and unrelated.health == 100.0, "accepted Area3D hit schedules only the struck participant pair")
	setup.hitbox.skip_held_step()
	_check("P2-F09-T02", setup.hitbox.last_sample_count == 0 and setup.receiver.hit_count == 1, "held attacker tick performs no query or duplicate damage")
	await get_tree().physics_frame
	_check("P2-F09-T02", not unrelated.is_feedback_held() and setup.receiver.is_feedback_held(), "unrelated receiver remains unheld during the real hit hold")
	setup.root.free()
	var off := await _setup(Vector3.ZERO)
	off.hitbox.feedback_enabled = false
	var off_action: CombatAction = OPENER.duplicate()
	off_action.payload = off_action.payload.duplicate(true)
	off_action.payload["hitstop_seconds"] = 0.05
	var off_event: Array[Dictionary] = off.hitbox.step_hit(off_action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F09-T02", off_event.size() == 1 and events[0] == off_event[0] and off.receiver.health == 90.0 and not off.hitbox.is_feedback_held() and not off.receiver.is_feedback_held(), "hitbox-only feedback opt-out preserves the exact accepted payload and damage")
	off.root.free()
	var miss := await _setup(Vector3(5, 0, 0))
	var miss_event: Array[Dictionary] = miss.hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	await get_tree().physics_frame
	_check("P2-F09-T02", miss_event.is_empty() and not miss.hitbox.is_feedback_held() and not miss.receiver.is_feedback_held() and miss.receiver.health == 100.0, "whiff does not start a current or future local hold")
	miss.root.free()

func _run_t03() -> void:
	var setup := await _setup(Vector3.ZERO)
	var action: CombatAction = OPENER.duplicate()
	action.payload = action.payload.duplicate(true)
	action.payload["hitstop_seconds"] = 0.05
	var hit: Array[Dictionary] = setup.hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var collector := INPUT_SCRIPT.new()
	collector.auto_advance = false
	add_child(collector)
	var w := InputEventKey.new(); w.physical_keycode = KEY_W; w.pressed = true
	var j := InputEventKey.new(); j.physical_keycode = KEY_J; j.pressed = true
	collector.accept_input_event(w); collector.accept_input_event(j)
	var initial_tick := collector.collector_tick
	for _index in 3:
		await get_tree().physics_frame
		collector.advance_collector_ticks()
		setup.hitbox.skip_held_step()
	var held_edges := collector.get_pending_edges()
	_check("P2-F09-T03", hit.size() == 1 and collector.collector_tick == initial_tick + 3 and held_edges.size() >= 2 and setup.hitbox.last_sample_count == 0, "collector and motor domain continue while attacker action/query is held")
	var consumed := collector.consume_edge(&"attack", "pressed", 0, collector.collector_tick)
	_check("P2-F09-T03", not consumed.is_empty() and collector.consume_edge(&"attack", "pressed", 0, collector.collector_tick).is_empty(), "new attack edge survives hold and is handled once")
	collector.reset_input()
	var old_j := InputEventKey.new(); old_j.physical_keycode = KEY_J; old_j.pressed = true
	collector.accept_input_event(old_j)
	collector.advance_collector_ticks(9)
	_check("P2-F09-T03", collector.get_pending_edges().is_empty(), "aged input expires under the existing eight-tick policy")
	collector.free(); setup.root.free()
	var lab := LAB_SCENE.instantiate()
	add_child(lab)
	await get_tree().process_frame; await get_tree().physics_frame
	var player: Node = lab.get_node("Player")
	var real_collector: Node = player.get_node("PlayerInput")
	var w_down := InputEventKey.new(); w_down.physical_keycode = KEY_W; w_down.pressed = true
	Input.parse_input_event(w_down)
	for _index in 15:
		await get_tree().physics_frame
	var w_up := InputEventKey.new(); w_up.physical_keycode = KEY_W; w_up.pressed = false
	Input.parse_input_event(w_up)
	var j_down := InputEventKey.new(); j_down.physical_keycode = KEY_J; j_down.pressed = true
	Input.parse_input_event(j_down)
	var held_frame := -1
	var held_instance := 0
	var held_elapsed := -1.0
	var collector_at_hold := 0
	var pending_sequence := -1
	var pending_during_hold := false
	var resumed_sample_count := -1
	var resumed_sequence := -1
	var elapsed_stable := true
	for frame in 45:
		await get_tree().physics_frame
		if held_frame >= 0 and not player.melee_hitbox.is_feedback_held():
			if player.melee_hitbox.last_sample_count > 0 and resumed_sample_count < 0:
				resumed_sample_count = player.melee_hitbox.last_sample_count
			var current_sequence := int(player.action_runner.snapshot().get("last_decision", {}).get("sequence", -1))
			if current_sequence == pending_sequence:
				resumed_sequence = current_sequence
		if player.melee_hitbox.is_feedback_held():
			if held_frame < 0:
				held_frame = frame
				held_instance = int(player.action_runner.snapshot().get("instance_id", 0))
				held_elapsed = float(player.action_runner.snapshot().get("elapsed_seconds", -1.0))
				collector_at_hold = real_collector.collector_tick
				var hold_k := InputEventKey.new(); hold_k.physical_keycode = KEY_K; hold_k.pressed = true
				Input.parse_input_event(hold_k)
				for edge in real_collector.get_pending_edges():
					if edge["action"] == "heavy_attack":
						pending_sequence = int(edge["sequence"])
						pending_during_hold = true
			else:
				elapsed_stable = elapsed_stable and is_equal_approx(float(player.action_runner.snapshot().get("elapsed_seconds", -2.0)), held_elapsed)
		var pending: Array[Dictionary] = real_collector.get_pending_edges()
		for edge in pending:
			if edge["action"] == "heavy_attack":
				pending_sequence = int(edge["sequence"])
				if held_frame >= 0 and player.melee_hitbox.is_feedback_held(): pending_during_hold = true
	for _index in 12:
		await get_tree().physics_frame
	var handled_once := true
	for edge in real_collector.get_pending_edges():
		if edge["action"] == "heavy_attack" and int(edge["sequence"]) == pending_sequence: handled_once = false
	_check("P2-F09-T03", held_frame >= 0 and collector_at_hold > 0 and held_instance > 0 and elapsed_stable and real_collector.collector_tick > collector_at_hold and pending_sequence > 0 and pending_during_hold and handled_once and resumed_sample_count == 1 and resumed_sequence == pending_sequence, "real Player runner path pauses action while collector timestamps and later handles the held-time edge once held=%d instance=%d elapsed=%.3f collector=%d/%d seq=%d resumed_seq=%d sample=%d pending_during_hold=%s handled=%s hits=%d" % [held_frame, held_instance, held_elapsed, collector_at_hold, real_collector.collector_tick, pending_sequence, resumed_sequence, resumed_sample_count, pending_during_hold, handled_once, int(lab.get_node("Dummy/HitReceiver").hit_count)])
	player.reset_player()
	real_collector.reset_input()
	player.melee_hitbox.local_hitstop.request(0.2, Engine.get_physics_frames())
	await get_tree().physics_frame
	var aged_j := InputEventKey.new(); aged_j.physical_keycode = KEY_J; aged_j.pressed = true
	Input.parse_input_event(aged_j)
	real_collector.accept_input_event(aged_j)
	var aged_available := false
	for edge in real_collector.get_pending_edges():
		if edge["action"] == "attack": aged_available = true
	for _index in 12:
		await get_tree().physics_frame
	_check("P2-F09-T03", aged_available and real_collector.get_pending_edges().is_empty() and not player.melee_hitbox.is_feedback_held() and int(player.action_runner.snapshot().get("instance_id", 0)) == 0, "a real participant hold longer than eight collector ticks expires the edge without starting a stale action pending=%d held=%s instance=%d" % [real_collector.get_pending_edges().size(), player.melee_hitbox.is_feedback_held(), int(player.action_runner.snapshot().get("instance_id", 0))])
	lab.free(); await get_tree().physics_frame

func _run_t04() -> void:
	var setup := await _setup(Vector3.ZERO)
	var action: CombatAction = OPENER.duplicate()
	action.payload = action.payload.duplicate(true)
	action.payload["hitstop_seconds"] = 0.05
	setup.hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var unrelated := _add_target(setup.root, 303, Vector3(5, 0, 0))
	unrelated.request_feedback(0.05, Engine.get_physics_frames())
	setup.hitbox.reset()
	setup.receiver.reset_health()
	_check("P2-F09-T04", not setup.hitbox.is_feedback_held() and setup.hitbox.snapshot()["registry_size"] == 0 and setup.receiver.health == 100.0 and not setup.receiver.is_feedback_held() and setup.receiver.reaction_tick == 0, "reset clears attacker and receiver local state without stale registry")
	await get_tree().physics_frame
	_check("P2-F09-T04", unrelated.is_feedback_held() and Engine.time_scale == 1.0, "unrelated participant and global engine scale are unaffected")
	var collector := INPUT_SCRIPT.new()
	collector.auto_advance = false
	add_child(collector)
	var j := InputEventKey.new(); j.physical_keycode = KEY_J; j.pressed = true
	collector.accept_input_event(j)
	collector.reset_input()
	collector.accept_input_event(j)
	_check("P2-F09-T04", collector.get_pending_edges().size() == 1 and not collector.get_pending_edges()[0]["edge"].is_empty(), "fresh restart requires and accepts a fresh edge")
	collector.free(); setup.root.free()
	var lab := LAB_SCENE.instantiate()
	add_child(lab)
	await get_tree().process_frame; await get_tree().physics_frame
	var player: Node = lab.get_node("Player")
	var real_collector: Node = player.get_node("PlayerInput")
	var w_down := InputEventKey.new(); w_down.physical_keycode = KEY_W; w_down.pressed = true
	Input.parse_input_event(w_down)
	for _index in 15:
		await get_tree().physics_frame
	var w_up := InputEventKey.new(); w_up.physical_keycode = KEY_W; w_up.pressed = false
	Input.parse_input_event(w_up)
	var j_down := InputEventKey.new(); j_down.physical_keycode = KEY_J; j_down.pressed = true
	Input.parse_input_event(j_down)
	var held_before_reset := false
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	for _index in 30:
		await get_tree().physics_frame
		held_before_reset = held_before_reset or player.melee_hitbox.is_feedback_held()
		if held_before_reset: break
	var render_before := int(lab.render_frame)
	lab.reset_f09_lab()
	await get_tree().physics_frame
	var reset_clear: bool = not player.melee_hitbox.is_feedback_held() and int(player.action_runner.snapshot().get("instance_id", 0)) == 0 and receiver.hit_count == 0 and receiver.health == 100.0
	var fresh_w := InputEventKey.new(); fresh_w.physical_keycode = KEY_W; fresh_w.pressed = true
	Input.parse_input_event(fresh_w)
	for _index in 15:
		await get_tree().physics_frame
	var fresh_w_up := InputEventKey.new(); fresh_w_up.physical_keycode = KEY_W; fresh_w_up.pressed = false
	Input.parse_input_event(fresh_w_up)
	var fresh_j := InputEventKey.new(); fresh_j.physical_keycode = KEY_J; fresh_j.pressed = true
	Input.parse_input_event(fresh_j)
	for _index in 35:
		await get_tree().physics_frame
	_check("P2-F09-T04", held_before_reset and reset_clear and receiver.hit_count == 1 and receiver.health == 90.0 and int(lab.render_frame) > render_before, "real Player reset clears held state and fresh collector attack restarts one normal hit while HUD/render continues held=%s reset=%s hits=%d health=%.1f render=%d/%d" % [held_before_reset, reset_clear, receiver.hit_count, receiver.health, lab.render_frame, render_before])
	lab.free(); await get_tree().physics_frame

func _setup(hurt_position: Vector3) -> Dictionary:
	var root := Node3D.new(); add_child(root)
	var receiver := RECEIVER_SCRIPT.new() as HitReceiver
	receiver.name = "HitReceiver"; receiver.receiver_id = 101; receiver.team_id = 2; receiver.max_health = 100.0
	root.add_child(receiver)
	var hurtbox := HURTBOX_SCRIPT.new() as Hurtbox
	hurtbox.receiver_path = NodePath("../HitReceiver"); hurtbox.collision_layer = 1 << 4; hurtbox.collision_mask = 0
	root.add_child(hurtbox)
	var shape := CollisionShape3D.new(); var sphere := SphereShape3D.new(); sphere.radius = 0.3; shape.shape = sphere; hurtbox.add_child(shape); hurtbox.position = hurt_position
	var hitbox := HITBOX_SCRIPT.new() as MeleeHitbox
	hitbox.attacker_receiver_id = 1; hitbox.attacker_team = 1; root.add_child(hitbox)
	await get_tree().process_frame; await get_tree().physics_frame; await get_tree().physics_frame
	return {"root": root, "receiver": receiver, "hurtbox": hurtbox, "hitbox": hitbox}

func _add_target(root: Node3D, receiver_id: int, position: Vector3) -> HitReceiver:
	var receiver := RECEIVER_SCRIPT.new() as HitReceiver
	receiver.name = "Receiver%d" % receiver_id; receiver.receiver_id = receiver_id; receiver.team_id = 2; receiver.max_health = 100.0; root.add_child(receiver)
	var hurtbox := HURTBOX_SCRIPT.new() as Hurtbox
	hurtbox.receiver_path = NodePath("../%s" % receiver.name); hurtbox.collision_layer = 1 << 4; root.add_child(hurtbox)
	var shape := CollisionShape3D.new(); var sphere := SphereShape3D.new(); sphere.radius = 0.3; shape.shape = sphere; hurtbox.add_child(shape); hurtbox.position = position
	return receiver

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
