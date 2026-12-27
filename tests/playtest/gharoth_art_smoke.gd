extends SmokeBase
## Cosmetic contracts only; release takes actual player-camera/normal-route verification separately.
const Grove:=preload("res://game/campaign/gharoth/art/grove_look.gd")
const Look:=preload("res://game/campaign/gharoth/art/gharoth_look.gd")
const ELITE:=preload("res://game/enemy/elite.tscn")
func _run()->void:
	var layout:=Node3D.new();root.add_child(layout)
	Grove.dress(layout);Grove.dress(layout)
	var landscape:=layout.get_node("PetrifiedGorge")
	_check(layout.get_child_count()==1 and landscape.find_children("*","CollisionObject3D",true,false).is_empty(),"one scenery, no decorative blockers")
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
	_finish("GHAROTH_ART")
