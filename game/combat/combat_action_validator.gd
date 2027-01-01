class_name CombatActionValidator
extends RefCounted

const _PAYLOAD_KEYS := [&"damage", &"poise_damage", &"hitstun_seconds", &"knockback_speed_mps", &"hitstop_seconds", &"launch_velocity_mps", &"style_event"]

func validate(actions: Array[CombatAction], animations: AnimationLibrary) -> Array[Dictionary]:
	var errors: Array[Dictionary] = []
	if actions.is_empty():
		_add(errors, -1, &"", &"context", "action set must not be empty")
	if animations == null:
		_add(errors, -1, &"", &"context", "animation library is required")
	var ids: Dictionary = {}
	var counts: Dictionary = {}
	for i in actions.size():
		var action := actions[i]
		if action != null and not _blank(action.action_id):
			counts[action.action_id] = counts.get(action.action_id, 0) + 1
			if not ids.has(action.action_id): ids[action.action_id] = i
	for i in actions.size():
		var action := actions[i]
		if action == null:
			_add(errors, i, &"", &"action", "entry must not be null")
			continue
		var id := action.action_id
		if _blank(id):
			_add(errors, i, id, &"action_id", "must be nonblank")
		elif counts.get(id, 0) > 1 and ids.get(id, -1) != i:
			_add(errors, i, id, &"action_id", "must be unique")
		_validate_action(errors, ids, counts, animations, i, action)
	return errors

func _validate_action(errors: Array[Dictionary], ids: Dictionary, counts: Dictionary, animations: AnimationLibrary, index: int, action: CombatAction) -> void:
	var id := action.action_id
	if _blank(action.animation_key):
		_add(errors, index, id, &"animation_key", "must be nonblank")
	elif animations != null and not animations.has_animation(action.animation_key):
		_add(errors, index, id, &"animation_key", "is not present in the animation library")
	if not _finite_nonnegative(action.startup_seconds):
		_add(errors, index, id, &"startup_seconds", "must be finite and nonnegative")
	if not _finite_positive(action.active_seconds):
		_add(errors, index, id, &"active_seconds", "must be finite and positive")
	if not _finite_nonnegative(action.recovery_seconds):
		_add(errors, index, id, &"recovery_seconds", "must be finite and nonnegative")
	var total := action.startup_seconds + action.active_seconds + action.recovery_seconds
	if not is_finite(total):
		_add(errors, index, id, &"recovery_seconds", "total action duration must be finite")
	_validate_intervals(errors, index, id, &"hit_windows", action.hit_windows, action.startup_seconds, action.startup_seconds + action.active_seconds, true, action.multi_hit)
	_validate_intervals(errors, index, id, &"queue_windows", action.queue_windows, 0.0, total, false)
	if action.queue_windows.size() > 1:
		_add(errors, index, id, &"queue_windows", "may contain at most one interval")
	_validate_intervals(errors, index, id, &"turn_windows", action.turn_windows, 0.0, total, false)
	if action.turn_windows.size() > 1:
		_add(errors, index, id, &"turn_windows", "may contain at most one interval")
	_validate_followups(errors, index, id, ids, counts, action)
	_validate_cancels(errors, index, id, ids, counts, action)
	if not _finite_nonnegative(action.movement_distance_m):
		_add(errors, index, id, &"movement_distance_m", "must be finite and nonnegative")
	_validate_curve(errors, index, id, action)
	if action.target_policy != CombatAction.TargetPolicy.OPTIONAL and action.target_policy != CombatAction.TargetPolicy.REQUIRED:
		_add(errors, index, id, &"target_policy", "has an invalid enum value")
	if not is_finite(action.max_correction_degrees) or action.max_correction_degrees < 0.0 or action.max_correction_degrees > 15.0:
		_add(errors, index, id, &"max_correction_degrees", "must be finite and within [0, 15]")
	_validate_payload(errors, index, id, action.payload)
	_validate_tags(errors, index, id, action.tags)
	if action.source_constraint < CombatAction.SourceConstraint.EITHER or action.source_constraint > CombatAction.SourceConstraint.AIR:
		_add(errors, index, id, &"source_constraint", "has an invalid enum value")
	if action.destination_constraint < CombatAction.DestinationConstraint.PRESERVE or action.destination_constraint > CombatAction.DestinationConstraint.AIR:
		_add(errors, index, id, &"destination_constraint", "has an invalid enum value")
	_validate_multihit(errors, index, id, action)
	var geometry := action.window_geometry_issue()
	if not geometry.is_empty():
		_add(errors, index, id, geometry.field, geometry.reason)

func _validate_intervals(errors: Array[Dictionary], index: int, id: StringName, field: StringName, intervals: Array[Vector2], lower: float, upper: float, require_order: bool, multi_hit: bool = false) -> void:
	var bounds := Vector2(lower, upper)
	var previous := Vector2(-INF, -INF)
	for interval_index in intervals.size():
		var interval := intervals[interval_index]
		var field_name := StringName("%s[%d]" % [field, interval_index])
		if not is_finite(interval.x) or not is_finite(interval.y):
			_add(errors, index, id, field_name, "endpoints must be finite")
			continue
		if interval.y <= interval.x:
			_add(errors, index, id, field_name, "end must be greater than start")
		if interval.x < bounds.x or interval.y > bounds.y:
			_add(errors, index, id, field_name, "must fit its containing phase")
		if interval_index > 0:
			if require_order and interval.x < previous.x:
				_add(errors, index, id, field_name, "hit windows must be authored in ascending order")
			if interval.x < previous.y:
				_add(errors, index, id, field_name, "windows must not overlap")
			if multi_hit and interval.x <= previous.y:
				_add(errors, index, id, field_name, "multi-hit windows must be separated")
		previous = interval

func _validate_followups(errors: Array[Dictionary], index: int, id: StringName, ids: Dictionary, counts: Dictionary, action: CombatAction) -> void:
	var seen: Dictionary = {}
	for n in action.follow_up_ids.size():
		var destination: StringName = action.follow_up_ids[n]
		var field := StringName("follow_up_ids[%d]" % n)
		if _blank(destination):
			_add(errors, index, id, field, "destination must be nonblank")
		elif seen.has(destination):
			_add(errors, index, id, field, "destination must be unique")
		elif destination == id:
			_add(errors, index, id, field, "self transitions are not allowed")
		elif not ids.has(destination) or counts.get(destination, 0) > 1:
			_add(errors, index, id, field, "destination action is unresolved")
		seen[destination] = true
	if not action.follow_up_ids.is_empty() and action.queue_windows.is_empty():
		_add(errors, index, id, &"follow_up_ids", "requires a queue window")

func _validate_cancels(errors: Array[Dictionary], index: int, id: StringName, ids: Dictionary, counts: Dictionary, action: CombatAction) -> void:
	var seen: Dictionary = {}
	for n in action.cancels.size():
		var row: Dictionary = action.cancels[n]
		var field := StringName("cancels[%d]" % n)
		if row.keys().size() != 2 or not row.has(&"destination_id") or not row.has(&"window"):
			_add(errors, index, id, field, "must contain exactly destination_id and window")
			continue
		if not (row[&"destination_id"] is StringName) or not (row[&"window"] is Vector2):
			_add(errors, index, id, field, "destination_id must be StringName and window must be Vector2")
			continue
		var destination: StringName = row[&"destination_id"]
		if _blank(destination):
			_add(errors, index, id, field, "destination must be nonblank")
		elif seen.has(destination):
			_add(errors, index, id, field, "destination must be unique")
		elif destination == id:
			_add(errors, index, id, field, "self transitions are not allowed")
		elif not ids.has(destination) or counts.get(destination, 0) > 1:
			_add(errors, index, id, field, "destination action is unresolved")
		seen[destination] = true
		_validate_intervals(errors, index, id, field, [row[&"window"]], 0.0, action.startup_seconds + action.active_seconds + action.recovery_seconds, false)

func _validate_curve(errors: Array[Dictionary], index: int, id: StringName, action: CombatAction) -> void:
	if action.movement_distance_m > 0.0 and action.movement_curve == null:
		_add(errors, index, id, &"movement_curve", "is required for positive displacement")
	if action.movement_curve == null:
		return
	var curve := action.movement_curve
	if curve.point_count < 2:
		_add(errors, index, id, &"movement_curve", "must contain at least two points")
		return
	var first := curve.get_point_position(0)
	var last := curve.get_point_position(curve.point_count - 1)
	if first != Vector2.ZERO or last != Vector2.ONE:
		_add(errors, index, id, &"movement_curve", "endpoints must be exactly (0, 0) and (1, 1)")
	var previous := Vector2(-INF, -INF)
	for point_index in curve.point_count:
		var point := curve.get_point_position(point_index)
		if not is_finite(point.x) or not is_finite(point.y):
			_add(errors, index, id, StringName("movement_curve[%d]" % point_index), "point coordinates must be finite")
		if point.x < 0.0 or point.x > 1.0 or point.y < 0.0 or point.y > 1.0:
			_add(errors, index, id, StringName("movement_curve[%d]" % point_index), "points must be within [0, 1]")
		if point_index > 0:
			if point.x <= previous.x:
				_add(errors, index, id, StringName("movement_curve[%d]" % point_index), "time coordinates must strictly increase")
			if point.y < previous.y:
				_add(errors, index, id, StringName("movement_curve[%d]" % point_index), "progress must be nondecreasing")
			if curve.get_point_right_mode(point_index - 1) != Curve.TANGENT_LINEAR or curve.get_point_left_mode(point_index) != Curve.TANGENT_LINEAR:
				_add(errors, index, id, StringName("movement_curve[%d]" % point_index), "internal tangents must be linear")
		previous = point

func _validate_payload(errors: Array[Dictionary], index: int, id: StringName, data: Dictionary) -> void:
	if data.keys().size() != _PAYLOAD_KEYS.size():
		_add(errors, index, id, &"payload", "must contain exactly the seven declared keys")
	for key in _PAYLOAD_KEYS:
		if not data.has(key):
			_add(errors, index, id, &"payload", "missing key %s" % key)
			continue
		var value = data[key]
		if key == &"launch_velocity_mps":
			if not (value is Vector3) or not is_finite(value.x) or not is_finite(value.y) or not is_finite(value.z):
				_add(errors, index, id, &"payload", "launch_velocity_mps must be a finite Vector3")
		elif key == &"style_event":
			if not (value is StringName):
				_add(errors, index, id, &"payload", "style_event must be StringName")
			elif value != &"" and String(value).strip_edges().is_empty():
				_add(errors, index, id, &"payload", "style_event must not be whitespace-only")
		elif not _finite_nonnegative_number(value):
			_add(errors, index, id, &"payload", "%s must be a nonnegative finite number" % key)

func _validate_tags(errors: Array[Dictionary], index: int, id: StringName, values: Array[StringName]) -> void:
	var seen: Dictionary = {}
	for n in values.size():
		var tag: StringName = values[n]
		if _blank(tag) or String(tag).strip_edges().is_empty():
			_add(errors, index, id, StringName("tags[%d]" % n), "must be nonblank")
		elif seen.has(tag):
			_add(errors, index, id, StringName("tags[%d]" % n), "must be distinct")
		seen[tag] = true

func _validate_multihit(errors: Array[Dictionary], index: int, id: StringName, action: CombatAction) -> void:
	if action.multi_hit and action.hit_windows.size() < 2:
		_add(errors, index, id, &"multi_hit", "requires at least two hit windows")
	if not action.multi_hit and action.hit_reset_policy != CombatAction.HitResetPolicy.NONE:
		_add(errors, index, id, &"hit_reset_policy", "reset requires multi_hit enablement")
	if action.hit_reset_policy != CombatAction.HitResetPolicy.NONE and action.hit_reset_policy != CombatAction.HitResetPolicy.RESET_PER_WINDOW:
		_add(errors, index, id, &"hit_reset_policy", "has an invalid enum value")
	if action.multi_hit:
		if action.hit_reset_policy != CombatAction.HitResetPolicy.RESET_PER_WINDOW:
			_add(errors, index, id, &"hit_reset_policy", "multi_hit requires reset per window")

func _finite_nonnegative(value: float) -> bool:
	return is_finite(value) and value >= 0.0

func _finite_positive(value: float) -> bool:
	return is_finite(value) and value > 0.0

func _finite_nonnegative_number(value: Variant) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value)) and float(value) >= 0.0

func _blank(value: StringName) -> bool:
	return value == &"" or String(value).strip_edges().is_empty()

func _add(errors: Array[Dictionary], action_index: int, id: StringName, field: StringName, reason: String) -> void:
	errors.append({"action_index": action_index, "action_id": id, "field": field, "reason": reason})
