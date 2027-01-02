extends RefCounted
## Morthis’s locked attack regions, clipped to the arena floor.

var _lane_endpoints := PackedVector3Array() # Consecutive start/end pairs in world space.
var _half := 0.0
var _ring_at := Vector3.ZERO
var _ring := 0.0

func clear() -> void:
	_lane_endpoints.clear()
	_ring = 0.0

func lock_lanes(origin: Vector3, aim: Vector3, spacing: float, half: float, longest: float, floor_area: Rect2,
		rim := PackedVector2Array()) -> void:
	clear()
	_half = half
	var side := aim.cross(Vector3.UP).normalized()
	for offset in [-spacing, 0.0, spacing]:
		var from: Vector3 = origin + side * offset
		var length := minf(longest, _to_edge(from, aim, floor_area))
		if not rim.is_empty():
			# Clip both sides of the lane to the physical cliff.
			length = minf(_inside_length(from + side * half, aim, longest, rim),
				_inside_length(from - side * half, aim, longest, rim))
			if length < 0.01:
				continue
		_lane_endpoints.append(from)
		_lane_endpoints.append(from + aim * length)

## A snapshot of the same clipped segments used for contact. A released strand can outlast the tell.
func lane_endpoints() -> PackedVector3Array:
	return _lane_endpoints.duplicate()

## How far a lane runs before it leaves the floor.
func _to_edge(from: Vector3, aim: Vector3, area: Rect2) -> float:
	var out := INF
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var flat := 0 if axis == Vector3.AXIS_X else 1
		if absf(aim[axis]) > 0.001:
			out = minf(out, ((area.end[flat] if aim[axis] > 0.0 else area.position[flat]) - from[axis]) / aim[axis])
	return maxf(out, 0.5)

func _inside_length(from: Vector3, aim: Vector3, distance_m: float, rim: PackedVector2Array) -> float:
	var a := Vector2(from.x, from.z)
	if not Geometry2D.is_point_in_polygon(a, rim):
		return 0.0
	var b := a + Vector2(aim.x, aim.z) * distance_m
	var length := distance_m
	for i: int in rim.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(a, b, rim[i], rim[(i + 1) % rim.size()])
		if hit != null:
			length = minf(length, a.distance_to(hit))
	return length

func lock_ring(center: Vector3, radius: float) -> void:
	clear()
	_ring = radius
	_ring_at = center

func contains(point: Vector3) -> bool:
	if _ring > 0.0:
		return Vector2(point.x - _ring_at.x, point.z - _ring_at.z).length() <= _ring
	var foot := AshGardenShape.flat(point)
	for i in range(0, _lane_endpoints.size(), 2):
		var from := AshGardenShape.flat(_lane_endpoints[i])
		var to := AshGardenShape.flat(_lane_endpoints[i + 1])
		if AshGardenShape.distance_to_segment(foot, from, to) <= _half:
			return true
	return false
