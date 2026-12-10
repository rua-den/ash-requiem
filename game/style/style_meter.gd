class_name StyleMeter
extends RefCounted
## Deterministic Style score model (P6-F01). Fed combat events, advanced by explicit ticks.
## Headless and presentation-free: it reads combat events and never writes combat state.

const TICKS_PER_SECOND := 60.0

var config: StyleConfig
var points := 0.0
var rank_index := 0
var combo := 0
var best_combo := 0
var tick := 0
var totals := {"gained": 0.0, "lost": 0.0, "decayed": 0.0, "precision": 0.0}

var _history: Array[StringName] = []
var _event_ticks: Array[int] = []
var _last_event_tick := 0
var _combo_event_tick := 0
var _log: Array[Dictionary] = []
var _farm: Dictionary = {}
var _last_active_tick := -1000000

func _init(new_config: StyleConfig = null) -> void:
	config = new_config if new_config != null else StyleConfig.new()

func reset() -> void:
	points = 0.0
	rank_index = 0
	combo = 0
	best_combo = 0
	tick = 0
	totals = {"gained": 0.0, "lost": 0.0, "decayed": 0.0, "precision": 0.0}
	_history.clear()
	_event_ticks.clear()
	_last_event_tick = 0
	_combo_event_tick = 0
	_log.clear()
	_farm.clear()
	_last_active_tick = -1000000

func rank_name() -> String:
	return config.rank_names[mini(rank_index, config.rank_names.size() - 1)]

## Advances simulation time; applies idle decay and expires the combo window.
func advance(ticks: int = 1) -> void:
	for i in maxi(ticks, 0):
		tick += 1
		if combo > 0 and tick - _combo_event_tick > config.combo_window_ticks:
			combo = 0
		if points > 0.0 and tick - _last_event_tick > config.decay_grace_ticks:
			var per_sec: float = config.decay_per_second_by_rank[mini(rank_index, config.decay_per_second_by_rank.size() - 1)]
			var drain := minf(per_sec / TICKS_PER_SECOND, points)
			points -= drain
			totals["decayed"] += drain
			rank_index = config.rank_index_for(points)

## Records one combat event and returns its breakdown row. `move` names the attack for hit events;
## `target` (optional) identifies the victim for farming protection.
func record(event: StringName, move: StringName = &"", target: StringName = &"") -> Dictionary:
	if config.penalty_weights.has(event):
		return _penalize(event)
	var base := float(config.event_weights.get(event, 0.0))
	if base <= 0.0:
		return {}
	var key := move if (config.move_events.has(event) and move != &"") else event
	var repeats := 0
	for h in _history:
		if h == key:
			repeats += 1
	var novelty := maxf(1.0 - config.novelty_repeat_penalty * repeats, config.novelty_floor)
	_history.append(key)
	while _history.size() > config.novelty_history:
		_history.pop_front()
	var distinct := {}
	for h in _history:
		distinct[h] = true
	var variety := 1.0 + minf(config.variety_per_distinct * (distinct.size() - 1), config.variety_cap)
	while not _event_ticks.is_empty() and tick - _event_ticks[0] > config.pressure_window_ticks:
		_event_ticks.pop_front()
	var pressure := 1.0 + minf(config.pressure_per_event * _event_ticks.size(), config.pressure_cap)
	_event_ticks.append(tick)
	var farm := _farm_factor(key, target)
	var issen := 1.0
	if config.issen_events.has(event) and tick - _last_active_tick > config.issen_active_window_ticks:
		issen = config.issen_passive_scale
	if config.active_events.has(event):
		_last_active_tick = tick
	var gained := base * novelty * variety * pressure * farm * issen
	var precise := config.precision_events.has(event)
	_apply_gain(gained, precise)
	combo += 1
	best_combo = maxi(best_combo, combo)
	_combo_event_tick = tick
	_last_event_tick = tick
	return _log_row({"event": event, "move": key, "base": base, "novelty": novelty, "variety": variety,
		"pressure": pressure, "farm": farm, "issen": issen, "precision": precise, "delta": gained})

func snapshot() -> Dictionary:
	return {"points": points, "rank": rank_name(), "rank_index": rank_index, "combo": combo,
		"best_combo": best_combo, "tick": tick, "totals": totals.duplicate()}

func breakdown() -> Array[Dictionary]:
	return _log.duplicate(true)

## Human-readable explanation of the current score for debug overlays and logs.
func explain() -> String:
	var lines: Array[String] = ["%s  %.1f pts  combo %d (best %d)  gained %.1f lost %.1f decayed %.1f precision %.1f" % [
		rank_name(), points, combo, best_combo, totals["gained"], totals["lost"], totals["decayed"], totals["precision"]]]
	for row in _log:
		lines.append("t%d %s[%s] %+.1f = base %.1f x novelty %.2f x variety %.2f x pressure %.2f" % [
			int(row["tick"]), String(row["event"]), String(row["move"]), float(row["delta"]),
			float(row["base"]), float(row["novelty"]), float(row["variety"]), float(row["pressure"])])
	return "\n".join(lines)

## Diminishing returns for the same (target, move) inside the farm window. Records this occurrence.
func _farm_factor(key: StringName, target: StringName) -> float:
	var id := "%s|%s" % [String(target), String(key)]
	var ticks: Array = _farm.get(id, [])
	while not ticks.is_empty() and tick - int(ticks[0]) > config.farm_window_ticks:
		ticks.pop_front()
	var factor := maxf(1.0 - config.farm_step * ticks.size(), config.farm_floor)
	ticks.append(tick)
	_farm[id] = ticks
	return factor

func _apply_gain(amount: float, precise: bool) -> void:
	points = minf(points + amount, config.max_points)
	totals["gained"] += amount
	if precise:
		totals["precision"] += amount
	rank_index = config.rank_index_for(points)

func _penalize(event: StringName) -> Dictionary:
	var loss := minf(float(config.penalty_weights[event]), points)
	var before := points
	points -= loss
	if config.damage_rank_drop > 0:
		var target_rank := maxi(config.rank_index_for(before) - config.damage_rank_drop, 0)
		points = minf(points, config.band_point(target_rank, config.damage_keep_fraction))
	totals["lost"] += before - points
	rank_index = config.rank_index_for(points)
	combo = 0
	_last_event_tick = tick
	return _log_row({"event": event, "move": event, "base": float(config.penalty_weights[event]),
		"novelty": 1.0, "variety": 1.0, "pressure": 1.0, "farm": 1.0, "issen": 1.0, "precision": false, "delta": points - before})

func _log_row(row: Dictionary) -> Dictionary:
	row["tick"] = tick
	row["points"] = points
	row["rank"] = rank_name()
	_log.append(row)
	while _log.size() > config.log_limit:
		_log.pop_front()
	return row
