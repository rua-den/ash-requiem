extends RefCounted
## Tracks dodge charges and lockouts in player physics ticks.

const COOLDOWN_TICKS := 9

var starts: Array[int] = []
var ready_tick: int = 0
var lockout_until: int = 0


func reset() -> void:
	starts.clear()
	ready_tick = 0
	lockout_until = 0


func charges_at(tick: int, limit: int, window_ticks: int) -> int:
	if tick < lockout_until:
		return 0
	var used: int = 0
	for start in starts:
		if tick - start < window_ticks:
			used += 1
	return maxi(limit - used, 0)


func can_spend(tick: int, limit: int, window_ticks: int) -> bool:
	return tick >= ready_tick and charges_at(tick, limit, window_ticks) > 0


func record_start(tick: int, limit: int) -> void:
	starts.append(tick)
	while starts.size() > limit:
		starts.pop_front()


func finish(tick: int, limit: int, window_ticks: int, lockout_ticks: int) -> void:
	ready_tick = tick + COOLDOWN_TICKS
	if charges_at(tick, limit, window_ticks) == 0:
		lockout_until = tick + lockout_ticks


func refund(tick: int) -> bool:
	if starts.is_empty():
		return false
	starts.pop_back()
	lockout_until = 0
	ready_tick = mini(ready_tick, tick)
	return true
