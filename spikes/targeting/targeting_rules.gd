class_name P1F02TargetingRules
extends RefCounted

const MODE_MANUAL := "MANUAL"
const MODE_SOFT := "SOFT"
const MODE_LOCK := "LOCK"
const CONE_DEG := 50.0
const RANGE_M := 8.0
const HEIGHT_M := 2.0
const CORRECTION_DEG := 15.0
const SWITCH_MARGIN := 0.10
const SWITCH_TICKS := 6
const EPSILON := 0.000001

var mode := MODE_MANUAL
var current_id := ""
var locked_id := ""
var challenger_id := ""
var challenger_ticks := 0
var last_reason := "RESET"
var last_latency_ticks := 0

func reset() -> void:
	current_id = ""; locked_id = ""; challenger_id = ""; challenger_ticks = 0
	last_reason = "RESET"; last_latency_ticks = 0

func set_mode(next: String) -> void:
	if next not in [MODE_MANUAL, MODE_SOFT, MODE_LOCK]: return
	mode = next; reset(); last_reason = "MODE"

func evaluate(candidates: Array, raw_dir: Vector2, tick: int) -> Dictionary:
	var classified := _classify(candidates)
	var legal: Array = []
	for c in classified:
		if String(c.reason) == "": legal.append(c)
	var soft := _soft(legal, raw_dir)
	var previous := current_id
	var persisted_switch := false
	var invalidated_incumbent := false
	var lost_reason := ""
	if mode == MODE_MANUAL:
		current_id = ""; challenger_id = ""; challenger_ticks = 0
	elif mode == MODE_SOFT:
		if current_id != "" and not _has(soft, current_id):
			invalidated_incumbent = true
			lost_reason = "CONE_EXIT" if _has(legal, current_id) else "GLOBAL_INVALIDATION"
			current_id = ""; last_reason = "INVALIDATED"
		var best := _best(soft)
		if current_id == "":
			current_id = String(best.get("id", "")); challenger_id = ""; challenger_ticks = 0
			if current_id != "": last_reason = "INVALIDATED_REACQUIRE" if invalidated_incumbent else "ACQUIRE"
		elif not best.is_empty() and String(best.id) != current_id and float(best.score) >= _score(soft, current_id) + SWITCH_MARGIN:
			if challenger_id == String(best.id):
				challenger_ticks += 1
			else:
				challenger_id = String(best.id)
				challenger_ticks = 1
			last_latency_ticks = challenger_ticks
			if challenger_ticks >= SWITCH_TICKS:
				current_id = challenger_id; challenger_id = ""; challenger_ticks = 0; last_reason = "PERSIST_SWITCH"; persisted_switch = true
		else:
			challenger_id = ""; challenger_ticks = 0
	else:
		if locked_id != "" and not _has(legal, locked_id):
			locked_id = ""; current_id = ""; last_reason = "LOCK_INVALIDATED"
		current_id = locked_id
	if previous != current_id:
		if not persisted_switch: last_latency_ticks = 0
	var resolved := raw_dir.normalized() if raw_dir.length() > EPSILON else Vector2.UP
	var target := _find(legal, current_id)
	if mode == MODE_SOFT and not target.is_empty():
		var bearing: Vector2 = target.bearing
		resolved = _clamp_direction(resolved, bearing, CORRECTION_DEG)
	if mode == MODE_LOCK and not target.is_empty(): resolved = target.bearing
	return {"mode": mode, "current_id": current_id, "locked_id": locked_id, "challenger_id": challenger_id,
		"challenger_ticks": challenger_ticks, "raw": raw_dir, "resolved": resolved, "legal": legal,
		"soft": soft, "reason": last_reason, "lost_reason": lost_reason, "latency_ticks": last_latency_ticks, "candidates": classified}

func acquire(candidates: Array, raw_dir: Vector2, tick: int) -> bool:
	var best := _best(_soft(_legal(candidates), raw_dir))
	if best.is_empty(): locked_id = ""; current_id = ""; last_reason = "NO_LEGAL_TARGET"; return false
	locked_id = String(best.id); current_id = locked_id; last_reason = "LOCK_ACQUIRE"; last_latency_ticks = 0; return true

func release() -> void:
	locked_id = ""; current_id = ""; last_reason = "LOCK_RELEASE"

func invalidate_lock(candidates: Array) -> bool:
	if mode != MODE_LOCK or locked_id == "": return false
	var still_legal := false
	for candidate in _legal(candidates):
		if String(candidate.id) == locked_id:
			still_legal = true
			break
	if still_legal: return false
	locked_id = ""
	current_id = ""
	challenger_id = ""
	challenger_ticks = 0
	last_latency_ticks = 0
	last_reason = "LOCK_INVALIDATED"
	return true

func cycle(candidates: Array, tick: int) -> void:
	if locked_id == "": return
	var ids: Array[String] = []
	for c in _legal(candidates): ids.append(String(c.id))
	ids.sort()
	if ids.is_empty(): release(); return
	var index := ids.find(locked_id)
	locked_id = ids[(index + 1) % ids.size()]; current_id = locked_id; last_reason = "LOCK_CYCLE"; last_latency_ticks = 0

func _classify(candidates: Array) -> Array:
	var result: Array = []
	var seen := {}
	var counts := {}
	for item in candidates:
		if typeof(item) == TYPE_DICTIONARY and item.has("id"):
			var item_id := String(item.id)
			counts[item_id] = int(counts.get(item_id, 0)) + 1
	for c in candidates:
		if typeof(c) != TYPE_DICTIONARY: continue
		var copy: Dictionary = c.duplicate(true); copy["reason"] = ""
		var missing := false
		for key in ["id", "alive", "enabled", "on_screen", "in_front", "los", "distance", "height", "bearing"]:
			if not copy.has(key): copy["reason"] = "MISSING_%s" % key; missing = true; break
		if missing:
			result.append(copy)
			continue
		var id := String(c.id)
		if id == "": copy.reason = "EMPTY_ID"
		elif int(counts.get(id, 0)) > 1: copy.reason = "DUPLICATE_ID"
		elif seen.has(id): copy.reason = "DUPLICATE_ID"
		elif not bool(c.alive): copy.reason = "DEAD"
		elif not bool(c.enabled): copy.reason = "DISABLED"
		elif not bool(c.in_front): copy.reason = "BEHIND_CAMERA"
		elif not bool(c.on_screen): copy.reason = "OFF_SCREEN"
		elif not bool(c.los): copy.reason = "BLOCKED_LOS"
		elif not is_finite(float(c.distance)) or not is_finite(float(c.height)) or not is_finite(float(c.bearing.x)) or not is_finite(float(c.bearing.y)): copy.reason = "NONFINITE"
		elif float(c.distance) <= EPSILON: copy.reason = "NO_BEARING"
		elif float(c.distance) > RANGE_M: copy.reason = "OUT_OF_RANGE"
		elif absf(float(c.height)) > HEIGHT_M: copy.reason = "OUT_OF_HEIGHT"
		seen[id] = true; result.append(copy)
	return result

func _legal(candidates: Array) -> Array:
	var result: Array = []
	for c in _classify(candidates):
		if String(c.reason) == "": result.append(c)
	return result

func _soft(legal: Array, raw: Vector2) -> Array:
	var result: Array = []
	if not is_finite(raw.x) or not is_finite(raw.y): return result
	var aim := raw.normalized() if raw.length() > EPSILON else Vector2.UP
	for c in legal:
		var angle := rad_to_deg(aim.angle_to(c.bearing))
		if absf(angle) <= CONE_DEG + EPSILON:
			var score := 0.75 * (1.0 - absf(angle) / CONE_DEG) + 0.25 * (1.0 - float(c.distance) / RANGE_M)
			var copy: Dictionary = c.duplicate(true); copy.score = score; copy.angle_deg = angle; result.append(copy)
	return result

func _best(items: Array) -> Dictionary:
	if items.is_empty(): return {}
	var max_score := -INF
	for c in items:
		max_score = maxf(max_score, float(c.score))
	var best := {}
	for c in items:
		if max_score - float(c.score) <= EPSILON and (best.is_empty() or String(c.id) < String(best.id)):
			best = c
	return best

func _score(items: Array, id: String) -> float:
	for c in items:
		if String(c.id) == id: return float(c.score)
	return -INF

func _find(items: Array, id: String) -> Dictionary:
	for c in items:
		if String(c.id) == id: return c
	return {}

func _has(items: Array, id: String) -> bool: return not _find(items, id).is_empty()

func _clamp_direction(from: Vector2, to: Vector2, max_deg: float) -> Vector2:
	var angle := rad_to_deg(from.angle_to(to))
	return from.rotated(deg_to_rad(clampf(angle, -max_deg, max_deg))).normalized()
