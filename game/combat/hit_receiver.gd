class_name HitReceiver
extends Node

@export var receiver_id: int = 0
@export var team_id: int = 0
@export var max_health: float = 100.0
@export var enabled := true

var health := 100.0
var hit_count := 0
var last_event: Dictionary = {}

func _ready() -> void:
	health = maxf(max_health, 0.0)

func reset_health() -> void:
	health = maxf(max_health, 0.0)
	hit_count = 0
	last_event = {}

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
