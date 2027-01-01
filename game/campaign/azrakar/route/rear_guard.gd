extends AshCompanionKagari
## A defensive pose on the soldier's far side. It tracks real stage positions and
## never supplies Kane's guard edge, damage or rescue credit.
var screen:=Vector3.INF
var watch:=Vector3.ZERO
func bind_abyss(arena:Node3D,at:Vector3)->void:
	_arena=arena
	arena.add_child(self)
	global_position=at
	reset_physics_interpolation()
func cover(at:Vector3,toward:Vector3)->void:
	screen=at
	watch=toward
func _follow(motor:Node3D,delta:float)->void:
	if not screen.is_finite():
		super._follow(motor,delta)
	else:
		global_position=global_position.move_toward(screen,delta*6.8)
		_face_at(watch,delta)
		_set_pose(&"draw")

## No bow of her own while she covers the soldier.
func _scripted()->bool:
	return screen.is_finite()
