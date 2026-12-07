class_name ActionWindows
extends RefCounted

static func sample(action: CombatAction, elapsed_seconds: float) -> Dictionary:
	var result := {"normalized_progress": 0.0, "open_hit_window_indices": []}
	if action == null or not is_finite(elapsed_seconds):
		return result
	var total := action.startup_seconds + action.active_seconds + action.recovery_seconds
	if not is_finite(total) or total <= 0.0:
		return result
	var sampled_elapsed := Vector2(elapsed_seconds, 0.0).x
	if sampled_elapsed < 0.0:
		return result
	result["normalized_progress"] = 1.0 if sampled_elapsed >= total else clampf(sampled_elapsed / total, 0.0, 1.0)
	if sampled_elapsed >= total:
		return result
	var open_indices: Array[int] = []
	for index in action.hit_windows.size():
		var window := action.hit_windows[index]
		var sampled_window := Vector2(window.x, window.y)
		if sampled_elapsed >= sampled_window.x and sampled_elapsed < sampled_window.y:
			open_indices.append(index)
	result["open_hit_window_indices"] = open_indices
	return result
