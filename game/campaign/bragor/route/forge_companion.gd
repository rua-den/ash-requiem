extends AshCompanionKagari
## Pulls a hanging chain rather than moving Bragor. The inherited whip presentation follows
## the actual chain anchor; the boss owns whether a new opening is possible.
func bind_forge(arena: Node3D, at: Vector3) -> void:
	_arena = arena
	arena.add_child(self)
	global_position = at
	reset_physics_interpolation()

func tug_pinned_chain(anchor: Node3D) -> void:
	_thread_to = anchor
	_thread_left = THREAD_TICKS
	_face_at(anchor.global_position, 1.0)
	_set_pose(&"whip")
	Sound.play("swing_finish")

## A stand spot visible from Kane can be across a stamping press from Kagari.
## Walk to its aisle-side corner first; do not climb or clip through the press.
func _stand_spot(motor: Node3D, feet: Vector3) -> Vector3:
	return safe_leg(global_position,super._stand_spot(motor,feet))

static func safe_leg(from: Vector3, goal: Vector3) -> Vector3:
	return _cradle_leg(from,_bank_leg(from,goal))

static func _bank_leg(from: Vector3, goal: Vector3) -> Vector3:
	const Floor := preload("res://game/campaign/bragor/route/foundry_floor.gd")
	const CLEARANCE := 0.55
	for center: Vector3 in Floor.BANK_CENTERS:
		var near_x := center.x-signf(center.x)*(Floor.BANK_SIZE.x*0.5+CLEARANCE)
		var bank := AABB(center-Floor.BANK_SIZE*0.5,Floor.BANK_SIZE).grow(CLEARANCE)
		var a := Vector3(from.x,0.5,from.z)
		var b := Vector3(goal.x,0.5,goal.z)
		if bank.intersects_segment(a,b) == null:
			continue
		# Near the inner aisle, move along it until clear; otherwise head across
		# the near end first. An arbitrary diagonal across corners is not safe.
		var aisle := near_x - signf(center.x)*0.15
		if (from.x-near_x)*signf(center.x) > -0.05:
			return Vector3(aisle,from.y,from.z)
		return Vector3(aisle,goal.y,goal.z)
	return goal

## The centre stock requires a different detour from a side bank. Both ends
## remain open. Pick the shortest safe corner chain, returning only the next
## leg so the inherited follower can continually respond to Kane moving.
static func _cradle_leg(from: Vector3, goal: Vector3) -> Vector3:
	const Floor := preload("res://game/campaign/bragor/route/foundry_floor.gd")
	const CLEARANCE := 0.55
	const CORNER_PAD := 0.65
	var bounds := AABB(Floor.CRADLE_CENTER-Floor.CRADLE_SIZE*0.5,Floor.CRADLE_SIZE).grow(CLEARANCE)
	var a := Vector3(from.x,0.5,from.z)
	var b := Vector3(goal.x,0.5,goal.z)
	# A stand spot may be clear under its centre while too close to a side.
	# Project it away from the stock rather than camping at the hull.
	if bounds.has_point(a):
		return _outside_cradle(a,bounds,CORNER_PAD,from.y)
	if bounds.has_point(b):
		var outside := _outside_cradle(b,bounds,CORNER_PAD,goal.y)
		b = Vector3(outside.x,0.5,outside.z)
		goal = outside
	if bounds.intersects_segment(a,b) == null:
		return goal
	var corners: Array[Vector3] = [
		Vector3(bounds.position.x-CORNER_PAD,0.5,bounds.position.z-CORNER_PAD),
		Vector3(bounds.end.x+CORNER_PAD,0.5,bounds.position.z-CORNER_PAD),
		Vector3(bounds.position.x-CORNER_PAD,0.5,bounds.end.z+CORNER_PAD),
		Vector3(bounds.end.x+CORNER_PAD,0.5,bounds.end.z+CORNER_PAD)]
	var best := INF
	var next := a
	for first: Vector3 in corners:
		if bounds.intersects_segment(a,first) != null:
			continue
		var first_cost := a.distance_to(first)
		for last: Vector3 in corners:
			if bounds.intersects_segment(first,last) != null or bounds.intersects_segment(last,b) != null:
				continue
			var cost := first_cost + first.distance_to(last) + last.distance_to(b)
			if cost < best:
				best = cost
				next = first
	return Vector3(next.x,goal.y,next.z)

static func _outside_cradle(point: Vector3, bounds: AABB, pad: float, y: float) -> Vector3:
	var options: Array[Vector3] = [
		Vector3(bounds.position.x-pad,y,point.z),Vector3(bounds.end.x+pad,y,point.z),
		Vector3(point.x,y,bounds.position.z-pad),Vector3(point.x,y,bounds.end.z+pad)]
	var best := options[0]
	for candidate: Vector3 in options:
		if candidate.distance_squared_to(point) < best.distance_squared_to(point):
			best = candidate
	return best
