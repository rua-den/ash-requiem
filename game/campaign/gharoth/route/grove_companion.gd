extends AshCompanionKagari
## A lost *cart* cancels its arrow, not Kagari's ordinary companion cooldown.
func bind_grove(arena: Node3D,at: Vector3) -> void:
	_arena = arena
	arena.add_child(self)
	global_position = at
	reset_physics_interpolation()

func forget_grove_arrow() -> void:
	for arrow: Dictionary in _arrows:
		if is_instance_valid(arrow.node): (arrow.node as Node).queue_free()
	_arrows.clear()
