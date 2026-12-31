class_name HitReceiver
extends Node

const LOCAL_HITSTOP_SCRIPT := preload("res://game/combat/local_hitstop.gd")
@export var receiver_id: int = 0
@export var team_id: int = 0
@export var max_health: float = 100.0
@export var enabled := true

var health := 100.0
var hit_count := 0
var last_event: Dictionary = {}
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
	hit_count = 0
	last_event = {}
	_lift_event = {}
	reaction_tick = 0
	local_hitstop.reset()

func is_alive() -> bool:
	return enabled and health > 0.0

func apply_damage(payload: Dictionary) -> Dictionary:
	var damage := float(payload.get("damage", 0.0))
	if not enabled or health <= 0.0 or not is_finite(damage) or damage < 0.0:
		return {}
	var before := health
	health = clampf(health - damage, 0.0, maxf(max_health, 0.0))
	var event := payload.duplicate(true)
	event["damage"] = damage
	event["health_before"] = before
	event["health_after"] = health
	event.make_read_only()
	hit_count += 1
	last_event = event
	return event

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
