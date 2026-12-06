extends Node

const VALID_FIXTURE := "res://tests/fixtures/p2_f05/combat_action_valid.tres"
var _failures: Array[Dictionary] = []
var _assertions := 0

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear(); _assertions = 0
	_run_t01(); _run_t02(); _run_t03(); _run_t04(); _run_t05(); _run_t06()
	var cases: Array[Dictionary] = []
	var case_assertions := {"P2-F05-T01": 7, "P2-F05-T02": 3, "P2-F05-T03": 2, "P2-F05-T04": 2, "P2-F05-T05": 3, "P2-F05-T06": 3}
	for case_id in ["P2-F05-T01", "P2-F05-T02", "P2-F05-T03", "P2-F05-T04", "P2-F05-T05", "P2-F05-T06"]:
		var case_failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id: case_failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if case_failures.is_empty() else "FAIL", "assertions": case_assertions[case_id], "failures": case_failures})
	return {"id": "p2_f05_combat_action_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	var action: CombatAction = load(VALID_FIXTURE)
	var follow := _valid_action(&"followup", &"follow_anim")
	var errors := CombatActionValidator.new().validate([action, follow], _library([&"slash_anim", &"follow_anim"]))
	_check("P2-F05-T01", action != null and action.action_id == &"slash", "serialized fixture loads")
	_check("P2-F05-T01", action != null and action.animation_key == &"slash_anim" and action.startup_seconds == 0.2 and action.active_seconds == 0.4 and action.recovery_seconds == 0.3, "timing and binding deserialize")
	_check("P2-F05-T01", action != null and action.hit_windows == [Vector2(0.25, 0.35)] and action.queue_windows == [Vector2(0.5, 0.7)] and action.turn_windows == [Vector2(0.1, 0.6)], "all authored windows deserialize")
	_check("P2-F05-T01", action != null and action.follow_up_ids == [&"followup"] and action.cancels[0][&"destination_id"] == &"followup", "transitions deserialize")
	_check("P2-F05-T01", action != null and action.movement_distance_m == 1.5 and action.movement_curve != null and action.target_policy == CombatAction.TargetPolicy.REQUIRED and action.max_correction_degrees == 15.0, "movement and targeting deserialize")
	_check("P2-F05-T01", action != null and action.payload.size() == 7 and action.payload[&"damage"] == 12.0 and action.payload[&"poise_damage"] == 4.0 and action.payload[&"hitstun_seconds"] == 0.25 and action.payload[&"knockback_speed_mps"] == 3.0 and action.payload[&"hitstop_seconds"] == 0.08 and action.payload[&"launch_velocity_mps"] == Vector3(1, -2, 0.5) and action.payload[&"style_event"] == &"clean_hit", "all payload entries deserialize")
	_check("P2-F05-T01", action != null and action.tags == [&"grounded", &"light"] and action.source_constraint == CombatAction.SourceConstraint.GROUND and action.destination_constraint == CombatAction.DestinationConstraint.PRESERVE and not action.multi_hit and action.hit_reset_policy == CombatAction.HitResetPolicy.NONE, "constraints tags and hit policy deserialize")
	_check("P2-F05-T01", errors.is_empty(), "valid action set has no diagnostics")

func _run_t02() -> void:
	var blank := _valid_action(&"", &"missing")
	var first := _valid_action(&"dup", &"ok")
	var second := _valid_action(&"dup", &"ok")
	var errors := CombatActionValidator.new().validate([null], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"action", "null"), "null entry diagnostic")
	errors = CombatActionValidator.new().validate([blank], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"action_id", "nonblank") and _has(errors, &"animation_key", "present"), "blank identity and unresolved binding diagnostics")
	second.animation_key = &"missing"
	errors = CombatActionValidator.new().validate([first, second], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"action_id", "unique") and _has(errors, &"animation_key", "present"), "duplicate and missing binding diagnostics")

func _run_t03() -> void:
	var zero := _valid_action(&"zero", &"ok"); zero.active_seconds = 0.0
	var reversed := _valid_action(&"reverse", &"ok"); reversed.hit_windows = [Vector2(0.3, 0.2)]
	var legal := _valid_action(&"legal", &"ok"); legal.hit_windows = [Vector2(0.2, 0.3), Vector2(0.3, 0.4)]
	var errors := CombatActionValidator.new().validate([zero, reversed], _library([&"ok"]))
	_check("P2-F05-T03", _has(errors, &"active_seconds", "positive") and _has(errors, &"hit_windows[0]", "greater"), "invalid timing rejected")
	errors = CombatActionValidator.new().validate([legal], _library([&"ok"]))
	_check("P2-F05-T03", errors.is_empty(), "adjacent legal hit windows accepted")

func _run_t04() -> void:
	var unknown := _valid_action(&"unknown", &"ok"); unknown.follow_up_ids = [&"missing"]; unknown.queue_windows = [Vector2(0.2, 0.3)]
	var self_route := _valid_action(&"self", &"ok"); self_route.follow_up_ids = [&"self"]; self_route.queue_windows = [Vector2(0.2, 0.3)]
	var absent := _valid_action(&"absent", &"ok"); absent.follow_up_ids = [&"unknown"]
	var errors := CombatActionValidator.new().validate([unknown, self_route, absent], _library([&"ok"]))
	_check("P2-F05-T04", _has(errors, &"follow_up_ids[0]", "unresolved") and _has(errors, &"follow_up_ids[0]", "self"), "unknown and self routes rejected")
	_check("P2-F05-T04", _has(errors, &"follow_up_ids", "queue"), "follow-up without queue rejected")

func _run_t05() -> void:
	var reset := _valid_action(&"reset", &"ok"); reset.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var no_reset := _valid_action(&"no_reset", &"ok"); no_reset.multi_hit = true; no_reset.hit_windows = [Vector2(0.2, 0.25), Vector2(0.3, 0.35)]
	var touching := _valid_action(&"touching", &"ok"); touching.multi_hit = true; touching.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW; touching.hit_windows = [Vector2(0.2, 0.25), Vector2(0.25, 0.35)]
	var valid := _valid_action(&"multi", &"ok"); valid.multi_hit = true; valid.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW; valid.hit_windows = [Vector2(0.2, 0.25), Vector2(0.3, 0.35)]
	var errors := CombatActionValidator.new().validate([reset, no_reset, touching], _library([&"ok"]))
	_check("P2-F05-T05", _has(errors, &"hit_reset_policy", "enablement") and _has(errors, &"hit_reset_policy", "reset per window"), "multi-hit declaration explicit")
	_check("P2-F05-T05", _has(errors, &"hit_windows[1]", "separated"), "touching multi-hit rejected")
	errors = CombatActionValidator.new().validate([valid], _library([&"ok"]))
	_check("P2-F05-T05", errors.is_empty(), "separated reset multi-hit accepted")

func _run_t06() -> void:
	var bad := _valid_action(&"bad", &"ok")
	bad.movement_distance_m = 1.0; bad.target_policy = 99; bad.max_correction_degrees = 16.0; bad.source_constraint = 99; bad.destination_constraint = 99; bad.tags = [&"same", &"same", &" "]; bad.payload[&"damage"] = -1.0; bad.payload.erase(&"style_event"); bad.payload[&"surplus"] = 1; bad.payload[&"surplus_two"] = 2
	var errors_1 := CombatActionValidator.new().validate([bad], _library([&"ok"]))
	var errors_2 := CombatActionValidator.new().validate([bad], _library([&"ok"]))
	_check("P2-F05-T06", errors_1 == errors_2, "invalid diagnostics repeat")
	_check("P2-F05-T06", _has(errors_1, &"movement_curve", "required") and _has(errors_1, &"target_policy", "enum") and _has(errors_1, &"payload", "exactly"), "schema diagnostics identify fields")
	var valid := _valid_action(&"valid", &"ok")
	var valid_errors := CombatActionValidator.new().validate([valid], _library([&"ok"]))
	_check("P2-F05-T06", valid_errors.is_empty() and valid.action_id == &"valid", "valid input clears errors")

func _valid_action(id: StringName, animation: StringName) -> CombatAction:
	var action := CombatAction.new(); action.action_id = id; action.animation_key = animation; action.startup_seconds = 0.1; action.active_seconds = 0.4; action.recovery_seconds = 0.2; action.hit_windows = [Vector2(0.2, 0.3)]; action.payload = {&"damage": 1.0, &"poise_damage": 1.0, &"hitstun_seconds": 0.1, &"knockback_speed_mps": 1.0, &"hitstop_seconds": 0.05, &"launch_velocity_mps": Vector3(0, 1, 0), &"style_event": &"hit"}; return action

func _library(names: Array[StringName]) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for name in names: library.add_animation(name, Animation.new())
	return library

func _has(errors: Array[Dictionary], field: StringName, reason_part: String) -> bool:
	for error in errors:
		if error.get("field") == field and reason_part in String(error.get("reason")): return true
	return false

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1
	if not condition: _failures.append({"code": case_id, "message": message})
