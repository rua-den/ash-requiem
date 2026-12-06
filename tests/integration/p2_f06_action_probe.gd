extends Node

const INPUT_SCRIPT := preload("res://game/player/player_input.gd")
const OPENER := preload("res://tests/fixtures/p2_f06/opener.tres")
const FOLLOW_UP := preload("res://tests/fixtures/p2_f06/follow_up.tres")
const CANCEL := preload("res://tests/fixtures/p2_f06/cancel.tres")

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear()
	_assertions = 0
	_case_assertions.clear()
	_run_t01()
	_run_t02()
	_run_t03()
	_run_t04()
	_run_t05()
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F06-T01", "P2-F06-T02", "P2-F06-T03", "P2-F06-T04", "P2-F06-T05"]:
		var failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id:
				failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": failures})
	return {"id": "p2_f06_action_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	var setup := _setup()
	var runner: ActionRunner = setup["runner"]
	var collector: Node = setup["collector"]
	_press(collector, 74)
	var start := runner.step(0, true, collector)
	_check("P2-F06-T01", start["action_id"] == &"opener" and start["phase"] == "startup" and start["elapsed_seconds"] == 0.0 and start["instance_id"] == 1, "start is authoritative at zero elapsed ticks")
	var tick6: Dictionary
	for tick in range(1, 7):
		tick6 = runner.step(tick, true, collector)
	_check("P2-F06-T01", tick6["phase"] == "active" and is_equal_approx(tick6["elapsed_seconds"], 6.0 / 60.0), "startup boundary enters active phase")
	_check("P2-F06-T01", runner.step(7, true, collector)["phase"] == "active", "active phase is half-open at its start")
	for tick in range(8, 12): runner.step(tick, true, collector)
	_check("P2-F06-T01", runner.step(12, true, collector)["phase"] == "recovery", "active endpoint enters recovery")
	var terminal: Dictionary
	for tick in range(7, 26):
		terminal = runner.step(tick, true, collector)
	_check("P2-F06-T01", terminal["action_id"] == &"" and terminal["phase"] == "neutral" and terminal["instance_id"] == 0, "recovery endpoint cleans up")

func _run_t02() -> void:
	var setup := _setup()
	var runner: ActionRunner = setup["runner"]
	var collector: Node = setup["collector"]
	_press(collector, 74)
	runner.step(0, true, collector)
	for tick in range(1, 15):
		runner.step(tick, true, collector)
	_press(collector, 74)
	var queued := runner.step(15, true, collector)
	_check("P2-F06-T02", queued["queued_destination"] == &"follow_up" and queued["last_decision"]["decision"] == "queue", "queue press reserves authored follow-up")
	_press(collector, 74)
	var duplicate := runner.step(16, true, collector)
	_check("P2-F06-T02", duplicate["queued_destination"] == &"follow_up" and duplicate["last_decision"]["reason"] == "queue_already_reserved", "second queue press is consumed")
	for tick in range(17, 26):
		runner.step(tick, true, collector)
	var follow := runner.snapshot()
	_check("P2-F06-T02", follow["action_id"] == &"follow_up" and follow["instance_id"] == 2, "natural end starts fresh follow-up instance")
	_check("P2-F06-T02", not collector.peek_edges().any(func(edge: Dictionary) -> bool: return edge["edge"] == "pressed" and edge["action"] in ["attack", "heavy_attack"]), "same-step owned presses do not leak after queued start")
	var gamepad := _setup()
	_joy_press(gamepad["collector"], 0)
	var pad_start: Dictionary = gamepad["runner"].step(0, true, gamepad["collector"])
	_check("P2-F06-T02", pad_start["action_id"] == &"opener", "joypad button starts through the real collector")

func _run_t03() -> void:
	var setup := _setup()
	var runner: ActionRunner = setup["runner"]
	var collector: Node = setup["collector"]
	_press(collector, 74)
	runner.step(0, true, collector)
	for tick in range(1, 13):
		runner.step(tick, true, collector)
	_press(collector, 75)
	var cancelled := runner.step(13, true, collector)
	_check("P2-F06-T03", cancelled["action_id"] == &"cancel" and cancelled["last_decision"]["decision"] == "cancel" and cancelled["instance_id"] == 2, "in-window heavy press cancels immediately")
	var early := _setup()
	_press(early["collector"], 74)
	early["runner"].step(0, true, early["collector"])
	_press(early["collector"], 75)
	var rejected: Dictionary = early["runner"].step(1, true, early["collector"])
	_check("P2-F06-T03", rejected["action_id"] == &"opener" and rejected["last_decision"]["reason"] == "cancel_ineligible", "early cancel is rejected")
	var ineligible := _setup()
	var gated_cancel: CombatAction = CANCEL.duplicate()
	gated_cancel.source_constraint = CombatAction.SourceConstraint.GROUND
	var gated_actions: Array[CombatAction] = [OPENER, FOLLOW_UP, gated_cancel]
	ineligible["runner"].configure(gated_actions, _library(), &"opener")
	_press(ineligible["collector"], 74)
	ineligible["runner"].step(0, true, ineligible["collector"])
	for tick in range(1, 13):
		ineligible["runner"].step(tick, true, ineligible["collector"])
	_press(ineligible["collector"], 75)
	var no_target: Dictionary = ineligible["runner"].step(13, false, ineligible["collector"])
	_check("P2-F06-T03", no_target["last_decision"]["reason"] == "cancel_ineligible", "source eligibility is consulted")
	var required_false := _setup()
	var required_cancel: CombatAction = CANCEL.duplicate()
	required_cancel.target_policy = CombatAction.TargetPolicy.REQUIRED
	var required_actions: Array[CombatAction] = [OPENER, FOLLOW_UP, required_cancel]
	required_false["runner"].configure(required_actions, _library(), &"opener")
	_press(required_false["collector"], 74)
	required_false["runner"].step(0, true, required_false["collector"])
	for tick in range(1, 13): required_false["runner"].step(tick, true, required_false["collector"])
	_press(required_false["collector"], 75)
	_check("P2-F06-T03", required_false["runner"].step(13, true, required_false["collector"])["last_decision"]["reason"] == "cancel_ineligible", "required target false rejects cancel")
	var required_true := _setup()
	required_true["runner"].configure(required_actions, _library(), &"opener")
	_press(required_true["collector"], 74)
	required_true["runner"].step(0, true, required_true["collector"])
	for tick in range(1, 13): required_true["runner"].step(tick, true, required_true["collector"])
	_press(required_true["collector"], 75)
	_check("P2-F06-T03", required_true["runner"].step(13, true, required_true["collector"], true)["action_id"] == &"cancel", "required target true permits cancel")
	var late := _setup()
	_press(late["collector"], 74)
	late["runner"].step(0, true, late["collector"])
	for tick in range(1, 19):
		late["runner"].step(tick, true, late["collector"])
	_press(late["collector"], 75)
	var late_result: Dictionary = late["runner"].step(19, true, late["collector"])
	_check("P2-F06-T03", late_result["last_decision"]["reason"] == "cancel_ineligible" and late_result["action_id"] == &"opener", "late cancel is consumed and rejected")
	var ordered := _setup()
	_press(ordered["collector"], 74)
	ordered["runner"].step(0, true, ordered["collector"])
	for tick in range(1, 13):
		ordered["runner"].step(tick, true, ordered["collector"])
	_press(ordered["collector"], 74)
	_press(ordered["collector"], 75)
	var ordered_result: Dictionary = ordered["runner"].step(13, true, ordered["collector"])
	_check("P2-F06-T03", ordered_result["action_id"] == &"cancel" and ordered_result["last_decision"]["decision"] == "cancel", "same-step queue then cancel preserves stable collector order")

func _run_t04() -> void:
	var setup := _setup()
	var runner: ActionRunner = setup["runner"]
	var collector: Node = setup["collector"]
	_press(collector, 74)
	runner.step(0, true, collector)
	_press(collector, 74)
	runner.step(1, true, collector)
	runner.interrupt("forced_cancel", collector)
	_check("P2-F06-T04", runner.snapshot()["action_id"] == &"" and runner.snapshot()["queued_destination"] == &"" and runner.snapshot()["last_decision"]["reason"] == "forced_cancel", "interrupt clears action and queue")
	_press(collector, 74)
	var restarted := runner.step(2, true, collector)
	_check("P2-F06-T04", restarted["action_id"] == &"opener" and restarted["instance_id"] == 2, "fresh input starts after interruption")
	_check("P2-F06-T04", not collector.peek_edges().any(func(edge: Dictionary) -> bool: return edge["edge"] == "pressed" and edge["action"] in ["attack", "heavy_attack"]), "interrupt discards retained owned edges")
	runner.reset("player_reset")
	_check("P2-F06-T04", runner.snapshot()["action_id"] == &"" and runner.snapshot()["last_decision"]["reason"] == "player_reset", "reset returns neutral")
	_check("P2-F06-T04", runner.snapshot()["instance_id"] == 0, "neutral snapshot hides inactive instance")
	var phases := _setup()
	_press(phases["collector"], 74)
	phases["runner"].step(0, true, phases["collector"])
	phases["runner"].interrupt("startup_interrupt", phases["collector"])
	_press(phases["collector"], 74)
	phases["runner"].step(1, true, phases["collector"])
	for tick in range(2, 12): phases["runner"].step(tick, true, phases["collector"])
	phases["runner"].interrupt("active_interrupt", phases["collector"])
	_press(phases["collector"], 74)
	phases["runner"].step(12, true, phases["collector"])
	for tick in range(13, 25): phases["runner"].step(tick, true, phases["collector"])
	phases["runner"].interrupt("recovery_interrupt", phases["collector"])
	_check("P2-F06-T04", phases["runner"].snapshot()["last_decision"]["reason"] == "recovery_interrupt" and phases["runner"].instance_id == 3, "interrupt cleanup is shared across startup active and recovery")
	var direct_reset := _setup()
	_press(direct_reset["collector"], 74)
	direct_reset["runner"].step(0, true, direct_reset["collector"])
	_press(direct_reset["collector"], 74)
	_press(direct_reset["collector"], 68)
	direct_reset["runner"].reset("direct_reset", direct_reset["collector"])
	var neutral_after_reset: Dictionary = direct_reset["runner"].step(1, true, direct_reset["collector"])
	_check("P2-F06-T04", neutral_after_reset["action_id"] == &"" and not direct_reset["collector"].peek_edges().any(func(edge: Dictionary) -> bool: return edge["edge"] == "pressed" and edge["action"] in ["attack", "heavy_attack"]), "direct reset discards retained owned presses")
	_check("P2-F06-T04", direct_reset["collector"].peek_edges().any(func(edge: Dictionary) -> bool: return edge["action"] == "move_right" and edge["edge"] == "pressed"), "direct reset preserves unrelated collector edges")
	_press(direct_reset["collector"], 74)
	var fresh_after_reset: Dictionary = direct_reset["runner"].step(2, true, direct_reset["collector"])
	_check("P2-F06-T04", fresh_after_reset["action_id"] == &"opener" and fresh_after_reset["instance_id"] == 2, "fresh press advances the monotonic session instance after reset")

func _run_t05() -> void:
	var setup := _setup()
	var runner: ActionRunner = setup["runner"]
	var collector: Node = setup["collector"]
	_press(collector, 75)
	var rejected: Dictionary = runner.step(0, true, collector)
	_check("P2-F06-T05", rejected["action_id"] == &"" and rejected["last_decision"]["reason"] == "neutral_ineligible", "heavy press cannot start neutral")
	var unrelated: Array[Dictionary] = collector.peek_edges()
	_check("P2-F06-T05", not unrelated.any(func(edge: Dictionary) -> bool: return edge["action"] == "heavy_attack" and edge["edge"] == "pressed"), "owned rejected input is consumed")
	_press(collector, 74)
	_press(collector, 74)
	var started := runner.step(1, true, collector)
	_check("P2-F06-T05", started["action_id"] == &"opener" and started["instance_id"] == 1, "held/repeated press does not duplicate start")
	_check("P2-F06-T05", collector.peek_edges().any(func(edge: Dictionary) -> bool: return edge["edge"] == "released"), "release edges remain available to unrelated systems")
	collector.advance_collector_ticks(8)
	_check("P2-F06-T05", collector.peek_edges().is_empty(), "owned press expires after eight collector ticks")
	var dropped := _setup()
	var mutable_follow: CombatAction = FOLLOW_UP.duplicate()
	var mutable_actions: Array[CombatAction] = [OPENER, mutable_follow, CANCEL]
	dropped["runner"].configure(mutable_actions, _library(), &"opener")
	_press(dropped["collector"], 74)
	dropped["runner"].step(0, true, dropped["collector"])
	for tick in range(1, 16): dropped["runner"].step(tick, true, dropped["collector"])
	_press(dropped["collector"], 74)
	dropped["runner"].step(16, true, dropped["collector"])
	mutable_follow.source_constraint = CombatAction.SourceConstraint.GROUND
	for tick in range(17, 25): dropped["runner"].step(tick, false, dropped["collector"])
	_check("P2-F06-T05", dropped["runner"].snapshot()["last_decision"]["reason"] == "queued_destination_ineligible", "invalidated reservation reports an explicit drop")
	var errors := ActionRunner.new().configure([OPENER], _library(), &"missing")
	_check("P2-F06-T05", not errors.is_empty(), "invalid opener configuration is refused")
	var empty_errors := ActionRunner.new().configure([], _library(), &"missing")
	_check("P2-F06-T05", not empty_errors.is_empty(), "absent opener and invalid set remain neutral")

func _setup() -> Dictionary:
	var collector := INPUT_SCRIPT.new()
	collector.auto_advance = false
	add_child(collector)
	var runner := ActionRunner.new()
	var errors := runner.configure([OPENER, FOLLOW_UP, CANCEL], _library(), &"opener")
	_check("P2-F06-T05", errors.is_empty(), "fixture set validates")
	return {"runner": runner, "collector": collector}

func _library() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	library.add_animation(&"opener_anim", Animation.new())
	library.add_animation(&"follow_up_anim", Animation.new())
	library.add_animation(&"cancel_anim", Animation.new())
	return library

func _press(collector: Node, keycode: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	collector.accept_input_event(event)
	event = InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = false
	collector.accept_input_event(event)

func _joy_press(collector: Node, button: int) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 1
	event.button_index = button
	event.pressed = true
	collector.accept_input_event(event)
	event = InputEventJoypadButton.new()
	event.device = 1
	event.button_index = button
	event.pressed = false
	collector.accept_input_event(event)
func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1
	_case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition:
		_failures.append({"code": case_id, "message": message})
