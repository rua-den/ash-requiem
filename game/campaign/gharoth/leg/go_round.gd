extends RefCounted
## Walks the supply road's bodies round its cover. A campaign body heads straight for Kane and the ground step only
## slides it along what its chest ray hits, so one directly across the cart or the trunk stands against it for good (the
## assassin's short-probe steering does too). While cover lies between the two, this tops the body's own movement up to
## a walk toward the corner on the shortest way round. No randomness.

const Road := preload("res://game/campaign/gharoth/leg/supply_road.gd")
const SPEED := 2.4
## Cover this close to the straight line is in the way (a slid body stands 0.34 off a face).
const REACH := 0.2
## How far off the cover's faces the corners walked to stand.
const CLEARANCE := 0.8
const ARRIVED := 0.15
## RECOVERY counts: the elite lunges at Kane as soon as it may, cover or not, and would do nothing else.
const WALKING := [AshGrunt.State.APPROACH, AshGrunt.State.CIRCLE, AshGrunt.State.CLOSE, AshGrunt.State.RECOVERY]

var _last: Dictionary = {}  # body -> where it stood when this was last done with it

## One tick, for the leg's living bodies.
func step(bodies: Array, kane: Vector3, delta: float) -> void:
	var last := {}
	for body: AshGrunt in bodies:
		var backing_off: bool = body.has_method("is_retreating") and body.call("is_retreating")
		if body.state in WALKING and not backing_off and not body.receiver.is_feedback_held():
			_go_round(body, kane, delta)
		last[body] = body.global_position
	_last = last

func _go_round(body: AshGrunt, kane: Vector3, delta: float) -> void:
	var from := body.global_position
	for cover: Array in [Road.CART_COVER, Road.TRUNK_COVER]:
		var box := AABB(cover[0] - cover[1] * 0.5, cover[1])
		var here := Vector3(from.x, cover[0].y, from.z)
		var goal := Vector3(kane.x, cover[0].y, kane.z)
		if _clear(box, here, goal):
			continue
		var way := (_corner(box, here, goal) - here).normalized()
		var stride := SPEED * body._walk_scale() * (body.status.speed_scale() if body.status != null else 1.0) * delta
		# Only what the body's own movement did not already cover of the way.
		var walked: float = (from - (_last.get(body, from) as Vector3)).dot(way)
		AshEnemyMotion.move_clamped(body, way * clampf(stride - walked, 0.0, stride * 2.0), body.air.height, 0.0)
		return

static func _clear(box: AABB, from: Vector3, to: Vector3) -> bool:
	# A body jostled inside the margin still needs a way out: measure from the cover itself then.
	var grown := box.grow(REACH)
	return (box if grown.has_point(from) else grown).intersects_segment(from, to) == null

## The first corner of the shortest way round to `goal`, or `from` when there is none (Kane against the cover).
static func _corner(box: AABB, from: Vector3, goal: Vector3) -> Vector3:
	var grown := box.grow(CLEARANCE)
	var corners: Array[Vector3] = []
	for x: float in [grown.position.x, grown.end.x]:
		for z: float in [grown.position.z, grown.end.z]:
			corners.append(Vector3(x, from.y, z))
	var best := from
	var shortest := INF
	for corner: Vector3 in corners:
		if from.distance_to(corner) < ARRIVED or not _clear(box, from, corner):
			continue
		var rest := corner.distance_to(goal) if _clear(box, corner, goal) else INF
		if rest == INF:
			for next: Vector3 in corners:
				if next != corner and _clear(box, corner, next) and _clear(box, next, goal):
					rest = minf(rest, corner.distance_to(next) + next.distance_to(goal))
		if from.distance_to(corner) + rest < shortest:
			shortest = from.distance_to(corner) + rest
			best = corner
	return best
