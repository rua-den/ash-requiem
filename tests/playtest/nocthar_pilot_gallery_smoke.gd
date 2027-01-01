extends SmokeBase
## Literal physical pier contract + isolated native CP1 gallery fixture.
## Never changes the real-slot/read/cycle state, forms, damage, or motor positions.
## The earned VI predecessor and rendered gameplay acceptance are separate QA gates.
const Floor := preload("res://game/campaign/nocthar/route/vault_floor.gd")
const Plan := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const Route := preload("res://game/campaign/nocthar/route/vault_route.gd")
const Run := preload("res://game/campaign/nocthar/logic/run.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const MAP := preload("res://game/campaign/nocthar/route/vault.tscn")
const OLD := Vector3(-5.8,1.4,-18)
const MOVED := Vector3(-.8,1.4,-18)
var arena: Node3D
var route: Route
var bot: Bot
var hero_overlap := false
var companion_overlap := false
var tick := 0
var old_path: String

func _run() -> void:
	await _geometry()
	IsolatedUserConfig.begin("nocthar_pilot")
	InputSettings.reset_to_defaults()
	_check(WeaponRegistry.save_loadout([&"katana"]),"isolated one-slot Vesper fixture")
	old_path=NoctharChapter.save_path
	await _west_observe()
	await _direct(15,1.0)
	await _direct(16,-1.0)
	NoctharChapter.save_path=old_path
	IsolatedUserConfig.end()
	_finish("NOCTHAR_PILOT_GALLERY")

func _geometry() -> void:
	var floor := Floor.new()
	root.add_child(floor)
	floor.build()
	await _frames(3)
	var places: Array[Vector3] = []
	var matching := true
	var moved: StaticBody3D
	for body: Node in floor.get_children():
		if not body is StaticBody3D or not String(body.name).begins_with("Pier"): continue
		var pier := body as StaticBody3D
		places.append(pier.position)
		var shapes := pier.find_children("*","CollisionShape3D",false,false)
		var meshes := pier.find_children("*","MeshInstance3D",false,false)
		if shapes.size()!=1 or meshes.size()!=1:
			matching=false
			continue
		var shape := shapes[0] as CollisionShape3D
		var mesh := meshes[0] as MeshInstance3D
		matching=matching and shape.shape is BoxShape3D and mesh.mesh is BoxMesh and (shape.shape as BoxShape3D).size.is_equal_approx(Vector3(.7,2.8,.85)) and mesh.get_aabb().size.is_equal_approx(Vector3(.7,2.8,.85)) and shape.position.is_equal_approx(mesh.position)
		if pier.position.is_equal_approx(MOVED): moved=pier
	var expected: Array[Vector3] = [MOVED]
	for x: float in [-5.8,5.8]:
		for z: float in [-11.8,-18,-25.5,-34,-46.8]:
			if x == -5.8 and z == -18: continue
			expected.append(Vector3(x,1.4,z))
	_check(places.size()==10 and matching,"exact ten existing pier hulls and matching source boxes")
	var count_matches := true
	for pos: Vector3 in expected:
		var seen:=0
		for actual: Vector3 in places:
			if actual.is_equal_approx(pos): seen+=1
		count_matches=count_matches and seen==1
	_check(count_matches and moved!=null and not places.has(OLD),"only one west gallery pier moved, other nine unchanged")
	_check(floor.gates.size()==2 and floor.gates[0].position.is_equal_approx(Vector3(0,0,-12.1)) and floor.gates[1].position.is_equal_approx(Vector3(0,0,-28)) and floor.gates[0].collision_layer==1 and floor.gates[1].collision_layer==1,"same two solid original grates")
	_check(Floor.CP==[Vector3.ZERO,Vector3(0,0,-12.8),Vector3(0,0,-31),Vector3(-1.5,0,-46.4),Vector3(-1.5,0,-49)] and Plan.HEELS==[Vector3(-3.4,0,-42),Vector3(0,0,-43.2),Vector3(3.4,0,-42)],"same five checkpoints and three station heel anchors")
	# The live visible masonry batch follows the solid transform, rather than
	# leaving a hidden source box and a phantom column at its historic location.
	var dressed_old:=0
	var dressed_new:=0
	for node: Node in floor.get_node("VaultOfAsh").get_children():
		if not node is MeshInstance3D or not String(node.name).begins_with("Stone"): continue
		var mesh:=node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var verts:PackedVector3Array=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for local:Vector3 in verts:
				var at:Vector3=mesh.to_global(local)
				if at.y<.3 or at.y>2.81 or absf(at.z+18)>.43: continue
				if absf(at.x+5.8)<.36: dressed_old+=1
				if absf(at.x+.8)<.36: dressed_new+=1
	_check(dressed_old==0 and dressed_new>0,"actual visible masonry batch moved with the physical pier")
	print("NOCTHAR_DRESS old vertices=",dressed_old," relocated vertices=",dressed_new)
	var world:=floor.get_world_3d().direct_space_state
	var eye:=Vector3(0,1.451,-16.5)
	var west:=Vector3(-2,.16,-20.6)
	var east:=Vector3(2,.16,-20.6)
	var blocker:=world.intersect_ray(PhysicsRayQueryParameters3D.create(eye,west,1))
	_check(not blocker.is_empty() and blocker.get("collider")==moved,"center eye to west heel blocked by actual relocated body")
	_check(world.intersect_ray(PhysicsRayQueryParameters3D.create(eye,east,1)).is_empty(),"center eye to east heel clear")
	_check(world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-3.4,1.451,-16.8),west,1)).is_empty(),"alternative west viewpoint clear")
	_check(world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-5.8,1.451,-16.9),Vector3(-5.8,1.451,-19.1),1)).is_empty(),"old west pier passage is physically free")
	print("NOCTHAR_PIER positions=",places," blocker=",blocker.get("position",Vector3.INF)," old free=",world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-5.8,1.451,-16.9),Vector3(-5.8,1.451,-19.1),1)).is_empty())
	floor.queue_free()
	await _frames(3)

func _west_observe() -> void:
	await _open(14)
	await _walk(Vector3(0,0,-16.5),.16,140)
	_check(route.watch.active and route.watch.count==2 and route.watch.cycle==0 and route.watch.real_slot==0 and route.watch.read_cycle==-1,"same z trigger, west true seed, two lit forms")
	_check(route.watch.forms[0].global_position.is_equal_approx(Vector3(-2,0,-20.6)) and route.watch.forms[1].global_position.is_equal_approx(Vector3(2,0,-20.6)),"unchanged gallery heel positions")
	var cycle:int=route.watch.cycle
	var point:Vector3=arena.player.motor.global_position
	var center_ray:=_live_ray()
	await _interact()
	_check(not center_ray.is_empty() and route.watch.cycle==cycle and route.watch.read_cycle==-1,"fresh mapped G at actual center is refused by pillar")
	await _walk(Vector3(-3.4,0,-16.8),.18,110)
	var side_ray:=_live_ray()
	await _interact()
	_check(side_ray.is_empty() and route.watch.cycle==cycle and route.watch.read_cycle==cycle and route.watch.real_slot==0,"actual west alternate viewpoint reads same current true heel")
	print("NOCTHAR_WEST_READ seed14 center=",point," blocker=",center_ray.get("position",Vector3.INF)," side=",arena.player.motor.global_position," cycle=",cycle," read=",route.watch.read_cycle)
	_check(route.run.rooms==1 and route.layout.gates[1].collision_layer==1 and route.watch.pool.health==181.25 and arena.kills==0,"observing still grants no clear/kill/HP")
	await _close()

func _direct(seed:int,side:float) -> void:
	# In a cold CP1 instantiation the existing Nocthar route spawns Kagari
	# at the player's .91m motor centre; her normal floor follower only
	# permits .6m drop, so she remains there until the normal 13m leash.
	# Use the authentic CP0 lamp approach to measure ordinary gallery
	# travel after the inherited return has grounded her. No test teleport.
	await _open(seed,true)
	await _walk(Plan.LAMP_HALL,.54,150)
	await _interact() # mandatory Lamp only; no Gallery G or companion U.
	_check(route.run.rooms==1 and route.layout.gates[0].collision_layer==0,"actual input traverses original lamp to gallery")
	await _walk(Vector3(0,0,-16.5),.18,220)
	_check(route.watch.active and route.watch.count==2 and route.watch.real_slot==(0 if side<0 else 1),"same actual two-form trigger and true slot seed "+str(seed))
	var start_ray:=_live_ray()
	if side>0:
		_check(start_ray.is_empty(),"real east heel visible at center")
	# Cross a near corner then move to the original old pier footprint on west.
	await _walk(Vector3(side*3.4,0,-16.8),.2,140)
	if side<0:
		await _walk(Vector3(-5.8,0,-16.8),.25,120)
		await _walk(Vector3(-5.8,0,-18.0),.22,120)
		_check(arena.player.motor.global_position.distance_to(Vector3(-5.8,.901,-18))<.35,"actual motor crosses old pier footprint")
	await _walk(Vector3(side*3.4,0,-19.2),.25,150)
	for i:int in 80:
		await physics_frame
		_sample()
	var gap:float=route.companion.global_position.distance_to(arena.player.motor.global_position)
	print("NOCTHAR_FLANK seed=",seed," hero=",arena.player.motor.global_position," Kagari=",route.companion.global_position," gap=",gap," cycle=",route.watch.cycle," overlaps=",hero_overlap,"/",companion_overlap)
	_check(arena.player.motor.global_position.z<-18.75 and arena.player.motor.global_position.x*side>2.85 and gap<4.25,"ordinary motor and Kagari reach selected gallery flank "+str(side))
	_check(not hero_overlap and not companion_overlap,"no observed physical pier center penetration "+str(side))
	# No optional G/U here. Fixed input chooses currently real body by actual state;
	# this is an engineering fixture, not a human recognition claim.
	var hit0:int=route.watch.correct
	for i:int in 650:
		if route.run.rooms==2 or arena.player.is_dead(): break
		if route.watch.darkened:
			bot.release()
		else:
			var target:Vector3=route.watch.forms[route.watch.real_slot].global_position
			var off:Vector3=target-arena.player.motor.global_position
			off.y=0
			# Face/approach with movement only, then normal attack input.
			bot.steer(off if off.length()>1.3 or arena.player.motor.facing.dot(off.normalized())<.7 else Vector3.ZERO)
			if off.length()<2.15 and i%14==0:
				_tap(KEY_J if i%28==0 else KEY_K)
		await physics_frame
		_sample()
	bot.release()
	print("NOCTHAR_DIRECT seed=",seed," side=",side," gap=",gap," cycle=",route.watch.cycle," correct=",route.watch.correct," wrong=",route.watch.mistaken," read_cycle=",route.watch.read_cycle," hp=",route.watch.pool.health," rooms=",route.run.rooms)
	_check(route.run.rooms==2 and route.watch.correct==hit0+1 and route.watch.read_cycle==-1 and route.watch.pool.health==181.25 and arena.kills==0 and not route.run.seal and not route.run.balcony,"normal Vesper contact clears gallery without optional G/U, damage or reward")
	_check(route.layout.gates[1].collision_layer==0 and route.run.local_checkpoint()=="M9_LIFT","original lift releases only after actual contact")
	await _close()

func _open(seed:int, fresh:=false) -> void:
	var path: String="user://nocthar-gallery-pilot-%d-%d.cfg" % [Time.get_ticks_usec(),seed]
	NoctharChapter.save_path=path
	var fixture:=Run.new(path)
	_check(fixture.start_new(),"isolated authored chapter fixture")
	_check(Leg.complete(fixture),"the lamp street is behind this fixture")
	if not fresh:
		_check(fixture.read_lamp(),"explicit isolated lamp-complete CP1 fixture")
	NoctharChapter.run=fixture
	PlaytestSession.fixed_seed=seed
	PlaytestSession.mode=PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen=true
	CampaignBook.chapter=NoctharChapter.ID
	arena=MAP.instantiate()
	root.add_child(arena)
	current_scene=arena
	await _frames(12)
	route=arena._campaign_route as Route
	input_target=arena.player
	bot=Bot.new(arena,_key)
	hero_overlap=false
	companion_overlap=false
	if fresh:
		_check(route.run.rooms==0 and route.run.local_checkpoint()=="M9_LAMP" and route.layout.gates[0].collision_layer==1 and route.layout.gates[1].collision_layer==1,"real map starts original Lamp checkpoint and closed gates")
	else:
		_check(route.run.rooms==1 and route.run.local_checkpoint()=="M9_COLUMNS" and route.layout.gates[0].collision_layer==0 and route.layout.gates[1].collision_layer==1,"real map starts original CP1 and gate state")
	_check(arena.player.active_weapon().id==&"katana" and arena.player._slot_count()==1,"actual Vesper-only first-clear slot")

func _live_ray() -> Dictionary:
	var eye:Vector3=arena.player.motor.global_position+Vector3.UP*.55
	var sole:Vector3=route.watch.forms[route.watch.real_slot].global_position+Vector3.UP*.16
	return arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,sole,1))

func _walk(target:Vector3,reach:float,budget:int) -> void:
	for i:int in budget:
		tick+=1
		var off:Vector3=target-arena.player.motor.global_position
		off.y=0
		if off.length()<=reach or arena.player.is_dead(): break
		bot.steer(off)
		await physics_frame
		_sample()
	bot.release()
	await _frames(2)

func _sample() -> void:
	var foot:Vector3=arena.player.motor.global_position-Vector3.UP*AshPlayerAerial.STAND_HEIGHT
	hero_overlap=hero_overlap or _inside(foot)
	companion_overlap=companion_overlap or _inside(route.companion.global_position)

func _inside(p:Vector3) -> bool:
	return absf(p.x+.8)<.32 and absf(p.z+18)<.39 and p.y<2.8

func _interact() -> void:
	var event := InputEventKey.new()
	event.physical_keycode=InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	event.keycode=event.physical_keycode
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)
	event=event.duplicate()
	event.pressed=false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)

func _close() -> void:
	bot.release()
	arena.queue_free()
	await _frames(4)
	NoctharChapter.reset()
