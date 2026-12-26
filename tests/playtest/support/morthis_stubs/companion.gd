extends Node3D
## Stand-in Kagari (M3): the frozen companion calls, recorded. A smoke sets the answers.

signal arrow_landed(at: Vector3)

var hushed := false
var outcome := "still"
var commands := 0
var steps := 0
var shots: Array[Vector3] = []
var offered := 0
var cleared := 0
var zone := AABB()
var ready_share := 1.0
## When false, shoot_at never reports: the route must resolve the knot by itself.
var lands := true

static func spawn(arena: Node, at: Vector3) -> Node3D:
	var made: Node3D = (load("res://tests/playtest/support/morthis_stubs/companion.tscn") as PackedScene).instantiate()
	arena.add_child(made)
	made.global_position = at
	return made

func step(_delta: float) -> void:
	steps += 1

func command() -> String:
	commands += 1
	return outcome

func holds(at: Vector3) -> bool:
	return zone.has_point(at)

func command_state() -> Dictionary:
	return {"phase": "still" if ready_share >= 1.0 else "recharge", "seconds_left": 25.0 * (1.0 - ready_share),
		"ratio": 1.0 - ready_share, "reason": ""}

func recharge_ratio() -> float:
	return ready_share

func offer_ticks() -> int:
	return 18

func can_take_offer() -> bool:
	return true

func offer(value: int) -> void:
	offered += value

func shoot_at(at: Vector3) -> void:
	shots.append(at)
	if lands:
		arrow_landed.emit.call_deferred(at)

func clear() -> void:
	cleared += 1
