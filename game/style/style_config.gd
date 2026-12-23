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

## Long idle: after `idle_accel_ticks` without any event, decay is multiplied by `idle_accel_multiplier`.
@export var idle_accel_ticks := 420
@export var idle_accel_multiplier := 2.5

## Damage taken also drops ranks: points are capped `damage_rank_drop` ranks lower, `damage_keep_fraction`
## of the way up that rank's band (so a hit costs a rank even on a high-in-band score).
@export var damage_rank_drop := 1
@export var damage_keep_fraction := 0.5

## Farming protection: the same (target, move) inside the window earns less each time, down to the floor.
@export var farm_window_ticks := 900
@export var farm_step := 0.2
@export var farm_floor := 0.1

## Repeated-chain protection, whatever the targets. Each attack (one action however many enemies or hit windows it
## has) and each other scoring event is an action, except `loop_ignored_events` and `precision_events`. An action is
## predictable when it repeats the previous one, or when the step from the previous action to it is among the last
## `loop_transition_memory` steps between different actions. With `loop_matches` of the last `loop_window` actions
## predictable, play is a loop (one move, or a chain of up to `loop_transition_memory` moves): gains are scaled, they
## stop at the loop ceiling and points above it drain. A precision event is never scaled or capped and lifts the loop
## state until the next action, leaving the memory as it was. The memory is cleared by reset() and when idle decay
## returns the meter to the lowest rank.
@export var loop_ignored_events: Array[StringName] = [&"kill"]
@export var loop_transition_memory := 4
@export var loop_window := 6
@export var loop_matches := 5
@export var loop_gain_scale := 0.65
## The ceiling is `loop_cap_fraction` of the way up this rank's band; it must stay below S.
@export var loop_rank_cap := 3
@export var loop_cap_fraction := 0.5
@export var loop_drain_per_second := 150.0
## How long an attack instance is remembered after its last hit, so late arrows are not counted again.
@export var loop_attack_memory_ticks := 120

## Issen balance: Issen events earn `issen_passive_scale` of their value when no active event
## (hit, kill, dodge) happened within `issen_active_window_ticks`, so waiting cannot beat varied play.
@export var issen_events: Array[StringName] = [&"issen_true", &"issen_deflect", &"issen_chain"]
@export var active_events: Array[StringName] = [&"hit", &"kill", &"dodge"]
@export var issen_active_window_ticks := 240
@export var issen_passive_scale := 0.4

## Route bonus: points granted once per combo that included a ground hit, an air hit and a slam. 0 = rule off.
@export var route_style_bonus := 0.0
## Weapon rhythm: above 0, switching weapons mid-combo adds a distinct move to the novelty history. 0 = rule off.
@export var weapon_switch_counts_as_move := 0.0

## Number of breakdown rows kept for debug.
@export var log_limit := 64

## Highest points value that still sits `fraction` into the band of rank `index`.
func band_point(index: int, fraction: float) -> float:
	var lo: float = rank_thresholds[index]
	var hi: float = rank_thresholds[index + 1] if index + 1 < rank_thresholds.size() else max_points
	return lo + (hi - lo) * fraction

func rank_index_for(points: float) -> int:
	var index := 0
	for i in rank_thresholds.size():
		if points >= rank_thresholds[i]:
			index = i
	return index
