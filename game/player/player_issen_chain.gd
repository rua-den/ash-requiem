extends RefCounted
## Tracks completed Chain Issen links and their follow-up window in physics ticks.

var count: int = 0
var until_tick: int = -1000
var target_ids: Array[int] = []


func is_open_at(tick: int) -> bool:
	return count > 0 and count < AshChainIssenTuning.shared().max_chain and tick <= until_tick


func count_at(tick: int) -> int:
	return count if tick <= until_tick else 0


func has_used_target(target_id: int) -> bool:
	return target_ids.has(target_id)


func advance(tick: int, target_id: int, window_ticks: int) -> int:
	if is_open_at(tick) and (target_id == 0 or not has_used_target(target_id)):
		count += 1
	else:
		reset()
		count = 1
	if target_id != 0:
		target_ids.append(target_id)
	until_tick = tick + window_ticks
	return count


func reset() -> void:
	count = 0
	until_tick = -1000
	target_ids.clear()
