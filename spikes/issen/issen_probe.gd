extends SceneTree

const SPIKE_SCENE := preload("res://spikes/issen/issen_spike.tscn")
const CASES := ["T02", "T03", "T04", "T05", "T06", "T07", "T08"]
var failures: Array[String] = []
var results: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if "--render-driver" in OS.get_cmdline_user_args():
		await _run_render_driver()
		quit(0 if failures.is_empty() else 1)
		return
	_case_t02_true_thresholds()
	_case_t03_perfect_guard()
	_case_t04_deflect_token()
	_case_t05_mash()
	_case_t06_freeze_input_clock()
	_case_t07_invalidation_reset()
	_case_t08_equal_comparison()
	var normalized := JSON.stringify(results)
	print("AR_P1_F04_NORMALIZED_TRACE %s" % normalized)
	if failures.is_empty():
		print("AR_P1_F04_PROBE_SUMMARY PASS cases=7")
		quit(0)
	else:
		for failure in failures:
			push_error("P1-F04 probe: %s" % failure)
		print("AR_P1_F04_PROBE_SUMMARY FAIL cases=7 failures=%d" % failures.size())
		quit(1)

func _case_t02_true_thresholds() -> void:
	var table := {}
	for width in [80, 120, 160]:
		var passed: Array[int] = []
		for offset in range(0, 12):
			var r := _new_round(width)
			_advance_to(r, 36 - offset)
			r.press_attack()
			passed.append(offset if r.result == "TRUE_ISSEN" else -1)
			_expect((offset >= 1 and offset <= r._width_ticks()) == (r.result == "TRUE_ISSEN"), "T02 width=%d offset=%d result=%s" % [width, offset, r.result])
		table[width] = passed
	results["T02"] = table

func _case_t03_perfect_guard() -> void:
	var table := {}
	for offset in [7, 6, 1, 0]:
		var r := _new_round(120)
		_advance_to(r, 36 - offset)
		r.press_guard()
		_to_contact(r)
		_expect((offset >= 1 and offset <= 6) == (r.result == "PERFECT_GUARD"), "T03 offset=%d result=%s" % [offset, r.result])
		table[offset] = r.result
	var committed := _new_round(120)
	_advance_to(committed, 25)
	committed.press_attack()
	_advance_to(committed, 30)
	committed.press_guard()
	_advance_to(committed, 37)
	_expect(committed.result != "PERFECT_GUARD", "T03 guard entered during commitment produced PG")
	var tap := _new_round(120)
	_advance_to(tap, 30)
	tap.press_guard(); tap.release_guard()
	_to_contact(tap)
	_expect(tap.result != "PERFECT_GUARD", "T03 same-tick guard tap produced PG")
	results["T03"] = table

func _case_t04_deflect_token() -> void:
	var r := _new_round(120)
	_advance_to(r, 35)
	r.press_guard()
	_to_contact(r)
	_expect(r.result == "PERFECT_GUARD", "T04 PG admission failed")
	var action_before := r.action_tick
	r.release_guard()
	var same_tick := _new_round(120)
	_advance_to(same_tick, 35); same_tick.press_guard(); same_tick.press_attack(); _to_contact(same_tick)
	_expect(same_tick.result != "PERFECT_GUARD", "T04 same-tick guard+attack produced PG")
	r.step()
	r.press_attack()
	r.step(); r.step(); r.step(); r.step()
	_expect(r.result == "DEFLECT_ISSEN", "T04 valid follow-up did not deflect")
	_expect(action_before == 37, "T04 contact step did not advance to post-contact action tick 37")
	var post_first := _new_round(120)
	_advance_to(post_first, 35); post_first.press_guard(); _to_contact(post_first)
	post_first.step(); post_first.step(); post_first.step()
	_expect(post_first.action_tick == 37, "T04 first resumed follow-up baseline was not action 37")
	post_first.press_attack(); post_first.step()
	_expect(post_first.result == "DEFLECT_ISSEN", "T04 first post-freeze action tick 37 did not deflect")
	var post_last := _new_round(120)
	_advance_to(post_last, 35); post_last.press_guard(); _to_contact(post_last)
	for _i in range(3): post_last.step()
	while post_last.action_tick < 48: post_last.step()
	post_last.press_attack(); post_last.step()
	_expect(post_last.result == "DEFLECT_ISSEN", "T04 last post-freeze action tick 48 did not deflect")
	var post_late := _new_round(120)
	_advance_to(post_late, 35); post_late.press_guard(); _to_contact(post_late)
	for _i in range(3): post_late.step()
	for _i in range(20):
		if not post_late.round_active:
			break
		post_late.step()
	post_late.press_attack(); post_late.step()
	_expect(post_late.result == "TOKEN_EXPIRED", "T04 post-freeze action tick 49 did not expire token")
	var held := _new_round(120)
	_advance_to(held, 35); held.press_guard(); _to_contact(held)
	held.step()
	for _i in range(3): held.press_attack()
	held.step(); held.step(); held.step(); held.step()
	_expect(held.result == "DEFLECT_ISSEN", "T04 held attack did not coalesce to one deflect")
	var last := _new_round(120)
	_advance_to(last, 35); last.press_guard(); _to_contact(last)
	for _i in range(4): last.step()
	while last.action_tick < 48: last.step()
	last.press_attack(); last.step()
	_expect(last.result == "DEFLECT_ISSEN", "T04 last token tick did not deflect")
	var late := _new_round(120)
	_advance_to(late, 35); late.press_guard(); _to_contact(late)
	late.step(); late.step(); late.step(); late.step()
	for _i in range(20):
		if not late.round_active:
			break
		late.step()
	late.press_attack(); late.step()
	_expect(late.result != "DEFLECT_ISSEN", "T04 expired token deflected")
	results["T04"] = {"valid": r.normalized_trace(), "late": late.result}

func _case_t05_mash() -> void:
	var r := _new_round(160)
	r.press_attack()
	for _i in range(42):
		r.step()
		if _i % 2 == 0: r.press_attack()
	_expect(r.result not in ["TRUE_ISSEN", "DEFLECT_ISSEN"], "T05 mash awarded Issen")
	var positive := _new_round(160)
	positive.press_attack()
	_advance_to(positive, 32); positive.press_attack()
	_expect(positive.result == "TRUE_ISSEN", "T05 positive neutral control failed")
	var cadence := {}
	var early_reject := {}
	var quiet := {}
	for width in [80, 120, 160]:
		var steady := _new_round(width)
		_advance_to(steady, 8)
		steady.press_attack()
		_advance_to(steady, 20)
		steady.press_attack()
		_expect(not steady.true_issen_eligible, "T05 width=%d rejected fresh edge did not lock overhead" % width)
		_advance_to(steady, 32)
		steady.press_attack()
		_expect(steady.result != "TRUE_ISSEN", "T05 width=%d 8/20/32 cadence awarded True Issen" % width)
		cadence[width] = {"result": steady.result, "eligible": steady.true_issen_eligible}
		var early := _new_round(width)
		_advance_to(early, 8)
		early.press_attack()
		_advance_to(early, 14)
		early.press_attack()
		_expect(not early.true_issen_eligible, "T05 width=%d early rejected edge did not lock overhead" % width)
		_advance_to(early, 32)
		early.press_attack()
		_expect(early.result != "TRUE_ISSEN", "T05 width=%d 8/14/32 cadence awarded True Issen" % width)
		early_reject[width] = {"result": early.result, "eligible": early.true_issen_eligible}

		quiet[width] = _new_round(width)
		_advance_to(quiet[width], 8)
		quiet[width].press_attack()
		_advance_to(quiet[width], 32)
		quiet[width].press_attack()
		_expect(quiet[width].result == "TRUE_ISSEN", "T05 width=%d quiet recovery control failed" % width)
		quiet[width] = quiet[width].result

	var lifecycle := _new_round(120)
	_advance_to(lifecycle, 8)
	lifecycle.press_attack()
	_advance_to(lifecycle, 20)
	lifecycle.press_attack()
	_expect(not lifecycle.true_issen_eligible, "T05 lifecycle setup did not lock overhead")
	lifecycle.reset()
	_expect(not lifecycle.true_issen_eligible, "T05 reset retained True eligibility")
	_expect(lifecycle.begin_round(), "T05 reset could not start new overhead")
	_advance_to(lifecycle, 32)
	lifecycle.press_attack()
	_expect(lifecycle.result == "TRUE_ISSEN", "T05 new overhead did not restore True eligibility")
	_expect(not lifecycle.true_issen_eligible, "T05 resolved overhead retained True eligibility")
	results["T05"] = {"mash": r.result, "positive": positive.result, "cadence_8_20_32": cadence, "cadence_8_14_32": early_reject, "quiet_recovery": quiet, "lifecycle": lifecycle.result}

func _case_t06_freeze_input_clock() -> void:
	var r := _new_round(120)
	_advance_to(r, 35); r.press_guard(); _to_contact(r)
	var action_before := r.action_tick
	var input_before := r.input_tick
	r.press_attack(); r.step(); r.press_attack(); r.step(); r.press_attack(); r.step()
	_expect(r.input_tick - input_before == 3, "T06 input clock did not advance through freeze")
	_expect(r.action_tick == action_before, "T06 action clock advanced during freeze")
	_expect(r.result == "PERFECT_GUARD", "T06 freeze resolved before the three paused steps completed")
	r.press_attack()
	r.step()
	_expect(r.result == "DEFLECT_ISSEN", "T06 freeze emitted wrong terminal result")
	_expect(Engine.time_scale == 1.0, "T06 changed global engine time scale")
	results["T06"] = {"input_delta": r.input_tick - input_before, "action_delta": r.action_tick - action_before, "result": r.result}

func _case_t07_invalidation_reset() -> void:
	var invalid := _new_round(160)
	_advance_to(invalid, 32); invalid.invalidate_target(); invalid.press_attack()
	_expect(invalid.result == "INVALIDATED", "T07 invalidation allowed stale True Issen")
	var reset := _new_round(120)
	_advance_to(reset, 35); reset.press_guard(); _to_contact(reset)
	reset.press_attack(); reset.step(); reset.reset()
	_expect(reset.events.is_empty() and reset.freeze_remaining == 0 and reset.token_open_tick < 0, "T07 reset retained transient state")
	_expect(reset.begin_round(), "T07 new round could not start after reset")
	var invalid_pg := _new_round(120)
	_advance_to(invalid_pg, 35); invalid_pg.press_guard(); _to_contact(invalid_pg)
	invalid_pg.invalidate_target()
	_expect(invalid_pg.result == "INVALIDATED" and not invalid_pg.round_active and invalid_pg.token_open_tick < 0, "T07 PG invalidation retained token/round")
	var frozen := _new_round(160)
	_advance_to(frozen, 32); frozen.press_attack()
	_expect(not frozen.begin_round(), "T07 T interrupted terminal freeze")
	results["T07"] = {"invalid": invalid.result, "reset": reset.snapshot()}

func _case_t08_equal_comparison() -> void:
	var comparison := {}
	for width in [80, 120, 160]:
		var eligible := []
		for offset in range(0, 12):
			var r := _new_round(width); _advance_to(r, 36 - offset); r.press_attack()
			if r.result == "TRUE_ISSEN": eligible.append(offset)
		comparison[width] = eligible
		_expect(eligible.size() == ({80: 4, 120: 7, 160: 9}[width]), "T08 width=%d eligible count=%d" % [width, eligible.size()])
		var mash := _new_round(width)
		for _i in range(42):
			mash.step()
			if _i % 2 == 0: mash.press_attack()
		_expect(mash.result not in ["TRUE_ISSEN", "DEFLECT_ISSEN"], "T08 width=%d mash awarded Issen" % width)
		comparison["mash_%d" % width] = mash.result
	results["T08"] = comparison

func _new_round(width: int) -> P1F04IssenRules:
	var r := P1F04IssenRules.new()
	r.select_width(width)
	r.begin_round()
	return r

func _advance_to(r: P1F04IssenRules, target: int) -> void:
	var guard := 0
	while r.action_tick < target and guard < 100 and r.round_active:
		r.step()
		guard += 1
	_expect(guard < 100 or not r.round_active, "advance guard exceeded")

func _to_contact(r: P1F04IssenRules) -> void:
	_advance_to(r, 36)
	if r.round_active and r.action_tick == 36:
		r.step()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _run_render_driver() -> void:
	var spike = SPIKE_SCENE.instantiate()
	root.add_child(spike)
	await process_frame
	_send_key(KEY_T, true); _send_key(KEY_T, false)
	await _wait_action(spike, 32)
	_send_key(KEY_J, true); _send_key(KEY_J, false)
	Input.flush_buffered_events()
	for _i in range(8):
		await physics_frame
	var r: P1F04IssenRules = spike.get_rules()
	var true_result := r.result
	var true_trace := r.normalized_trace()
	if true_result != "TRUE_ISSEN":
		failures.append("T09/T10 rendered True input did not resolve")
	_send_key(KEY_R, true); _send_key(KEY_R, false)
	Input.flush_buffered_events()
	var reset_wait := 0
	while (r.round_active or r.freeze_remaining > 0 or r.action_tick != 0) and reset_wait < 120:
		await physics_frame
		reset_wait += 1
	_expect(reset_wait < 120, "render driver reset wait exceeded bound")
	_expect(r.result == "IDLE" and not r.round_active and r.action_tick == 0 and r.freeze_remaining == 0, "render driver reset state mismatch")
	_send_key(KEY_T, true); _send_key(KEY_T, false)
	await _wait_action(spike, 30)
	_send_key(KEY_L, true)
	Input.flush_buffered_events()
	while r.result == "OVERHEAD":
		await physics_frame
	_send_key(KEY_J, true); _send_key(KEY_J, false)
	Input.flush_buffered_events()
	for _i in range(5):
		await physics_frame
	for _i in range(4):
		await physics_frame
	var deflect_result := r.result
	var deflect_trace := r.normalized_trace()
	if deflect_result != "DEFLECT_ISSEN":
		failures.append("T09/T10 rendered L-to-J input did not resolve Deflect Issen")
	var measured_frames := 0
	var hold_timer := create_timer(3.1)
	while hold_timer.time_left > 0.0:
		await process_frame
		measured_frames += 1
	var measured_fps := Engine.get_frames_per_second()
	var cap := int(_arg_value("--render-cap=", "60"))
	if measured_fps > 0 and (measured_fps < cap * 0.9 or measured_fps > cap * 1.1):
		failures.append("T09 measured FPS %.1f outside cap %d +/-10%%" % [measured_fps, cap])
	print("AR_P1_F04_RENDER_TRACE %s cap=%d measured_fps=%.1f measured_frames=%d true=%s deflect=%s true_trace=%s deflect_trace=%s" % ["PASS" if failures.is_empty() else "FAIL", cap, measured_fps, measured_frames, true_result, deflect_result, JSON.stringify(true_trace), JSON.stringify(deflect_trace)])
	spike.queue_free()

func _wait_action(spike: Node, target: int) -> void:
	var rules: P1F04IssenRules = spike.get_rules()
	var guard := 0
	while rules.action_tick < target and guard < 120:
		await physics_frame
		guard += 1
	_expect(guard < 120, "render driver missed target action tick %d" % target)

func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = false
	Input.parse_input_event(event)

func _arg_value(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with(prefix):
			return String(arg).substr(prefix.length())
	return fallback
