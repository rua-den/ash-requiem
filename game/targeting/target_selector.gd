class_name AshTargetSelector
extends Node

signal target_changed(snapshot: Dictionary)
signal mode_changed(mode: String, reason: String)

## Soft auto-aim reach and height gate.
const MAX_RANGE := 8.0
const MAX_HEIGHT_DELTA := 2.0
## Hard lock reach: two thirds of the 22 m arena, so a held lock finds enemies across most of the map.
const LOCK_RANGE := 15.0
## A held lock survives the player's own jump (and a launched enemy): only a clear vertical gap drops it.
const LOCK_HEIGHT_DELTA := 7.0
const MAX_CONE_DEG := 50.0
const SCORE_TIE_EPSILON := 0.000001
## Distances this close (metres) are a tie, broken by stable ID rather than roster order.
const DISTANCE_TIE_EPSILON := 0.001
const LEAD_MARGIN := 0.10
const LEAD_TICKS := 6
const MAX_CORRECTION_DEG := 15.0
const LOS_HEIGHT := 1.0

var _origin: Node3D
var _camera: Node
var _roster: Array[Node] = []
var _manual_mode := false
var _selected_id := 0
var _locked_id := 0
var _defeated_lock_id := 0
var _lead_id := 0
var _lead_ticks := 0
var _last_tick := -1
var _last_aim := Vector3.FORWARD
var _last_snapshot: Dictionary = {}
var _last_reason := "reset"
var _lock_invalidated_this_step := false
var _ray_count := 0
var _emitted_selected := 0
var _emitted_locked := 0
var _emitted_mode := ""
var _emitted_reason := ""

func configure(origin: Node3D, rig: Node, candidates: Array) -> void:
	_origin = origin
	_camera = rig
	_roster.clear()
	for candidate in candidates:
		if candidate is Node:
			_roster.append(candidate as Node)
	reset_selection()

## Swap the roster without dropping the current selection or hard lock (spawns and deaths happen mid-lock).
func update_roster(candidates: Array) -> void:
	_roster.clear()
	for candidate in candidates:
		if candidate is Node:
			_roster.append(candidate as Node)

func get_locked_id() -> int:
	return _locked_id

## Call from the arena's actual death event, before removing the enemy from the roster.
## Eligibility and roster absence by themselves do not imply a combat defeat.
func note_target_defeated(id: int) -> void:
	if id > 0 and id == _locked_id:
		_defeated_lock_id = id

func set_manual_mode(enabled: bool) -> void:
	_manual_mode = enabled
	_selected_id = 0
	_locked_id = 0
	_defeated_lock_id = 0
	_clear_lead()
	_last_reason = "manual_mode" if enabled else "soft_mode"

func reset_selection() -> void:
	_selected_id = 0
	_locked_id = 0
	_defeated_lock_id = 0
	_clear_lead()
	_last_tick = -1
	_last_aim = Vector3.FORWARD
	_last_reason = "reset"
	_last_snapshot = {}

func step_selection(tick: int, raw_aim: Vector3, commands: Array[StringName] = []) -> Dictionary:
	if tick <= _last_tick:
		var duplicate := _last_snapshot.duplicate(true)
		duplicate["reason"] = "duplicate_tick"
		return duplicate
	var lock_defeated := _locked_id > 0 and _defeated_lock_id == _locked_id
	_defeated_lock_id = 0
	var tick_gap := _last_tick >= 0 and tick != _last_tick + 1
	_last_tick = tick
	var resolved_raw := _resolve_raw_aim(raw_aim)
	var observations := _observe_candidates(resolved_raw)
	if _manual_mode:
		_selected_id = 0
		_locked_id = 0
		_clear_lead()
		_last_reason = "manual_mode"
		_last_snapshot = _make_snapshot(tick, resolved_raw, resolved_raw, observations, "manual")
		return _publish(_last_snapshot)
	if tick_gap:
		_clear_lead()
	_lock_invalidated_this_step = false
	var locked_observation := _find_observation(observations, _locked_id)
	var explicit_reason := ""
	if _locked_id > 0 and not bool(locked_observation.get("globally_eligible", false)):
		_last_reason = "lock_lost_defeated" if lock_defeated else "lock_lost_" + String(locked_observation.get("global_reason", "invalid"))
		_locked_id = 0
		_selected_id = 0
		_clear_lead()
		var successor: Dictionary = _best_lock(observations) if lock_defeated else {}
		if successor.is_empty():
			_lock_invalidated_this_step = true
		else:
			_locked_id = int(successor["id"])
			_selected_id = _locked_id
			_last_reason = "successor_after_death"
	for command in commands:
		if command == &"target_release":
			if _locked_id > 0:
				_locked_id = 0
				_selected_id = 0
				_clear_lead()
				explicit_reason = "explicit_release"
				_last_reason = explicit_reason
		elif command == &"target_lock":
			# Hold-to-lock: acquiring never toggles. Release is its own command.
			if _locked_id <= 0 and not _lock_invalidated_this_step:
				var acquire := _best_lock(observations)
				if not acquire.is_empty():
					_locked_id = int(acquire["id"])
					_selected_id = _locked_id
					explicit_reason = "explicit_acquire"
					_last_reason = explicit_reason
				else:
					_last_reason = "acquire_no_eligible_target"
		elif command == &"target_switch" and _locked_id > 0:
			var cycle := _cycle_lock(observations, _locked_id)
			if not cycle.is_empty():
				_locked_id = int(cycle["id"])
				_selected_id = _locked_id
				explicit_reason = "explicit_cycle"
				_last_reason = explicit_reason
	if _locked_id > 0:
		var active_lock := _find_observation(observations, _locked_id)
		if bool(active_lock.get("globally_eligible", false)):
			_selected_id = _locked_id
			_last_snapshot = _make_snapshot(tick, resolved_raw, active_lock["bearing"] as Vector3, observations, "hard_lock")
			return _publish(_last_snapshot)
	var best := _best_soft(observations)
	var incumbent := _find_observation(observations, _selected_id)
	if not bool(incumbent.get("soft_eligible", false)):
		var incumbent_reason := String(incumbent.get("soft_reason", "none"))
		_selected_id = 0
		if not best.is_empty():
			_selected_id = int(best["id"])
			if explicit_reason.is_empty() and not _lock_invalidated_this_step:
				_last_reason = "soft_fallback"
			_clear_lead()
		elif explicit_reason.is_empty() and not _lock_invalidated_this_step:
			_last_reason = "soft_loss_" + incumbent_reason
		_clear_lead()
	else:
		if not best.is_empty() and int(best["id"]) != _selected_id and float(best["score"]) >= float(incumbent.get("score", 0.0)) + LEAD_MARGIN:
			if _lead_id == int(best["id"]) and not tick_gap:
				_lead_ticks += 1
			else:
				_lead_id = int(best["id"])
				_lead_ticks = 1
			if _lead_ticks >= LEAD_TICKS:
				_selected_id = _lead_id
				_last_reason = "soft_hysteresis_switch"
				_clear_lead()
		else:
			_clear_lead()
	var selected := _find_observation(observations, _selected_id)
	var resolved := resolved_raw
	if bool(selected.get("soft_eligible", false)):
		resolved = _correct_aim(resolved_raw, selected["bearing"] as Vector3)
	_last_snapshot = _make_snapshot(tick, resolved_raw, resolved, observations, "soft")
	return _publish(_last_snapshot)

func get_selection_snapshot() -> Dictionary:
	return _last_snapshot.duplicate(true)

func _publish(snapshot: Dictionary) -> Dictionary:
	var changed := int(snapshot["selected_id"]) != _emitted_selected or int(snapshot["locked_id"]) != _emitted_locked
	var mode_transition := String(snapshot["mode"]) != _emitted_mode or String(snapshot["reason"]) != _emitted_reason
	if changed:
		target_changed.emit(snapshot.duplicate(true))
	if mode_transition:
		mode_changed.emit(String(snapshot["mode"]), String(snapshot["reason"]))
	_emitted_selected = int(snapshot["selected_id"])
	_emitted_locked = int(snapshot["locked_id"])
	_emitted_mode = String(snapshot["mode"])
	_emitted_reason = String(snapshot["reason"])
	return snapshot.duplicate(true)

func _observe_candidates(raw_aim: Vector3) -> Array[Dictionary]:
	var observations: Array[Dictionary] = []
	var ids: Dictionary = {}
	var counts: Dictionary = {}
	_ray_count = 0
	if not is_instance_valid(_origin) or not _origin.is_inside_tree() or not _origin.global_position.is_finite():
		return observations
	for candidate in _roster:
		if is_instance_valid(candidate):
			var candidate_id := int(candidate.get("stable_id"))
			counts[candidate_id] = int(counts.get(candidate_id, 0)) + 1
	var duplicate_ids: Array[int] = []
	for candidate_id in counts:
		if int(candidate_id) > 0 and int(counts[candidate_id]) > 1:
			duplicate_ids.append(int(candidate_id))
	duplicate_ids.sort()
	for duplicate_id in duplicate_ids:
		observations.append({"id": duplicate_id, "score": -1.0, "angle": 180.0, "distance": 0.0, "bearing": Vector3.FORWARD, "soft_eligible": false, "globally_eligible": false, "soft_reason": "duplicate_stable_id", "global_reason": "duplicate_stable_id"})
	for candidate in _roster:
		if not is_instance_valid(candidate):
			continue
		var id := int(candidate.get("stable_id"))
		if id <= 0:
			continue
		if int(counts.get(id, 0)) > 1:
			continue
		if ids.has(id):
			continue
		ids[id] = true
		var position: Vector3 = candidate.global_position if candidate is Node3D else Vector3.INF
		var finite_position := position.is_finite()
		var live := bool(candidate.get("alive")) and bool(candidate.get("enabled")) and finite_position and candidate.is_inside_tree()
		var global_reason := "eligible"
		var soft_reason := "eligible"
		var bearing := _bearing_to(position) if finite_position else Vector3.FORWARD
		var distance := _horizontal_distance(position) if finite_position else 0.0
		var angle := rad_to_deg(_angle_between(raw_aim, bearing)) if finite_position else 180.0
		var viewport: Dictionary = _camera.get_viewport_observation(position) if live and is_instance_valid(_camera) and _camera.has_method("get_viewport_observation") else {"on_screen": false, "behind": true}
		var los := false
		if live and is_instance_valid(_origin) and _origin.is_inside_tree() and _origin.global_position.is_finite() and is_instance_valid(_camera) and bool(viewport.get("on_screen", false)) and not bool(viewport.get("behind", false)) and distance <= LOCK_RANGE and absf(position.y - _origin.global_position.y) <= LOCK_HEIGHT_DELTA:
			_ray_count += 1
			los = _has_line_of_sight(position)
		if not finite_position: global_reason = "invalid_position"
		elif not live: global_reason = "dead_or_disabled"
		elif bool(viewport.get("behind", false)): global_reason = "behind_camera"
		elif not bool(viewport.get("on_screen", false)): global_reason = "off_screen"
		elif distance > LOCK_RANGE: global_reason = "out_of_range"
		elif absf(position.y - _origin.global_position.y) > LOCK_HEIGHT_DELTA: global_reason = "height_out_of_range"
		elif not los: global_reason = "blocked_los"
		var globally_eligible := global_reason == "eligible"
		if not globally_eligible: soft_reason = global_reason
		elif distance > MAX_RANGE: soft_reason = "out_of_range"
		elif absf(position.y - _origin.global_position.y) > MAX_HEIGHT_DELTA: soft_reason = "height_out_of_range"
		elif angle > MAX_CONE_DEG: soft_reason = "outside_intent_cone"
		var soft_eligible := globally_eligible and soft_reason == "eligible"
		var score := 0.75 * (1.0 - angle / MAX_CONE_DEG) + 0.25 * (1.0 - minf(distance, MAX_RANGE) / MAX_RANGE) if globally_eligible else -1.0
		observations.append({"id": id, "score": score, "angle": angle, "distance": distance, "bearing": bearing, "soft_eligible": soft_eligible, "globally_eligible": globally_eligible, "soft_reason": soft_reason, "global_reason": global_reason})
	return observations

func _best_soft(observations: Array[Dictionary]) -> Dictionary:
	var eligible := observations.filter(func(item: Dictionary) -> bool: return bool(item["soft_eligible"]))
	if eligible.is_empty(): return {}
	var maximum := -INF
	for item in eligible: maximum = maxf(maximum, float(item["score"]))
	eligible = eligible.filter(func(item: Dictionary) -> bool: return maximum - float(item["score"]) <= SCORE_TIE_EPSILON)
	eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return eligible[0]

## Lock acquisition: best soft candidate in front, else the nearest globally valid enemy around the player.
func _best_lock(observations: Array[Dictionary]) -> Dictionary:
	var soft := _best_soft(observations)
	if not soft.is_empty():
		return soft
	var minimum := INF
	for item in observations:
		if bool(item["globally_eligible"]):
			minimum = minf(minimum, float(item["distance"]))
	var nearest: Dictionary = {}
	for item in observations:
		if bool(item["globally_eligible"]) and float(item["distance"]) - minimum <= DISTANCE_TIE_EPSILON \
				and (nearest.is_empty() or int(item["id"]) < int(nearest["id"])):
			nearest = item
	return nearest

func _cycle_lock(observations: Array[Dictionary], current_id: int) -> Dictionary:
	var eligible := observations.filter(func(item: Dictionary) -> bool: return bool(item["globally_eligible"]))
	eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for index in eligible.size():
		if int(eligible[index]["id"]) == current_id: return eligible[(index + 1) % eligible.size()]
	return eligible[0] if not eligible.is_empty() else {}

func _find_observation(observations: Array[Dictionary], id: int) -> Dictionary:
	for item in observations:
		if int(item["id"]) == id: return item
	return {}

func _has_line_of_sight(position: Vector3) -> bool:
	if _origin == null or not _origin.is_inside_tree(): return false
	# Chest height on both ends: origins sit on the floor, and a ray along the floor top reports the floor as blocking.
	var lift := Vector3(0.0, LOS_HEIGHT, 0.0)
	var query := PhysicsRayQueryParameters3D.create(_origin.global_position + lift, position + lift)
	query.collision_mask = 1
	query.collide_with_areas = false
	return _origin.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _resolve_raw_aim(value: Vector3) -> Vector3:
	var planar := Vector3(value.x, 0.0, value.z)
	if planar.is_finite() and planar.length_squared() > 0.000001:
		_last_aim = planar.normalized()
	return _last_aim

func _bearing_to(position: Vector3) -> Vector3:
	var offset := position - _origin.global_position
	offset.y = 0.0
	return offset.normalized() if offset.length_squared() > 0.000001 else Vector3.FORWARD

func _horizontal_distance(position: Vector3) -> float:
	var offset := position - _origin.global_position
	return Vector2(offset.x, offset.z).length()

func _angle_between(a: Vector3, b: Vector3) -> float:
	return acos(clampf(a.normalized().dot(b.normalized()), -1.0, 1.0))

func _correct_aim(raw: Vector3, bearing: Vector3) -> Vector3:
	var angle := _angle_between(raw, bearing)
	return raw.rotated(Vector3.UP, signf(Vector3.UP.dot(raw.cross(bearing))) * minf(angle, deg_to_rad(MAX_CORRECTION_DEG))).normalized()

func _clear_lead() -> void:
	_lead_id = 0
	_lead_ticks = 0

func _make_snapshot(tick: int, raw: Vector3, resolved: Vector3, observations: Array[Dictionary], mode: String) -> Dictionary:
	var diagnostics: Array[Dictionary] = []
	for item in observations:
		var copy: Dictionary = {}
		for key in item:
			if key != "bearing": # diagnostics omit the bearing; built directly instead of duplicate + erase
				copy[key] = item[key]
		diagnostics.append(copy)
	return {"tick": tick, "selected_id": _selected_id, "locked_id": _locked_id, "raw_aim": raw, "resolved_aim": resolved, "reason": _last_reason, "mode": mode, "candidates": diagnostics, "ray_count": _ray_count}
