class_name WeaponActionTuning
extends RefCounted
## Applies the per-action offsets of a WeaponDef (first light, third light, launcher) to a slot's action list.
## With every offset at zero it returns the input array untouched, so default behaviour is exactly the authored one.
## Actions are duplicated before any change: shared .tres resources are never mutated.

const TICKS_PER_SECOND := 60.0
const EDGE := 0.0001

static func is_neutral(def: WeaponDef) -> bool:
	return def.first_light_startup_ticks == 0 and def.first_light_recovery_ticks == 0 \
		and def.third_light_startup_ticks == 0 and is_zero_approx(def.third_light_reach_m) \
		and def.launcher_startup_ticks == 0 and is_zero_approx(def.launcher_arc_m)

static func apply(def: WeaponDef, actions: Array[CombatAction]) -> Array[CombatAction]:
	if def == null or is_neutral(def):
		return actions
	var out: Array[CombatAction] = actions.duplicate()
	var third: StringName = def.light_chain[2] if def.light_chain.size() > 2 else &""
	_adjust(out, def.opener_id, def.first_light_startup_ticks, def.first_light_recovery_ticks, 0.0)
	_adjust(out, third, def.third_light_startup_ticks, 0, def.third_light_reach_m)
	_adjust(out, AshAerialMoveset.LAUNCHER, def.launcher_startup_ticks, 0, def.launcher_arc_m)
	return out

static func _adjust(actions: Array[CombatAction], action_id: StringName, startup_ticks: int, recovery_ticks: int, reach_m: float) -> void:
	if action_id == &"" or (startup_ticks == 0 and recovery_ticks == 0 and is_zero_approx(reach_m)):
		return
	for i in actions.size():
		var source := actions[i]
		if source == null or source.action_id != action_id:
			continue
		var copy := source.duplicate() as CombatAction
		if startup_ticks != 0:
			var old_startup := copy.startup_seconds
			var shift := maxf(float(startup_ticks) / TICKS_PER_SECOND, -old_startup)
			copy.startup_seconds = old_startup + shift
			copy.hit_windows = _shifted(copy.hit_windows, old_startup, shift)
			copy.queue_windows = _shifted(copy.queue_windows, old_startup, shift)
			copy.turn_windows = _shifted(copy.turn_windows, old_startup, shift)
			var rows: Array[Dictionary] = []
			for row in copy.cancels:
				var moved := row.duplicate()
				var window: Vector2 = row[&"window"]
				moved[&"window"] = _shift_window(window, old_startup, shift)
				rows.append(moved)
			copy.cancels = rows
		if recovery_ticks != 0:
			copy.recovery_seconds = maxf(copy.recovery_seconds + float(recovery_ticks) / TICKS_PER_SECOND, 0.0)
		if startup_ticks != 0 or recovery_ticks != 0:
			var total := copy.startup_seconds + copy.active_seconds + copy.recovery_seconds
			copy.queue_windows = _clamped(copy.queue_windows, total)
			copy.turn_windows = _clamped(copy.turn_windows, total)
			var capped: Array[Dictionary] = []
			for row in copy.cancels:
				var limited := row.duplicate()
				limited[&"window"] = _clamp_window(row[&"window"], total)
				capped.append(limited)
			copy.cancels = capped
		if not is_zero_approx(reach_m):
			copy.arc_max_distance = maxf(copy.arc_max_distance + reach_m, copy.arc_min_distance)
		actions[i] = copy
		return

## Windows that begin at or after the old startup end move with the startup; earlier ones (turn windows) stay.
static func _shift_window(window: Vector2, old_startup: float, shift: float) -> Vector2:
	if window.x >= old_startup - EDGE:
		return Vector2(window.x + shift, window.y + shift)
	return window

static func _shifted(windows: Array[Vector2], old_startup: float, shift: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for window in windows:
		out.append(_shift_window(window, old_startup, shift))
	return out

static func _clamp_window(window: Vector2, total: float) -> Vector2:
	var end := minf(window.y, total)
	return Vector2(minf(window.x, end), end)

static func _clamped(windows: Array[Vector2], total: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for window in windows:
		out.append(_clamp_window(window, total))
	return out
