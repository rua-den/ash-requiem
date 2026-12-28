extends Node3D
## One physically placed hand with one footprint. The palm heel and finger direction
## parameterize BOTH its long floor shadow and its eventual occupied span.
const AbyssLook:=preload("res://game/campaign/azrakar/art/abyss_look.gd")
const Form := preload("res://game/campaign/azrakar/art/stone_hands.gd")
var heel := Vector3.ZERO
var tip := Vector3.ZERO
var width := 0.9
var model := Node3D.new()
var shadow := Node3D.new()
var border := MeshInstance3D.new()
var rest := Vector3.ZERO
var pieces: Array[MeshInstance3D]=[]
var ready_pose := false

func build(side:int=-1)->void:
	add_child(model)
	add_child(shadow)
	AbyssLook.dress_palm(model,side)
	Form.footprint(shadow,side)
	border.name = "PressureOutline"
	border.material_override = AshGardenShape.material(Color("907969"))
	border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.add_child(border)
	shadow.hide()
	ready_pose=true
func aim(a:Vector3,b:Vector3,half:float)->void:
	heel=a
	tip=b
	width=half
	var span:=maxf(0.3,a.distance_to(b))
	var angle:=atan2(-(b.x-a.x),-(b.z-a.z))
	for node: Node3D in [model,shadow]:
		node.rotation.y=angle
		node.scale=Vector3(half*1.45,1.0,span/1.06)
	Form.pressure_outline(border,span,half)
	shadow.position=heel
	shadow.show()
func rise(origin:Vector3)->void:
	rest=origin
	model.position=origin
	model.scale=Vector3(0.88,0.94,1.35)
	shadow.hide()
func fall(height:float)->void:
	model.position=heel+Vector3.UP*height
func contains(at:Vector3)->bool:
	var a:=Vector2(heel.x,heel.z)
	var b:=Vector2(tip.x,tip.z)
	var p:=Vector2(at.x,at.z)
	return Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<=width
func fade()->void: shadow.hide()
