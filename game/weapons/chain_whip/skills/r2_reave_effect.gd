class_name AshR2ReaveEffect
extends RefCounted
## Optional T8 hit hook. Reservation order is the existing sorted receiver-ID
## order. Only accepted real health-loss contacts reserve an eligible body.

const TUNING: AshR2ReaveTuning = preload("res://game/weapons/chain_whip/skills/r2_reave_tuning.tres")
const CAST_ID := &"chain_whip_skill_reave_line_r2"
const WEAPON_ID := &"chain_whip"
const SKILL_ID := &"chain_whip_reave_line"

var _player: WeakRef
var _instance := -1
var _seen: Dictionary = {}
var _goals: Array[Dictionary] = []

## Keep the selected-skill knowledge with its weapon, not the shared player.
static func selected_for(player: Node) -> bool:
	return AshR2TrainingSession.chosen_for(player, WEAPON_ID) == SKILL_ID

func bind(player: Node) -> void:
	clear()
	_player = weakref(player) if is_instance_valid(player) else null

func clear() -> void:
	_player = null
	_instance = -1
	_seen.clear()
	_goals.clear()

func _exact(action: CombatAction, receiver: HitReceiver, payload: Dictionary, contact_clear: bool) -> bool:
	var player := _player.get_ref() as Node if _player != null else null
	return is_instance_valid(player) and AshR2TrainingSession.active_for_player(player) \
		and selected_for(player) \
		and action != null and action.action_id == CAST_ID and action.requires_world_clear and contact_clear \
		and is_instance_valid(receiver) and payload.get("skill_cast") == String(CAST_ID) \
		and int(payload.get("attack_instance", 0)) > 0 and int(payload.get("receiver_id", -1)) == receiver.receiver_id

func prepare(action: CombatAction, receiver: HitReceiver, payload: Dictionary, origin: Vector3, facing: Vector3, contact_clear: bool) -> Dictionary:
	if not _exact(action, receiver, payload, contact_clear):
		return payload
	var instance := int(payload["attack_instance"])
	if instance != _instance:
		_instance = instance
		_seen.clear()
		_goals.clear()
	if _seen.has(receiver.receiver_id) or _goals.size() >= TUNING.max_targets:
		return payload
	var host := receiver.get_parent() as Node3D
	if not AshR2ReaveMotion.eligible(host, receiver) or not origin.is_finite() or not facing.is_finite():
		return payload
	var direction := Vector3(facing.x, 0.0, facing.z).normalized()
	if direction.length_squared() <= 0.001:
		return payload
	var from := host.global_position
	var depth := (from - origin).dot(direction)
	if depth <= 0.0:
		return payload
	var projected := origin + direction * depth
	projected.y = from.y
	var displacement := (projected - from).limit_length(TUNING.max_distance_m)
	if not AshR2ReaveMotion.path_clear(host, displacement):
		return payload
	var goal := from + displacement
	var radius := AshR2ReaveMotion.radius_for(host)
	# Parallel lateral routes with overlapping forward-depth bands must not
	# converge through each other even when both move in the same physics tick.
	for reservation: Dictionary in _goals:
		if absf((goal - (reservation.goal as Vector3)).dot(direction)) < radius + float(reservation.radius) + AshR2ReaveMotion.EPS:
			return payload
	payload["r2_reave_goal"] = goal
	payload["r2_reave_instance"] = instance
	payload["r2_reave_ticks"] = TUNING.motion_ticks
	return payload

func accepted(action: CombatAction, receiver: HitReceiver, event: Dictionary, _origin: Vector3, _facing: Vector3, contact_clear: bool) -> void:
	if not _exact(action, receiver, event, contact_clear) or int(event.get("attack_instance", -1)) != _instance \
			or _seen.has(receiver.receiver_id):
		return
	_seen[receiver.receiver_id] = true
	if not (event.get("r2_reave_goal") is Vector3) or not receiver.is_alive() \
			or float(event.get("health_after", 0.0)) >= float(event.get("health_before", 0.0)):
		return
	var host := receiver.get_parent() as Node3D
	if AshR2ReaveMotion.eligible(host, receiver):
		_goals.append({"goal": event["r2_reave_goal"], "radius": AshR2ReaveMotion.radius_for(host)})
