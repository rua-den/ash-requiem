extends AshCompanionKagari
## In the memory she stands on the real shore, not inside the false reflection.
var _station := Vector3.INF
var _hand := Vector3.ZERO
func bind_lake(arena: Node3D, at: Vector3) -> void:
	_arena = arena
	arena.add_child(self)
	global_position = at
	reset_physics_interpolation()

func offer_hand(at: Vector3, grip: Vector3) -> void:
	_station = at
	_hand = grip
	global_position = at
	reset_physics_interpolation()
	_face_at(grip, 1.0)

func walk_again() -> void:
	_station = Vector3.INF

func _follow(motor: Node3D, delta: float) -> void:
	if _station.is_finite():
		global_position = _station
		_face_at(_hand, delta)
		_set_pose(&"whip")
	else:
		super._follow(motor,delta)

## Her short, visible recoil follows the real hand Kane has physically reached.
func catch_hand(motor: Node3D) -> void:
	_thread_to = motor
	_thread_left = THREAD_TICKS
	_face_at(motor.global_position,1.0)
	_set_pose(&"whip")

## No bow of her own while she is offering her hand.
func _scripted() -> bool:
	return _station.is_finite()
