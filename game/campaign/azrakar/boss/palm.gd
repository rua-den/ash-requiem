extends Node3D
## One physical hand. The heel and fingertip set its pose and contact footprint.
const AbyssLook:=preload("res://game/campaign/azrakar/art/abyss_look.gd")
var heel := Vector3.ZERO
var tip := Vector3.ZERO
var width := 0.9
var model := Node3D.new()
var rest := Vector3.ZERO
var pieces: Array[MeshInstance3D]=[]
var ready_pose := false

func build(side:int=-1)->void:
	add_child(model)
	AbyssLook.dress_palm(model,side)
	ready_pose=true
func aim(a:Vector3,b:Vector3,half:float)->void:
	heel=a
	tip=b
	width=half
	var span:=maxf(0.3,a.distance_to(b))
	var angle:=atan2(-(b.x-a.x),-(b.z-a.z))
	model.rotation.y=angle
	model.scale=Vector3(half*1.45,1.0,span/1.06)
func rise(origin:Vector3)->void:
	rest=origin
	model.position=origin
	model.scale=Vector3(0.88,0.94,1.35)
func fall(height:float)->void:
	model.position=heel+Vector3.UP*height
func contains(at:Vector3)->bool:
	var a:=Vector2(heel.x,heel.z)
	var b:=Vector2(tip.x,tip.z)
	var p:=Vector2(at.x,at.z)
	return Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<=width
