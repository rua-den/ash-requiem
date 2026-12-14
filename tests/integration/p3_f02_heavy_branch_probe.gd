extends Node

const LAB_SCENE := "res://tests/scenarios/p3_f02_heavy_branch_lab.tscn"
const HEAVY := preload("res://game/combat/light_chain/heavy_finish.tres")
const ANIMATIONS := preload("res://game/combat/light_chain/heavy_finish_animation.tres")
var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}
var _trace: Dictionary = {}

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear(); _assertions = 0; _case_assertions.clear(); _trace.clear()
	await _run_t01(); await _run_t02(); await _run_t03()
	var cases: Array[Dictionary] = []
	for id in ["P3-F02-T01", "P3-F02-T02", "P3-F02-T03"]:
		var rows: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == id: rows.append(failure)
		cases.append({"id":id, "status":"PASS" if rows.is_empty() else "FAIL", "assertions":_case_assertions.get(id, 0), "failures":rows, "trace":_trace.get(id, [])})
	return {"id":"p3_f02_heavy_branch_probe", "status":"PASS" if _failures.is_empty() else "FAIL", "assertions":_assertions, "failures":_failures, "cases":cases}

func _run_t01() -> void:
	_check("P3-F02-T01", HEAVY.action_id == &"heavy_finish" and is_equal_approx(HEAVY.startup_seconds, 0.2) and is_equal_approx(HEAVY.active_seconds, 0.1) and is_equal_approx(HEAVY.recovery_seconds, 0.3), "heavy timing and identity are authored")
	_check("P3-F02-T01", HEAVY.hit_windows == [Vector2(0.2, 0.3)] and HEAVY.payload[&"damage"] == 24.0 and HEAVY.payload[&"hitstop_seconds"] == 0.1, "heavy window, damage and hitstop are exact")
	_check("P3-F02-T01", ANIMATIONS.resource_name == "heavy_finish_anim" and is_equal_approx(ANIMATIONS.length, 0.6), "heavy animation is present")
	var light := await _route(false); var heavy := await _route(true)
	_trace["P3-F02-T01"] = [light, heavy]
	_check("P3-F02-T01", light.damages == [10.0, 12.0, 16.0] and is_equal_approx(light.health, 62.0), "live J/J/J control preserves exact damage and HP trace=%s" % str(light))
	_check("P3-F02-T01", heavy.damages == [10.0, 12.0, 24.0] and is_equal_approx(heavy.health, 54.0), "live J/J/K branch deals exact heavy damage trace=%s" % str(heavy))
	_check("P3-F02-T01", light.instances.size() == 3 and heavy.instances.size() == 3 and light.instances.all(func(x): return x > 0) and heavy.instances.all(func(x): return x > 0), "routes use unique action instances")
	_check("P3-F02-T01", light.event_ids.size() == 3 and heavy.event_ids.size() == 3 and light.event_ids.all(func(x): return x > 0) and heavy.event_ids.all(func(x): return x > 0), "accepted contacts expose nonzero attack-instance IDs")
	_check("P3-F02-T01", light.styles == [&"light_opener_hit", &"light_follow_hit", &"light_finish_hit"] and heavy.styles[-1] == &"heavy_finish_hit", "heavy reaction/style is distinct and light style is unchanged")

func _run_t02() -> void:
	var boundaries: Array[Dictionary] = []
	for t in [14, 15, 20, 21]: boundaries.append(await _boundary(t))
	var live_boundaries: Array[Dictionary] = []
	for t in [74, 75, 80, 81]: live_boundaries.append(await _live_boundary(t))
	var semantics: Array[Dictionary] = []
	for label in ["neutral", "opener", "finisher", "held", "echo", "repress", "mash"]: semantics.append(await _semantics(label))
	var hitstop := await _live_hitstop_edges()
	_trace["P3-F02-T02"] = {"boundaries": boundaries, "live_boundaries": live_boundaries, "semantics": semantics, "hitstop": hitstop}
	var b := {}; for row in boundaries: b[row.local_tick] = row
	_check("P3-F02-T02", b[14].action == "light_follow" and b[14].decision == "reject", "tick 14 early K is consumed without buffering: %s" % str(b[14]))
	_check("P3-F02-T02", b[15].action == "heavy_finish" and b[20].action == "heavy_finish" and b[21].action == "light_follow" and b[21].decision == "reject", "15/20 inclusive and 21 exclusive boundaries: %s" % str(b))
	var live := {}; for row in live_boundaries: live[row.physics_tick] = row
	var expected_live := {74: {"action":"light_follow", "instance":2, "source":13.0 / 60.0}, 75: {"action":"heavy_finish", "instance":3, "source":14.0 / 60.0}, 80: {"action":"heavy_finish", "instance":3, "source":19.0 / 60.0}, 81: {"action":"light_follow", "instance":2, "source":20.0 / 60.0}}
	for expected_tick in expected_live:
		var row: Dictionary = live.get(expected_tick, {})
		var expected: Dictionary = expected_live[expected_tick]
		_check("P3-F02-T02", row.get("relative_consume_tick", -1) == expected_tick and row.get("consumed_action", "") == expected.action and row.get("start_instance", 0) == expected.instance and row.get("source_elapsed", -1.0) == expected.source and int(row.get("edge_sequence", -1)) > 0 and int(row.get("consume_collector_tick", -1)) >= int(row.get("press_collector_tick", 0)), "live boundary %d records measured source, ordered edge and relative consumption clock: %s" % [expected_tick, str(row)])
	_check("P3-F02-T02", hitstop.hitstop_seen and hitstop.during_hold_seen and hitstop.during.action == "light_follow" and hitstop.during.consumed and hitstop.during.reason == "cancel_ineligible" and hitstop.after.action == "light_follow" and hitstop.after.consumed and hitstop.after.reason == "cancel_ineligible" and hitstop.during_seq > 0 and hitstop.after_seq > hitstop.during_seq and hitstop.after.press_collector_tick > hitstop.during.press_collector_tick and hitstop.after.consume_collector_tick >= hitstop.after.press_collector_tick and hitstop.no_heavy_after, "K during local hitstop has an exact pending seq and first post-hold rejection; fresh K is separately consumed/rejected with no delayed start: %s" % str(hitstop))
	var by_label := {}; for row in semantics: by_label[row.label] = row
	_check("P3-F02-T02", by_label["neutral"].reason == "neutral_ineligible", "neutral K is rejected: %s" % str(by_label["neutral"]))
	_check("P3-F02-T02", by_label["opener"].reason == "cancel_ineligible", "opener K is rejected: %s" % str(by_label["opener"]))
	_check("P3-F02-T02", by_label["finisher"].before_action == "light_follow" and by_label["finisher"].action == "light_finish", "finisher remains light and owns K rejection: %s" % str(by_label["finisher"]))
	_check("P3-F02-T02", by_label["held"].action != "heavy_finish" and by_label["echo"].action != "heavy_finish", "held and echo presses do not start heavy: %s" % str(by_label))
	_check("P3-F02-T02", by_label["repress"].early_action == "light_follow" and by_label["repress"].early_reason == "cancel_ineligible" and by_label["repress"].early_seq > 0 and by_label["repress"].action == "heavy_finish" and by_label["repress"].fresh_seq > by_label["repress"].early_seq and by_label["repress"].action_instance > 0 and by_label["mash"].action == "heavy_finish", "early local-14 K rejects, then a fresh local-16 repress uniquely starts heavy: %s" % str(by_label))

func _run_t03() -> void:
	var live_rows := await _live_cleanup_rows()
	print("P3F02_LIVE " + JSON.stringify(live_rows))
	var priority_jk := await _same_clean(["J", "K"])
	var priority_kj := await _same_clean(["K", "J"])
	var reserved := await _reservation_clean(true)
	var reserved_invalid := await _reservation_clean(true, false, true)
	var queued_start := await _queued_start_clean()
	_trace["P3-F02-T03-live"] = live_rows
	_trace["P3-F02-T03"] = [priority_jk, priority_kj, reserved, reserved_invalid, queued_start]
	_check("P3-F02-T03", priority_jk.press_edges.size() == 2 and priority_kj.press_edges.size() == 2 and priority_jk.press_edges[0].action == "attack" and priority_jk.press_edges[1].action == "heavy_attack" and priority_kj.press_edges[0].action == "heavy_attack" and priority_kj.press_edges[1].action == "attack" and priority_jk.press_edges[0].sequence < priority_jk.press_edges[1].sequence and priority_kj.press_edges[0].sequence < priority_kj.press_edges[1].sequence and priority_jk.before_instance > 0 and priority_kj.before_instance > 0 and priority_jk.instance == priority_jk.before_instance + 1 and priority_kj.instance == priority_kj.before_instance + 1 and priority_jk.before_queue == "" and priority_kj.before_queue == "" and priority_jk.action == "heavy_finish" and priority_kj.action == "heavy_finish" and priority_jk.queue == "" and priority_kj.queue == "", "same-step J/K and K/J trace ordered edges, one instance increment and empty queues while prioritizing K: %s / %s" % [priority_jk, priority_kj])
	_check("P3-F02-T03", reserved.before.queue == "light_finish" and reserved.before.local_tick >= 14 and reserved.action == "heavy_finish" and reserved.queue == "" and reserved.edge_sequences.size() == 2, "earlier J reservation exists before eligible K and K clears it with ordered edges: %s" % str(reserved))
	_check("P3-F02-T03", reserved_invalid.before.queue == "light_finish" and reserved_invalid.action == "light_follow" and reserved_invalid.queue == "light_finish", "ineligible K preserves the valid J reservation: %s" % str(reserved_invalid))
	_check("P3-F02-T03", queued_start.before.queue == "light_finish" and queued_start.before.local_tick >= 15 and queued_start.action == "light_finish" and queued_start.precondition == "light_follow" and queued_start.reason == "one_start_per_tick", "queued light owns the natural-start step and rejects K without heavy replacement: %s" % str(queued_start))
	for row in live_rows:
		_check("P3-F02-T03", row.get("pass", false), "live cleanup witness: %s" % str(row))

func _route(heavy: bool) -> Dictionary:
	var lab := await _spawn(); var player: Node = lab.get_node("Player"); var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver"); var damages: Array = []; var styles: Array = []; var instances: Array = []; var event_ids: Array = []; var last := 0; var before := 0
	for tick in range(1, 121):
		lab.p3_f02_light_replay = not heavy; lab._inject_tick_input(tick); Input.flush_buffered_events(); await get_tree().physics_frame
		var snap: Dictionary = player.action_runner.snapshot(); var inst := int(snap.get("instance_id", 0)); if inst > 0 and inst != last: instances.append(inst); last = inst
		if receiver.hit_count > before:
			for _n in receiver.hit_count - before:
				damages.append(float(receiver.last_event.get("damage", -1))); styles.append(StringName(receiver.last_event.get("style_event", &""))); event_ids.append(int(receiver.last_event.get("attack_instance", 0)))
			before = receiver.hit_count
	var result := {"damages":damages, "styles":styles, "instances":instances, "event_ids":event_ids, "health":receiver.health}
	lab.queue_free(); await get_tree().process_frame; return result

func _boundary(local_tick: int) -> Dictionary:
	var lab := await _spawn(); var p: Node = lab.get_node("Player"); var r: ActionRunner = p.action_runner; var c: Node = p.collector; var x: Dictionary
	r.reset("boundary", c); _press(c, KEY_J); _step(r, 0, c, true)
	for a in range(1, 15): _step(r, a, c, true)
	_press(c, KEY_J); _step(r, 15, c, true)
	for b in range(16, 25): _step(r, b, c, true)
	for d in range(1, local_tick): _step(r, 24+d, c, true)
	_press(c, KEY_K); x = _step(r, 24+local_tick, c, true)
	var row := {"local_tick":local_tick, "action":String(x.action_id), "decision":String(x.last_decision.get("decision", "")), "reason":String(x.last_decision.get("reason", "")), "queue":String(x.queued_destination), "collector_tick":c.collector_tick, "elapsed":x.elapsed_seconds}; lab.queue_free(); await get_tree().process_frame; return row

func _live_boundary(physics_tick: int) -> Dictionary:
	var lab := await _spawn()
	var p: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var local_tick := physics_tick - 60
	var target_elapsed := float(local_tick - 1) / 60.0
	var before_elapsed := -1.0
	var opener_start_tick := -1
	var absolute_press_tick := -1
	var absolute_consume_tick := -1
	var edge_sequence := -1
	var press_collector_tick := -1
	var consume_collector_tick := -1
	var start_instance := 0
	var after := {}
	for tick in range(1, 140):
		_inject_light_setup(lab, tick)
		var before: Dictionary = p.action_runner.snapshot()
		if opener_start_tick < 0 and String(before.action_id) == "light_opener": opener_start_tick = p.physics_tick
		if absolute_press_tick < 0 and String(before.action_id) == "light_follow" and is_equal_approx(float(before.elapsed_seconds), target_elapsed):
			before_elapsed = float(before.elapsed_seconds)
			absolute_press_tick = p.physics_tick + 1
			press_collector_tick = p.collector.collector_tick
			_press_collector(p.collector, KEY_K, true)
			for edge in p.collector.peek_edges():
				if edge.action == "heavy_attack" and edge.edge == "pressed": edge_sequence = int(edge.sequence)
		await get_tree().physics_frame
		if absolute_press_tick == p.physics_tick:
			_press_collector(p.collector, KEY_K, false)
		var s_now: Dictionary = p.action_runner.snapshot()
		if edge_sequence >= 0 and consume_collector_tick < 0 and int(s_now.last_decision.get("sequence", -1)) == edge_sequence:
			consume_collector_tick = p.collector.collector_tick
			start_instance = int(s_now.instance_id)
			absolute_consume_tick = p.physics_tick
			after = s_now
		if absolute_consume_tick >= 0: break
	var s: Dictionary = p.action_runner.snapshot()
	var relative_press_tick := 30 + absolute_press_tick - opener_start_tick
	var relative_consume_tick := 30 + absolute_consume_tick - opener_start_tick
	var row := {"physics_tick":relative_press_tick, "absolute_press_tick":absolute_press_tick, "absolute_consume_tick":absolute_consume_tick, "opener_start_tick":opener_start_tick, "local_tick":local_tick, "source_elapsed":before_elapsed, "before_plus_one":before_elapsed + 1.0 / 60.0, "action":String(s.action_id), "decision":String(s.last_decision.get("decision", "")), "reason":String(s.last_decision.get("reason", "")), "queue":String(s.queued_destination), "collector_tick":p.collector.collector_tick, "elapsed":s.elapsed_seconds, "hits":receiver.hit_count, "edge_sequence":edge_sequence, "press_collector_tick":press_collector_tick, "consume_collector_tick":consume_collector_tick, "start_instance":start_instance, "consumed_action":String(after.get("action_id", "")), "relative_consume_tick":relative_consume_tick}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _live_hitstop_edges() -> Dictionary:
	var lab := await _spawn()
	var p: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var during := {"action":"", "consumed":false, "reason":"", "press_collector_tick":-1, "consume_collector_tick":-1, "physics_tick":-1}
	var after := {"action":"", "consumed":false, "reason":"", "press_collector_tick":-1, "consume_collector_tick":-1, "physics_tick":-1}
	var during_seq := -1
	var after_seq := -1
	var during_source_elapsed := -1.0
	var during_hold_seen := false
	var after_source_elapsed := -1.0
	var no_heavy_after := true
	for tick in range(1, 100):
		_inject_light_setup(lab, tick)
		if p.melee_hitbox.is_feedback_held() and p.action_runner.current_action_id == &"light_follow" and during_seq < 0:
			during_hold_seen = true
			during_source_elapsed = float(p.action_runner.snapshot().elapsed_seconds)
			during.press_collector_tick = p.collector.collector_tick
			_press_collector(p.collector, KEY_K, true)
			for edge in p.collector.peek_edges():
				if edge.action == "heavy_attack" and edge.edge == "pressed": during_seq = int(edge.sequence)
			_press_collector(p.collector, KEY_K, false)
		elif during.consumed and after_seq < 0 and not p.melee_hitbox.is_feedback_held():
			after_source_elapsed = float(p.action_runner.snapshot().elapsed_seconds)
			after.press_collector_tick = p.collector.collector_tick
			_press_collector(p.collector, KEY_K, true)
			for edge in p.collector.peek_edges():
				if edge.action == "heavy_attack" and edge.edge == "pressed": after_seq = int(edge.sequence)
			_press_collector(p.collector, KEY_K, false)
		await get_tree().physics_frame
		var s: Dictionary = p.action_runner.snapshot()
		for edge in p.collector.peek_edges():
			if edge.action != "heavy_attack" or edge.edge != "pressed": continue
			if int(edge.tick) <= 64 and during_seq < 0:
				during_seq = int(edge.sequence); during.press_collector_tick = int(edge.tick)
			elif int(edge.tick) >= 68 and after_seq < 0:
				after_seq = int(edge.sequence); after.press_collector_tick = int(edge.tick)
		if during_seq > 0 and not during.consumed and int(s.last_decision.get("sequence", -1)) == during_seq:
			during.consumed = true; during.consume_collector_tick = p.collector.collector_tick; during.action = String(s.action_id); during.reason = String(s.last_decision.get("reason", "")); during.physics_tick = p.physics_tick
		if after_seq > 0 and not after.consumed and int(s.last_decision.get("sequence", -1)) == after_seq:
			after.consumed = true; after.consume_collector_tick = p.collector.collector_tick; after.action = String(s.action_id); after.reason = String(s.last_decision.get("reason", "")); after.physics_tick = p.physics_tick
		if during.consumed and p.action_runner.current_action_id == &"heavy_finish": no_heavy_after = false
	var result := {"during":during, "after":after, "during_seq":during_seq, "after_seq":after_seq, "hitstop_seen":receiver.hit_count > 0, "during_hold_seen":during_hold_seen, "during_source_elapsed":during_source_elapsed, "after_source_elapsed":after_source_elapsed, "no_heavy_after":no_heavy_after}
	lab.queue_free()
	await get_tree().process_frame
	return result

func _inject_light_setup(lab: Node, tick: int) -> void:
	if tick == 5: lab._schedule_key(tick, KEY_W, true)
	if tick == 20: lab._schedule_key(tick, KEY_W, false)
	for attack_tick in [30, 49]:
		if tick == attack_tick: lab._schedule_key(tick, KEY_J, true)
		if tick == attack_tick + 1: lab._schedule_key(tick, KEY_J, false)

func _semantics(label: String) -> Dictionary:
	var lab := await _spawn()
	var p: Node = lab.get_node("Player")
	var r: ActionRunner = p.action_runner
	var c: Node = p.collector
	r.reset(label, c)
	if label == "neutral":
		_press(c, KEY_K)
		return await _row(lab, label, _step(r, 0, c, true))
	_press(c, KEY_J)
	_step(r, 0, c, true)
	if label == "opener":
		_press(c, KEY_K)
		return await _row(lab, label, _step(r, 1, c, true))
	for t in range(1, 15):
		_step(r, t, c, true)
	_press(c, KEY_J)
	_step(r, 15, c, true)
	for t in range(16, 25):
		_step(r, t, c, true)
	for t in range(25, 38):
		_step(r, t, c, true)
	if label == "finisher":
		_step(r, 38, c, true)
		_press(c, KEY_J)
		_step(r, 39, c, true)
		for t in range(40, 48):
			_step(r, t, c, true)
		var before := r.snapshot()
		_press(c, KEY_K)
		var row := await _row(lab, label, _step(r, 48, c, true))
		row["before_action"] = String(before.action_id)
		return row
	if label == "held":
		_press(c, KEY_K, true)
		_step(r, 38, c, true)
		var held := _step(r, 39, c, true)
		_press(c, KEY_K, false)
		return await _row(lab, label, held)
	if label == "echo":
		_step(r, 38, c, true)
		var e := InputEventKey.new()
		e.physical_keycode = KEY_K
		e.pressed = true
		e.echo = true
		c.accept_input_event(e)
		return await _row(lab, label, _step(r, 39, c, true))
	if label == "repress":
		_press(c, KEY_K)
		var early := _step(r, 38, c, true)
		var early_seq := int(early.last_decision.get("sequence", -1))
		_step(r, 39, c, true)
		_press(c, KEY_K)
		var fresh := await _row(lab, label, _step(r, 40, c, true))
		fresh["early_action"] = String(early.action_id)
		fresh["early_reason"] = String(early.last_decision.get("reason", ""))
		fresh["early_seq"] = early_seq
		fresh["fresh_seq"] = int(fresh.get("decision_sequence", -1))
		return fresh
	_step(r, 38, c, true)
	_press(c, KEY_K)
	_press(c, KEY_K)
	var mash := _step(r, 39, c, true)
	return await _row(lab, label, mash)

func _row(lab: Node, label: String, x: Dictionary) -> Dictionary:
	var row := {"label":label, "action":String(x.action_id), "action_instance":int(x.instance_id), "decision":String(x.last_decision.get("decision", "")), "decision_sequence":int(x.last_decision.get("sequence", -1)), "reason":String(x.last_decision.get("reason", "")), "queue":String(x.queued_destination), "collector_tick":lab.get_node("Player").collector.collector_tick, "elapsed":x.elapsed_seconds}; lab.queue_free(); await get_tree().process_frame; return row

func _same_clean(order: Array) -> Dictionary:
	var lab := await _spawn()
	var p: Node = lab.get_node("Player")
	var r: ActionRunner = p.action_runner
	var c: Node = p.collector
	r.reset("same_clean", c)
	_press(c, KEY_J)
	_step(r, 0, c, true)
	for t in range(1, 15): _step(r, t, c, true)
	_press(c, KEY_J)
	_step(r, 15, c, true)
	for t in range(16, 39): _step(r, t, c, true)
	var press_edges: Array[Dictionary] = []
	for key in order:
		var action := "attack" if key == "J" else "heavy_attack"
		_press(c, KEY_J if key == "J" else KEY_K)
		for edge in c.peek_edges():
			if edge.action == action and edge.edge == "pressed": press_edges.append({"action":String(edge.action), "sequence":int(edge.sequence)})
	var before := r.snapshot()
	var x := _step(r, 39, c, true)
	var row := {"order":order, "press_edges":press_edges, "before_action":String(before.action_id), "before_instance":int(before.instance_id), "before_queue":String(before.queued_destination), "action":String(x.action_id), "instance":int(x.instance_id), "queue":String(x.queued_destination), "decision":String(x.last_decision.get("decision", "")), "decision_sequence":int(x.last_decision.get("sequence", -1)), "reason":String(x.last_decision.get("reason", ""))}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _reservation_clean(target_available: bool, grounded := true, reserve_light := false) -> Dictionary:
	var lab := await _spawn()
	var p: Node = lab.get_node("Player")
	var r: ActionRunner = p.action_runner
	var c: Node = p.collector
	r.reset("reservation_clean", c)
	_press(c, KEY_J)
	_step(r, 0, c, true)
	for t in range(1, 15): _step(r, t, c, true)
	_press(c, KEY_J)
	_step(r, 15, c, true)
	for t in range(16, 39): _step(r, t, c, true)
	_press(c, KEY_J)
	var j_seq := -1
	for edge in c.peek_edges():
		if edge.action == "attack" and edge.edge == "pressed": j_seq = int(edge.sequence)
	if reserve_light:
		var queued := _step(r, 39, c, true)
		_press(c, KEY_K)
		var rejected := _step(r, 40, c, target_available, grounded)
		var row := {"before":{"local_tick":int(round(queued.elapsed_seconds * 60.0)), "action":String(queued.action_id), "queue":String(queued.queued_destination), "decision":String(queued.last_decision.get("decision", ""))}, "action":String(rejected.action_id), "queue":String(rejected.queued_destination), "decision":String(rejected.last_decision.get("decision", "")), "reason":String(rejected.last_decision.get("reason", "")), "precondition_queue":String(queued.queued_destination)}
		lab.queue_free()
		await get_tree().process_frame
		return row
	var before := _step(r, 39, c, true)
	_press(c, KEY_K)
	var k_seq := -1
	for edge in c.peek_edges():
		if edge.action == "heavy_attack" and edge.edge == "pressed": k_seq = int(edge.sequence)
	var x := _step(r, 40, c, target_available, grounded)
	var row := {"before":{"local_tick":int(round(before.elapsed_seconds * 60.0)), "action":String(before.action_id), "queue":String(before.queued_destination)}, "action":String(x.action_id), "instance":int(x.instance_id), "queue":String(x.queued_destination), "decision":String(x.last_decision.get("decision", "")), "reason":String(x.last_decision.get("reason", "")), "edge_sequences":[j_seq, k_seq]}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _queued_start_clean() -> Dictionary:
	var lab := await _spawn()
	var p: Node = lab.get_node("Player")
	var r: ActionRunner = p.action_runner
	var c: Node = p.collector
	r.reset("queued_start", c)
	_press(c, KEY_J); _step(r, 0, c, true)
	for t in range(1, 15): _step(r, t, c, true)
	_press(c, KEY_J); _step(r, 15, c, true)
	for t in range(16, 39): _step(r, t, c, true)
	_press(c, KEY_J)
	var before := _step(r, 39, c, true)
	for t in range(40, 48): _step(r, t, c, true)
	_press(c, KEY_K)
	var started := _step(r, 48, c, true)
	var row := {"before":{"local_tick":15, "action":String(before.action_id), "queue":String(before.queued_destination), "decision":String(before.last_decision.get("decision", ""))}, "action":String(started.action_id), "precondition":String(before.action_id), "queue":String(started.queued_destination), "decision":String(started.last_decision.get("decision", "")), "reason":String(started.last_decision.get("reason", ""))}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _spawn() -> Node:
	var lab := (load(LAB_SCENE) as PackedScene).instantiate(); add_child(lab); await get_tree().process_frame; await get_tree().physics_frame; return lab
func _press(c: Node, key: Key, held := false) -> void:
	var d := InputEventKey.new(); d.physical_keycode = key; d.pressed = true; c.accept_input_event(d); if not held: var u := InputEventKey.new(); u.physical_keycode = key; u.pressed = false; c.accept_input_event(u)
func _press_collector(c: Node, key: Key, pressed: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = key; e.pressed = pressed; c.accept_input_event(e)
func _step(r: ActionRunner, t: int, c: Node, target: bool, grounded := true) -> Dictionary:
	c.advance_collector_ticks(); return r.step(t, grounded, c, target)
func _press_real(key: Key, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = key; e.pressed = down; Input.parse_input_event(e)
func _check(id: String, ok: bool, message: String) -> void:
	_assertions += 1; _case_assertions[id] = int(_case_assertions.get(id, 0)) + 1; if not ok: _failures.append({"code":id, "message":message})

# Live cleanup witnesses kept separate from the deterministic arbitration probes.
func _live_cleanup_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append(await _live_receiver_disabled_before_k())
	rows.append(await _live_whiff_after_heavy_start())
	for free_dummy in [false, true]:
		for after_start in [false, true]:
			rows.append(await _live_dummy_removal(free_dummy, after_start))
	rows.append(await _live_focus_during_heavy())
	rows.append(await _live_focus_after_j_reservation())
	rows.append(await _live_reset_after_heavy_contact())
	return rows

func _live_receiver_disabled_before_k() -> Dictionary:
	var lab := await _spawn()
	lab.p3_f02_light_replay = false
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var player: Node = lab.get_node("Player")
	for tick in range(1, 76):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	var before := _live_snapshot(player, receiver)
	var dummy := lab.get_node("Dummy")
	dummy.set("enabled", false)
	dummy.set("alive", false)
	receiver.enabled = false
	lab._inject_tick_input(76); Input.flush_buffered_events()
	await get_tree().physics_frame
	lab._inject_tick_input(77); Input.flush_buffered_events()
	await get_tree().physics_frame
	lab._inject_tick_input(78); Input.flush_buffered_events()
	await get_tree().physics_frame
	var after := _live_snapshot(player, receiver)
	var row := {"case":"receiver_disabled_before_k", "before":before, "after":after, "pass":before.action == "light_follow" and after.action == "light_follow" and after.reason == "cancel_ineligible" and after.queue == "" and after.pending_heavy == false and after.hits == before.hits}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _live_whiff_after_heavy_start() -> Dictionary:
	var lab := await _spawn()
	lab.p3_f02_light_replay = false
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var player: Node = lab.get_node("Player")
	for tick in range(1, 77):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	lab._inject_tick_input(77); Input.flush_buffered_events()
	await get_tree().physics_frame
	lab._inject_tick_input(78); Input.flush_buffered_events()
	await get_tree().physics_frame
	var started := _live_snapshot(player, receiver)
	receiver.enabled = false
	for tick in range(79, 119):
		await get_tree().physics_frame
	var finished := _live_snapshot(player, receiver)
	var row := {"case":"whiff_after_heavy_start", "started":started, "finished":finished, "pass":started.action == "heavy_finish" and started.instance > 0 and finished.action == "" and finished.instance == 0 and finished.hits == 2 and is_equal_approx(finished.health, 78.0) and finished.queue == "" and not finished.held and not finished.pending_heavy}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _live_dummy_removal(free_dummy: bool, after_start: bool) -> Dictionary:
	var lab := await _spawn()
	var player: Node = lab.get_node("Player")
	var dummy := lab.get_node("Dummy")
	var receiver: HitReceiver = dummy.get_node("HitReceiver")
	var removal_tick := 79 if after_start else 75
	for tick in range(1, removal_tick):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	var before := _live_snapshot(player, receiver)
	var expected_action := "heavy_finish" if after_start else "light_follow"
	var expected_instance := 3 if after_start else 2
	var prepared: bool = before.action == expected_action and before.instance == expected_instance \
		and before.hits == 2 and is_equal_approx(before.health, 78.0) and player._target_available
	if after_start:
		prepared = prepared and player.action_runner.snapshot().phase == "startup"

	if free_dummy:
		dummy.queue_free()
	else:
		lab.remove_child(dummy)

	var accepted_contacts := 0
	var ghost_hold := false
	var same_instance_until_neutral := true
	var queue_stayed_empty := true
	var saw_recovery := false
	var k_decision: Dictionary = {}
	var k_consume_tick := -1
	var k_consumed_in_window := false
	for tick in range(removal_tick, 122):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
		var state: Dictionary = player.action_runner.snapshot()
		accepted_contacts += player.melee_hitbox.last_events.size()
		ghost_hold = ghost_hold or player.melee_hitbox.is_feedback_held()
		queue_stayed_empty = queue_stayed_empty and state.queued_destination == &""
		if state.action_id != &"":
			same_instance_until_neutral = same_instance_until_neutral \
				and String(state.action_id) == expected_action and state.instance_id == expected_instance
			saw_recovery = saw_recovery or state.phase == "recovery"
		if not after_start and k_decision.is_empty() and state.last_decision.get("action") == &"heavy_attack":
			k_decision = state.last_decision
			k_consume_tick = player.physics_tick
			k_consumed_in_window = state.elapsed_seconds >= 0.25 and state.elapsed_seconds < 0.35

	var finished: Dictionary = player.action_runner.snapshot()
	var removed := not is_instance_valid(dummy)
	if not free_dummy:
		removed = is_instance_valid(dummy) and not dummy.is_inside_tree() \
			and receiver.hit_count == before.hits and is_equal_approx(receiver.health, before.health)
	var selected: int = int(lab.selector.get_selection_snapshot().get("selected_id", 0))
	var missing_readout: bool = lab.readout.text.contains("DUMMY 101 UNAVAILABLE")
	var rejected_or_recovered: bool = saw_recovery if after_start else (
		k_consumed_in_window and k_decision.get("reason") == "cancel_ineligible")
	var target_cleared: bool = selected == 0 and not player._target_available
	var finished_clean: bool = finished.action_id == &"" and finished.instance_id == 0 \
		and finished.queued_destination == &"" and player.collector.peek_edges().is_empty()
	_press_real(KEY_R, true)
	await get_tree().physics_frame
	_press_real(KEY_R, false)
	await get_tree().physics_frame
	var reset: Dictionary = player.action_runner.snapshot()
	var reset_clean: bool = reset.last_decision.get("reason") == "player_reset" \
		and reset.action_id == &"" and reset.queued_destination == &""

	var reattached_health: Variant = null
	if not free_dummy:
		lab.add_child(dummy)
		_press_real(KEY_R, true)
		_press_real(KEY_R, false)
		for tick in range(1, 121):
			lab._inject_tick_input(tick); Input.flush_buffered_events()
			await get_tree().physics_frame
		reattached_health = receiver.health
		reset_clean = reset_clean and receiver.hit_count == 3 and is_equal_approx(receiver.health, 54.0)

	var mode := "queue_free" if free_dummy else "remove_child"
	var when := "during_heavy_startup" if after_start else "before_k"
	var passed := prepared and removed and target_cleared and missing_readout and rejected_or_recovered \
		and same_instance_until_neutral and queue_stayed_empty and accepted_contacts == 0 \
		and not ghost_hold and finished_clean and reset_clean
	lab.queue_free()
	await get_tree().process_frame
	return {"case": "%s_%s" % [mode, when], "before": before, "removed": removed,
		"selected_after": selected, "target_cleared": target_cleared, "missing_readout": missing_readout,
		"k_decision": k_decision, "k_consume_tick": k_consume_tick, "k_consumed_in_window": k_consumed_in_window,
		"saw_recovery": saw_recovery, "same_instance_until_neutral": same_instance_until_neutral,
		"queue_stayed_empty": queue_stayed_empty, "accepted_contacts_after": accepted_contacts, "held_after": ghost_hold, "finished_clean": finished_clean,
		"reset_clean": reset_clean, "reattached_health": reattached_health, "pass": passed}

func _live_focus_during_heavy() -> Dictionary:
	var lab := await _spawn()
	lab.p3_f02_light_replay = false
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	for tick in range(1, 77):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	lab._inject_tick_input(77); Input.flush_buffered_events()
	await get_tree().physics_frame
	lab._inject_tick_input(78); Input.flush_buffered_events()
	await get_tree().physics_frame
	var started := _live_snapshot(player, receiver)
	_press_collector(player.collector, KEY_K, true)
	player.collector.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	player._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	for _t in 40: await get_tree().physics_frame
	var interrupted := _live_snapshot(player, receiver)
	var row := {"case":"focus_during_heavy", "started":started, "interrupted":interrupted, "pass":started.action == "heavy_finish" and interrupted.action == "" and interrupted.queue == "" and interrupted.pending_heavy == false and interrupted.held == false and interrupted.hits == started.hits}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _live_focus_after_j_reservation() -> Dictionary:
	var lab := await _spawn()
	lab.p3_f02_light_replay = true
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	for tick in range(1, 77):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	lab._inject_tick_input(77); Input.flush_buffered_events()
	await get_tree().physics_frame
	lab._inject_tick_input(78); Input.flush_buffered_events()
	await get_tree().physics_frame
	var reserved := _live_snapshot(player, receiver)
	_press_collector(player.collector, KEY_K, true)
	player.collector.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	player._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	for _t in 40: await get_tree().physics_frame
	var interrupted := _live_snapshot(player, receiver)
	var row := {"case":"focus_after_j_reservation", "reserved":reserved, "interrupted":interrupted, "pass":reserved.action == "light_follow" and reserved.queue == "light_finish" and interrupted.action == "" and interrupted.queue == "" and interrupted.pending_heavy == false and interrupted.held == false and interrupted.hits == reserved.hits}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _live_reset_after_heavy_contact() -> Dictionary:
	var lab := await _spawn()
	lab.p3_f02_light_replay = false
	var player: Node = lab.get_node("Player")
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	for tick in range(1, 90):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	var hit := _live_snapshot(player, receiver)
	lab._inject_tick_input(90); Input.flush_buffered_events()
	await get_tree().physics_frame
	_press_real(KEY_R, true)
	await get_tree().physics_frame
	_press_real(KEY_R, false)
	await get_tree().physics_frame
	var reset := _live_snapshot(player, receiver)
	lab.p3_f02_light_replay = false
	for tick in range(1, 119):
		lab._inject_tick_input(tick); Input.flush_buffered_events()
		await get_tree().physics_frame
	var fresh := _live_snapshot(player, receiver)
	var row := {"case":"reset_after_heavy_contact", "hit":hit, "reset":reset, "fresh":fresh, "pass":hit.hits == 3 and reset.hits == 0 and is_equal_approx(reset.health, 100.0) and reset.action == "" and reset.instance == 0 and reset.queue == "" and not reset.held and not reset.pending_heavy and fresh.hits == 3 and is_equal_approx(fresh.health, 54.0)}
	lab.queue_free()
	await get_tree().process_frame
	return row

func _live_snapshot(player: Node, receiver: HitReceiver) -> Dictionary:
	var snapshot: Dictionary = player.action_runner.snapshot()
	var decision: Dictionary = snapshot.get("last_decision", {})
	var pending_heavy := false
	for edge in player.collector.peek_edges():
		if edge.get("action", "") == "heavy_attack" and edge.get("edge", "") == "pressed": pending_heavy = true
	return {"tick":player.physics_tick, "action":String(snapshot.get("action_id", "")), "instance":int(snapshot.get("instance_id", 0)), "queue":String(snapshot.get("queued_destination", "")), "elapsed":float(snapshot.get("elapsed_seconds", 0.0)), "hits":receiver.hit_count, "health":receiver.health, "event_instance":int(receiver.last_event.get("attack_instance", 0)), "reason":String(decision.get("reason", "")), "held":player.melee_hitbox.is_feedback_held(), "pending_heavy":pending_heavy}
