class_name HitReceiver
extends Node

## One synchronous attempt's exact immutable accepted event, or empty if it was refused.
class DamageReceipt:
	var accepted: Dictionary = {}
	var owner_id: int
	var attempted := false
	var invalidated := false

const BOSS_LIMITS := preload("res://game/weapons/framework/boss_limits.gd")
const LOCAL_HITSTOP_SCRIPT := preload("res://game/combat/local_hitstop.gd")
@export var receiver_id: int = 0
@export var team_id: int = 0
@export var max_health: float = 100.0
@export var enabled := true

var health := 100.0
var hit_count := 0
var last_event: Dictionary = {}
# Only enemy AI subscribes; passive receivers keep their snapshot without accumulating a queue.
var _queue_reactions := false
var _pending_reactions: Array[Dictionary] = []
var _dispatching_reactions := false
var _damage_receipt: DamageReceipt
var _lift_event: Dictionary = {}
var reaction_tick := 0
var local_hitstop := LOCAL_HITSTOP_SCRIPT.new()

func _ready() -> void:
	health = maxf(max_health, 0.0)

func _physics_process(_delta: float) -> void:
	if not is_feedback_held():
		reaction_tick += 1

func reset_health() -> void:
	health = maxf(max_health, 0.0)
	_pending_reactions.clear()
	if _damage_receipt != null:
		_damage_receipt.invalidated = true
	hit_count = 0
	last_event = {}
	_lift_event = {}
	reaction_tick = 0
	local_hitstop.reset()

func is_alive() -> bool:
	return enabled and health > 0.0

## Only a clean, non-draining receiver can start an attempt; nested captures cannot borrow it.
func begin_damage_receipt() -> DamageReceipt:
	if _damage_receipt != null or _dispatching_reactions or not _pending_reactions.is_empty():
		return null
	_damage_receipt = DamageReceipt.new()
	_damage_receipt.owner_id = receiver_id
	return _damage_receipt

func end_damage_receipt(receipt: DamageReceipt) -> void:
	if _damage_receipt == receipt:
		_damage_receipt = null

func apply_damage(payload: Dictionary) -> Dictionary:
	var receipt := _damage_receipt
	if receipt != null and not receipt.attempted:
		receipt.attempted = true # Refusal also consumes the one capture in this scope.
		if receipt.invalidated or receiver_id != receipt.owner_id:
			return {}
	else:
		receipt = null
	var damage := float(payload.get("damage", 0.0))
	if not enabled or health <= 0.0 or not is_finite(damage) or damage < 0.0:
		return {}
	damage = BOSS_LIMITS.cast_damage(self, payload, damage)
	var before := health
	health = clampf(health - damage, 0.0, maxf(max_health, 0.0))
	var event := payload.duplicate(true)
	event["damage"] = damage
	event["health_before"] = before
	event["health_after"] = health
	event.make_read_only()
	if receipt != null:
		receipt.accepted = event
	hit_count += 1
	last_event = event
	if _queue_reactions:
		_pending_reactions.append(event)
	return event

func enable_reactions() -> void:
	_queue_reactions = true

func has_pending_reactions() -> bool:
	return not _pending_reactions.is_empty()

## Pop before invoking the handler: shatter/status may enqueue a new hit during dispatch.
## Nested drains do not consume another caller's queue or replay the event in flight.
func drain_reactions(handler: Callable) -> void:
	if _dispatching_reactions or _pending_reactions.is_empty():
		return
	_dispatching_reactions = true
	while not _pending_reactions.is_empty():
		var event: Dictionary = _pending_reactions.pop_front()
		handler.call(event)
	_dispatching_reactions = false

## HP changes on acceptance; do not emit death before later already-accepted hits have reacted.
func reaction_is_fatal() -> bool:
	return health <= 0.0 and _pending_reactions.is_empty()

## Enemy reaction calls this only for a newly launched body, never for armor, a juggle or a kill.
func confirm_lift(event: Dictionary) -> void:
	_lift_event = event

func was_lifted_by(event: Dictionary) -> bool:
	return not _lift_event.is_empty() and is_same(_lift_event, event)

func request_feedback(duration_seconds: float, current_tick: int = Engine.get_physics_frames()) -> bool:
	return local_hitstop.request(duration_seconds, current_tick)

func is_feedback_held(current_tick: int = Engine.get_physics_frames()) -> bool:
	return local_hitstop.is_held(current_tick)

func feedback_remaining_ticks(current_tick: int = Engine.get_physics_frames()) -> int:
	return local_hitstop.remaining_ticks(current_tick)

func snapshot() -> Dictionary:
	return {"receiver_id": receiver_id, "health": health, "hit_count": hit_count, "reaction_tick": reaction_tick, "feedback_held": is_feedback_held(), "feedback_remaining_ticks": feedback_remaining_ticks(), "last_event": last_event}
