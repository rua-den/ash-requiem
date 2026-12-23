class_name LocalHitstop
extends RefCounted

const MAX_TICKS := 2147483647

var deadline_tick := 0
var start_tick := -1

## Physics frames spent with the tree paused. The engine frame counter keeps running then while the
## participants are frozen, so every tick here is measured with those frames taken out.
static var _paused_frames := 0
static var _watching := false

static func _combat_tick(engine_tick: int) -> int:
	if not _watching:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			_watching = true
			tree.physics_frame.connect(func() -> void:
				if tree.paused:
					_paused_frames += 1
			)
	return engine_tick - _paused_frames

func request(duration_seconds: float, current_tick: int) -> bool:
	if not is_finite(duration_seconds) or duration_seconds <= 0.0 or current_tick < 0:
		return false
	current_tick = _combat_tick(current_tick)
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
	var now := _combat_tick(current_tick)
	return start_tick >= 0 and now >= start_tick and now <= deadline_tick

func remaining_ticks(current_tick: int = Engine.get_physics_frames()) -> int:
	if not is_held(current_tick):
		return 0
	return deadline_tick - _combat_tick(current_tick) + 1

func reset() -> void:
	deadline_tick = 0
	start_tick = -1
