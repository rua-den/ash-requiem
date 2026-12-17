class_name AshSlamShockwave
extends RefCounted
## Landing shockwave of the slam: one sphere query at the landing point, one hit per receiver per slam instance.
## Mirrors MeleeHitbox's receiver rules (team, alive, ids); radius comes from the action's arc_max_distance.

const HURTBOX_MASK := 1 << 4
const MAX_RESULTS := 32

## Applies `action.payload` to every live enemy receiver within the radius. Returns the accepted events.
static func burst(space_state: PhysicsDirectSpaceState3D, center: Vector3, action: CombatAction, attacker_receiver_id: int, attacker_team: int, instance_id: int, already_hit: Dictionary = {}) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if space_state == null or action == null or not center.is_finite():
		return events
	var shape := SphereShape3D.new()
	shape.radius = maxf(action.arc_max_distance, 0.1)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, center)
	params.collision_mask = HURTBOX_MASK
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var seen: Dictionary = {}
	var found: Array[HitReceiver] = []
	for result in space_state.intersect_shape(params, MAX_RESULTS):
		var hurtbox := result.get("collider") as Hurtbox
		var receiver: HitReceiver = hurtbox.get_hit_receiver() if hurtbox != null else null
		if receiver == null or receiver.receiver_id <= 0 or receiver.team_id <= 0 or not receiver.is_alive():
			continue
		if receiver.receiver_id == attacker_receiver_id or receiver.team_id == attacker_team or seen.has(receiver.receiver_id) or already_hit.has(receiver.receiver_id):
			continue
		seen[receiver.receiver_id] = true
		found.append(receiver)
	found.sort_custom(func(a: HitReceiver, b: HitReceiver) -> bool: return a.receiver_id < b.receiver_id)
	for receiver in found:
		var payload := action.payload.duplicate(true)
		payload["attack_instance"] = instance_id
		payload["receiver_id"] = receiver.receiver_id
		payload["window_index"] = 0
		payload["latched_direction"] = Vector3.ZERO
		payload.make_read_only()
		var event := receiver.apply_damage(payload)
		if not event.is_empty():
			events.append(event)
			receiver.request_feedback(float(event.get("hitstop_seconds", 0.0)), Engine.get_physics_frames())
	return events
