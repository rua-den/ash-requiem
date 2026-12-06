extends Node

const VALID_FIXTURE := "res://tests/fixtures/p2_f05/combat_action_valid.tres"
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
	_run_t06()
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F05-T01", "P2-F05-T02", "P2-F05-T03", "P2-F05-T04", "P2-F05-T05", "P2-F05-T06"]:
		var case_failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id:
				case_failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if case_failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": case_failures})
	return {"id": "p2_f05_combat_action_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	var action: CombatAction = load(VALID_FIXTURE)
	_check("P2-F05-T01", action != null, "serialized fixture loads")
	if action == null:
		return
	var follow := _valid_action(&"followup", &"follow_anim")
	var errors := CombatActionValidator.new().validate([action, follow], _library([&"slash_anim", &"follow_anim"]))
	_check("P2-F05-T01", action.action_id == &"slash" and action.animation_key == &"slash_anim", "identity and animation deserialize")
	_check("P2-F05-T01", action.startup_seconds == 0.2 and action.active_seconds == 0.4 and action.recovery_seconds == 0.3, "phase durations deserialize")
	_check("P2-F05-T01", action.hit_windows == [Vector2(0.25, 0.35)] and action.queue_windows == [Vector2(0.5, 0.7)] and action.turn_windows == [Vector2(0.1, 0.6)], "all authored windows deserialize")
	_check("P2-F05-T01", action.follow_up_ids == [&"followup"] and action.cancels[0][&"destination_id"] == &"followup", "transitions deserialize")
	_check("P2-F05-T01", action.movement_distance_m == 1.5 and action.movement_curve != null, "movement data deserializes")
	_check("P2-F05-T01", action.movement_curve.point_count == 2 and action.movement_curve.get_point_position(0) == Vector2.ZERO and action.movement_curve.get_point_position(1) == Vector2.ONE and action.movement_curve.get_point_left_mode(1) == Curve.TANGENT_LINEAR and action.movement_curve.get_point_right_mode(0) == Curve.TANGENT_LINEAR, "curve points and modes deserialize")
	_check("P2-F05-T01", action.target_policy == CombatAction.TargetPolicy.REQUIRED and action.max_correction_degrees == 15.0, "targeting data deserializes")
	_check("P2-F05-T01", action.cancels.size() == 1 and action.cancels[0][&"window"] == Vector2(0.5, 0.7), "cancel window deserializes")
	_check("P2-F05-T01", action.payload.size() == 7 and action.payload[&"damage"] == 12.0 and action.payload[&"poise_damage"] == 4.0 and action.payload[&"hitstun_seconds"] == 0.25 and action.payload[&"knockback_speed_mps"] == 3.0 and action.payload[&"hitstop_seconds"] == 0.08 and action.payload[&"launch_velocity_mps"] == Vector3(1, -2, 0.5) and action.payload[&"style_event"] == &"clean_hit", "all payload entries deserialize")
	_check("P2-F05-T01", action.tags == [&"grounded", &"light"] and action.source_constraint == CombatAction.SourceConstraint.GROUND and action.destination_constraint == CombatAction.DestinationConstraint.PRESERVE and not action.multi_hit and action.hit_reset_policy == CombatAction.HitResetPolicy.NONE and errors.is_empty(), "tags constraints policy and validation deserialize")

func _run_t02() -> void:
	var validator := CombatActionValidator.new()
	var blank := _valid_action(&" ", &"missing")
	var empty_binding := _valid_action(&"empty_binding", &"")
	var whitespace_binding := _valid_action(&"whitespace_binding", &" ")
	var first := _valid_action(&"dup", &"missing_earlier")
	var second := _valid_action(&"dup", &"ok")
	var errors := validator.validate([null], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"action", "null"), "null entry diagnostic")
	errors = validator.validate([blank], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"action_id", "nonblank"), "whitespace identity diagnostic")
	_check("P2-F05-T02", _has(errors, &"animation_key", "present"), "missing binding diagnostic")
	errors = validator.validate([empty_binding, whitespace_binding], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"animation_key", "nonblank"), "empty binding diagnostic")
	_check("P2-F05-T02", errors.size() >= 2 and errors[1]["field"] == &"animation_key" and errors[1]["reason"] == "must be nonblank", "whitespace binding diagnostic follows empty binding")
	errors = validator.validate([first, second], _library([&"ok"]))
	_check("P2-F05-T02", errors.size() >= 2 and errors[0]["action_index"] == 0 and errors[0]["field"] == &"animation_key" and errors[1]["action_index"] == 1 and errors[1]["field"] == &"action_id", "earlier binding precedes later duplicate")
	_check("P2-F05-T02", _has(errors, &"animation_key", "present"), "unresolved duplicate binding diagnostic")
	var reference := _valid_action(&"ref", &"ok")
	reference.follow_up_ids = [&"dup"]
	reference.queue_windows = [Vector2(0.2, 0.3)]
	reference.cancels = [{&"destination_id": &"dup", &"window": Vector2(0.2, 0.3)}]
	errors = validator.validate([reference, first, second], _library([&"ok"]))
	_check("P2-F05-T02", _has(errors, &"follow_up_ids[0]", "unresolved") and _has(errors, &"cancels[0]", "unresolved"), "ambiguous destinations are unresolved")

func _run_t03() -> void:
	var validator := CombatActionValidator.new()
	var negative := _valid_action(&"negative", &"ok")
	negative.startup_seconds = -0.1
	var zero_active := _valid_action(&"zero_active", &"ok")
	zero_active.active_seconds = 0.0
	var reversed := _valid_action(&"reversed", &"ok")
	reversed.hit_windows = [Vector2(0.3, 0.2)]
	var nonfinite := _valid_action(&"nonfinite", &"ok")
	nonfinite.recovery_seconds = NAN
	var overflow := _valid_action(&"overflow", &"ok")
	overflow.startup_seconds = 1e308
	overflow.active_seconds = 1e308
	var malformed := _valid_action(&"malformed", &"ok")
	malformed.hit_windows = [Vector2(0.2, 0.2), Vector2(NAN, 0.4)]
	var errors := validator.validate([negative, zero_active, reversed, nonfinite, overflow, malformed], _library([&"ok"]))
	_check("P2-F05-T03", _has(errors, &"startup_seconds", "nonnegative"), "negative phase rejected")
	_check("P2-F05-T03", _has(errors, &"active_seconds", "positive"), "zero active phase rejected")
	_check("P2-F05-T03", _has(errors, &"hit_windows[0]", "greater"), "reversed interval rejected")
	_check("P2-F05-T03", _has(errors, &"recovery_seconds", "finite"), "nonfinite phase rejected")
	var overflow_errors := validator.validate([overflow], _library([&"ok"]))
	_check("P2-F05-T03", _has(overflow_errors, &"recovery_seconds", "total action duration"), "finite phase overflow total rejected")
	_check("P2-F05-T03", _has(errors, &"hit_windows[0]", "greater") and _has(errors, &"hit_windows[1]", "finite"), "empty and nonfinite intervals rejected")
	var exact := _valid_action(&"exact", &"ok")
	exact.hit_windows = [Vector2(0.1, 0.5)]
	errors = validator.validate([exact], _library([&"ok"]))
	_check("P2-F05-T03", errors.is_empty(), "nominal decimal containing boundary accepted")
	var outside := _valid_action(&"outside", &"ok")
	outside.hit_windows = [Vector2(0.1, 0.50000006)]
	errors = validator.validate([outside], _library([&"ok"]))
	_check("P2-F05-T03", _has(errors, &"hit_windows[0]", "containing"), "next representable outside boundary rejected")
	var overlap := _valid_action(&"overlap", &"ok")
	overlap.hit_windows = [Vector2(0.2, 0.3), Vector2(0.29, 0.4)]
	errors = validator.validate([overlap], _library([&"ok"]))
	_check("P2-F05-T03", _has(errors, &"hit_windows[1]", "overlap"), "overlapping intervals rejected")
	var boundary := _valid_action(&"boundary", &"ok")
	boundary.queue_windows = [Vector2(0.0, 0.7)]
	boundary.turn_windows = [Vector2(0.0, 0.7)]
	errors = validator.validate([boundary], _library([&"ok"]))
	_check("P2-F05-T03", errors.is_empty(), "exact action bounds accepted")

func _run_t04() -> void:
	var validator := CombatActionValidator.new()
	var target := _valid_action(&"target", &"ok")
	var source := _valid_action(&"source", &"ok")
	source.queue_windows = [Vector2(0.2, 0.3)]
	source.follow_up_ids = [&"target", &"target"]
	source.cancels = [{&"destination_id": &" ", &"window": Vector2(0.2, 0.3)}, {&"destination_id": &"target", &"window": Vector2(0.2, 0.3)}, {&"destination_id": &"target", &"window": Vector2(0.3, 0.4)}, {&"destination_id": &"source", &"window": Vector2(0.3, 0.4)}, {&"destination_id": &"missing", &"window": Vector2(0.4, 0.5)}]
	var errors := validator.validate([source, target], _library([&"ok"]))
	_check("P2-F05-T04", _has(errors, &"follow_up_ids[1]", "unique"), "duplicate follow-up rejected")
	_check("P2-F05-T04", _has(errors, &"cancels[0]", "nonblank"), "blank cancel destination rejected")
	_check("P2-F05-T04", _has(errors, &"cancels[2]", "unique"), "duplicate cancel rejected")
	_check("P2-F05-T04", _has(errors, &"cancels[3]", "self") and _has(errors, &"cancels[4]", "unresolved"), "self and unknown cancels rejected")
	var no_queue := _valid_action(&"no_queue", &"ok")
	no_queue.follow_up_ids = [&"target"]
	errors = validator.validate([no_queue, target], _library([&"ok"]))
	_check("P2-F05-T04", _has(errors, &"follow_up_ids", "queue"), "follow-up requires queue")
	var legal := _valid_action(&"legal", &"ok")
	legal.queue_windows = [Vector2(0.2, 0.3)]
	legal.follow_up_ids = [&"target"]
	legal.cancels = [{&"destination_id": &"target", &"window": Vector2(0.3, 0.4)}]
	errors = validator.validate([legal, target], _library([&"ok"]))
	_check("P2-F05-T04", errors.is_empty(), "declared follow-up and cancel both accepted")
	var malformed := _valid_action(&"malformed", &"ok")
	malformed.cancels = [{&"destination_id": &"target"}]
	errors = validator.validate([malformed, target], _library([&"ok"]))
	_check("P2-F05-T04", _has(errors, &"cancels[0]", "exactly"), "malformed cancel rejected")

func _run_t05() -> void:
	var validator := CombatActionValidator.new()
	var single := _valid_action(&"single", &"ok")
	single.multi_hit = true
	single.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var reset_only := _valid_action(&"reset_only", &"ok")
	reset_only.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var no_reset := _valid_action(&"no_reset", &"ok")
	no_reset.multi_hit = true
	no_reset.hit_windows = [Vector2(0.2, 0.25), Vector2(0.3, 0.35)]
	var touching := _valid_action(&"touching", &"ok")
	touching.multi_hit = true
	touching.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	touching.hit_windows = [Vector2(0.2, 0.25), Vector2(0.25, 0.35)]
	var errors := validator.validate([single, reset_only, no_reset, touching], _library([&"ok"]))
	_check("P2-F05-T05", _has(errors, &"multi_hit", "two"), "single-window multi-hit rejected")
	_check("P2-F05-T05", _has(errors, &"hit_reset_policy", "enablement"), "reset without enablement rejected")
	_check("P2-F05-T05", _has(errors, &"hit_reset_policy", "reset per window"), "missing reset rejected")
	_check("P2-F05-T05", _has(errors, &"hit_windows[1]", "separated"), "touching multi-hit rejected")
	var legal_single := _valid_action(&"legal_single", &"ok")
	legal_single.hit_windows = [Vector2(0.2, 0.25), Vector2(0.3, 0.35)]
	errors = validator.validate([legal_single], _library([&"ok"]))
	_check("P2-F05-T05", errors.is_empty(), "multiple single-hit windows accepted")
	var legal_multi := _valid_action(&"legal_multi", &"ok")
	legal_multi.multi_hit = true
	legal_multi.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	legal_multi.hit_windows = [Vector2(0.2, 0.25), Vector2(0.3, 0.35)]
	errors = validator.validate([legal_multi], _library([&"ok"]))
	_check("P2-F05-T05", errors.is_empty(), "separated reset multi-hit accepted")

func _run_t06() -> void:
	var validator := CombatActionValidator.new()
	var absent_curve := _valid_action(&"absent_curve", &"ok")
	absent_curve.movement_distance_m = 1.0
	var errors := validator.validate([absent_curve], _library([&"ok"]))
	_check("P2-F05-T06", _has(errors, &"movement_curve", "required"), "positive distance requires curve")
	var bad := _valid_action(&"bad", &"ok")
	bad.movement_distance_m = 1.0
	bad.movement_curve = _curve_with_points([Vector2(0.1, 0.0), Vector2(1.0, 1.0)])
	errors = validator.validate([bad], _library([&"ok"]))
	_check("P2-F05-T06", _has(errors, &"movement_curve", "endpoints"), "invalid curve endpoints rejected")
	var decreasing := _valid_action(&"decreasing", &"ok")
	decreasing.movement_curve = _curve_with_points([Vector2(0.0, 0.0), Vector2(0.5, 0.8), Vector2(0.75, 0.7), Vector2(1.0, 1.0)])
	errors = validator.validate([decreasing], _library([&"ok"]))
	_check("P2-F05-T06", _has(errors, &"movement_curve[2]", "nondecreasing"), "decreasing curve progress rejected")
	var free_tangent := _valid_action(&"free_tangent", &"ok")
	free_tangent.movement_curve = _curve_with_points([Vector2(0.0, 0.0), Vector2(0.5, 0.5), Vector2(1.0, 1.0)])
	free_tangent.movement_curve.set_point_right_mode(0, Curve.TANGENT_FREE)
	free_tangent.movement_curve.set_point_left_mode(1, Curve.TANGENT_FREE)
	errors = validator.validate([free_tangent], _library([&"ok"]))
	_check("P2-F05-T06", _has(errors, &"movement_curve[1]", "linear"), "free tangent rejected")
	var schema := _valid_action(&"schema", &"ok")
	schema.max_correction_degrees = 15.1
	schema.target_policy = 99
	schema.source_constraint = 99
	schema.destination_constraint = 99
	schema.tags = [&"duplicate", &"duplicate", &" "]
	schema.payload[&"damage"] = "wrong"
	schema.payload[&"poise_damage"] = NAN
	schema.payload[&"launch_velocity_mps"] = Vector3(NAN, 0, 0)
	schema.cancels = [{&"destination_id": &"ok"}]
	schema.payload.erase(&"style_event")
	schema.payload[&"extra"] = 1
	schema.payload[&"extra_two"] = 2
	errors = validator.validate([schema], _library([&"ok"]))
	_check("P2-F05-T06", _has(errors, &"max_correction_degrees", "within") and _has(errors, &"target_policy", "enum") and _has(errors, &"source_constraint", "enum") and _has(errors, &"destination_constraint", "enum"), "angle and enum bounds rejected")
	_check("P2-F05-T06", _has(errors, &"tags[1]", "distinct") and _has(errors, &"tags[2]", "nonblank"), "blank and duplicate tags rejected")
	_check("P2-F05-T06", _has(errors, &"payload", "exactly") and _has(errors, &"payload", "missing key style_event") and _has(errors, &"payload", "damage") and _has(errors, &"payload", "poise_damage") and _has(errors, &"payload", "launch"), "payload schema and types rejected")
	_check("P2-F05-T06", _has(errors, &"cancels[0]", "exactly"), "malformed cancel schema rejected")
	var context_errors := validator.validate([], null)
	_check("P2-F05-T06", _has(context_errors, &"context", "action set") and _has(context_errors, &"context", "library"), "missing validation context rejected")
	var invalid_first := validator.validate([schema], _library([&"ok"]))
	var invalid_second := validator.validate([schema], _library([&"ok"]))
	_check("P2-F05-T06", invalid_first == invalid_second and invalid_first.size() > 1 and invalid_first[0]["field"] == &"cancels[0]" and invalid_first[1]["field"] == &"target_policy", "same validator repeats ordered invalid result")
	var stable := _valid_action(&"stable", &"ok")
	var before := stable.payload.duplicate(true)
	var first := validator.validate([stable], _library([&"ok"]))
	var second := validator.validate([stable], _library([&"ok"]))
	_check("P2-F05-T06", first.is_empty() and second.is_empty() and stable.payload == before and stable.hit_windows == [Vector2(0.2, 0.3)], "same validator clears valid result without mutation")

func _valid_action(id: StringName, animation: StringName) -> CombatAction:
	var action := CombatAction.new()
	action.action_id = id
	action.animation_key = animation
	action.startup_seconds = 0.1
	action.active_seconds = 0.4
	action.recovery_seconds = 0.2
	action.hit_windows = [Vector2(0.2, 0.3)]
	action.payload = {&"damage": 1.0, &"poise_damage": 1.0, &"hitstun_seconds": 0.1, &"knockback_speed_mps": 1.0, &"hitstop_seconds": 0.05, &"launch_velocity_mps": Vector3(0, 1, 0), &"style_event": &"hit"}
	return action

func _library(names: Array[StringName]) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for name in names:
		library.add_animation(name, Animation.new())
	return library

func _curve_with_points(points: Array[Vector2]) -> Curve:
	var curve := Curve.new()
	for point in points:
		curve.add_point(point, 0.0, 0.0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	return curve

func _has(errors: Array[Dictionary], field: StringName, reason_part: String) -> bool:
	for error in errors:
		if error.get("field") == field and reason_part in String(error.get("reason")):
			return true
	return false

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1
	_case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition:
		_failures.append({"code": case_id, "message": message})
