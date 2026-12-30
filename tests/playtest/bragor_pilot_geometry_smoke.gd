extends SmokeBase
## The existing room has one physical low stock divider; its local follow detours
## must go around either end, not through it or a press. Literal design fixtures.
const Floor := preload("res://game/campaign/bragor/route/foundry_floor.gd")
const Her := preload("res://game/campaign/bragor/route/forge_companion.gd")
const CLEAR := AABB(Vector3(-1.45,-0.55,-22.35),Vector3(2.9,2,5.3))
func _run() -> void:
	var layout := Floor.new()
	root.add_child(layout)
	layout.build()
	await _frames(2)
	var cradle := layout.get_node_or_null("PilotBilletCradle") as StaticBody3D
	_check(cradle != null, "one visible physical cradle separates the approaches")
	if cradle != null:
		var shapes := cradle.find_children("*","CollisionShape3D",false,false)
		var meshes := cradle.find_children("*","MeshInstance3D",false,false)
		_check(shapes.size()==1 and meshes.size()==1, "one matched visible hull and collider")
		if shapes.size()==1 and meshes.size()==1:
			var shape := shapes[0] as CollisionShape3D
			var mesh := meshes[0] as MeshInstance3D
			_check(shape.shape is BoxShape3D and mesh.mesh is BoxMesh, "both hulls actual box")
			_check(cradle.position.is_equal_approx(Vector3(0,0.42,-19.7)), "cradle at approved apron")
			_check((shape.shape as BoxShape3D).size.is_equal_approx(Vector3(1.8,.84,4.2)) and mesh.get_aabb().size.is_equal_approx(Vector3(1.8,.84,4.2)) and shape.position.is_equal_approx(mesh.position), "mesh and collision match in world")
	var space := layout.get_world_3d().direct_space_state
	var cross := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-2.8,.82,-19.7),Vector3(2.8,.82,-19.7),1))
	_check(not cross.is_empty() and cross.collider == cradle,"enemy-height ray sees solid fork")
	for x: float in [-2.8,2.8]:
		_check(space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,.82,-17), Vector3(x,.82,-23),1)).is_empty(),"both approach lanes unobstructed "+str(x))
	_check(Floor.CHECKPOINTS==[Vector3(0,0,0),Vector3(-2,0,-16),Vector3(0,0,-31)] and Floor.TRIGGERS==[-5.0,-19.0,-39.0] and layout.doors.size()==3,"unchanged CPs/triggers/grates")
	_check(Floor.SPAWNS==[[Vector3(-2,0,-9),Vector3(2,0,-11)],[Vector3(-2,0,-24),Vector3(2,0,-26)]] and Floor.STRIKE_ANVILS==[Vector3(0,0,-10),Vector3(0,0,-24),Vector3(3.6,0,-44.5)] and Floor.BOSS_HOME==Vector3(0,0,-46),"actor and hammer targets unchanged")
	for x: float in [-2.8,2.8]:
		var start := Vector3(x,0,-18.4)
		var goal := Vector3(x,0,-21.4)
		_check(Her.safe_leg(start,goal)==goal,"open same-side route unchanged "+str(x))
	for z: float in [-18.4,-20.9]:
		for x: float in [-2.8,2.8]:
			_detour(Vector3(x,0,z),Vector3(-x,0,z))
			_detour(Vector3(x,0,z),Vector3(-x,0,-39.4-z))
	_check(Her.safe_leg(Vector3(-4,0,-25),Vector3(-5.8,0,-31)).x > -2.1,"existing quench aisle detour survives")
	_check(Her.safe_leg(Vector3(0,0,-25),Vector3(0,0,-32))==Vector3(0,0,-32),"existing open aisle unchanged")
	layout.free()
	_finish("BRAGOR_PILOT_GEOMETRY")

func _detour(start:Vector3, goal:Vector3) -> void:
	var at := start
	var safe := true
	var moving := false
	var distance := 0.0
	for i: int in 260:
		var via := Her.safe_leg(at,goal)
		if CLEAR.intersects_segment(at+Vector3.UP*.5,via+Vector3.UP*.5)!=null:
			safe=false
		if at.distance_to(goal)<.26:
			break
		if at.distance_to(via)<(.25 if moving else 1.0):
			moving=false
			continue
		var next := at.move_toward(via,.09)
		distance+=at.distance_to(next)
		moving=true
		at=next
	_check(safe, "follow legs keep physical clearance "+str(start)+" -> "+str(goal))
	_check(at.distance_to(goal)<.26 and distance<18, "follower reaches other side with bounded progress "+str(start)+" -> "+str(goal)+" final="+str(at))
