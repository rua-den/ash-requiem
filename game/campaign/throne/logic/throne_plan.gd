extends RefCounted
## The gate, living city and floor of the last duel. No progression or target selection lives here.

const GATE := Vector3(0.0, 0.0, -6.0)
## I starts nearest the entrance. VIII is the last groove; the centre has no socket.
const GROOVES: Array[Vector3] = [
	Vector3(0.0, 0.0, -3.6), Vector3(1.7, 0.0, -4.3),
	Vector3(2.4, 0.0, -6.0), Vector3(1.7, 0.0, -7.7),
	Vector3(0.0, 0.0, -8.4), Vector3(-1.7, 0.0, -7.7),
	Vector3(-2.4, 0.0, -6.0), Vector3(-1.7, 0.0, -4.3),
]
const PRE_THRONE_CP := Vector3(0.0, 0.0, -22.0)
const THRONE_CENTER := Vector3(0.0, 0.0, -35.0)
## The same high windows behind the throne remain lit before and after the crown changes hands.
const CITY_LANDMARK := Vector3(7.15, 2.75, -37.4)
const WARD := Vector3(0.0, 0.0, -31.3)
## Choose ONE local pocket per volley. These are alternative positions, not three objectives.
const WARDS: Array[Vector3] = [Vector3(-3.1, 0.0, -32.6), WARD, Vector3(3.1, 0.0, -32.6)]
## A separate falling shard can remain in view while the one inside the ward is suspended.
const OUTSIDE_FALL := Vector3(-5.7, 0.0, -37.8)
const CROWN_POINT := Vector3(0.0, 0.0, -36.7)
## The waiting officer appears only after the crown. His post is on the entrance side of the duel.
const ORDER_POINT := Vector3(3.8, 0.0, -31.4)
const ORDER_FACING := Vector3.BACK # Toward +Z, the road the army came down; away from the throne.
const QUIET_STEPS := Vector3(0.0, 0.0, -49.5)

static func groove_point(index: int) -> Vector3:
	assert(index >= 0 and index < GROOVES.size(), "Use one of the eight earned seal grooves.")
	return GROOVES[index]

static func ward_point(index: int) -> Vector3:
	assert(index >= 0 and index < WARDS.size(), "Choose one of the three possible positions.")
	return WARDS[index]
