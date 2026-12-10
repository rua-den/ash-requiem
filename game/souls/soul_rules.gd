class_name AshSoulRules
extends RefCounted
## Pure soul rules (P5-F06): spawn, expiry, manual absorb commit, interruption, bounded reward.
## No nodes, no clock: callers pass the sim tick, so identical inputs replay identically.

var tuning: AshSoulTuning
## Live souls: {id, pos, value, expire_tick}.
var souls: Array[Dictionary] = []
var absorbing := false
var absorb_start_tick := 0
var _batch: Array[int] = []
var _next_id := 1

func _init(p_tuning: AshSoulTuning = null) -> void:
	tuning = p_tuning if p_tuning != null else AshSoulTuning.new()

func reset() -> void:
	souls.clear()
	_batch.clear()
	absorbing = false
	_next_id = 1

## Drops a soul worth `value` at `pos`. Returns its id.
func spawn(pos: Vector3, value: int, tick: int) -> int:
	var id := _next_id
	_next_id += 1
	souls.append({"id": id, "pos": pos, "value": maxi(value, 1), "expire_tick": tick + tuning.lifetime_ticks})
	while souls.size() > tuning.max_live_souls:
		var dropped := int(souls.pop_front()["id"])
		_batch.erase(dropped)
	return id

func value_for(is_elite: bool) -> int:
	return tuning.elite_value if is_elite else tuning.grunt_value

## Removes expired souls and returns their ids.
func expire(tick: int) -> Array[int]:
	var gone: Array[int] = []
	var keep: Array[Dictionary] = []
	for soul in souls:
		if tick >= int(soul["expire_tick"]):
			gone.append(int(soul["id"]))
			_batch.erase(int(soul["id"]))
		else:
			keep.append(soul)
	souls = keep
	return gone

## Ids of souls within absorb range of `pos` (horizontal), nearest first, capped.
func souls_in_range(pos: Vector3) -> Array[int]:
	var found: Array = []
	for soul in souls:
		var d := _flat_distance(pos, soul["pos"])
		if d <= tuning.absorb_range:
			found.append([d, int(soul["id"])])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var ids: Array[int] = []
	for entry in found:
		if ids.size() >= tuning.max_souls_per_absorb:
			break
		ids.append(int(entry[1]))
	return ids

func absorb_progress(tick: int) -> float:
	if not absorbing:
		return 0.0
	return clampf(float(tick - absorb_start_tick) / float(maxi(tuning.absorb_commit_ticks, 1)), 0.0, 1.0)

## Starts a commit only on a fresh press, with the player able to act, and a soul in reach.
func begin_absorb(pos: Vector3, tick: int, pressed: bool, can_start: bool) -> bool:
	if absorbing or not pressed or not can_start:
		return false
	var ids := souls_in_range(pos)
	if ids.is_empty():
		return false
	_batch = ids
	absorbing = true
	absorb_start_tick = tick
	return true

## A hit (or death) while committed loses the progress; the souls stay and keep ticking down.
func interrupt() -> bool:
	if not absorbing:
		return false
	absorbing = false
	_batch.clear()
	return true

## One sim tick. Returns {event, heal, souls, ids}; event is none|started|completed|released|lost.
func step(tick: int, pos: Vector3, pressed: bool, held: bool, can_act: bool) -> Dictionary:
	var out := {"event": "none", "heal": 0.0, "souls": 0, "ids": []}
	expire(tick)
	if absorbing:
		if not can_act or _batch.is_empty():
			interrupt()
			out["event"] = "lost"
		elif not held:
			interrupt()
			out["event"] = "released"
		elif tick - absorb_start_tick >= tuning.absorb_commit_ticks:
			return _complete(out)
		return out
	if begin_absorb(pos, tick, pressed, can_act):
		out["event"] = "started"
	return out

func _complete(out: Dictionary) -> Dictionary:
	var value := 0
	var ids: Array[int] = []
	var keep: Array[Dictionary] = []
	for soul in souls:
		if _batch.has(int(soul["id"])):
			value += int(soul["value"])
			ids.append(int(soul["id"]))
		else:
			keep.append(soul)
	souls = keep
	absorbing = false
	_batch.clear()
	out["event"] = "completed"
	out["souls"] = ids.size()
	out["ids"] = ids
	out["heal"] = minf(float(value) * tuning.heal_per_value, tuning.max_heal_per_absorb)
	return out

static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
