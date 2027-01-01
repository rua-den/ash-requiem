class_name AshSoulRules
extends RefCounted
## Pure soul rules (P5-F06): spawn, expiry, absorb wind-up, pull-nearest flight with per-soul arrival credit,
## bounded reward. No nodes, no clock: callers pass the sim tick, so identical inputs replay identically.

## Meta on a body, and key on its soul: it heals and feeds Demon Energy as usual but never counts toward Cinders.
const NO_CINDER := &"no_cinder"

var tuning: AshSoulTuning
## Live souls: {id, pos, value, expire_tick, launch_tick, arrive_tick}; arrive_tick >= 0 means in flight.
var souls: Array[Dictionary] = []
## True only during the short wind-up (the player is rooted then).
var absorbing := false
var absorb_start_tick := 0
## Set by the caller each tick: someone is there to take an offering (only read when tuning.offer_ticks > 0).
var can_offer := false
## True while the wind-up is past and holding on would offer the souls.
var offering := false
var _next_id := 1
var _ledger_used := false

func _init(p_tuning: AshSoulTuning = null) -> void:
	tuning = p_tuning if p_tuning != null else AshSoulTuning.new()

func reset() -> void:
	souls.clear()
	absorbing = false
	offering = false
	_next_id = 1
	_ledger_used = false

## A new wave re-arms the once-per-wave Issen-kill heal.
func begin_wave() -> void:
	_ledger_used = false

## Drops a soul worth `value` at `pos`. `lifetime_bonus` adds ticks to its life (chain-pulled enemies);
## `issen_kill` marks it for the once-per-wave Issen-kill heal, `no_cinder` keeps it out of Cinder income. Returns its id.
func spawn(pos: Vector3, value: int, tick: int, lifetime_bonus: int = 0, issen_kill: bool = false, no_cinder: bool = false) -> int:
	var id := _next_id
	_next_id += 1
	souls.append({"id": id, "pos": pos, "value": maxi(value, 1), "expire_tick": tick + tuning.lifetime_ticks + maxi(lifetime_bonus, 0),
		"launch_tick": -1, "arrive_tick": -1, "issen_kill": issen_kill, NO_CINDER: no_cinder})
	# Cap live souls by evicting the oldest grounded one; souls in flight are owed
	# to the player and the new soul is kept, so the cap may be exceeded briefly.
	while souls.size() > tuning.max_live_souls:
		var evict := -1
		for i in souls.size() - 1:
			if int(souls[i]["arrive_tick"]) < 0:
				evict = i
				break
		if evict < 0:
			break
		souls.remove_at(evict)
	return id

func value_for(is_elite: bool) -> int:
	return tuning.elite_value if is_elite else tuning.grunt_value

## Removes expired souls (never ones in flight) and returns their ids.
func expire(tick: int) -> Array[int]:
	var gone: Array[int] = []
	var keep: Array[Dictionary] = []
	for soul in souls:
		if int(soul["arrive_tick"]) < 0 and tick >= int(soul["expire_tick"]):
			gone.append(int(soul["id"]))
		else:
			keep.append(soul)
	souls = keep
	return gone

## Ids of souls an absorb would pull now, nearest first: every soul not already in flight (absorb is unlimited).
func souls_in_range(pos: Vector3) -> Array[int]:
	var found: Array = []
	for soul in souls:
		if int(soul["arrive_tick"]) >= 0:
			continue
		var dist := _flat_distance(pos, soul["pos"])
		found.append([dist, int(soul["id"])])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var ids: Array[int] = []
	for entry in found:
		ids.append(int(entry[1]))
	return ids

## 0..1 through the start-up wind-up (0 when not winding up).
func absorb_progress(tick: int) -> float:
	if not absorbing:
		return 0.0
	return clampf(float(tick - absorb_start_tick) / float(maxi(tuning.absorb_startup_ticks, 1)), 0.0, 1.0)

## 0..1 through the extra hold that turns the absorb into an offering, or -1 when it is not one.
func offer_progress(tick: int) -> float:
	if not offering:
		return -1.0
	return clampf(float(tick - absorb_start_tick - tuning.absorb_startup_ticks) / float(maxi(tuning.offer_ticks, 1)), 0.0, 1.0)

## Flight progress 0..1 of a pulled soul, or -1 when it is not in flight.
func flight_progress(soul: Dictionary, tick: int) -> float:
	if int(soul["arrive_tick"]) < 0:
		return -1.0
	var span := maxi(int(soul["arrive_tick"]) - int(soul["launch_tick"]), 1)
	return clampf(float(tick - int(soul["launch_tick"])) / float(span), 0.0, 1.0)

## Starts the wind-up on a fresh press, with the player able to act and a soul left to pull.
func begin_absorb(pos: Vector3, tick: int, pressed: bool, can_start: bool) -> bool:
	if absorbing or not pressed or not can_start:
		return false
	if souls_in_range(pos).is_empty():
		return false
	absorbing = true
	absorb_start_tick = tick
	return true

## A hit (or death) during the wind-up cancels it; souls stay where they were. Souls already in flight keep flying.
func interrupt() -> bool:
	if not absorbing:
		return false
	absorbing = false
	offering = false
	return true

## One sim tick. Returns {event, heal, souls, ids, offered, offered_value}. event is none|started|launched|lost.
## souls/heal describe the souls that ARRIVED this tick to heal (credited on arrival), offered/offered_value the
## offered ones that reached their taker; ids lists both. All independent of event.
func step(tick: int, pos: Vector3, pressed: bool, held: bool, can_act: bool) -> Dictionary:
	var out := {"event": "none", "heal": 0.0, "souls": 0, "ids": [], "offered": 0, "offered_value": 0}
	expire(tick)
	if absorbing:
		if not can_act:
			interrupt()
			out["event"] = "lost"
		elif tick - absorb_start_tick >= tuning.absorb_startup_ticks:
			# Offering: still held at the end of the wind-up, the hold goes on. Letting go on the way (or the taker
			# no longer wanting it) is an ordinary absorb; holding through sends the souls to the taker.
			var takes := tuning.offer_ticks > 0 and can_offer and held
			if takes and tick - absorb_start_tick < tuning.absorb_startup_ticks + tuning.offer_ticks:
				offering = true
			else:
				_launch(tick, pos, takes and offering)
				out["event"] = "launched"
	elif begin_absorb(pos, tick, pressed, can_act):
		out["event"] = "started"
	_collect_arrivals(tick, out)
	return out

## The souls `souls_in_range` picks start their flight; arrival tick comes from distance and flight speed.
func _launch(tick: int, pos: Vector3, offer := false) -> void:
	absorbing = false
	offering = false
	# Dictionaries are reference types: only souls from this press share this budget.
	# The last arrival (or reset) releases it along with the soul records.
	var budget: Dictionary[String, float] = {"healed": 0.0}
	var pulled := souls_in_range(pos)
	for soul in souls:
		if int(soul["arrive_tick"]) >= 0 or not pulled.has(int(soul["id"])):
			continue
		var flight := ceili(_flat_distance(pos, soul["pos"]) / maxf(tuning.soul_flight_speed, 0.01) * 60.0)
		soul["heal_budget"] = budget
		soul["launch_tick"] = tick
		if offer:
			soul["offer"] = true
		soul["arrive_tick"] = tick + maxi(flight, tuning.min_flight_ticks)

func _collect_arrivals(tick: int, out: Dictionary) -> void:
	var keep: Array[Dictionary] = []
	var ids: Array[int] = []
	var heal := 0.0
	var from_issen_kill := false
	for soul in souls:
		if int(soul["arrive_tick"]) >= 0 and tick >= int(soul["arrive_tick"]):
			ids.append(int(soul["id"]))
			if soul.get("offer", false):
				# Nothing is healed, and the once-per-wave Issen-kill heal stays armed.
				out["offered"] += 1
				out["offered_value"] += int(soul["value"])
				continue
			var budget: Dictionary[String, float] = soul["heal_budget"]
			var credit := minf(float(soul["value"]) * tuning.heal_per_value, maxf(tuning.max_heal_per_absorb - budget["healed"], 0.0))
			budget["healed"] += credit
			heal += credit
			from_issen_kill = from_issen_kill or bool(soul.get("issen_kill", false))
		else:
			keep.append(soul)
	if ids.is_empty():
		return
	souls = keep
	# Pyre Ledger: heal-only bonus outside the per-absorb cap, once per wave.
	var bonus := 0.0
	if from_issen_kill and not _ledger_used and tuning.issen_kill_soul_heal > 0.0:
		_ledger_used = true
		bonus = tuning.issen_kill_soul_heal
	out["souls"] = ids.size() - int(out["offered"])
	out["ids"] = ids
	out["heal"] = heal + bonus

static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
