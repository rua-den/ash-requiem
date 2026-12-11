extends RefCounted
## Stores the guard stance. The player owns its transitions and applies incoming-hit outcomes.

var active: bool = false
var start_tick: int = -1000
var facing: Vector3 = Vector3.ZERO


## Returns true only when guard is raised this tick.
func enter(tick: int) -> bool:
	if active:
		return false
	active = true
	start_tick = tick
	return true


func release() -> void:
	active = false
	facing = Vector3.ZERO


func reset() -> void:
	release()
	start_tick = -1000


func is_perfect_at(tick: int, window_ticks: int) -> bool:
	return tick - start_tick <= window_ticks


func movement_request(direction: Vector3, locomotion_speed: float, walk_factor: float) -> Dictionary:
	var request: Dictionary = {"velocity": direction * locomotion_speed * walk_factor}
	if facing != Vector3.ZERO:
		request["facing"] = facing
	return request
