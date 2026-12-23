extends RefCounted
## Tracks dodge charges, lockouts and the press rhythm in player physics ticks.

const COOLDOWN_TICKS := 9
## A dodge press cannot True Issen when this many earlier presses, none answered by an Issen,
## fall inside the window. Only Issen eligibility: the dodge itself is unaffected.
const ISSEN_SPAM_PRESSES := 2
const ISSEN_SPAM_WINDOW_TICKS := 90

var starts: Array[int] = []
var ready_tick: int = 0
var lockout_until: int = 0
var press_ticks: Array[int] = []


func reset() -> void:
	starts.clear()
	ready_tick = 0
	lockout_until = 0


## Not part of reset(): that also runs when a hit lands, which must not excuse a blind rhythm.
func clear_presses() -> void:
	press_ticks.clear()


func record_press(tick: int) -> void:
	if not press_ticks.is_empty() and press_ticks[-1] == tick:
		return
	press_ticks.append(tick)
	while press_ticks.size() > ISSEN_SPAM_PRESSES + 1:
		press_ticks.pop_front()


## A press on this tick does not count against itself.
func issen_allowed(tick: int) -> bool:
	var earlier: int = 0
	for press in press_ticks:
		if press < tick and tick - press <= ISSEN_SPAM_WINDOW_TICKS:
			earlier += 1
	return earlier < ISSEN_SPAM_PRESSES


## The press that started a True Issen was timed, not mashing. Earlier presses stay, so one lucky
## hit does not reopen a blind rhythm.
func forgive_last_press() -> void:
	press_ticks.pop_back()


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
