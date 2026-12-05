extends SceneTree
const SCENE := preload("res://spikes/targeting/targeting_spike.tscn")
const RULES := preload("res://spikes/targeting/targeting_rules.gd")
var failures: Array[String] = []
var passed := 0
var playtest_rows := 0

func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	_case_manual_and_bounds(); _case_scoring_and_ties(); _case_epsilon_chain_both_orders(); _case_persistence(); _case_visibility_and_reset(); _case_lock_and_one_shot_rules(); _case_deterministic_replay()
	await _case_native_edges()
	if _has_arg("--render-driver"): await _render_driver()
	if _has_arg("--playtest"): await _playtest()
	if failures.is_empty(): print("AR_P1_F02_PROBE_SUMMARY PASS cases=%d" % passed)
	else:
		for failure in failures: push_error(failure)
		print("AR_P1_F02_PROBE_SUMMARY FAIL cases=%d failures=%d" % [passed, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _case_manual_and_bounds() -> void:
	var rules = RULES.new(); rules.set_mode("MANUAL"); var result: Dictionary = rules.evaluate([_candidate("A", 3.0)], Vector2.RIGHT, 1)
	_expect(String(result.get("current_id", "")) == "", "T02 manual selected a target"); _expect((result.get("resolved", Vector2.ZERO) as Vector2).is_equal_approx(Vector2.RIGHT), "T02 manual aim changed")
	_expect(rules._legal([_candidate("A", 8.0), _candidate("B", 8.00001)]).size() == 1, "T03 range boundary is not inclusive"); _expect(rules._legal([_candidate("A", 1.0, Vector2.UP, 2.0)]).size() == 1, "T03 height boundary is not inclusive"); _expect(rules._legal([_candidate("A", 0.0000001)]).is_empty(), "T03 coincident target accepted"); passed += 1
func _case_scoring_and_ties() -> void:
	var rules = RULES.new(); rules.set_mode("SOFT"); var result: Dictionary = rules.evaluate([_candidate("B", 4.0, Vector2(0.5, -0.8660254)), _candidate("A", 4.0, Vector2(-0.5, -0.8660254))], Vector2.UP, 1)
	_expect(String(result.get("current_id", "")) == "A", "T03 stable-ID tie policy failed"); rules.reset(); result = rules.evaluate([_candidate("A", 4.0, Vector2.RIGHT)], Vector2.UP, 2); _expect(String(result.get("current_id", "")) == "" and (result.get("resolved", Vector2.ZERO) as Vector2).is_equal_approx(Vector2.UP), "T03 out-of-cone target changed manual aim"); passed += 1
	var twenty_five := Vector2(sin(deg_to_rad(25.0)), -cos(deg_to_rad(25.0))); var scored: Dictionary = rules.evaluate([_candidate("A", 4.0, twenty_five)], Vector2.UP, 3); var exact_fifty := Vector2(sin(deg_to_rad(50.0)), -cos(deg_to_rad(50.0))); _expect(rules._soft(rules._legal([_candidate("A", 4.0, exact_fifty)]), Vector2.UP).size() == 1, "T03 exact 50 degree cone boundary rejected"); _expect(absf(float(scored.get("soft", [])[0].score) - 0.5) < 0.00001, "T03 score coefficient result mismatch"); _expect(absf(absf(rad_to_deg(Vector2.UP.angle_to(scored.get("resolved", Vector2.UP)))) - 15.0) < 0.0001, "T03 eligible 25 degree correction was not exactly 15 measured=%0.6f" % rad_to_deg(Vector2.UP.angle_to(scored.get("resolved", Vector2.UP))))
	var outside := Vector2(sin(deg_to_rad(50.01)), -cos(deg_to_rad(50.01))); _expect(rules._soft(rules._legal([_candidate("A", 4.0, outside)]), Vector2.UP).is_empty(), "T03 outside-cone target was accepted"); _expect(rules._legal([_candidate("A", 1.0, Vector2.UP, 2.01)]).is_empty(), "T03 out-of-height target was accepted"); passed += 1
func _case_epsilon_chain_both_orders() -> void:
	for reverse in [false, true]:
		var rules = RULES.new(); rules.set_mode("SOFT"); var candidates: Array = [_candidate("A", 4.0), _candidate("B", 4.000001), _candidate("C", 4.000002)]
		if reverse: candidates.reverse()
		var result: Dictionary = rules.evaluate(candidates, Vector2.UP, 1); _expect(String(result.get("current_id", "")) == "A", "T03 epsilon chain enumeration changed winner"); passed += 1
func _case_persistence() -> void:
	var rules = RULES.new(); rules.set_mode("SOFT"); var candidates: Array = [_candidate("A", 4.0, Vector2(0.6428, -0.7660)), _candidate("B", 4.0, Vector2.RIGHT)]
	rules.evaluate(candidates, Vector2(0.6428, -0.7660), 1)
	for i in 5:
		rules.evaluate(candidates, Vector2.RIGHT, i + 2)
		if i == 4: _expect(rules.current_id == "A" and rules.challenger_ticks == 5, "T04 five-tick interruption boundary failed")
	_expect(rules.current_id == "A", "T04 switched before six ticks")
	rules.evaluate(candidates, Vector2.RIGHT, 8)
	_expect(rules.current_id == "B", "T04 persistence switch missing on sixth tick")
	passed += 1
func _case_visibility_and_reset() -> void:
	var rules = RULES.new(); rules.set_mode("SOFT"); var candidates: Array = [_candidate("A", 3.0), _candidate("B", 3.0, Vector2(0.5, -0.8660254))]; var result: Dictionary = rules.evaluate(candidates, Vector2.UP, 1)
	_expect(String(result.get("current_id", "")) == "A", "T05 legal fallback was not acquired"); candidates[0]["los"] = false; result = rules.evaluate(candidates, Vector2.UP, 2); _expect(String(result.get("current_id", "")) == "B" and String(result.get("reason", "")) == "INVALIDATED_REACQUIRE" and String(result.get("lost_reason", "")) == "GLOBAL_INVALIDATION", "T05 same-tick legal fallback did not report global invalidation")
	candidates[1]["los"] = false; result = rules.evaluate(candidates, Vector2.UP, 3); _expect(String(result.get("current_id", "")) == "", "T05 invalidated fallback was retained"); rules.reset(); _expect(rules.current_id == "" and rules.locked_id == "" and rules.challenger_ticks == 0, "T07 reset retained selection state"); passed += 1
func _case_lock_and_one_shot_rules() -> void:
	var rules = RULES.new(); rules.set_mode("LOCK"); var candidates: Array = [_candidate("A", 3.0), _candidate("B", 4.0, Vector2.RIGHT)]
	_expect(rules.acquire(candidates, Vector2.UP, 1), "T06 lock acquisition failed"); var opposed: Dictionary = rules.evaluate(candidates, Vector2.DOWN, 2); _expect(String(opposed.get("current_id", "")) == "A" and (opposed.get("resolved", Vector2.ZERO) as Vector2).is_equal_approx(Vector2.UP) and absf(rad_to_deg(Vector2.DOWN.angle_to(opposed.get("resolved", Vector2.UP)))) > 179.0, "T06 opposed intent released or changed hard lock"); rules.cycle(candidates, 3); _expect(rules.locked_id == "B", "T06 cycle failed"); rules.cycle(candidates, 4); _expect(rules.locked_id == "A", "T06 cycle wrap failed"); rules.release(); _expect(rules.locked_id == "", "T06 release failed"); _expect(not rules.acquire([_candidate("A", 9.0)], Vector2.UP, 5), "T06 illegal lock acquisition succeeded"); passed += 1
func _case_deterministic_replay() -> void:
	_expect(_replay([Vector2.UP, Vector2.RIGHT, Vector2.RIGHT, Vector2.UP]) == _replay([Vector2.UP, Vector2.RIGHT, Vector2.RIGHT, Vector2.UP]), "T08 replay was not deterministic"); passed += 1

func _case_native_edges() -> void:
	var spike = SCENE.instantiate(); root.add_child(spike); await process_frame
	await _key(KEY_R); await _key(KEY_W); await _key(KEY_J); var up: Dictionary = spike.get_snapshot(); _expect((up.get("raw", Vector2.ZERO) as Vector2).is_equal_approx(Vector2.UP), "T02 W aim mismatch")
	await _key(KEY_A); await _key(KEY_J); var left: Dictionary = spike.get_snapshot(); _expect((left.get("raw", Vector2.ZERO) as Vector2).x < -0.9, "T02 A aim mismatch")
	await _key(KEY_S); await _key(KEY_J); var down: Dictionary = spike.get_snapshot(); _expect((down.get("raw", Vector2.ZERO) as Vector2).y > 0.9, "T02 S aim mismatch")
	await _key(KEY_D); await _key(KEY_J); var right: Dictionary = spike.get_snapshot(); _expect((right.get("raw", Vector2.ZERO) as Vector2).x > 0.9, "T02 D aim mismatch")
	await _key_down(KEY_W); await _key_down(KEY_D); await physics_frame; await _key(KEY_J); var diagonal: Dictionary = spike.get_snapshot(); _expect((diagonal.get("raw", Vector2.ZERO) as Vector2).x > 0.6 and (diagonal.get("raw", Vector2.ZERO) as Vector2).y < -0.6, "T02 diagonal aim was not normalized"); await _key_up(KEY_W); await _key_up(KEY_D)
	await _key_down(KEY_A); await _key_down(KEY_D); await physics_frame; await _key(KEY_J); var opposed: Dictionary = spike.get_snapshot(); _expect((opposed.get("raw", Vector2.ZERO) as Vector2).is_equal_approx((right.get("raw", Vector2.ZERO) as Vector2)), "T02 opposing keys did not preserve last aim"); await _key_up(KEY_A); await _key_up(KEY_D)
	await _joy_motion(JOY_AXIS_LEFT_X, 0.7); await _joy_motion(JOY_AXIS_LEFT_Y, -0.7); var left_stick: Dictionary = spike.get_snapshot(); await _joy_motion(JOY_AXIS_RIGHT_X, -0.8); var right_stick: Dictionary = spike.get_snapshot(); _expect((right_stick.get("raw", Vector2.ZERO) as Vector2).is_equal_approx(left_stick.get("raw", Vector2.ZERO)), "T02 right-stick negative changed left-stick intent"); await _joy_button(JOY_BUTTON_A); var joy_diag: Dictionary = spike.get_snapshot(); _expect(String(joy_diag.get("sample_device", "")) == "JOYPAD", "T02 right-stick negative event was not observed")
	var before_deadzone: Vector2 = joy_diag.get("raw", Vector2.ZERO); await _joy_motion(JOY_AXIS_LEFT_X, 0.1); await _joy_motion(JOY_AXIS_LEFT_Y, 0.1); var deadzone: Dictionary = spike.get_snapshot(); _expect((deadzone.get("raw", Vector2.ZERO) as Vector2).is_equal_approx(before_deadzone), "T02 radial dead zone changed aim")
	await _key(KEY_W); await _key(KEY_3); await _key_down(KEY_Q); await physics_frame; var acquired: Dictionary = spike.get_snapshot(); var q_locked := String(acquired.get("locked_id", "")); _expect(q_locked == "A", "T06 explicit Q did not acquire declared front A"); var echo := InputEventKey.new(); echo.physical_keycode = KEY_Q; echo.pressed = true; echo.echo = true; Input.parse_input_event(echo); Input.flush_buffered_events(); await physics_frame; _expect(String(spike.get_snapshot().get("locked_id", "")) == q_locked, "T06 key echo toggled lock"); await _key_up(KEY_Q); _expect(String(spike.get_snapshot().get("locked_id", "")) == q_locked, "T06 held Q release changed lock")
	await _key(KEY_R); var reset: Dictionary = spike.get_snapshot(); _expect(String(reset.get("mode", "")) == "MANUAL" and int(reset.get("fixture", 0)) == 1 and String(reset.get("current_id", "")) == "" and String(reset.get("locked_id", "")) == "", "T07 R did not clear mode fixture IDs")
	await _key_down(KEY_F6); await _key_down(KEY_3); await _key_down(KEY_R); spike.notification(NOTIFICATION_APPLICATION_FOCUS_OUT); await physics_frame; var raced: Dictionary = spike.get_snapshot(); _expect(int(raced.get("fixture", 0)) == 1 and String(raced.get("mode", "")) == "MANUAL" and String(raced.get("locked_id", "")) == "" and int(raced.get("sample_count", 0)) == int(reset.get("sample_count", 0)), "T07 focus race applied deferred fixture/mode/edge")
	await _key_up(KEY_F6); await _key_up(KEY_3); await _key_up(KEY_R); await _key_down(KEY_J); await physics_frame; var held_j: Dictionary = spike.get_snapshot(); await _key_down(KEY_R); await physics_frame; var reset_held: Dictionary = spike.get_snapshot(); await _key_down(KEY_J); await physics_frame; _expect(int(spike.get_snapshot().get("sample_count", 0)) == int(reset_held.get("sample_count", 0)), "T07 duplicate held J acted during reset"); await _key_up(KEY_J); await _key_up(KEY_R); await _key(KEY_F1); await _key(KEY_1); await _key(KEY_J); _expect(int(spike.get_snapshot().get("sample_count", 0)) > int(held_j.get("sample_count", 0)), "T07 fresh post-reset sample missing"); spike.queue_free(); passed += 1
func _replay(directions: Array) -> Array:
	var rules = RULES.new(); rules.set_mode("SOFT"); var candidates: Array = [_candidate("A", 4.0), _candidate("B", 4.0, Vector2.RIGHT)]; var trace: Array = []
	for i in directions.size():
		var result: Dictionary = rules.evaluate(candidates, directions[i], i + 1); trace.append([result.get("current_id", ""), result.get("challenger_ticks", 0), (result.get("resolved", Vector2.ZERO) as Vector2).snapped(Vector2(0.000001, 0.000001))])
	return trace

func _render_driver() -> void:
	var spike = SCENE.instantiate(); root.add_child(spike); await process_frame
	var cap := _int_arg("--render-cap=", 60)
	var warmup_start := Time.get_ticks_msec()
	var window_start_us := Time.get_ticks_usec()
	var window_start_frame := Engine.get_process_frames()
	var stable_windows := 0
	var warmup_samples: Array[float] = []
	while Time.get_ticks_msec() - warmup_start < 30000 and stable_windows < 3:
		await process_frame
		var now_us := Time.get_ticks_usec()
		var now_frame := Engine.get_process_frames()
		var elapsed_us := now_us - window_start_us
		if elapsed_us >= 1000000:
			var window_frames := now_frame - window_start_frame
			var window_seconds := float(elapsed_us) / 1000000.0
			var measured := float(window_frames) / window_seconds
			warmup_samples.append(measured)
			var within := measured > 0.0 and absf(measured - float(cap)) <= float(cap) * 0.10
			print("AR_P1_F02_CADENCE_WINDOW phase=%s fps=%0.3f elapsed_ms=%d frames=%d within=%s" % ["STABLE" if within else "WARMUP", measured, int(elapsed_us / 1000), window_frames, within])
			if within:
				stable_windows += 1
			else:
				stable_windows = 0
			window_start_us = now_us
			window_start_frame = now_frame
	_expect(stable_windows == 3, "T08 did not reach three consecutive real-time cadence windows within 30 seconds")
	var trace_start_us := Time.get_ticks_usec(); var trace_start_frame := Engine.get_process_frames()
	print("AR_P1_F02_RENDER_TRACE BEGIN cap=%d warmup_windows=%s stable=%d" % [cap, str(warmup_samples), stable_windows])
	for device in ["KEYBOARD", "JOYPAD"]:
		for order in [[0, 1, 2], [2, 1, 0]]:
			for mode in order:
				for fixture in range(1, 7):
					await _key(KEY_R); await _key(KEY_F1 + fixture - 1); await _key(KEY_1 + mode); await _aim(device)
					var expected := _expected_id(fixture, mode)
					if mode == 2:
						await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER)
					var before: Dictionary = spike.get_snapshot(); var start_tick := int(before.get("tick", 0)); var start_frame := Engine.get_process_frames(); var start_samples := int(before.get("sample_count", 0))
					await _one_shot(device, KEY_J, JOY_BUTTON_A)
					for i in 6:
						await physics_frame
					var after: Dictionary = spike.get_snapshot(); var actual := String(after.get("current_id", "")); _expect(actual == expected, "T09 render expected/actual mismatch F%d mode=%d device=%s expected=%s actual=%s" % [fixture, mode, device, expected, actual]); _expect(int(after.get("sample_count", 0)) == start_samples + 1 and String(after.get("sample_device", "")) == device and int(after.get("ray_count", 0)) <= 3, "T09 rendered input/ray budget proof missing"); print("AR_P1_F02_RENDER_TRACE ROW device=%s order=%s fixture=F%d mode=%s expected=%s actual=%s expected_tick=%d actual_tick=%d start_frame=%d end_frame=%d samples=%d device_seen=%s latency=%d correction=%0.3f" % [device, str(order), fixture, String(after.get("mode", "")), expected, actual, start_tick, int(after.get("tick", 0)), start_frame, Engine.get_process_frames(), int(after.get("sample_count", 0)), String(after.get("sample_device", "")), int(after.get("latency_ticks", 0)), float(after.get("correction_deg", 0.0))])
			await _diagnostics(spike, device, false)
	var trace_elapsed := float(Time.get_ticks_usec() - trace_start_us) / 1000000.0; var trace_frames := Engine.get_process_frames() - trace_start_frame; var trace_fps := float(trace_frames) / maxf(trace_elapsed, 0.001); print("AR_P1_F02_RENDER_TRACE END cap=%d stable_windows=%d trace_frames=%d trace_seconds=%0.3f trace_fps=%0.3f" % [cap, stable_windows, trace_frames, trace_elapsed, trace_fps]); _expect(trace_fps > 0.0 and absf(trace_fps - float(cap)) <= float(cap) * 0.10, "T08 entire rendered trace cadence outside original tolerance"); spike.queue_free()

func _playtest() -> void:
	var spike = SCENE.instantiate(); root.add_child(spike); await process_frame
	for device in ["KEYBOARD", "JOYPAD"]:
		for order in [[0, 1, 2], [2, 1, 0]]:
			for mode in order:
				for fixture in range(1, 7):
					await _key(KEY_R); await _key(KEY_F1 + fixture - 1); await _key(KEY_1 + mode); await _aim(device)
					var expected := _expected_id(fixture, mode)
					if mode == 2:
						await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER)
					await _one_shot(device, KEY_J, JOY_BUTTON_A)
					var before: Dictionary = spike.get_snapshot(); var start_tick := int(before.get("tick", 0)); var start_frame := Engine.get_process_frames()
					for i in 60:
						await process_frame
					var after: Dictionary = spike.get_snapshot(); var actual := String(after.get("current_id", "")); playtest_rows += 1; _expect(actual == expected and int(after.get("ray_count", 0)) <= 3, "T09 playtest expected/ray budget mismatch F%d mode=%d device=%s" % [fixture, mode, device]); print("AR_P1_F02_PLAYTEST_TRACE ROW row=%d device=%s order=%s fixture=F%d mode=%s intended=%s expected=%s actual=%s expected_tick=%d actual_tick=%d start_frame=%d end_frame=%d" % [playtest_rows, device, str(order), fixture, String(after.get("mode", "")), expected, expected, actual, start_tick, int(after.get("tick", 0)), start_frame, Engine.get_process_frames()])
			await _diagnostics(spike, device, true)
			await _matched_f5_matrix(spike, device, order)
			await _persistence_segment(spike, device, order)
	spike.queue_free(); _expect(playtest_rows == 72, "T09 playtest matrix row count was not 72")

func _matched_f5_matrix(spike: Node, device: String, order: Array) -> void:
	var intents := [["front", KEY_W, JOY_AXIS_LEFT_Y, -1.0, "A", Vector2.UP], ["side", KEY_D, JOY_AXIS_LEFT_X, 1.0, "B", Vector2.RIGHT], ["rear", KEY_S, JOY_AXIS_LEFT_Y, 1.0, "C", Vector2.DOWN]]
	for mode in order:
		for row in intents:
			await _key(KEY_R); await _key(KEY_F5); await _key(KEY_1 + mode)
			if device == "KEYBOARD": await _key(row[1])
			else: await _joy_motion(row[2], row[3])
			var declared := "" if mode == 0 else String(row[4]); var declared_reason := "manual_reference" if mode == 0 else "intent_match"
			var initial: Dictionary = spike.get_snapshot()
			if mode == 2: await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER)
			await _sample(device); var start_tick := int(initial.get("tick", 0)); var start_frame := Engine.get_process_frames()
			for i in 60: await process_frame
			var observed: Dictionary = spike.get_snapshot(); var actual := String(observed.get("current_id", "")); _expect(actual == declared, "T09 matched F5 %s mode=%d expected=%s actual=%s" % [row[0], mode, declared, actual]); print("AR_P1_F02_INTENT_TRACE device=%s order=%s fixture=F5 intent=%s declared_id=%s reason=%s initial_id=%s expected_tick=%d actual_tick=%d start_frame=%d end_frame=%d raw=%s resolved=%s actual_id=%s" % [device, str(order), row[0], declared, declared_reason, String(initial.get("current_id", "")), start_tick, int(observed.get("tick", 0)), start_frame, Engine.get_process_frames(), str(observed.get("raw", Vector2.ZERO)), str(observed.get("resolved", Vector2.ZERO)), actual])

func _persistence_segment(spike: Node, device: String, order: Array) -> void:
	await _key(KEY_R); await _key(KEY_F3); await _key(KEY_2); await _key(KEY_X)
	if device == "KEYBOARD":
		await _key_down(KEY_W); await _key_down(KEY_A)
	else:
		_emit_axis(JOY_AXIS_LEFT_X, -0.7); _emit_axis(JOY_AXIS_LEFT_Y, -0.7)
	for i in 23:
		await physics_frame
	var initial: Dictionary = spike.get_snapshot(); _expect(String(initial.get("current_id", "")) == "A", "T09 F3 diagonal prime did not establish A")
	if device == "KEYBOARD": _key_up_sync(KEY_A)
	else: _emit_axis(JOY_AXIS_LEFT_X, 0.0)
	var interrupted: Dictionary = {}
	for i in 5:
		await physics_frame
		interrupted = spike.get_snapshot()
	_expect(String(interrupted.get("current_id", "")) == "A" and String(interrupted.get("challenger_id", "")) == "B" and int(interrupted.get("challenger_ticks", 0)) == 5, "T09 F3 five-tick lead interruption failed current=%s challenger=%s streak=%d" % [String(interrupted.get("current_id", "")), String(interrupted.get("challenger_id", "")), int(interrupted.get("challenger_ticks", 0))])
	await _evidence_hold(spike, interrupted, "F3_streak5")
	if device == "KEYBOARD": _key_down(KEY_A)
	else: _emit_axis(JOY_AXIS_LEFT_X, -0.7)
	var reset_from_tick := int(interrupted.get("tick", 0))
	while int(spike.get_snapshot().get("tick", 0)) < reset_from_tick + 1:
		await physics_frame
	var reset_state: Dictionary = spike.get_snapshot(); _expect(String(reset_state.get("current_id", "")) == "A" and int(reset_state.get("challenger_ticks", 0)) == 0, "T09 F3 interrupted streak did not reset at exact tick")
	await _evidence_hold(spike, reset_state, "F3_streak_reset")
	if device == "KEYBOARD": _key_up_sync(KEY_A)
	else: _emit_axis(JOY_AXIS_LEFT_X, 0.0)
	var switch_from_tick := int(reset_state.get("tick", 0))
	var switched: Dictionary = {}
	while int(spike.get_snapshot().get("tick", 0)) < switch_from_tick + 6:
		await physics_frame
		switched = spike.get_snapshot()
	_expect(int(switched.get("tick", 0)) == switch_from_tick + 6 and String(switched.get("current_id", "")) == "B" and int(switched.get("latency_ticks", 0)) == 6, "T09 F3 six-tick persistence switch failed id=%s latency=%d" % [String(switched.get("current_id", "")), int(switched.get("latency_ticks", 0))]); await _hold(true)
	if device == "KEYBOARD": _key_up_sync(KEY_W)
	else: _emit_axis(JOY_AXIS_LEFT_Y, 0.0)
	print("AR_P1_F02_PERSISTENCE_TRACE device=%s order=%s declared_initial=A declared_challenger=B initial_tick=%d interrupted_tick=%d interrupted_streak=%d reset_tick=%d reset_id=%s reset_streak=%d switched_tick=%d switched_id=%s latency=%d start_frame=%d end_frame=%d" % [device, str(order), int(initial.get("tick", 0)), int(interrupted.get("tick", 0)), int(interrupted.get("challenger_ticks", 0)), int(reset_state.get("tick", 0)), String(reset_state.get("current_id", "")), int(reset_state.get("challenger_ticks", 0)), int(switched.get("tick", 0)), String(switched.get("current_id", "")), int(switched.get("latency_ticks", 0)), Engine.get_process_frames() - 60, Engine.get_process_frames()])

func _evidence_hold(spike: Node, observed: Dictionary, label: String) -> void:
	var before_tick := int(observed.get("tick", 0)); spike.set_physics_process(false)
	for i in 60:
		await process_frame
	var after: Dictionary = spike.get_snapshot(); _expect(int(after.get("tick", 0)) == before_tick, "T09 evidence hold advanced simulation tick %s" % label); print("AR_P1_F02_HOLD_TRACE state=%s tick=%d frame=%d id=%s streak=%d" % [label, int(after.get("tick", 0)), Engine.get_process_frames(), String(after.get("current_id", "")), int(after.get("challenger_ticks", 0))]); spike.set_physics_process(true)

func _diagnostics(spike: Node, device: String, visible: bool) -> void:
	await _key(KEY_R); await _key(KEY_F4); await _key(KEY_2); await _aim(device); await _sample(device); var blocked: Dictionary = spike.get_snapshot(); _expect(_reason(blocked, "B") == "BLOCKED_LOS", "T09 F4 did not report B BLOCKED_LOS"); await _hold(visible); await _key(KEY_X); await _sample(device); var open: Dictionary = spike.get_snapshot(); _expect(_reason(open, "B") == "", "T09 F4 X did not reopen B"); await _hold(visible); await _key(KEY_X); await _sample(device); _expect(_reason(spike.get_snapshot(), "B") == "BLOCKED_LOS", "T09 F4 X did not restore wall")
	await _key(KEY_F5); await _key(KEY_3); await _aim(device); await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER); await _one_shot(device, KEY_E, JOY_BUTTON_LEFT_SHOULDER); var cycled: Dictionary = spike.get_snapshot(); _expect(String(cycled.get("locked_id", "")) == "B", "T09 F5 E did not cycle to B"); await _hold(visible); await _key(KEY_X); await _sample(device); var offscreen: Dictionary = spike.get_snapshot(); _expect(_reason(offscreen, "B") == "OFF_SCREEN" and String(offscreen.get("locked_id", "")) == "" and String(offscreen.get("reason", "")) == "LOCK_INVALIDATED", "T09 F5 offscreen did not report LOCK_INVALIDATED"); print("AR_P1_F02_DIAGNOSTIC_STATE device=%s state=F5_offscreen reason=%s frame=%d" % [device, String(offscreen.get("reason", "")), Engine.get_process_frames()]); await _hold(visible); await _key(KEY_X); await _sample(device); var reopened_f5: Dictionary = spike.get_snapshot(); _expect(_reason(reopened_f5, "B") == "" and String(reopened_f5.get("locked_id", "")) == "", "T09 F5 X did not reopen B while unlocked"); await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER); var reacquired: Dictionary = spike.get_snapshot(); _expect(String(reacquired.get("locked_id", "")) != "", "T09 F5 fresh Q did not reacquire"); await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER); var released: Dictionary = spike.get_snapshot(); _expect(String(released.get("locked_id", "")) == "" and String(released.get("reason", "")) == "LOCK_RELEASE", "T09 F5 explicit Q release was not LOCK_RELEASE")
	await _key(KEY_F6); await _key(KEY_3); await _aim(device); await _one_shot(device, KEY_Q, JOY_BUTTON_RIGHT_SHOULDER); await _one_shot(device, KEY_E, JOY_BUTTON_LEFT_SHOULDER); var before_disable: Dictionary = spike.get_snapshot(); print("AR_P1_F02_DIAGNOSTIC_DETAIL F6_before_disable device=%s locked=%s candidates=%s" % [device, String(before_disable.get("locked_id", "")), str(before_disable.get("candidates", []))]); _expect(String(before_disable.get("locked_id", "")) == "C", "T09 F6 E did not cycle to C"); await _key(KEY_C); await _sample(device); var disabled: Dictionary = spike.get_snapshot(); _expect(String(disabled.get("locked_id", "")) == "" and _reason(disabled, "C") == "DISABLED" and String(disabled.get("reason", "")) == "LOCK_INVALIDATED", "T09 F6 C did not report DISABLED LOCK_INVALIDATED"); print("AR_P1_F02_DIAGNOSTIC_STATE device=%s state=F6_disabled reason=%s frame=%d" % [device, String(disabled.get("reason", "")), Engine.get_process_frames()]); await _hold(visible)
	await _key(KEY_F3); await _key(KEY_2); await _key(KEY_X); var first: Dictionary = spike.get_snapshot(); await _sample(device)
	for i in 10:
		await physics_frame
	var second: Dictionary = spike.get_snapshot(); _expect(_bearing_x(first, "B") != _bearing_x(second, "B"), "T09 F3 crossing did not move B")
	print("AR_P1_F02_DIAGNOSTIC_TRACE ROW device=%s F4_block_reopen F5_offscreen_cycle F6_disable F3_crossing tick=%d frame=%d" % [device, int(second.get("tick", 0)), Engine.get_process_frames()])

func _hold(visible: bool) -> void:
	if not visible: return
	for i in 60: await process_frame

func _reason(snapshot: Dictionary, id: String) -> String:
	for c in snapshot.get("candidates", []):
		if String(c.get("id", "")) == id: return String(c.get("reason", ""))
	return "MISSING"

func _bearing_x(snapshot: Dictionary, id: String) -> float:
	for c in snapshot.get("candidates", []):
		if String(c.get("id", "")) == id: return float((c.get("bearing", Vector2.ZERO) as Vector2).x)
	return NAN

func _aim(device: String) -> void:
	if device == "KEYBOARD": await _key(KEY_W)
	else: await _joy_motion(JOY_AXIS_LEFT_Y, -1.0)
func _one_shot(device: String, keycode: Key, button: JoyButton) -> void:
	if device == "KEYBOARD": await _key(keycode)
	else: await _joy_button(button)
func _sample(device: String) -> void:
	await _one_shot(device, KEY_J, JOY_BUTTON_A)
func _key(keycode: Key) -> void:
	await _key_down(keycode); await physics_frame; await _key_up(keycode)
func _key_down(keycode: Key, echo := false) -> void:
	var event := InputEventKey.new(); event.physical_keycode = keycode; event.pressed = true; event.echo = echo; Input.parse_input_event(event); Input.flush_buffered_events()
func _key_up(keycode: Key) -> void:
	var event := InputEventKey.new(); event.physical_keycode = keycode; event.pressed = false; Input.parse_input_event(event); Input.flush_buffered_events(); await physics_frame
func _key_up_sync(keycode: Key) -> void:
	var event := InputEventKey.new(); event.physical_keycode = keycode; event.pressed = false; Input.parse_input_event(event); Input.flush_buffered_events()
func _emit_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new(); event.axis = axis; event.axis_value = value; Input.parse_input_event(event); Input.flush_buffered_events()
func _joy_motion(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new(); event.axis = axis; event.axis_value = value; Input.parse_input_event(event); Input.flush_buffered_events(); await physics_frame; var release := InputEventJoypadMotion.new(); release.axis = axis; release.axis_value = 0.0; Input.parse_input_event(release); Input.flush_buffered_events(); await physics_frame
func _joy_button(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new(); event.button_index = button; event.pressed = true; Input.parse_input_event(event); Input.flush_buffered_events(); await physics_frame; var release := InputEventJoypadButton.new(); release.button_index = button; release.pressed = false; Input.parse_input_event(release); Input.flush_buffered_events(); await physics_frame
func _expected_id(fixture: int, mode: int) -> String:
	if mode == 0: return ""
	return {1: "A", 2: "A", 3: "B", 4: "A", 5: "A", 6: "A"}.get(fixture, "")
func _candidate(id: String, distance: float, bearing := Vector2.UP, height := 0.0, los := true) -> Dictionary:
	return {"id": id, "alive": true, "enabled": true, "on_screen": true, "in_front": true, "los": los, "distance": distance, "height": height, "bearing": bearing.normalized()}
func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _has_arg(value: String) -> bool: return value in OS.get_cmdline_user_args()
func _int_arg(prefix: String, fallback: int) -> int:
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with(prefix): return maxi(1, int(String(arg).substr(prefix.length())))
	return fallback
