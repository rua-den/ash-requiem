class_name AshBossRhythm
extends RefCounted
## The dice every boss rolls to stay hard to read. Seeded from the session's fixed seed, so a seeded run or a
## replay makes the same choices; unseeded play differs every time.

var _rng := RandomNumberGenerator.new()
var _last: Variant
var _streak := 0

## `salt` keeps two bosses of one seeded run from rolling alike.
func _init(salt: int = 0) -> void:
	if PlaytestSession.fixed_seed >= 0:
		_rng.seed = hash([PlaytestSession.fixed_seed, salt])
	else:
		_rng.randomize()

## One of `options`, never the same one more than `max_repeat` times in a row.
func pick(options: Array, max_repeat: int = 2) -> Variant:
	var pool := options
	if _streak >= max_repeat and options.size() > 1:
		pool = options.filter(func(option: Variant) -> bool: return option != _last)
	var chosen: Variant = pool[_rng.randi_range(0, pool.size() - 1)]
	_streak = _streak + 1 if chosen == _last else 1
	_last = chosen
	return chosen

## Simulation ticks (60/s), `low` to `high` inclusive: the hold before a swing or the gap after one.
func ticks(low: int, high: int) -> int:
	return _rng.randi_range(low, high)

func chance(probability: float) -> bool:
	return _rng.randf() < probability
