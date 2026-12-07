extends "res://tests/scenarios/p2_f06_action_lab.gd"

@onready var dummy_receiver: HitReceiver = $Dummy/HitReceiver
@onready var debug_sphere: MeshInstance3D = $DebugSphere

func _update_readout(state: Dictionary) -> void:
	var hitbox_state: Dictionary = player.melee_hitbox.snapshot() if player.get("melee_hitbox") != null else {}
	var last_event: Dictionary = dummy_receiver.last_event if dummy_receiver != null else {}
	readout.text = "ASH REQUIEM — P2-F08 HIT LAB\nWASD move   J attack   K heavy attack\nTICK %d / %d   POS %s\nACTION %s   PHASE %s   ELAPSED %.3f   INSTANCE %d\nDUMMY 101  HEALTH %.1f   HITS %d   LAST DAMAGE %.1f\nQUERY %s   SAMPLES %d   REGISTRY %d\nQUEUE %s   LAST %s" % [physics_tick, TOTAL_TICKS, _vec(player.motor.global_position), String(state.get("action_id", "")), String(state.get("phase", "neutral")), float(state.get("elapsed_seconds", 0.0)), int(state.get("instance_id", 0)), float(dummy_receiver.health), int(dummy_receiver.hit_count), float(last_event.get("damage", 0.0)), String(hitbox_state.get("last_reason", "inactive")), int(hitbox_state.get("last_sample_count", 0)), int(hitbox_state.get("registry_size", 0)), String(state.get("queued_destination", "")), str(state.get("last_decision", {}))]

func _emit(row: Dictionary) -> void:
	var enriched := row.duplicate(true)
	if row.get("event") in ["begin", "done"]:
		enriched["marker"] = "P2F08_HIT_LAB"
	if debug_sphere != null and player.get("melee_hitbox") != null:
		debug_sphere.global_position = player.melee_hitbox.last_debug_sphere
	if row.get("event") == "physics" and dummy_receiver != null and player.get("melee_hitbox") != null:
		var hitbox_state: Dictionary = player.melee_hitbox.snapshot()
		var events: Array = hitbox_state.get("last_events", [])
		var event: Dictionary = events[0] if not events.is_empty() else {}
		enriched["accepted_events"] = _event_rows(events)
		enriched["receiver_id"] = int(event.get("receiver_id", 0))
		enriched["damage"] = float(event.get("damage", 0.0))
		enriched["health"] = float(dummy_receiver.health)
		enriched["hit_count"] = int(dummy_receiver.hit_count)
		enriched["query_reason"] = String(hitbox_state.get("last_reason", "inactive"))
		enriched["sample_count"] = int(hitbox_state.get("last_sample_count", 0))
		enriched["query_result_count"] = int(player.melee_hitbox.last_query_result_count)
		enriched["registry_size"] = int(hitbox_state.get("registry_size", 0))
		enriched["debug_sphere"] = _vec(hitbox_state.get("debug_sphere", Vector3.ZERO))
	super._emit(enriched)

func _event_rows(events: Array) -> Array:
	var rows: Array = []
	for event in events:
		var safe: Variant = _json_safe(event)
		if safe is Dictionary:
			rows.append(safe)
	return rows
