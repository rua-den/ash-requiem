class_name CombatDebugOverlay
extends CanvasLayer

const MAX_PENDING_EDGES := 8
const MAX_CANDIDATES := 8
const MAX_RECEIVER_IDS := 32

var last_sample: Dictionary = {}
var last_label := ""
var sample_count := 0

func _ready() -> void:
	visible = false
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if not _debug_runtime():
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F1:
		set_overlay_visible(not visible)

func set_overlay_visible(enabled: bool) -> bool:
	if not _debug_runtime():
		visible = false
		return false
	visible = enabled
	return visible

func capture(player: Variant, selection: Variant, precision: Variant, tick: int, seed: int, counters: Variant = {}, capture_requested := false) -> Dictionary:
	if not _debug_runtime() or (not visible and not capture_requested):
		return {}
	last_sample = sample(player, selection, precision, tick, seed, counters)
	last_label = format_sample(last_sample)
	return last_sample

func sample(player: Variant, selection: Variant, precision: Variant, tick: int, seed: int, counters: Variant = {}) -> Dictionary:
	if not _debug_runtime():
		return {}
	var action := _source_dictionary(player, "action", {})
	var combat_action: CombatAction = _source_value(player, "combat_action", null) as CombatAction
	var elapsed := float(action.get("elapsed_seconds", _source_value(player, "elapsed_seconds", 0.0)))
	var sampled_elapsed := Vector2(elapsed, 0.0).x
	var windows := ActionWindows.sample(combat_action, elapsed) if combat_action != null else {"normalized_progress": 0.0, "open_hit_window_indices": []}
	var cancel_windows: Array[Dictionary] = []
	if combat_action != null:
		for row in combat_action.cancels:
			if cancel_windows.size() >= 8: break
			var interval: Vector2 = row.get("window", Vector2.ZERO)
			cancel_windows.append({"destination_id": row.get("destination_id", ""), "start": interval.x, "end": interval.y, "open": sampled_elapsed >= interval.x and sampled_elapsed < interval.y})
	var collector := _source_dictionary(player, "collector", {})
	var hit := _source_dictionary(player, "hit", {})
	var motor := _source_dictionary(player, "motor", {})
	var chosen := _detach_dictionary(selection)
	var precision_value := _precision(precision, tick)
	var bounded := false
	var pending := _bounded_array(collector.get("pending_edges", []), MAX_PENDING_EDGES)
	var candidates := _bounded_array(chosen.get("candidates", []), MAX_CANDIDATES)
	var receiver_ids := _bounded_array(hit.get("accepted_receiver_ids", []), MAX_RECEIVER_IDS)
	bounded = pending[1] or candidates[1] or receiver_ids[1]
	var result := {
		"tick": tick,
		"seed": seed,
		"physics_hz": Engine.physics_ticks_per_second,
		"input": {"collector_tick": int(collector.get("collector_tick", -1)), "pending_edges": pending[0]},
		"action": {"action_id": action.get("action_id", ""), "phase": action.get("phase", "neutral"), "elapsed_seconds": elapsed, "instance_id": int(action.get("instance_id", 0)), "queued_destination": action.get("queued_destination", ""), "last_decision": _detach(action.get("last_decision", {})), "action_time_bounds": _detach(action.get("action_time_bounds", {})), "windows": windows, "cancel_windows": cancel_windows},
		"motor": {"position": _detach(motor.get("position", Vector3.ZERO)), "velocity": _detach(motor.get("velocity", Vector3.ZERO)), "facing": _detach(motor.get("facing", Vector3.FORWARD)), "grounded": bool(motor.get("grounded", false))},
		"selection": {"selected_id": int(chosen.get("selected_id", 0)), "score": _selected_score(chosen), "mode": chosen.get("mode", "none"), "reason": chosen.get("reason", "unavailable"), "ray_count": int(chosen.get("ray_count", 0)), "candidates": candidates[0]},
		"hit": {"accepted_receiver_ids": receiver_ids[0], "registry_size": int(hit.get("registry_size", 0)), "last_sample_count": int(hit.get("last_sample_count", 0)), "last_query_result_count": int(hit.get("last_query_result_count", 0)), "last_reason": hit.get("last_reason", "unavailable"), "receiver_health": hit.get("receiver_health", null), "receiver_hits": int(hit.get("receiver_hits", 0)), "feedback_held": bool(hit.get("feedback_held", false)), "feedback_remaining_ticks": int(hit.get("feedback_remaining_ticks", 0)), "target_held": bool(hit.get("target_held", false)), "target_remaining_ticks": int(hit.get("target_remaining_ticks", 0))},
		"precision": precision_value,
		"counters": _detach_dictionary(counters),
		"overflow": bounded
	}
	sample_count += 1
	return _freeze(result)

func format_sample(snapshot: Dictionary) -> String:
	if not _debug_runtime() or snapshot.is_empty():
		return ""
	var action: Dictionary = snapshot.get("action", {})
	var selection: Dictionary = snapshot.get("selection", {})
	var hit: Dictionary = snapshot.get("hit", {})
	var precision: Dictionary = snapshot.get("precision", {})
	var score: Variant = selection.get("score", "-")
	var precision_text := "unavailable"
	if bool(precision.get("available", false)):
		precision_text = "%s %s [%d,%d)" % ["OPEN" if bool(precision.get("open", false)) else "CLOSED", precision.get("source", "fixture"), int(precision.get("start_tick", 0)), int(precision.get("end_tick", 0))]
	var bounds: Dictionary = action.get("action_time_bounds", {})
	var input: Dictionary = snapshot.get("input", {})
	var counters: Dictionary = snapshot.get("counters", {})
	var cancel_text: Array[String] = []
	for row in action.get("cancel_windows", []): cancel_text.append("%s:%s" % [row.get("destination_id", ""), "OPEN" if bool(row.get("open", false)) else "CLOSED"])
	return "F10 t=%d seed=%d input=%d instance=%d\n%s/%s elapsed=%.3f active_end=%.3f total=%.3f\nhit=%s cancel=%s queued=%s\ntarget=%d mode=%s score=%s registry=%d ids=%s hold=%s/%d target_hold=%s/%d health=%s hits=%d\nprecision=%s pos=%s facing=%s\nphysics_hz=%d fps=%s queries=%s result=%d%s" % [int(snapshot.get("tick", -1)), int(snapshot.get("seed", 0)), int(input.get("collector_tick", -1)), int(action.get("instance_id", 0)), action.get("action_id", ""), action.get("phase", "neutral"), float(action.get("elapsed_seconds", 0.0)), float(bounds.get("active_end", 0.0)), float(bounds.get("total", 0.0)), str(action.get("windows", {}).get("open_hit_window_indices", [])), ",".join(cancel_text), action.get("queued_destination", ""), int(selection.get("selected_id", 0)), selection.get("mode", "none"), score, int(hit.get("registry_size", 0)), str(hit.get("accepted_receiver_ids", [])), bool(hit.get("feedback_held", false)), int(hit.get("feedback_remaining_ticks", 0)), bool(hit.get("target_held", false)), int(hit.get("target_remaining_ticks", 0)), hit.get("receiver_health", "-"), int(hit.get("receiver_hits", 0)), precision_text, str(snapshot.get("motor", {}).get("position", Vector3.ZERO)), str(snapshot.get("motor", {}).get("facing", Vector3.FORWARD)), int(snapshot.get("physics_hz", 0)), counters.get("fps", "-"), counters.get("physics_queries", "-"), int(hit.get("last_query_result_count", 0)), " OVERFLOW" if bool(snapshot.get("overflow", false)) else ""]

func _debug_runtime() -> bool:
	return OS.is_debug_build()

func _source_value(source: Variant, key: String, fallback: Variant) -> Variant:
	if source is Dictionary:
		return source.get(key, fallback)
	if source != null and source is Object:
		var value = source.get(key)
		return fallback if value == null else value
	return fallback

func _source_dictionary(source: Variant, key: String, fallback: Dictionary) -> Dictionary:
	var value: Variant = _source_value(source, key, fallback)
	if value == null or value == fallback:
		var owner_key: String = {"action": "action_runner", "hit": "melee_hitbox", "motor": "motor"}.get(key, "")
		if not owner_key.is_empty():
			value = _source_value(source, owner_key, fallback)
	if value is Dictionary:
		return value
	if value != null and value is Object and value.has_method("snapshot"):
		var snapshot: Variant = value.snapshot()
		return snapshot if snapshot is Dictionary else fallback
	return fallback

func _source_int(source: Variant, key: String, fallback: int) -> int:
	return int(_source_value(source, key, fallback))

func _precision(source: Variant, tick: int) -> Dictionary:
	if source == null or (source is Dictionary and source.is_empty()):
		return {"available": false, "source": "unavailable", "open": false, "start_tick": 0, "end_tick": 0}
	var value := _detach_dictionary(source)
	var start := int(value.get("start_tick", 0))
	var end := int(value.get("end_tick", 0))
	return _freeze({"available": true, "source": value.get("source", "fixture"), "open": tick >= start and tick < end, "start_tick": start, "end_tick": end})

func _selected_score(selection: Dictionary) -> Variant:
	for candidate in selection.get("candidates", []):
		if int(candidate.get("id", 0)) == int(selection.get("selected_id", 0)):
			return candidate.get("score", -1.0)
	return -1.0

func _bounded_array(value: Variant, limit: int) -> Array:
	var output: Array = []
	if value is Array:
		for item in value:
			if output.size() >= limit:
				break
			output.append(_detach(item))
		return [_freeze(output), value.size() > limit]
	return [_freeze(output), false]

func _detach_dictionary(value: Variant) -> Dictionary:
	var detached: Variant = _detach(value)
	return detached if detached is Dictionary else {}

func _detach(value: Variant) -> Variant:
	if value is Dictionary:
		var output: Dictionary = {}
		for key in value:
			output[key] = _detach(value[key])
		return output
	if value is Array:
		var output: Array = []
		for item in value:
			output.append(_detach(item))
		return output
	return value

func _freeze(value: Variant) -> Variant:
	if value is Dictionary:
		var output: Dictionary = {}
		for key in value:
			output[key] = _freeze(value[key])
		output.make_read_only()
		return output
	elif value is Array:
		var output: Array = []
		for index in value.size():
			output.append(_freeze(value[index]))
		output.make_read_only()
		return output
	return value
