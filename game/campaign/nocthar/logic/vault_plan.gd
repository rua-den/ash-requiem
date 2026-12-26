extends RefCounted
## Walkable floor anchors (metres) for the lamp hall, column gallery and courier station.
## This plan places feet, not truth: only the encounter decides which body is real.

const LAMP_HALL := Vector3(0.0, 0.0, -6.0)
const COLUMNS := Vector3(0.0, 0.0, -19.0)
const BALCONY := Vector3(5.2, 0.0, -22.0)
const LAST_LIFT := Vector3(0.0, 0.0, -31.0)
const STATION_CENTER := Vector3(0.0, 0.0, -41.0)
const CASE_POINT := Vector3(-1.5, 0.0, -49.0)

## Separate approach lanes: even adjacent heels are over 3.5 m apart. Slots are 0, 1, 2.
const HEELS: Array[Vector3] = [
	Vector3(-3.4, 0.0, -42.0),
	Vector3(0.0, 0.0, -43.2),
	Vector3(3.4, 0.0, -42.0),
]

static func heel_point(slot: int) -> Vector3:
	assert(slot >= 0 and slot < HEELS.size(), "The courier station has three heel positions.")
	return HEELS[slot]
