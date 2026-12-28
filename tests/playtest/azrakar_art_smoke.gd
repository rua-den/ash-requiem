extends SmokeBase
## These are art contracts, not a substitute for the native six-palm fall / refuse-to-save / physical cover journey.
const Venue:=preload("res://game/campaign/azrakar/art/abyss_look.gd")
const Statue:=preload("res://game/campaign/azrakar/art/azrakar_look.gd")
const ELITE:=preload("res://game/enemy/elite.tscn")
func _run()->void:
	var layout:=Node3D.new();root.add_child(layout);Venue.dress(layout);Venue.dress(layout)
	var stage:=layout.get_node("TheFirstAbyss")
	var dust:=stage.get_node("AshRising") as CPUParticles3D
	_check(dust!=null and dust.direction.y>0.9 and dust.initial_velocity_min>0 and dust.gravity.y>0,"dust rises against gravity")
	_check(stage.find_children("*","CollisionObject3D",true,false).is_empty(),"dressing cannot award a collision")
	var geology:=stage.get_node("ChasmStrata")
	var basin:=stage.get_node("LowMistBasin") as MeshInstance3D
	_check(geology.get_child_count()>2 and basin.position.y < -10.0,"dressed cliff and mist extend below the actual road")
	_check(stage.find_children("Palm*","Node3D",true,false).is_empty(),"no counterfeit palm in the chasm")
	var body:=ELITE.instantiate() as AshElite;root.add_child(body);body.set_physics_process(false);body.position=Vector3(0,0,-47);body.rotation.y=PI
	var hp:=body.receiver.health
	Statue.dress(body);Statue.dress(body)
	var stone:=body.get_node("Body/FirstStone") as Node3D
	_check(stone.find_children("Socket*","Node3D",true,false).size()==6 and stone.find_children("Palm*","Node3D",true,false).is_empty(),"exactly six moving-arm sockets and zero duplicate palms")
	for pair:int in 3:
		var a:=Statue.arm_origin(body,pair,-1);var b:=Statue.arm_origin(body,pair,1)
		_check(a.x < -0.9 and b.x>0.9 and is_equal_approx(a.y,b.y),"west/east sockets %s in world space" % pair)
	var grip:=Node3D.new();root.add_child(grip);grip.position=Vector3(-2.5,2.8,-43.9);grip.scale=Vector3(1.45,2.0,3.7)
	Statue.bind_stave(body,grip)
	var stave:=stone.get_node("KeeperStave") as Node3D
	_check(stave.visible and stave.global_basis.get_scale().is_equal_approx(Vector3.ONE) and stave.global_position.distance_to(grip.global_position)<0.6,"one rigid stave follows the real stretched hand")
	Statue.set_yielded(body,true)
	Statue.set_yielded(body,true)
	await create_timer(0.38).timeout
	_check(stave.visible and absf(stave.position.y-0.18)<0.015 and absf(stave.rotation.z)>1.49 and hp==body.receiver.health,"actual yielding leaves the long stave flat, not a new receiver or a seal")
	_finish("AZRAKAR_ART")
