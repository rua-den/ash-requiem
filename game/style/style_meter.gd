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
## Repeated-chain state: the previous action, the last steps between actions and which of the last ones were
## predictable.
var _last_action: StringName = &""
var _steps: Array[String] = []
var _predicted: Array[bool] = []
var _looping := false
## Attacks already counted as an action: "move#instance" to the tick of the latest hit.
var _attacks: Dictionary = {}
## Route kinds (ground / air / slam) hit during the current combo; the route bonus pays once per combo.
var _route: Dictionary = {}
var _route_paid := false
## Optional parallel meter for Cinder banking: the same run without purchased Style tuning.
## Retain the peak, like the displayed run rank, so late idle/damage cannot change the bank's basis.
var _banking_meter: StyleMeter
var _banking_peak_rank_index := 0

func _init(new_config: StyleConfig = null, banking_config: StyleConfig = null) -> void:
	config = new_config if new_config != null else StyleConfig.new()
	if banking_config != null and banking_config != config and _has_modified_tuning(banking_config):
		_banking_meter = StyleMeter.new(banking_config)

## The runtime can copy unchanged Style tuning while applying unrelated skills or Vows.
func _has_modified_tuning(base: StyleConfig) -> bool:
	const TUNING_USAGE := PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE
	for property in base.get_property_list():
		if (int(property.usage) & TUNING_USAGE) == TUNING_USAGE and config.get(property.name) != base.get(property.name):
			return true
	return false

func banking_rank(display_peak_rank: String) -> String:
	if _banking_meter == null:
		return display_peak_rank
	return _banking_meter.config.rank_names[_banking_peak_rank_index]

func reset() -> void:
	if _banking_meter != null:
		_banking_meter.reset()
		_banking_peak_rank_index = 0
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
	_reset_loop()
	_reset_route()

func rank_name() -> String:
	return config.rank_names[mini(rank_index, config.rank_names.size() - 1)]

## Advances simulation time; applies idle decay and expires the combo window.
func advance(ticks: int = 1) -> void:
	if _banking_meter != null:
		_banking_meter.advance(ticks)
	for i in maxi(ticks, 0):
		tick += 1
		if combo > 0 and tick - _combo_event_tick > config.combo_window_ticks:
			combo = 0
			_reset_route()
		var idle_ticks := tick - _last_event_tick
		if _looping and points > _loop_ceiling():
			var excess := minf(config.loop_drain_per_second / TICKS_PER_SECOND, points - _loop_ceiling())
			points -= excess
			totals["decayed"] += excess
			rank_index = config.rank_index_for(points)
		if points > 0.0 and idle_ticks > config.decay_grace_ticks:
			var per_sec: float = config.decay_per_second_by_rank[mini(rank_index, config.decay_per_second_by_rank.size() - 1)]
			if idle_ticks > config.idle_accel_ticks:
				per_sec *= config.idle_accel_multiplier
			var drain := minf(per_sec / TICKS_PER_SECOND, points)
			points -= drain
			totals["decayed"] += drain
			rank_index = config.rank_index_for(points)
		if idle_ticks > config.decay_grace_ticks and rank_index == 0:
			_reset_loop()

## Records one combat event and returns its breakdown row. `move` names the source attack for hits and kills;
## `target` (optional) identifies the victim for farming protection. `attack` (optional) is the attack instance, so
## one swing through several enemies is one action; without it every event is its own action.
func record(event: StringName, move: StringName = &"", target: StringName = &"", attack: int = 0) -> Dictionary:
	if _banking_meter != null:
		_banking_meter.record(event, move, target, attack)
		_banking_peak_rank_index = maxi(_banking_peak_rank_index, _banking_meter.rank_index)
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
	# A counter's own kill still earns points, but is not separate offensive activity.
	var counter_kill := event == &"kill" and String(move).begins_with("issen_")
	if config.active_events.has(event) and not counter_kill:
		_last_active_tick = tick
	var precise := config.precision_events.has(event)
	if precise:
		_looping = false  # answering an attack is not repetition; the next repeated action is a loop again
	elif not config.loop_ignored_events.has(event) and _is_new_attack(key, attack):
		_note_action(key)
	var loop := config.loop_gain_scale if _looping else 1.0
	var gained := base * novelty * variety * pressure * farm * issen * loop
	_apply_gain(gained, precise)
	var route_bonus := _route_bonus(event, key)
	if route_bonus > 0.0:
		_apply_gain(route_bonus, false)
	combo += 1
	best_combo = maxi(best_combo, combo)
	_combo_event_tick = tick
	_last_event_tick = tick
	var row := {"event": event, "move": key, "base": base, "novelty": novelty, "variety": variety,
		"pressure": pressure, "farm": farm, "issen": issen, "loop": loop, "precision": precise, "delta": gained}
	if route_bonus > 0.0:
		row["route_bonus"] = route_bonus
	return _log_row(row)

## Weapon Rhythm: a weapon switch inside a combo counts as one more distinct move for novelty (rule is off at 0).
func note_weapon_switch(weapon_id: StringName) -> void:
	if _banking_meter != null:
		_banking_meter.note_weapon_switch(weapon_id)
	if config.weapon_switch_counts_as_move <= 0.0 or combo <= 0:
		return
	_history.append(StringName("switch_" + String(weapon_id)))
	while _history.size() > config.novelty_history:
		_history.pop_front()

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

## False for a further hit of an attack that was already counted. Instance numbers are per weapon, so the move id is
## part of the identity and old entries expire.
func _is_new_attack(key: StringName, attack: int) -> bool:
	if attack <= 0:
		return true
	for id: String in _attacks.keys():
		if tick - int(_attacks[id]) > config.loop_attack_memory_ticks:
			_attacks.erase(id)
	var attack_id := "%s#%d" % [key, attack]
	var seen := _attacks.has(attack_id)
	_attacks[attack_id] = tick
	return not seen

## Updates the repeated-chain state with one action.
func _note_action(key: StringName) -> void:
	if _last_action != &"":
		# A move repeated straight away is predictable by itself and leaves the chain's steps as they were, so a
		# mashed chain that stutters on one move is still the same chain.
		var again := key == _last_action
		var step := "%s>%s" % [_last_action, key]
		_predicted.append(again or _steps.has(step))
		while _predicted.size() > config.loop_window:
			_predicted.pop_front()
		if not again:
			_steps.append(step)
			while _steps.size() > config.loop_transition_memory:
				_steps.pop_front()
	_last_action = key
	_looping = _predicted.count(true) >= config.loop_matches

func _reset_loop() -> void:
	_last_action = &""
	_steps.clear()
	_predicted.clear()
	_attacks.clear()
	_looping = false

func _loop_ceiling() -> float:
	return config.band_point(config.loop_rank_cap, config.loop_cap_fraction)

func _apply_gain(amount: float, precise: bool) -> void:
	var ceiling := maxf(_loop_ceiling(), points) if _looping else config.max_points
	points = minf(points + amount, minf(ceiling, config.max_points))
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
	_reset_route()
	_last_event_tick = tick
	return _log_row({"event": event, "move": event, "base": float(config.penalty_weights[event]),
		"novelty": 1.0, "variety": 1.0, "pressure": 1.0, "farm": 1.0, "issen": 1.0, "loop": 1.0, "precision": false, "delta": points - before})

func _log_row(row: Dictionary) -> Dictionary:
	row["tick"] = tick
	row["points"] = points
	row["rank"] = rank_name()
	_log.append(row)
	while _log.size() > config.log_limit:
		_log.pop_front()
	return row

func _reset_route() -> void:
	_route.clear()
	_route_paid = false

## Ruinous Chain: a combo that has hit on the ground, in the air and with a slam pays `route_style_bonus` once.
func _route_bonus(event: StringName, key: StringName) -> float:
	if config.route_style_bonus <= 0.0 or event != &"hit" or _route_paid:
		return 0.0
	var name := String(key)
	if name.begins_with("slam"):
		_route[&"slam"] = true
	elif name.begins_with("air_"):
		_route[&"air"] = true
	else:
		_route[&"ground"] = true
	if _route.size() < 3:
		return 0.0
	_route_paid = true
	return config.route_style_bonus
