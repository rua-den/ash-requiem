extends RefCounted
## The abyss road and the landing footprint on its last floor. Coordinates in metres, Y up.
## These points do not move anyone, decide protection, or alter the surrendered state.

const PILLARS := Vector3(0.25, 0.0, -8.0)
const SLAB := Vector3(0.0, 0.0, -19.0)
const RETURN_LADDER := Vector3(5.0, 0.0, -23.0)
const GATE_POST := Vector3(0.0, 0.0, -31.0)
const SURRENDER_ORIGIN := Vector3(0.0, 0.0, -42.0)
const YIELDING_BOSS := Vector3(0.0, 0.0, -47.0)
const SOCKET_GATE := Vector3(0.0, 0.0, -52.0)

## The palm heel touches down first. The fingers project toward a DIFFERENT, unarmed soldier.
static func impact_point(side: int) -> Vector3:
	return _across(side, 2.35, -43.3)

static func soldier_point(side: int) -> Vector3:
	return _across(side, 4.6, -40.3)

## Kane can support the hand between the heel and fingers, not on top of the civilian-sized actor.
static func cover_point(side: int) -> Vector3:
	return impact_point(side).lerp(soldier_point(side), 0.5)

## The other side remains walkable. Taking it protects Kane alone.
static func escape_point(side: int) -> Vector3:
	return _across(side, -3.7, -40.8)

static func _across(side: int, x: float, z: float) -> Vector3:
	assert(side == -1 or side == 1, "Choose the left (-1) or right (+1) hand.")
	return Vector3(side * x, 0.0, z)
