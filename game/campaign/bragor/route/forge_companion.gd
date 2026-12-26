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
