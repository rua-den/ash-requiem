class_name MeleeHitbox
extends Node3D

const LOCAL_HITSTOP_SCRIPT := preload("res://game/combat/local_hitstop.gd")
const MAX_REGISTRY := 64
const MAX_TRAVEL := 4.0
const MAX_SAMPLE_SPACING := 0.25
const MAX_QUERY_RESULTS := 16
const HITBOX_RADIUS := 0.25
const HITBOX_FORWARD := 1.0
const TIME_EPSILON := 1e-9

@export var collision_mask := 1 << 4
@export var attacker_receiver_id: int = 0
@export var attacker_team: int = 0
@export var enabled := true

var accepted_receiver_ids: Dictionary = {}
var last_sample_count := 0
var last_query_result_count := 0
var last_reason := "idle"
var last_debug_sphere := Vector3.ZERO
var last_events: Array[Dictionary] = []
var _launcher_hits: Dictionary[HitReceiver, Dictionary] = {}
var feedback_enabled := true
var local_hitstop := LOCAL_HITSTOP_SCRIPT.new()
var _instance_id := 0
var _window_index := -1
var _last_center := Vector3.ZERO
var _has_last_center := false
var _latched_facing := Vector3.FORWARD
var _r2_prepare: Callable
var _r2_accepted: Callable

## Optional, installed only for the session prototype. A reset or weapon switch keeps these bindings;
## the owner explicitly clears them before leaving the prototype arena.
func set_r2_hit_hooks(prepare: Callable, accepted: Callable) -> void:
	_r2_prepare = prepare
	_r2_accepted = accepted

func clear_r2_hit_hooks() -> void:
	_r2_prepare = Callable()
	_r2_accepted = Callable()

func reset() -> void:
	accepted_receiver_ids.clear()
	last_sample_count = 0
	last_query_result_count = 0
	last_reason = "reset"
	last_events.clear()
	_launcher_hits.clear()
	_has_last_center = false
	_instance_id = 0
	_window_index = -1
	local_hitstop.reset()

func is_feedback_held(current_tick: int = Engine.get_physics_frames()) -> bool:
	return feedback_enabled and local_hitstop.is_held(current_tick)

func feedback_remaining_ticks(current_tick: int = Engine.get_physics_frames()) -> int:
	return local_hitstop.remaining_ticks(current_tick) if feedback_enabled else 0

## Local-space (facing = -Z rotated to latched facing) sample offsets and radius for an action.
func sample_offsets(action: CombatAction, facing: Vector3, window_index: int = -1) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if action.has_window_geometry():
		if not _valid_window_geometry(action, window_index):
			return out
		var planar := Vector3(facing.x, 0.0, facing.z)
		if not planar.is_finite() or planar.length_squared() < 0.000001:
			return out
		planar = planar.normalized()
		var right := Vector3(-planar.z, 0.0, planar.x)
		for local: Vector3 in action.window_sample_offsets[window_index]:
			out.append(right * local.x + Vector3.UP * local.y + planar * local.z)
		return out
	if action.arc_angle_samples <= 1 or action.arc_half_angle_degrees <= 0.0:
		if action.dive_pitch_degrees > 0.0:
			var p := deg_to_rad(action.dive_pitch_degrees)
			out.append(Vector3(facing.x * cos(p), -sin(p), facing.z * cos(p)) * HITBOX_FORWARD)
		else:
			out.append(facing * HITBOX_FORWARD)
		return out
	var half := deg_to_rad(action.arc_half_angle_degrees)
	var pitch := deg_to_rad(action.dive_pitch_degrees)
	var angles := action.arc_angle_samples
	var dists := maxi(action.arc_distance_samples, 1)
	for a in angles:
		var angle := lerpf(-half, half, float(a) / float(angles - 1))
		var dir := facing.rotated(Vector3.UP, angle)
		for d in dists:
			var dist := lerpf(action.arc_min_distance, action.arc_max_distance, float(d) / float(dists - 1)) if dists > 1 else action.arc_min_distance
			if pitch > 0.0:
				# Dive: samples run down the dive line (fanned sideways), not across the horizontal arc.
				out.append(Vector3(dir.x * cos(pitch), -sin(pitch), dir.z * cos(pitch)) * dist)
			else:
				out.append(dir * dist)
	if action.contact_reach_m > 0.0 and pitch <= 0.0:
		var near := action.contact_reach_m
		while near < action.arc_min_distance:
			out.append(facing * near)
			near += action.arc_radius * 1.5
	return out

## Read-only exact radius for combat and cues. Invalid override returns zero, never a legacy sphere.
func sample_radius(action: CombatAction, window_index: int = -1) -> float:
	if action.has_window_geometry():
		return action.window_sample_radii[window_index] if _valid_window_geometry(action, window_index) else 0.0
	return HITBOX_RADIUS if action.arc_angle_samples <= 1 or action.arc_half_angle_degrees <= 0.0 else action.arc_radius

func _valid_window_geometry(action: CombatAction, window_index: int) -> bool:
	return window_index >= 0 and window_index < action.hit_windows.size() and action.window_geometry_issue().is_empty()

func skip_held_step() -> void:
	last_events.clear()
	last_sample_count = 0
	last_query_result_count = 0
	last_reason = "held"
	_has_last_center = false

func step_hit(action: CombatAction, snapshot: Dictionary, motor_position: Vector3, facing: Vector3, space_state: PhysicsDirectSpaceState3D = null) -> Array[Dictionary]:
	last_events.clear()
	last_sample_count = 0
	last_query_result_count = 0
	last_reason = "inactive"
	if not enabled or action == null or not motor_position.is_finite():
		_has_last_center = false
		return last_events.duplicate()
	var instance := int(snapshot.get("instance_id", 0))
	if instance <= 0:
		_has_last_center = false
		return last_events.duplicate()
	var elapsed := float(snapshot.get("elapsed_seconds", NAN))
	var planar := Vector3(facing.x, 0.0, facing.z)
	if not planar.is_finite() or planar.length_squared() < 0.000001:
		planar = Vector3.FORWARD
	else:
		planar = planar.normalized()
	var new_instance := instance != _instance_id
	if new_instance:
		accepted_receiver_ids.clear()
		_launcher_hits.clear()
		_instance_id = instance
		_window_index = -1
		_has_last_center = false
		_latched_facing = planar
	var sampled := ActionWindows.sample(action, elapsed)
	var open: Array = sampled["open_hit_window_indices"]
	if open.is_empty():
		_has_last_center = false
		return last_events.duplicate()
	var window := int(open[0])
	var new_window := window != _window_index
	if new_window:
		if window > _window_index and action.multi_hit and action.hit_reset_policy == CombatAction.HitResetPolicy.RESET_PER_WINDOW:
			accepted_receiver_ids.clear()
		_window_index = window
		_has_last_center = false
	var center := motor_position + _latched_facing * HITBOX_FORWARD
	last_debug_sphere = center
	if attacker_receiver_id <= 0 or attacker_team <= 0:
		last_reason = "invalid_attacker_identity"
		_has_last_center = false
		return last_events.duplicate()
	var from := _last_center if _has_last_center else motor_position
	var travel := from.distance_to(motor_position)
	if not is_finite(travel) or travel > MAX_TRAVEL + TIME_EPSILON:
		last_reason = "travel_out_of_bounds"
		_has_last_center = false
		return last_events.duplicate()
	var count := ceili(travel / MAX_SAMPLE_SPACING) + 1
	if count > 17:
		last_reason = "sample_count_out_of_bounds"
		_has_last_center = false
		return last_events.duplicate()
	if space_state == null:
		space_state = get_world_3d().direct_space_state if get_world_3d() != null else null
	if space_state == null:
		last_reason = "missing_space_state"
		_has_last_center = false
		return last_events.duplicate()
	var candidates: Dictionary = {}
	var resolved_count := 0
	var offsets := sample_offsets(action, _latched_facing, window)
	var sphere_radius := sample_radius(action, window)
	if action.has_window_geometry() and (offsets.is_empty() or sphere_radius <= 0.0):
		last_reason = "invalid_window_geometry"
		_has_last_center = false
		return []
	# Preserve the old query and behavior without any extra wall work unless the action or a hook opts in.
	var hooks := _r2_prepare.is_valid() or _r2_accepted.is_valid()
	var need_clear := action.requires_world_clear or hooks
	var contacts: Dictionary = {}
	for index in count:
		var query_center := from.lerp(motor_position, float(index) / float(count - 1)) if count > 1 else motor_position
		var shape := SphereShape3D.new()
		shape.radius = sphere_radius
		var results: Array[Dictionary] = []
		for offset in offsets:
			var params := PhysicsShapeQueryParameters3D.new()
			params.shape = shape
			params.transform = Transform3D(Basis.IDENTITY, query_center + offset)
			params.collision_mask = collision_mask
			params.collide_with_areas = true
			params.collide_with_bodies = false
			var part := space_state.intersect_shape(params, MAX_QUERY_RESULTS)
			last_query_result_count += part.size()
			last_sample_count += 1
			if part.size() >= MAX_QUERY_RESULTS:
				last_reason = "query_saturated"
				_has_last_center = false
				return []
			if need_clear:
				for result: Dictionary in part:
					result["sample_point"] = query_center + offset
			results.append_array(part)
		for result in results:
			var collider: Object = result.get("collider")
			var hurtbox := collider as Hurtbox
			var receiver: HitReceiver = hurtbox.get_hit_receiver() if hurtbox != null else null
			if receiver == null or receiver.receiver_id <= 0 or receiver.team_id <= 0 or not receiver.is_alive():
				continue
			resolved_count += 1
			if receiver.receiver_id == attacker_receiver_id or receiver.team_id == attacker_team:
				continue
			if candidates.has(receiver.receiver_id) and candidates[receiver.receiver_id] != receiver:
				last_reason = "ambiguous_receiver_id"
				_has_last_center = false
				return []
			candidates[receiver.receiver_id] = receiver
			if need_clear:
				var contact := _observed_contact(hurtbox, result)
				if not contact.is_empty():
					if not contacts.has(receiver.receiver_id):
						contacts[receiver.receiver_id] = []
					(contacts[receiver.receiver_id] as Array).append(contact)
	var ids: Array[int] = []
	for receiver_id in candidates.keys():
		var id := int(receiver_id)
		if not accepted_receiver_ids.has(id):
			ids.append(id)
	ids.sort()
	if accepted_receiver_ids.size() + ids.size() > MAX_REGISTRY:
		last_reason = "registry_overflow"
		_has_last_center = false
		return []
	var excluded: Array[RID] = []
	if need_clear:
		excluded = _world_exclusions()
	for receiver_id in ids:
		var candidate: Variant = candidates[receiver_id]
		# Optional hooks can synchronously retire another body. Never cast a freed candidate.
		if need_clear and (not is_instance_valid(candidate) or _instance_id != instance or is_queued_for_deletion()):
			continue
		var receiver := candidate as HitReceiver
		if need_clear and not _live_receiver(receiver, receiver_id):
			continue
		var contact_clear := need_clear and _clear_contact(space_state, motor_position, receiver, contacts.get(receiver_id, []), excluded)
		if action.requires_world_clear and not contact_clear:
			continue
		var payload := action.payload.duplicate(true)
		payload["attack_instance"] = instance
		payload["receiver_id"] = receiver_id
		payload["window_index"] = window
		payload["latched_direction"] = _latched_facing
		if _r2_prepare.is_valid():
			var prepared: Variant = _r2_prepare.call(action, receiver, payload, motor_position, _latched_facing, contact_clear)
			if not prepared is Dictionary or prepared.is_empty():
				continue
			payload = prepared
			# A hook may enrich contact data, not redirect it to a recycled body or another cast.
			if not _live_receiver(receiver, receiver_id) or _instance_id != instance or is_queued_for_deletion() \
					or payload.get("attack_instance") != instance \
					or payload.get("receiver_id") != receiver_id or payload.get("window_index") != window \
					or payload.get("latched_direction") != _latched_facing:
				continue
		payload.make_read_only()
		var event := receiver.apply_damage(payload)
		if not event.is_empty():
			accepted_receiver_ids[receiver_id] = true
			last_events.append(event)
			if action.tags.has(&"launcher"):
				_launcher_hits[receiver] = event
			if feedback_enabled:
				local_hitstop.request(float(event.get("hitstop_seconds", 0.0)), Engine.get_physics_frames())
				if not need_clear or _same_receiver(receiver, receiver_id):
					receiver.request_feedback(float(event.get("hitstop_seconds", 0.0)), Engine.get_physics_frames())
			if _r2_accepted.is_valid() and _instance_id == instance and not is_queued_for_deletion() and _same_receiver(receiver, receiver_id):
				event.make_read_only()
				_r2_accepted.call(action, receiver, event, motor_position, _latched_facing, contact_clear)
	last_reason = "hit" if not last_events.is_empty() else ("no_receiver" if resolved_count == 0 else "no_overlap")
	_last_center = motor_position
	_has_last_center = true
	return last_events.duplicate()

## Keep the specific shape returned by intersect_shape, not its receiver/owner's generic origin.
## A single Hurtbox can have multiple displaced shapes and a receiver can have multiple Hurtboxes.
func _observed_contact(hurtbox: Hurtbox, result: Dictionary) -> Dictionary:
	var shape_index := int(result.get("shape", -1))
	if shape_index < 0:
		return {}
	var owner := hurtbox.shape_find_owner(shape_index)
	if not hurtbox.get_shape_owners().has(owner) or hurtbox.is_shape_owner_disabled(owner):
		return {}
	var at := hurtbox.global_transform * hurtbox.shape_owner_get_transform(owner).origin
	if not at.is_finite():
		return {}
	return {"hurtbox": hurtbox, "shape": shape_index, "owner": owner, "position": at, "sample_point": result.get("sample_point")}

func _world_exclusions() -> Array[RID]:
	var excluded: Array[RID] = []
	var owner := get_parent()
	if owner == null:
		return excluded
	var motor := owner as CollisionObject3D if owner is CollisionObject3D else owner.get_node_or_null(^"Motor") as CollisionObject3D
	if motor != null:
		excluded.append(motor.get_rid())
	return excluded

func _clear_contact(space: PhysicsDirectSpaceState3D, origin: Vector3, receiver: HitReceiver, contacts: Array, excluded: Array[RID]) -> bool:
	if space == null:
		return false
	for contact: Dictionary in contacts:
		var hurtbox: Variant = contact.hurtbox
		if not is_instance_valid(hurtbox) or not hurtbox.is_inside_tree() or hurtbox.is_queued_for_deletion() \
				or hurtbox.get_hit_receiver() != receiver or (hurtbox.collision_layer & collision_mask) == 0:
			continue
		var owner: int = contact.owner
		if not hurtbox.get_shape_owners().has(owner) or hurtbox.is_shape_owner_disabled(owner):
			continue
		var at: Vector3 = contact.position
		# A prior accepted hook can change another body; do not test a retired/moved shape as if it were still in contact.
		var current: Vector3 = hurtbox.global_transform * hurtbox.shape_owner_get_transform(owner).origin
		if not at.is_finite() or not at.is_equal_approx(current) or at.is_equal_approx(origin):
			continue
		var line := PhysicsRayQueryParameters3D.create(origin, at, 1, excluded)
		line.hit_from_inside = true
		if space.intersect_ray(line).is_empty():
			return true
	return false

func _same_receiver(receiver: HitReceiver, id: int) -> bool:
	return is_instance_valid(receiver) and receiver.is_inside_tree() and not receiver.is_queued_for_deletion() and receiver.receiver_id == id

func _live_receiver(receiver: HitReceiver, id: int) -> bool:
	return _same_receiver(receiver, id) and receiver.is_alive() and receiver.team_id > 0 and receiver.team_id != attacker_team

## A contact alone does not guarantee lift (elite posture, get-up immunity, lethal hit).
## Keep references outside the deterministic hit payload, valid for only this action.
func confirms_lift(instance: int, require_airborne := false) -> bool:
	if instance != _instance_id:
		return false
	for receiver: HitReceiver in _launcher_hits:
		if not is_instance_valid(receiver) or not receiver.is_inside_tree() or not receiver.can_process() or not receiver.is_alive():
			continue
		var target: Node = receiver.get_parent()
		if target == null or target.is_queued_for_deletion() or not receiver.was_lifted_by(_launcher_hits[receiver]):
			continue
		if not require_airborne or (target.has_method("is_airborne") and target.call("is_airborne")):
			return true
	return false

func snapshot() -> Dictionary:
	return {"accepted_receiver_ids": accepted_receiver_ids.keys(), "registry_size": accepted_receiver_ids.size(), "last_sample_count": last_sample_count, "last_reason": last_reason, "debug_sphere": last_debug_sphere, "last_events": last_events.duplicate(), "instance_id": _instance_id, "window_index": _window_index, "feedback_held": is_feedback_held(), "feedback_remaining_ticks": feedback_remaining_ticks()}
