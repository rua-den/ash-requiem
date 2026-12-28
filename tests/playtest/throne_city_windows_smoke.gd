extends SmokeBase
## Checks the original, visible city rack, not a second proxy at a test-marked point.
## Separate native F5 screenshots prove screen-space reading in particular real player histories.
const Floor:=preload("res://game/campaign/throne/route/city_floor.gd")
const Plan:=preload("res://game/campaign/throne/logic/throne_plan.gd")
func _run()->void:
	var room:=Floor.new();root.add_child(room);room.build()
	var real:Node3D=room.city
	var bars:Array=[]
	for child:MeshInstance3D in real.get_children():
		var mat:=child.material_override as StandardMaterial3D
		_check(mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and mat.depth_draw_mode==BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY,"window/backing actually writes opaque depth")
		if mat.emission_enabled:bars.append(child.get_instance_id())
	_check(bars.size()==10 and real.get_child_count()==20 and room.get_node("SameLitWindows")==real,"single exact original rack/ten lamps, no extra light nodes")
	_check(real.position.is_equal_approx(Plan.CITY_LANDMARK) and real.position.y>2.1 and real.basis.z.normalized().dot(Vector3(1,0,1).normalized())>0.90,"same elevated city faces the gallery viewer")
	for p:Vector3 in Plan.WARDS:
		_check(Vector2(real.position.x,real.position.z).distance_to(Vector2(p.x,p.z))>4.0,"gallery never overlaps a mechanical ward footprint")
	_check(room.find_child("EastCityGallery",true,false).find_children("*","CollisionObject3D",true,false).is_empty(),"frame carries no collision or game objective")
	var terraces := room.find_child("AshCityTerraces", true, false) as Node3D
	_check(terraces != null and terraces.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"roof terraces and civic hall are visual-only")
	var silhouettes := terraces.find_children("*", "MeshInstance3D", true, false)
	_check(silhouettes.size() >= 3, "batched city extends through multiple street sections")
	for silhouette: MeshInstance3D in silhouettes:
		var rows: Array = silhouette.mesh.surface_get_arrays(0)
		for vertex: Vector3 in rows[Mesh.ARRAY_VERTEX]:
			if absf(vertex.x) < 8.0 and vertex.y > -0.5:
				_check(false, "city silhouettes leave the combat deck and ward clear")
				break
	_finish("THRONE_CITY_WINDOWS")
