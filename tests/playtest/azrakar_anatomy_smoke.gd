extends SmokeBase
## Visual source/placement contract; actual save/HP/guard journeys are covered
## independently by azrakar_rules_smoke and azrakar_first_cover_smoke.
const Pairs:=preload("res://game/campaign/azrakar/boss/pairs.gd")
const Plan:=preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Floor := preload("res://game/campaign/azrakar/route/abyss_floor.gd")
func _run()->void:
	var field:=Pairs.new()
	root.add_child(field)
	field.build(null,14)
	_check(field.hands.size()==6 and field.links.size()==12,"exact six physical palms and twelve preexisting arm segments")
	var first:MeshInstance3D=field.hands[0].model.get_node("CarvedAnatomicalPalm")
	var opposite:MeshInstance3D=field.hands[1].model.get_node("CarvedAnatomicalPalm")
	var a:=first.mesh.get_aabb()
	var b:=opposite.mesh.get_aabb()
	_check(first.mesh is ArrayMesh and opposite.mesh is ArrayMesh and a.position.x< -0.75 and b.end.x>0.75 and a.position.z>=-1.12 and b.position.z>=-1.12,"mirrored thumbs stay on the real left/right hand; four fingers end within actual normalized tip")
	var all_art:=true
	var unique_materials:Dictionary={}
	for hand in field.hands:
		var shown:=hand.model.get_node("CarvedAnatomicalPalm") as MeshInstance3D
		var material:ShaderMaterial=shown.material_override
		var array:Array=shown.mesh.surface_get_arrays(0)
		all_art=all_art and hand.model.get_child_count()==1 and (array[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()>1200 and hand.model.get_meta(&"azrakar_palm_stone")==[material]
		unique_materials[material.get_instance_id()]=true
	_check(all_art and unique_materials.size()==6,"one sculpted surface per real palm; six independent real guard-cutaway materials")
	var linked:=true
	for segment:MeshInstance3D in field.links:
		var bounds:=segment.mesh.get_aabb()
		linked=linked and segment.mesh is ArrayMesh and bounds.position.z<=-0.49 and bounds.end.z>=0.49
	_check(linked,"carved arms span original normalized +/-0.5 endpoints without new moving links")
	field.zone(Pairs.Kind.MERCY,Plan.SURRENDER_ORIGIN)
	for sign_x:int in [-1,1]:
		field.mercy_aim(sign_x)
		var i:=4 if sign_x<0 else 5
		var active=field.hands[i]
		var expected_heel:=Plan.impact_point(sign_x)
		var expected_tip:=Plan.soldier_point(sign_x)
		var mid:Vector3=expected_heel.lerp(expected_tip,0.50)
		_check(active.heel==expected_heel and active.tip==expected_tip and active.width==1.18 and active.contains(mid) and not active.contains(mid+Vector3(0,0,5.0)) and active.shadow.visible and active.shadow.position==expected_heel,"mercy footprint, real heel, fingertip, scripted rescue shadow remain unchanged for side %d"%sign_x)
		_check(active.shadow.has_node("PairedHandShadow") and field.hands[9 - i].shadow.visible == false,
			"only the selected shadow is visible during mercy")
		var bounds: AABB = active.border.mesh.get_aabb()
		_check(is_equal_approx(bounds.size.x, 2.0 * active.width)
			and is_equal_approx(bounds.size.z, expected_heel.distance_to(expected_tip) + 2.0 * active.width),
			"subtle outline encloses the same heel and tip caps as the live contact test")
		field.mercy_height(sign_x,0.52)
		_check(active.model.position==expected_heel+Vector3.UP*0.52 and not active.model.has_node("CollisionShape3D"),"same real descent height, visual mesh owns no new colliders")
	var floor := Floor.new()
	root.add_child(floor)
	floor.build()
	var shields := floor.slab_faces.find_children("SplitVeyrShield*", "MeshInstance3D", false, false)
	_check(shields.size() == 4 and floor.slab_faces.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"the memory reveals four relief shields without placing any gameplay blockers")
	for shield: MeshInstance3D in shields:
		var vertices: PackedVector3Array = shield.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var split_clear := true
		for vertex: Vector3 in vertices:
			var point := Vector2(vertex.x, vertex.y)
			if point.length() > 0.32 and point.angle() > deg_to_rad(32) and point.angle() < deg_to_rad(50):
				split_clear = false
		_check(split_clear, "each round shield has the Veyr fracture through cloth and brass")
	_finish("azrakar_anatomy_smoke")
