extends Node3D

const PHASE_IDLE := "IDLE"
const PHASE_STARTUP := "STARTUP"
const PHASE_ACTIVE := "ACTIVE"
const PHASE_RECOVERY := "RECOVERY"

const STARTUP_SECONDS := 0.100
const ACTIVE_SECONDS := 0.100
const RECOVERY_SECONDS := 0.200
const ACTIVE_START := STARTUP_SECONDS
const ACTIVE_END := STARTUP_SECONDS + ACTIVE_SECONDS
const ACTION_END := STARTUP_SECONDS + ACTIVE_SECONDS + RECOVERY_SECONDS

const ATTACK_DISPLACEMENT := 0.90
const ATTACK_REACH := 1.35
const SWING_START_DEG := -70.0
const SWING_END_DEG := 70.0
const SWEEP_RADIUS := 0.55
const MAX_SWEEP_SPACING := 0.25
const MAX_SWEEP_INTERVALS := 16
const MAX_SWEEP_POINTS := 17
const MAX_QUERY_RESULTS := 16
const HURTBOX_MASK := 16

const HITSTOP_SECONDS := 0.050
const CAMERA_IMPULSE_SECONDS := 0.120
const CAMERA_IMPULSE_AMPLITUDE := 0.18
const TARGET_REACTION_SECONDS := 0.120
const TARGET_REACTION_DISTANCE := 0.40

const ATTACKER_ORIGIN := Vector3(-2.0, 0.0, 0.0)
const PRIMARY_NORMAL := Vector3(0.10, 0.0, 0.0)
const PRIMARY_WHIFF := Vector3(3.50, 0.0, 2.50)
const PRIMARY_TWO := Vector3(0.10, 0.0, -0.45)
const SECONDARY_TWO := Vector3(0.10, 0.0, 0.65)

const SCENARIO_IDS := [
	"HIT-S01-CENTER",
	"HIT-S02-WHIFF",
	"HIT-S03-HIGH-SPEED",
	"HIT-S04-DUAL-HURTBOX",
	"HIT-S05-TWO-RECEIVERS",
	"HIT-S06-PRESENTATION",
	"HIT-S07-REPEAT",
]

const SCENARIO_HELP := {
	"HIT-S01-CENTER": "Normal hit — press J and read phase / query / reaction.",
	"HIT-S02-WHIFF": "Whiff — J must not trigger hitstop, camera kick, or reaction.",
	"HIT-S03-HIGH-SPEED": "Probe fixture — automated 4 m sweep proves anti-tunneling.",
	"HIT-S04-DUAL-HURTBOX": "One receiver owns two hurtboxes — one attack may damage it once.",
	"HIT-S05-TWO-RECEIVERS": "Two receiver IDs — one swing may hit each exactly once.",
	"HIT-S06-PRESENTATION": "Toggle P — logical hit result must match with presentation ON/OFF.",
	"HIT-S07-REPEAT": "Repeat/reset soak — automated proof runs 100 attack instances.",
}

var _probe_mode: bool = false
var _presentation_enabled: bool = true
var _debug_visible: bool = true
var _scenario_index: int = 0

var _phase: String = PHASE_IDLE
var _action_time: float = 0.0
var _attack_instance_id: int = 0
var _next_attack_instance_id: int = 1
var _hit_registry: Dictionary = {}
var _hit_events: Array[Dictionary] = []
var _accepted_hit_count: int = 0
var _last_attack_outcome: String = "NONE"

var _hitstop_remaining: float = 0.0
var _hitstop_pause_steps: int = 0
var _hitstop_started_count: int = 0
var _camera_impulse_remaining: float = 0.0
var _camera_impulse_elapsed: float = 0.0
var _camera_impulse_started_count: int = 0
var _max_camera_impulse_offset_observed: float = 0.0

var _last_sweep_sample_count: int = 0
var _last_query_center := Vector3.ZERO
var _last_raw_candidate_count: int = 0
var _last_unique_candidate_count: int = 0
var _max_raw_candidate_count: int = 0
var _max_unique_candidate_count: int = 0
var _last_distinct_collider_count: int = 0
var _max_distinct_collider_count: int = 0
var _sweep_overflow_detected: bool = false

var _attacker: Node3D
var _weapon_pivot: Node3D
var _camera: Camera3D
var _camera_base_position := Vector3(5.4, 7.8, 8.4)
var _hud: Label
var _query_shape: SphereShape3D
var _query_debug_nodes: Array[MeshInstance3D] = []
var _receivers: Dictionary = {}


func _ready() -> void:
	_build_scene()
	_set_scenario_internal(SCENARIO_IDS[_scenario_index], true)
	_apply_attack_pose(0.0)
	_update_hud()


func _physics_process(delta: float) -> void:
	if _probe_mode:
		return
	if Input.is_action_just_pressed("attack"):
		start_attack()
	step_simulation(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _probe_mode:
		return
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	match key_event.physical_keycode:
		KEY_P:
			set_presentation_enabled(not _presentation_enabled)
		KEY_R:
			reset_lab(true)
		KEY_BRACKETLEFT:
			_scenario_index = wrapi(_scenario_index - 1, 0, SCENARIO_IDS.size())
			_set_scenario_internal(SCENARIO_IDS[_scenario_index], true)
		KEY_BRACKETRIGHT:
			_scenario_index = wrapi(_scenario_index + 1, 0, SCENARIO_IDS.size())
			_set_scenario_internal(SCENARIO_IDS[_scenario_index], true)
		KEY_F1:
			_debug_visible = not _debug_visible
			_hud.visible = _debug_visible
			_set_query_debug_visible(false)


func set_probe_mode(enabled: bool) -> void:
	_probe_mode = enabled
	_hud.visible = not enabled and _debug_visible
	_set_query_debug_visible(false)


func set_presentation_enabled(enabled: bool) -> void:
	_presentation_enabled = enabled
	if not enabled:
		_hitstop_remaining = 0.0
		_camera_impulse_remaining = 0.0
		_camera_impulse_elapsed = 0.0
		_camera.global_position = _camera_base_position
		_apply_receiver_materials()
	_update_hud()


func is_presentation_enabled() -> bool:
	return _presentation_enabled


func get_scenario_ids() -> Array[String]:
	var ids: Array[String] = []
	for value in SCENARIO_IDS:
		ids.append(String(value))
	return ids


func get_scenario_id() -> String:
	return String(SCENARIO_IDS[_scenario_index])


func set_scenario(scenario_id: String) -> void:
	if scenario_id not in SCENARIO_IDS:
		push_error("P1-F03 unknown scenario: %s" % scenario_id)
		return
	_scenario_index = SCENARIO_IDS.find(scenario_id)
	_set_scenario_internal(scenario_id, true)


func reset_lab(clear_history: bool = true) -> void:
	_reset_transient_state()
	if clear_history:
		_next_attack_instance_id = 1
		_hit_events.clear()
		for receiver_id_value in _receivers.keys():
			var receiver_id := String(receiver_id_value)
			var receiver: Dictionary = _receivers[receiver_id]
			receiver["logical_hits"] = 0
			receiver["reaction_count"] = 0
			_receivers[receiver_id] = receiver
	_apply_scenario_positions()
	_apply_attack_pose(0.0)
	_apply_receiver_materials()
	_update_hud()


func prepare_repeat() -> void:
	_reset_transient_state(false)
	_apply_scenario_positions()
	_apply_attack_pose(0.0)
	_apply_receiver_materials()
	_update_hud()


func start_attack() -> bool:
	if _phase != PHASE_IDLE or _hitstop_remaining > 0.0:
		return false
	_attack_instance_id = _next_attack_instance_id
	_next_attack_instance_id += 1
	_hit_registry.clear()
	_accepted_hit_count = 0
	_last_attack_outcome = "PENDING"
	_action_time = 0.0
	_phase = PHASE_STARTUP
	_last_sweep_sample_count = 0
	_last_query_center = Vector3.ZERO
	_last_raw_candidate_count = 0
	_last_unique_candidate_count = 0
	_max_raw_candidate_count = 0
	_max_unique_candidate_count = 0
	_last_distinct_collider_count = 0
	_max_distinct_collider_count = 0
	_hitstop_pause_steps = 0
	_hitstop_started_count = 0
	_camera_impulse_started_count = 0
	_max_camera_impulse_offset_observed = 0.0
	_sweep_overflow_detected = false
	_emit_phase_marker()
	_apply_attack_pose(0.0)
	_update_hud()
	return true


func step_simulation(delta: float) -> void:
	if delta <= 0.0:
		return

	var was_hitstop := _hitstop_remaining > 0.0
	_advance_feedback(delta)
	if was_hitstop:
		_hitstop_pause_steps += 1
		_update_hud()
		return

	if _phase == PHASE_IDLE:
		_advance_receiver_reactions(delta)
		_update_hud()
		return

	var previous_time: float = _action_time
	var next_time: float = minf(_action_time + delta, ACTION_END)

	var active_from: float = maxf(previous_time, ACTIVE_START)
	var active_to: float = minf(next_time, ACTIVE_END)
	if active_to > active_from + 0.0000001:
		var from_point: Vector3 = _query_center_at_time(active_from)
		var to_point: Vector3 = _query_center_at_time(active_to)
		_run_swept_query(from_point, to_point)

	_action_time = next_time
	_apply_attack_pose(_action_time)
	if _hitstop_remaining <= 0.0:
		_advance_receiver_reactions(delta)

	var next_phase: String = _phase_for_time(_action_time)
	if next_phase != _phase:
		_phase = next_phase
		_emit_phase_marker()

	if _phase == PHASE_IDLE:
		_last_attack_outcome = "HIT" if _accepted_hit_count > 0 else "WHIFF"
		_set_query_debug_visible(false)

	_update_hud()


func is_idle() -> bool:
	return _phase == PHASE_IDLE and _hitstop_remaining <= 0.0


func get_phase() -> String:
	return _phase


func get_contract_snapshot() -> Dictionary:
	return {
		"startup_seconds": STARTUP_SECONDS,
		"active_seconds": ACTIVE_SECONDS,
		"recovery_seconds": RECOVERY_SECONDS,
		"attack_displacement": ATTACK_DISPLACEMENT,
		"sweep_radius": SWEEP_RADIUS,
		"max_sweep_spacing": MAX_SWEEP_SPACING,
		"max_sweep_points": MAX_SWEEP_POINTS,
		"max_query_results": MAX_QUERY_RESULTS,
		"hurtbox_mask": HURTBOX_MASK,
		"hitstop_seconds": HITSTOP_SECONDS,
		"camera_impulse_seconds": CAMERA_IMPULSE_SECONDS,
		"camera_impulse_amplitude": CAMERA_IMPULSE_AMPLITUDE,
		"target_reaction_seconds": TARGET_REACTION_SECONDS,
		"target_reaction_distance": TARGET_REACTION_DISTANCE,
		"engine_time_scale": Engine.time_scale,
	}


func get_snapshot() -> Dictionary:
	var registry_ids: Array[String] = []
	for key_value in _hit_registry.keys():
		registry_ids.append(String(key_value))
	registry_ids.sort()
	return {
		"scenario": get_scenario_id(),
		"presentation_enabled": _presentation_enabled,
		"phase": _phase,
		"action_time": snappedf(_action_time, 0.000001),
		"attack_instance_id": _attack_instance_id,
		"next_attack_instance_id": _next_attack_instance_id,
		"registry": registry_ids,
		"accepted_hit_count": _accepted_hit_count,
		"last_attack_outcome": _last_attack_outcome,
		"attacker_position": _vec3_array(_attacker.global_position),
		"hitstop_remaining": snappedf(_hitstop_remaining, 0.000001),
		"hitstop_pause_steps": _hitstop_pause_steps,
		"hitstop_started_count": _hitstop_started_count,
		"camera_impulse_remaining": snappedf(_camera_impulse_remaining, 0.000001),
		"camera_impulse_started_count": _camera_impulse_started_count,
		"max_camera_impulse_offset_observed": snappedf(_max_camera_impulse_offset_observed, 0.000001),
		"last_sweep_sample_count": _last_sweep_sample_count,
		"last_query_center": _vec3_array(_last_query_center),
		"last_raw_candidate_count": _last_raw_candidate_count,
		"last_unique_candidate_count": _last_unique_candidate_count,
		"max_raw_candidate_count": _max_raw_candidate_count,
		"max_unique_candidate_count": _max_unique_candidate_count,
		"last_distinct_collider_count": _last_distinct_collider_count,
		"max_distinct_collider_count": _max_distinct_collider_count,
		"sweep_overflow_detected": _sweep_overflow_detected,
		"engine_time_scale": Engine.time_scale,
	}


func get_hit_events() -> Array[Dictionary]:
	return _hit_events.duplicate(true)


func get_receiver_snapshot(receiver_id: String) -> Dictionary:
	if not _receivers.has(receiver_id):
		return {}
	var receiver: Dictionary = _receivers[receiver_id]
	var root_node: Node3D = receiver["root"] as Node3D
	return {
		"id": receiver_id,
		"logical_hits": int(receiver["logical_hits"]),
		"reaction_count": int(receiver["reaction_count"]),
		"reaction_active": bool(receiver["reaction_active"]),
		"max_reaction_offset": snappedf(float(receiver["max_reaction_offset"]), 0.000001),
		"position": _vec3_array(root_node.global_position),
	}


func probe_query_receivers(from_point: Vector3, to_point: Vector3, swept: bool) -> Array[String]:
	var result: Dictionary = _collect_query_receivers(from_point, to_point, swept, false)
	var ids: Array[String] = result["ids"]
	return ids


func probe_apply_swept_attack(from_point: Vector3, to_point: Vector3) -> bool:
	if not _probe_mode or _phase != PHASE_IDLE:
		return false
	_attack_instance_id = _next_attack_instance_id
	_next_attack_instance_id += 1
	_hit_registry.clear()
	_hit_events.clear()
	_accepted_hit_count = 0
	_last_attack_outcome = "PENDING"
	_action_time = ACTIVE_START
	_phase = PHASE_ACTIVE
	_last_sweep_sample_count = 0
	_last_query_center = Vector3.ZERO
	_last_raw_candidate_count = 0
	_last_unique_candidate_count = 0
	_last_distinct_collider_count = 0
	_max_raw_candidate_count = 0
	_max_unique_candidate_count = 0
	_max_distinct_collider_count = 0
	_sweep_overflow_detected = false
	_run_swept_query(from_point, to_point)
	_phase = PHASE_IDLE
	_last_attack_outcome = "HIT" if _accepted_hit_count > 0 else "WHIFF"
	return true


func _phase_for_time(time_value: float) -> String:
	if time_value < STARTUP_SECONDS - 0.0000001:
		return PHASE_STARTUP
	if time_value < ACTIVE_END - 0.0000001:
		return PHASE_ACTIVE
	if time_value < ACTION_END - 0.0000001:
		return PHASE_RECOVERY
	return PHASE_IDLE


func _attack_displacement_at_time(time_value: float) -> float:
	var progress: float = clampf(time_value / ACTIVE_END, 0.0, 1.0)
	var smooth: float = progress * progress * (3.0 - 2.0 * progress)
	return ATTACK_DISPLACEMENT * smooth


func _swing_angle_at_time(time_value: float) -> float:
	var active_progress: float = clampf((time_value - ACTIVE_START) / ACTIVE_SECONDS, 0.0, 1.0)
	return lerpf(SWING_START_DEG, SWING_END_DEG, active_progress)


func _query_center_at_time(time_value: float) -> Vector3:
	var displacement: float = _attack_displacement_at_time(time_value)
	var angle_rad: float = deg_to_rad(_swing_angle_at_time(time_value))
	return ATTACKER_ORIGIN + Vector3(displacement, 1.0, 0.0) + Vector3(
		cos(angle_rad) * ATTACK_REACH,
		0.0,
		-sin(angle_rad) * ATTACK_REACH
	)


func _apply_attack_pose(time_value: float) -> void:
	var displacement: float = _attack_displacement_at_time(time_value)
	_attacker.position = ATTACKER_ORIGIN + Vector3(displacement, 0.0, 0.0)
	_weapon_pivot.rotation.y = deg_to_rad(_swing_angle_at_time(time_value))


func _run_swept_query(from_point: Vector3, to_point: Vector3) -> void:
	var result: Dictionary = _collect_query_receivers(from_point, to_point, true, true)
	var ids: Array[String] = result["ids"]
	var first_samples: Dictionary = result["first_samples"]
	_last_sweep_sample_count = int(result["sample_count"])
	_last_query_center = to_point
	_last_raw_candidate_count = int(result["raw_candidate_count"])
	_last_unique_candidate_count = ids.size()
	_last_distinct_collider_count = int(result["distinct_collider_count"])
	_max_raw_candidate_count = maxi(_max_raw_candidate_count, _last_raw_candidate_count)
	_max_unique_candidate_count = maxi(_max_unique_candidate_count, _last_unique_candidate_count)
	_max_distinct_collider_count = maxi(_max_distinct_collider_count, _last_distinct_collider_count)

	for receiver_id in ids:
		if _hit_registry.has(receiver_id):
			continue
		var sample_index: int = int(first_samples.get(receiver_id, 0))
		_accept_hit(receiver_id, sample_index)

	print("AR_P1_F03_QUERY %s" % JSON.stringify({
		"attack_instance_id": _attack_instance_id,
		"sample_count": _last_sweep_sample_count,
		"raw_candidates": _last_raw_candidate_count,
		"unique_candidates": _last_unique_candidate_count,
		"distinct_colliders": _last_distinct_collider_count,
		"accepted_total": _accepted_hit_count,
	}))


func _collect_query_receivers(
	from_point: Vector3,
	to_point: Vector3,
	swept: bool,
	update_debug: bool
) -> Dictionary:
	var points: Array[Vector3] = []
	if swept:
		points = _build_sweep_points(from_point, to_point)
	else:
		points.append(to_point)

	if update_debug:
		_update_query_debug(points)

	var first_samples: Dictionary = {}
	var distinct_colliders: Dictionary = {}
	var raw_candidate_count: int = 0
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	for sample_index in range(points.size()):
		var parameters := PhysicsShapeQueryParameters3D.new()
		parameters.shape = _query_shape
		parameters.transform = Transform3D(Basis.IDENTITY, points[sample_index])
		parameters.collision_mask = HURTBOX_MASK
		parameters.collide_with_areas = true
		parameters.collide_with_bodies = false

		var hits: Array[Dictionary] = space_state.intersect_shape(parameters, MAX_QUERY_RESULTS)
		raw_candidate_count += hits.size()
		for hit in hits:
			var collider: Object = hit.get("collider") as Object
			if collider == null:
				continue
			distinct_colliders[collider.get_instance_id()] = true
			var receiver_id: String = String(collider.get_meta("receiver_id", ""))
			if receiver_id.is_empty():
				continue
			if not first_samples.has(receiver_id):
				first_samples[receiver_id] = sample_index

	var ids: Array[String] = []
	for receiver_id_value in first_samples.keys():
		ids.append(String(receiver_id_value))
	ids.sort()

	return {
		"ids": ids,
		"first_samples": first_samples,
		"sample_count": points.size(),
		"raw_candidate_count": raw_candidate_count,
		"distinct_collider_count": distinct_colliders.size(),
	}


func _build_sweep_points(from_point: Vector3, to_point: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var distance: float = from_point.distance_to(to_point)
	if distance <= 0.000001:
		points.append(to_point)
		return points

	var required_intervals: int = int(ceil(distance / MAX_SWEEP_SPACING))
	if required_intervals > MAX_SWEEP_INTERVALS:
		_sweep_overflow_detected = true
		push_error(
			"P1-F03 sweep distance exceeds locked bound: distance=%0.4f intervals=%d max=%d"
			% [distance, required_intervals, MAX_SWEEP_INTERVALS]
		)
	var intervals: int = clampi(required_intervals, 1, MAX_SWEEP_INTERVALS)
	for index in range(intervals + 1):
		var weight: float = float(index) / float(intervals)
		points.append(from_point.lerp(to_point, weight))
	return points


func _accept_hit(receiver_id: String, sample_index: int) -> void:
	if _hit_registry.has(receiver_id) or not _receivers.has(receiver_id):
		return

	_hit_registry[receiver_id] = true
	_accepted_hit_count += 1

	var receiver: Dictionary = _receivers[receiver_id]
	receiver["logical_hits"] = int(receiver["logical_hits"]) + 1
	receiver["reaction_count"] = int(receiver["reaction_count"]) + 1
	receiver["reaction_time"] = 0.0
	receiver["reaction_active"] = true
	var root_node: Node3D = receiver["root"] as Node3D
	var base_position: Vector3 = receiver["base_position"]
	receiver["reaction_from"] = root_node.position
	receiver["reaction_to"] = base_position + Vector3(TARGET_REACTION_DISTANCE, 0.0, 0.0)
	if _presentation_enabled:
		receiver["flash_remaining"] = CAMERA_IMPULSE_SECONDS
	_receivers[receiver_id] = receiver

	var event_record := {
		"attack_instance_id": _attack_instance_id,
		"receiver_id": receiver_id,
		"action_time": snappedf(_action_time, 0.000001),
		"phase": _phase,
		"query_method": "SAMPLED_SWEPT_SPHERE",
		"sample_index": sample_index,
		"damage": 1,
	}
	_hit_events.append(event_record)
	print("AR_P1_F03_HIT %s" % JSON.stringify(event_record))

	if _presentation_enabled:
		_hitstop_remaining = HITSTOP_SECONDS
		_hitstop_started_count += 1
		_camera_impulse_remaining = CAMERA_IMPULSE_SECONDS
		_camera_impulse_elapsed = 0.0
		_camera_impulse_started_count += 1

	_apply_receiver_materials()


func _advance_feedback(delta: float) -> void:
	if _hitstop_remaining > 0.0:
		if _hitstop_remaining <= delta + 0.0000001:
			_hitstop_remaining = 0.0
		else:
			_hitstop_remaining -= delta

	if _camera_impulse_remaining > 0.0:
		_camera_impulse_remaining = maxf(0.0, _camera_impulse_remaining - delta)
		_camera_impulse_elapsed = minf(CAMERA_IMPULSE_SECONDS, _camera_impulse_elapsed + delta)
		var progress: float = clampf(_camera_impulse_elapsed / CAMERA_IMPULSE_SECONDS, 0.0, 1.0)
		var envelope: float = 1.0 - progress
		var offset: float = sin(progress * PI * 4.0) * envelope * CAMERA_IMPULSE_AMPLITUDE
		var impulse_direction := Vector3(0.0, 0.25, 1.0).normalized()
		var impulse_vector: Vector3 = impulse_direction * offset
		_camera.global_position = _camera_base_position + impulse_vector
		_max_camera_impulse_offset_observed = maxf(
			_max_camera_impulse_offset_observed,
			impulse_vector.length()
		)
	else:
		_camera.global_position = _camera_base_position

	var material_dirty := false
	for receiver_id_value in _receivers.keys():
		var receiver_id := String(receiver_id_value)
		var receiver: Dictionary = _receivers[receiver_id]
		var flash_remaining: float = float(receiver["flash_remaining"])
		if flash_remaining > 0.0:
			receiver["flash_remaining"] = maxf(0.0, flash_remaining - delta)
			_receivers[receiver_id] = receiver
			material_dirty = true
	if material_dirty:
		_apply_receiver_materials()


func _advance_receiver_reactions(delta: float) -> void:
	for receiver_id_value in _receivers.keys():
		var receiver_id := String(receiver_id_value)
		var receiver: Dictionary = _receivers[receiver_id]
		if not bool(receiver["reaction_active"]):
			continue
		var reaction_time: float = minf(
			TARGET_REACTION_SECONDS,
			float(receiver["reaction_time"]) + delta
		)
		receiver["reaction_time"] = reaction_time
		var progress: float = clampf(reaction_time / TARGET_REACTION_SECONDS, 0.0, 1.0)
		var root_node: Node3D = receiver["root"] as Node3D
		var base_position: Vector3 = receiver["base_position"]
		var peak_position: Vector3 = receiver["reaction_to"]
		if progress < 0.4:
			var outward: float = progress / 0.4
			var outward_smooth: float = outward * outward * (3.0 - 2.0 * outward)
			root_node.position = base_position.lerp(peak_position, outward_smooth)
		elif progress <= 0.6:
			root_node.position = peak_position
		else:
			var returning: float = (progress - 0.6) / 0.4
			var return_smooth: float = returning * returning * (3.0 - 2.0 * returning)
			root_node.position = peak_position.lerp(base_position, return_smooth)
		receiver["max_reaction_offset"] = maxf(
			float(receiver["max_reaction_offset"]),
			root_node.position.distance_to(base_position)
		)
		if reaction_time >= TARGET_REACTION_SECONDS - 0.000001:
			root_node.position = base_position
			receiver["reaction_active"] = false
		_receivers[receiver_id] = receiver


func _set_scenario_internal(scenario_id: String, clear_history: bool) -> void:
	_scenario_index = SCENARIO_IDS.find(scenario_id)
	reset_lab(clear_history)


func _apply_scenario_positions() -> void:
	_set_receiver_enabled("primary", true)
	_set_receiver_enabled("secondary", false)
	_set_receiver_hurtbox_count("primary", 1)
	_set_receiver_hurtbox_count("secondary", 1)

	match get_scenario_id():
		"HIT-S02-WHIFF":
			_set_receiver_base_position("primary", PRIMARY_WHIFF)
		"HIT-S04-DUAL-HURTBOX":
			_set_receiver_base_position("primary", PRIMARY_NORMAL)
			_set_receiver_hurtbox_count("primary", 2)
		"HIT-S05-TWO-RECEIVERS":
			_set_receiver_base_position("primary", PRIMARY_TWO)
			_set_receiver_base_position("secondary", SECONDARY_TWO)
			_set_receiver_enabled("secondary", true)
			_set_receiver_hurtbox_count("secondary", 1)
		_:
			_set_receiver_base_position("primary", PRIMARY_NORMAL)
			_set_receiver_base_position("secondary", SECONDARY_TWO)

	for receiver_id_value in _receivers.keys():
		var receiver_id := String(receiver_id_value)
		var receiver: Dictionary = _receivers[receiver_id]
		var root_node: Node3D = receiver["root"] as Node3D
		var base_position: Vector3 = receiver["base_position"]
		root_node.position = base_position
		receiver["reaction_time"] = 0.0
		receiver["reaction_active"] = false
		receiver["max_reaction_offset"] = 0.0
		receiver["reaction_from"] = root_node.position
		receiver["reaction_to"] = root_node.position
		receiver["flash_remaining"] = 0.0
		_receivers[receiver_id] = receiver


func _reset_transient_state(clear_instance_state: bool = true) -> void:
	_phase = PHASE_IDLE
	_action_time = 0.0
	if clear_instance_state:
		_attack_instance_id = 0
		_hit_registry.clear()
		_accepted_hit_count = 0
		_last_attack_outcome = "NONE"
	_hitstop_remaining = 0.0
	_hitstop_pause_steps = 0
	_hitstop_started_count = 0
	_camera_impulse_remaining = 0.0
	_camera_impulse_elapsed = 0.0
	_camera_impulse_started_count = 0
	_max_camera_impulse_offset_observed = 0.0
	_last_sweep_sample_count = 0
	_last_query_center = Vector3.ZERO
	_last_raw_candidate_count = 0
	_last_unique_candidate_count = 0
	_max_raw_candidate_count = 0
	_max_unique_candidate_count = 0
	_last_distinct_collider_count = 0
	_max_distinct_collider_count = 0
	_sweep_overflow_detected = false
	_set_query_debug_visible(false)
	if _camera != null:
		_camera.global_position = _camera_base_position


func _set_receiver_base_position(receiver_id: String, position_value: Vector3) -> void:
	var receiver: Dictionary = _receivers[receiver_id]
	receiver["base_position"] = position_value
	_receivers[receiver_id] = receiver


func _set_receiver_enabled(receiver_id: String, enabled: bool) -> void:
	var receiver: Dictionary = _receivers[receiver_id]
	var root_node: Node3D = receiver["root"] as Node3D
	root_node.visible = enabled
	var hurtboxes: Array = receiver["hurtboxes"]
	for value in hurtboxes:
		var area: Area3D = value as Area3D
		area.collision_layer = HURTBOX_MASK if enabled else 0
	receiver["enabled"] = enabled
	_receivers[receiver_id] = receiver


func _set_receiver_hurtbox_count(receiver_id: String, active_count: int) -> void:
	var receiver: Dictionary = _receivers[receiver_id]
	var enabled: bool = bool(receiver["enabled"])
	var hurtboxes: Array = receiver["hurtboxes"]
	var clamped_count: int = clampi(active_count, 0, hurtboxes.size())
	for index in range(hurtboxes.size()):
		var area: Area3D = hurtboxes[index] as Area3D
		area.collision_layer = HURTBOX_MASK if enabled and index < clamped_count else 0


func _build_scene() -> void:
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(12.0, 0.2, 8.0)
	floor_mesh.mesh = floor_box
	floor_mesh.position = Vector3(0.0, -0.1, 0.0)
	floor_mesh.material_override = _material(Color(0.12, 0.14, 0.18))
	add_child(floor_mesh)

	_attacker = Node3D.new()
	_attacker.name = "Attacker"
	add_child(_attacker)

	var attacker_mesh := MeshInstance3D.new()
	var attacker_capsule := CapsuleMesh.new()
	attacker_capsule.radius = 0.45
	attacker_capsule.height = 1.8
	attacker_mesh.mesh = attacker_capsule
	attacker_mesh.position = Vector3(0.0, 0.9, 0.0)
	attacker_mesh.material_override = _material(Color(0.20, 0.72, 1.0))
	_attacker.add_child(attacker_mesh)

	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(0.0, 1.05, 0.0)
	_attacker.add_child(_weapon_pivot)

	var weapon_mesh := MeshInstance3D.new()
	var weapon_box := BoxMesh.new()
	weapon_box.size = Vector3(1.60, 0.12, 0.16)
	weapon_mesh.mesh = weapon_box
	weapon_mesh.position = Vector3(0.80, 0.0, 0.0)
	weapon_mesh.material_override = _material(Color(1.0, 0.92, 0.28))
	_weapon_pivot.add_child(weapon_mesh)

	_create_receiver(
		"primary",
		PRIMARY_NORMAL,
		Color(1.0, 0.42, 0.22),
		[Vector3(0.0, 0.9, -0.16), Vector3(0.0, 0.9, 0.16)]
	)
	_create_receiver(
		"secondary",
		SECONDARY_TWO,
		Color(0.95, 0.28, 0.62),
		[Vector3(0.0, 0.9, 0.0)]
	)

	_query_shape = SphereShape3D.new()
	_query_shape.radius = SWEEP_RADIUS
	for index in range(MAX_SWEEP_POINTS):
		var debug_mesh := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.10
		sphere.height = 0.20
		debug_mesh.mesh = sphere
		debug_mesh.material_override = _material(Color(1.0, 0.85, 0.15, 0.72), true)
		debug_mesh.visible = false
		debug_mesh.name = "SweepPoint%02d" % index
		add_child(debug_mesh)
		_query_debug_nodes.append(debug_mesh)

	_camera = Camera3D.new()
	_camera.name = "HitFeelCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 8.0
	_camera.near = 0.05
	_camera.far = 100.0
	add_child(_camera)
	_camera.global_position = _camera_base_position
	_camera.look_at(Vector3(0.0, 0.9, 0.0), Vector3.UP)
	_camera.current = true

	var canvas := CanvasLayer.new()
	canvas.name = "HitFeelHUD"
	_hud = Label.new()
	_hud.position = Vector2(16.0, 16.0)
	_hud.add_theme_font_size_override("font_size", 15)
	canvas.add_child(_hud)
	add_child(canvas)


func _create_receiver(
	receiver_id: String,
	position_value: Vector3,
	color: Color,
	hurtbox_offsets: Array[Vector3]
) -> void:
	var root_node := Node3D.new()
	root_node.name = "Receiver_%s" % receiver_id
	root_node.position = position_value
	add_child(root_node)

	var material := _material(color)
	var visible_mesh := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.46
	capsule_mesh.height = 1.8
	visible_mesh.mesh = capsule_mesh
	visible_mesh.position = Vector3(0.0, 0.9, 0.0)
	visible_mesh.material_override = material
	root_node.add_child(visible_mesh)

	var hurtboxes: Array[Area3D] = []
	for offset in hurtbox_offsets:
		var area := Area3D.new()
		area.name = "Hurtbox_%s_%02d" % [receiver_id, hurtboxes.size()]
		area.position = offset
		area.collision_layer = HURTBOX_MASK
		area.collision_mask = 0
		area.set_meta("receiver_id", receiver_id)
		var collision_shape := CollisionShape3D.new()
		var capsule_shape := CapsuleShape3D.new()
		capsule_shape.radius = 0.42
		capsule_shape.height = 1.70
		collision_shape.shape = capsule_shape
		area.add_child(collision_shape)
		root_node.add_child(area)
		hurtboxes.append(area)

	_receivers[receiver_id] = {
		"id": receiver_id,
		"root": root_node,
		"hurtboxes": hurtboxes,
		"material": material,
		"base_color": color,
		"base_position": position_value,
		"enabled": true,
		"logical_hits": 0,
		"reaction_count": 0,
		"reaction_time": 0.0,
		"max_reaction_offset": 0.0,
		"reaction_active": false,
		"reaction_from": position_value,
		"reaction_to": position_value,
		"flash_remaining": 0.0,
	}


func _material(color: Color, transparent: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if transparent or color.a < 0.999:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _apply_receiver_materials() -> void:
	for receiver_id_value in _receivers.keys():
		var receiver_id := String(receiver_id_value)
		var receiver: Dictionary = _receivers[receiver_id]
		var material: StandardMaterial3D = receiver["material"] as StandardMaterial3D
		var base_color: Color = receiver["base_color"]
		if _presentation_enabled and float(receiver["flash_remaining"]) > 0.0:
			material.albedo_color = Color(1.0, 1.0, 0.75)
		else:
			material.albedo_color = base_color


func _update_query_debug(points: Array[Vector3]) -> void:
	for index in range(_query_debug_nodes.size()):
		var node: MeshInstance3D = _query_debug_nodes[index]
		if _debug_visible and index < points.size():
			node.global_position = points[index]
			node.visible = true
		else:
			node.visible = false


func _set_query_debug_visible(visible_value: bool) -> void:
	for node in _query_debug_nodes:
		node.visible = visible_value and _debug_visible


func _emit_phase_marker() -> void:
	print("AR_P1_F03_PHASE %s" % JSON.stringify({
		"attack_instance_id": _attack_instance_id,
		"phase": _phase,
		"action_time": snappedf(_action_time, 0.000001),
	}))


func _update_hud() -> void:
	if _hud == null:
		return
	var registry_ids: Array[String] = []
	for key_value in _hit_registry.keys():
		registry_ids.append(String(key_value))
	registry_ids.sort()
	var primary: Dictionary = get_receiver_snapshot("primary")
	var secondary: Dictionary = get_receiver_snapshot("secondary")
	_hud.text = "P1-F03 ONE-HIT-FEEL SPIKE\nScenario: %s\n%s\nPresentation: %s   Phase: %s   action_t=%0.3f\nAttack instance: %d   registry: %s   accepted hits: %d   last: %s\nSweep samples: %d   query center: %0.2f,%0.2f,%0.2f   raw: %d   unique: %d\nHitstop: %0.3f   pause steps: %d   Camera impulse: %0.3f / amp %0.2f\nPrimary hits/reactions: %d/%d   Secondary: %d/%d\n\nJ attack   P presentation   [/] scenario   R reset   F1 debug" % [
		get_scenario_id(),
		String(SCENARIO_HELP[get_scenario_id()]),
		"ON" if _presentation_enabled else "OFF",
		_phase,
		_action_time,
		_attack_instance_id,
		str(registry_ids),
		_accepted_hit_count,
		_last_attack_outcome,
		_last_sweep_sample_count,
		_last_query_center.x,
		_last_query_center.y,
		_last_query_center.z,
		_last_raw_candidate_count,
		_last_unique_candidate_count,
		_hitstop_remaining,
		_hitstop_pause_steps,
		_camera_impulse_remaining,
		CAMERA_IMPULSE_AMPLITUDE,
		int(primary.get("logical_hits", 0)),
		int(primary.get("reaction_count", 0)),
		int(secondary.get("logical_hits", 0)),
		int(secondary.get("reaction_count", 0)),
	]


func _vec3_array(value: Vector3) -> Array[float]:
	return [
		snappedf(value.x, 0.000001),
		snappedf(value.y, 0.000001),
		snappedf(value.z, 0.000001),
	]
