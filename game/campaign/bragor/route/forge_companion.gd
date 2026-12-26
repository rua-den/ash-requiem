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
