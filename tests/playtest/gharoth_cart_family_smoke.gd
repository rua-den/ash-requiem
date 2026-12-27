extends SmokeBase
const Family:=preload("res://game/campaign/gharoth/art/cart_family.gd")
func _run()->void:
	var wagon:=Node3D.new();root.add_child(wagon);var f:=Family.new();wagon.add_child(f);f.dress();f.dress()
	var adult:=f.get_node("Carter") as Node3D
	_check(f.find_children("ChippedHouseholdBowl","MeshInstance3D",true,false).size()==1 and f.bowl.mesh is ArrayMesh,"one real hollow dish; no duplicate in the child's hand")
	_check(f.find_children("*","CollisionObject3D",true,false).is_empty() and f.find_children("*","CollisionShape3D",true,false).is_empty(),"not combat actors, blockers or targets")
	for figure:Node3D in [adult,f.child]:
		var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
		var parts:=0
		for mi:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
			if String(mi.name).begins_with("Male_Peasant"):parts+=1
		_check(rig.get_bone_count()==65 and parts==4 and not rig.has_node("Body"),"native unarmed human rig with four peasant clothes; no fused guard model")
	_check(f.child.scale.y<adult.scale.y*0.8 and adult.position.is_equal_approx(Vector3(1.05,0,0.58)) and f.child.position.is_equal_approx(Vector3(-0.90,0,0.58)),"distinct child proportions; original two cart-local foot positions")
	f.present(true,false);wagon.position=Vector3(1.4,0,-32.0)
	for i in 3:await process_frame
	_check(f.bowl.position.distance_to(f.BED)<0.001,"the dish rides on the original moving cart while it is being pulled")
	f.present(false,true)
	for i in 40:
		f._process(1.0/60.0);await process_frame
	var goal:=f.child.to_global(f.CHILD_GRIP)
	_check(f._blend>0.99 and f.bowl.global_position.distance_to(goal)<0.20 and f.bowl.position.distance_to(f.BED)>0.39,"one dish leaves the bed and joins the child's posed hands only on the real rescue presentation")
	f.present(true,false)
	for i in 40:
		f._process(1.0/60.0);await process_frame
	_check(f.bowl.position.distance_to(f.BED)<0.001,"on a new pull the same bowl returns to its original place")
	_finish("GHAROTH_CART_FAMILY")
