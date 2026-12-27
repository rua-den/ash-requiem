extends Node3D
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Look := preload("res://game/campaign/azrakar/art/abyss_look.gd")
const CP := [Vector3(0,0,0),Vector3(0,0,-13.5),Plan.GATE_POST,Plan.SURRENDER_ORIGIN,Plan.SURRENDER_ORIGIN]
var gates: Array[StaticBody3D] = []
var ladder_gate: StaticBody3D
var slab_faces := Node3D.new()
var slots := Node3D.new()

func build() -> void:
	_solid("AshStone",Vector3(0,-0.28,-25),Vector3(16,0.56,60))
	for s: int in [-1,1]: _solid("Cliff"+str(s),Vector3(8.18*s,1,-25),Vector3(0.35,2,60))
	_solid("Rear",Vector3(0,1,5),Vector3(16,2,0.2))
	_solid("CrownDoor",Vector3(0,1,-55),Vector3(16,2,0.3))
	for z: float in [-4.7,-11.5,-20.5,-27.7,-39.8,-49.5]:
		for s: int in [-1,1]: _solid("Pillar",Vector3(s*6.7,1.1,z),Vector3(0.83,2.2,1.2))
	for row: Array in [[-12.6,"StoneTeeth"],[-25.7,"AnswerGate"]]:
		gates.append(Bars.make(self,row[1],Vector3(0,0,row[0]),16,0.94))
	# Optional side ramp with a hinged access grate. Opening it clears the
	# short passage back along the bank; it is not a prerequisite for the slab.
	_solid("Rib",Vector3(4,0.62,-21),Vector3(0.6,1.24,6.6))
	ladder_gate = Bars.make(self,"LadderBars",Vector3(6.0,0,-21.4),3.7,0.85)
	for i in 8: box(self,Vector3(5.65,0.055,-17.0-i*0.48),Vector3(1.58,0.10,0.10),Color("a59477"))
	var relief := Node3D.new()
	add_child(relief)
	relief.position = Plan.SLAB+Vector3(0,0,-1.9)
	box(relief,Vector3(0,0.68,0),Vector3(4.2,1.35,0.36),Color("625951"))
	relief.add_child(slab_faces)
	for i in 4:
		var x := -1.22+i*0.81
		box(slab_faces,Vector3(x,0.57,0.23),Vector3(0.53,0.70,0.11),Color("9c9681"))
		box(slab_faces,Vector3(x+0.17,0.60,0.30),Vector3(0.10,0.14,0.04),Color("48413c")).rotation.z = 0.45
	var face := box(slab_faces,Vector3(0,1.39,0.18),Vector3(0.48,0.52,0.18),Color("827062"))
	for s: int in [-1,1]: box(face,Vector3(s*0.28,0.29,0.01),Vector3(0.12,0.46,0.14),Color("c7b799")).rotation.z=-s*0.45
	slots.position = Plan.SOCKET_GATE
	add_child(slots)
	for i in 8:
		var a := TAU*i/8.0
		var ring := AshGardenShape.instance(AshGardenShape.band_mesh(0.17,0.29,0,360),AshGardenShape.material(Color("a89979")))
		slots.add_child(ring)
		ring.rotation.x=PI/2
		ring.position=Vector3(cos(a)*1.6,2.0+sin(a)*1.42,0)
	Look.dress(self)

func _solid(id:String,at:Vector3,size:Vector3)->void:
	var body := StaticBody3D.new()
	body.name=id
	add_child(body,true)
	body.position=at
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	col.shape=shape
	body.add_child(col)
	box(body,Vector3.ZERO,size,Color("524b44"))
static func box(parent:Node3D,at:Vector3,size:Vector3,color:Color)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var shown:=AshGardenShape.instance(mesh,AshGardenShape.material(color))
	parent.add_child(shown)
	shown.position=at
	return shown
