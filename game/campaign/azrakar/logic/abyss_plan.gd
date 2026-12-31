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

## Optional shelf off the west side of the slab road: the cohort's held post. Rect in (x, z).
const SHELF := Rect2(-16.0, -25.0, 7.9, 12.0)
## The gap in the west edge of the road, z from far to near.
const SHELF_MOUTH := Vector2(-19.4, -14.6)
## Walking past this x wakes the pair; walking back past SHELF_LEAVE stands them down.
const SHELF_ENTER := -9.2
const SHELF_LEAVE := -6.0
const POST_CHAIN := Vector3(-12.2, 0.0, -18.8)
const POST_SPEAR := Vector3(-13.8, 0.0, -22.2)
const POST_LADDER := Vector3(-10.9, 0.0, -13.9)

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
