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
	_finish("THRONE_CITY_WINDOWS")
