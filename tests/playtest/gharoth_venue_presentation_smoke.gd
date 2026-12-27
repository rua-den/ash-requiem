extends SmokeBase
const Grove:=preload("res://game/campaign/gharoth/art/grove_look.gd")
const Guard:=preload("res://game/campaign/gharoth/art/ration_guard.tscn")
const Stock:=preload("res://game/enemy/grunt.tscn")
const Floor:=preload("res://game/campaign/gharoth/route/grove_floor.gd")
const Donor:=preload("res://game/enemy/models/baked/guard.scn")
func _run()->void:
	var layout:=Node3D.new();root.add_child(layout)
	Grove.dress(layout);Grove.dress(layout)
	var bank:=layout.get_node("PetrifiedGorge/OuterGorge")
	var pieces:=bank.find_children("*","MeshInstance3D",true,false)
	_check(not pieces.is_empty() and pieces.size()<20 and bank.find_children("*","CollisionObject3D",true,false).is_empty(),"merged banks have no additional world obstruction")
	var touches_road:=false
	for piece:MeshInstance3D in pieces:
		for surface in piece.mesh.get_surface_count():
			var vertices:PackedVector3Array=piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex:Vector3 in vertices:
				var at:=piece.to_global(vertex)
				if at.z> -56.10 and at.z<5.1 and absf(at.x)<8.0: touches_road=true
	_check(not touches_road,"all independent ravine geometry outside the actual traversal road/tells")
	var a:=Guard.instantiate() as AshGrunt
	var original:=Stock.instantiate() as AshGrunt
	# Exercise both presentation setups on the same ordinary inherited actor graph.
	root.add_child(a);a.set_physics_process(false)
	root.add_child(original);original.set_physics_process(false)
	_check(a.get_script()==original.get_script() and a.tuning==original.tuning,"inherits exact grunt AI/tuning without subclass or stat overrides")
	_check(a.receiver.team_id==original.receiver.team_id and a.receiver.max_health==original.receiver.max_health
		and is_equal_approx(a.receiver.health,original.receiver.health),"same receiver and native ordinary guard HP")
	var aa:=a.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
	var bb:=original.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
	_check(a.hurtbox.position==original.hurtbox.position and a.hurtbox.collision_layer==original.hurtbox.collision_layer
		and a.hurtbox.collision_mask==original.hurtbox.collision_mask and aa.shape==bb.shape,"same hurtbox, collision layer and shape")
	_check(a.model.model==Donor and a.model.looks==null and a.model.main_hand==null and a.model.off_hand==null and a.model.skeleton.get_bone_count()==65,"native soldier with original baked blade, not duplicate hand-mount")
	_check(a.model.animation_player.has_animation(&"Idle") and a.model.animation_player.has_animation(&"Sword_Attack"),"source motion rig has its real idle and attack")
	_check(a.attacks_started==original.attacks_started and a.tuning.windup_seconds==original.tuning.windup_seconds and a.state==original.state,"presentation instantiation does not initiate attack")
	var bare:=Donor.instantiate() as Node3D
	var donor_pieces:=bare.find_children("*","MeshInstance3D",true,false)
	var topology_same:=true
	var dyed:=0
	for source:MeshInstance3D in donor_pieces:
		var current:=a.model.skeleton.find_child(String(source.name),true,false) as MeshInstance3D
		if current==null or current.mesh.get_surface_count()!=source.mesh.get_surface_count():
			topology_same=false
			continue
		for i in source.mesh.get_surface_count():
			var src:=source.mesh.surface_get_arrays(i)
			var now:=current.mesh.surface_get_arrays(i)
			for key in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
				topology_same=topology_same and src[key]==now[key]
			if src[Mesh.ARRAY_COLOR]!=now[Mesh.ARRAY_COLOR]:dyed+=1
	bare.free()
	_check(topology_same and dyed>0,"actual baked silhouette/skin influences and triangles identical; selective color really applied")
	var course:=Floor.new();root.add_child(course);course.build()
	var stable:=true
	var true_wood:=true
	for id:StringName in course.roots:
		var row:Array=course.tracks[id]
		var track:=row[0] as MeshInstance3D
		var start:Vector3=row[1];var end:Vector3=row[2]
		var branch:=course.roots_mat[id] as MeshInstance3D
		var bead:=course.pulses[id] as MeshInstance3D
		true_wood=true_wood and track.mesh is ArrayMesh and branch.mesh is ArrayMesh and bead.mesh is ArrayMesh
		var body_mat:=track.material_override as StandardMaterial3D
		var pulse_mat:=bead.material_override as StandardMaterial3D
		true_wood=true_wood and not body_mat.emission_enabled and pulse_mat.emission_enabled and pulse_mat.albedo_color.get_luminance()>body_mat.albedo_color.get_luminance()*1.5

		stable=stable and track.position.is_equal_approx((start+end)*0.5) and is_equal_approx(track.basis.z.length(),start.distance_to(end))
		course.active(id,true)
		course.tick(0.21)
		stable=stable and bead.position.is_equal_approx(start.lerp(end,course.flow_phase()))
		course.active(id,false)
		stable=stable and not track.visible and not bead.visible and not course.roots[id].visible
	_check(true_wood and stable,"same actual track endpoints, transform, pulse travel and visibility after cosmetic mesh replacement")

	_finish("GHAROTH_VENUE_PRESENTATION")
