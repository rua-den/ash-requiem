class_name LocalHitstop
extends RefCounted

const MAX_TICKS := 2147483647

var deadline_tick := 0
var start_tick := -1

func request(duration_seconds: float, current_tick: int) -> bool:
	if not is_finite(duration_seconds) or duration_seconds <= 0.0 or current_tick < 0:
		return false
	var ticks_f: float = ceil(duration_seconds * 60.0)
	if not is_finite(ticks_f) or ticks_f <= 0.0 or ticks_f > float(MAX_TICKS - current_tick):
		return false
	var requested_deadline := current_tick + int(ticks_f)
	if current_tick > deadline_tick:
		start_tick = current_tick + 1
		deadline_tick = requested_deadline
	else:
		if start_tick < 0:
			start_tick = current_tick + 1
		deadline_tick = maxi(deadline_tick, requested_deadline)
	return true

func is_held(current_tick: int = Engine.get_physics_frames()) -> bool:
	return start_tick >= 0 and current_tick >= start_tick and current_tick <= deadline_tick

func remaining_ticks(current_tick: int = Engine.get_physics_frames()) -> int:
	if not is_held(current_tick):
		return 0
	return deadline_tick - current_tick + 1

func reset() -> void:
	deadline_tick = 0
	start_tick = -1
