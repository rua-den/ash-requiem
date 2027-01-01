extends AshCompanionKagari
var station:=Vector3.INF
var point:=Vector3.ZERO
func bind_throne(arena:Node3D,at:Vector3)->void:
	_arena=arena
	arena.add_child(self)
	global_position=at
	reset_physics_interpolation()
func offer_ward(at:Vector3,focus:Vector3)->void:
	station=at
	point=focus
func release_ward()->void: station=Vector3.INF
func _follow(motor:Node3D,delta:float)->void:
	if not station.is_finite(): super._follow(motor,delta)
	else:
		global_position=global_position.move_toward(station,delta*7.0)
		_face_at(point,delta)
		_set_pose(&"whip")

## No bow of her own while she holds the ward.
func _scripted() -> bool:
	return station.is_finite()
