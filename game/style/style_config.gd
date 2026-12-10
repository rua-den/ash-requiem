class_name StyleConfig
extends Resource
## Tuning data for the Style score model: event weights, rank thresholds, novelty, pressure and decay.
## Pure data. StyleMeter reads it and never mutates it. Times are simulation ticks (60/s).

## Base points per event id. Unknown event ids score zero.
@export var event_weights: Dictionary = {
	&"hit": 10.0,
	&"kill": 25.0,
	&"perfect_guard": 40.0,
	&"issen_true": 90.0,
	&"issen_deflect": 70.0,
	&"issen_chain": 110.0,
	&"dodge": 20.0,
}
## Points lost (and combo reset) per event id when the player is hurt.
@export var penalty_weights: Dictionary = {&"damage_taken": 60.0}
## Events that count as precision play (reported separately in the breakdown).
@export var precision_events: Array[StringName] = [&"perfect_guard", &"issen_true", &"issen_deflect", &"issen_chain"]
## Events whose novelty is judged per move id (the `move` argument) instead of per event id.
@export var move_events: Array[StringName] = [&"hit"]

## Rank letters and the minimum points for each, ascending. Boundary is inclusive.
@export var rank_names: Array[String] = ["D", "C", "B", "A", "S", "SS"]
@export var rank_thresholds: Array[float] = [0.0, 100.0, 250.0, 500.0, 900.0, 1400.0]
@export var max_points := 1800.0

## Novelty: how many of the last `novelty_history` scoring keys equal this one.
@export var novelty_history := 8
@export var novelty_repeat_penalty := 0.18
@export var novelty_floor := 0.25
## Variety: bonus per distinct key in the history beyond the first, capped.
@export var variety_per_distinct := 0.06
@export var variety_cap := 0.42

## Pressure: scoring events inside the window raise a multiplier.
@export var pressure_window_ticks := 180
@export var pressure_per_event := 0.05
@export var pressure_cap := 0.40

## Combo window: the combo count resets this many ticks after the last scoring event.
@export var combo_window_ticks := 150
## Decay starts after this many idle ticks; points drain per second, faster at higher ranks.
@export var decay_grace_ticks := 120
@export var decay_per_second_by_rank: Array[float] = [4.0, 8.0, 14.0, 22.0, 32.0, 45.0]

## Number of breakdown rows kept for debug.
@export var log_limit := 64

func rank_index_for(points: float) -> int:
	var index := 0
	for i in rank_thresholds.size():
		if points >= rank_thresholds[i]:
			index = i
	return index
