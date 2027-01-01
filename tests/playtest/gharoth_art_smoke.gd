extends SmokeBase
## Cosmetic contracts only; release takes actual player-camera/normal-route verification separately.
const Grove:=preload("res://game/campaign/gharoth/art/grove_look.gd")
const Route:=preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Look:=preload("res://game/campaign/gharoth/art/gharoth_look.gd")
const ELITE:=preload("res://game/enemy/elite.tscn")
func _run()->void:
	var layout:=Node3D.new();root.add_child(layout)
	var loam:=StaticBody3D.new();loam.name="Loam";layout.add_child(loam)
	var road_mesh:=MeshInstance3D.new();road_mesh.mesh=BoxMesh.new();loam.add_child(road_mesh)
	var boundary:=StaticBody3D.new();boundary.name="Ravine1";layout.add_child(boundary)
	var collision:=CollisionShape3D.new();collision.shape=BoxShape3D.new();boundary.add_child(collision)
	var wall_mesh:=MeshInstance3D.new();wall_mesh.mesh=BoxMesh.new();boundary.add_child(wall_mesh)
	Grove.dress(layout);Grove.dress(layout)
	var landscape:=layout.get_node("PetrifiedGorge")
	_check(layout.get_child_count()==3 and landscape.find_children("*","CollisionObject3D",true,false).is_empty(),"one scenery, no decorative blockers")
	var shelf:=landscape.get_node("OuterGorge").find_child("Floor*",false,false) as MeshInstance3D
	_check(shelf!=null and shelf.mesh.get_surface_count()==1 and not wall_mesh.visible and not collision.disabled,
		"eroded shoulders replace wall render mesh and retain boundary collision")
	if shelf!=null:
		_check((shelf.material_override as ShaderMaterial).get_shader_parameter("shale_shelf"),
			"rock ledges use the shale treatment")
	var soil:=road_mesh.material_override as ShaderMaterial
	_check(soil.get_shader_parameter("first_cart")==Vector2(Route.FIRST_CART.x,Route.FIRST_CART.z)
		and soil.get_shader_parameter("food_cart")==Vector3(Route.CART_START.x,Route.CART_START.z,Route.CART_END.z),
		"cart ruts follow both route anchors")
	var body:=ELITE.instantiate() as AshElite;root.add_child(body);body.set_physics_process(false)
	var health:=body.receiver.health
	var state:=body.state
	Look.dress(body);Look.dress(body)
	var skin:=body.get_node("Body/GharothBody") as Node3D
	_check(skin!=null and skin.find_children("Fore*","Node3D",false,false).size()==2 and skin.find_children("Hind*","Node3D",false,false).size()==2,"four separate weight-bearing limbs, not a humanoid re-skin")
	_check(skin.find_children("SingleRadialMaw","Node3D",true,false).size()==1,"one circular mouth, not three false feeding targets")
	var keys:Array[StringName]=[&"wheel",&"flank",&"high"]
	for key:StringName in keys:
		Look.feeds(body,[key]);Look.flow(body,0.95)
		for id:StringName in keys:
			var rib:=skin.get_node("Rib_"+String(id)) as Node3D
			_check((rib.scale.x>1.30) if id==key else is_equal_approx(rib.scale.x,1.0),"swelling only from %s (inspected %s)" % [key,id])
	Look.feeds(body,[]);Look.flow(body,0.95)
	_check((skin.get_node("Rib_high") as Node3D).scale.is_equal_approx(Vector3.ONE),"no autonomous pulse once last root is disconnected")
	for open:bool in [true,false,true]:
		Look.set_exposed(body,open)
		_check(skin.get_node("SingleRadialMaw/OpenIris").visible==open and skin.get_node("SingleRadialMaw/ArmoredIris").visible!=open,"physical shutters agree with real exposure %s" % open)
	_check(state==body.state and is_equal_approx(health,body.receiver.health),"cosmetics leave combat and health untouched")
	# The hidden biped's clips show nothing, so the shell itself has to carry the windup.
	var figure:=body.get_node("Body") as Node3D
	var hurtbox:=body.get_node("Hurtbox") as Node3D
	var rest:=figure.transform
	var hurt:=hurtbox.global_transform
	for i:int in 12: body._look.gesture(&"sweep",&"windup",0.6,1.4)
	var drawn:=figure.transform
	_check(absf(angle_difference(rest.basis.get_euler().y,drawn.basis.get_euler().y))>0.6,"a held sweep twists the shell aside")
	for i:int in 12: body._look.gesture(&"sweep",&"active",0.05,1.4)
	_check(angle_difference(drawn.basis.get_euler().y,figure.transform.basis.get_euler().y)<-1.5,"the strike swings it through")
	_check(hurtbox.global_transform.is_equal_approx(hurt),"the gesture never moves the hurtbox")
	body._look.rest_pose()
	_check(figure.transform.is_equal_approx(rest),"rest pose returns the shell to standing")
	var plain:=ELITE.instantiate() as AshElite;root.add_child(plain);plain.set_physics_process(false)
	var standing:=(plain.get_node("Body") as Node3D).transform
	for i:int in 12: plain._look.gesture(&"sweep",&"windup",0.6,1.4)
	_check((plain.get_node("Body") as Node3D).transform.is_equal_approx(standing),"a visible figure keeps to its attack clip")
	_finish("GHAROTH_ART")
