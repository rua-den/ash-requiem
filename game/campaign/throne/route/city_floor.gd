extends Node3D
const S:=preload("res://game/campaign/throne/logic/throne_plan.gd")
const Gate:=preload("res://game/campaign/throne/logic/seal_gate.gd")
const Bars:=preload("res://game/campaign/garden/route/garden_bars.gd")
const Native:=preload("res://game/enemy/models/baked/guard.scn")
const Look:=preload("res://game/campaign/throne/art/throne_look.gd")
const Kit:=preload("res://game/campaign/throne/art/king_regalia.gd")
const CP:=[Vector3(0,0,1),S.PRE_THRONE_CP,S.PRE_THRONE_CP,S.CROWN_POINT+Vector3(0,0,1.5),S.QUIET_STEPS,S.QUIET_STEPS]
var entrance:StaticBody3D
var duel_door:StaticBody3D
var inlays:Array[Node3D]=[]
var city:=Node3D.new()
var post:=Node3D.new()
var soldier:Node3D
var crown:Node3D
var shutter:Node3D
var exit_bearers:=Node3D.new()
var retreat_time:=0.0
func build()->void:
	_solid("CinderMarble",Vector3(0,-0.25,-24.7),Vector3(16,0.5,59.6))
	for sign_x:int in [-1,1]: _solid("Outer"+str(sign_x),Vector3(sign_x*8.16,1,-24.7),Vector3(0.31,2,59.6))
	_solid("Rear",Vector3(0,1,5.1),Vector3(16,2,0.2))
	_solid("Head",Vector3(0,1,-54.5),Vector3(16,2,0.21))
	entrance=Bars.make(self,"EightGate",S.GATE+Vector3(0,0,-4.4),16,1.45)
	duel_door=Bars.make(self,"ChamberLatch",Vector3(0,0,-25.8),16,0.9)
	for i in 8:
		var pedestal:=Node3D.new()
		add_child(pedestal)
		pedestal.position=S.groove_point(i)
		pedestal.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(0.32,0.46,18,342),AshGardenShape.material(Color("918579")),0.045))
		var seal:=Node3D.new()
		pedestal.add_child(seal)
		inlays.append(seal)
		# Distinct geometries on eight outer stations. The empty centre is walkable ground.
		var bronze:=Color("cfb486")
		match i:
			0: box(seal,Vector3(0,0.095,0),Vector3(0.10,0.09,0.54),bronze)
			1:
				for j:int in [-1,1]: box(seal,Vector3(0.10*j,0.095,0),Vector3(0.08,0.11,0.47),bronze).rotation.y=j*0.52
			2:
				for j in 3: box(seal,Vector3((j-1)*0.14,0.095,0),Vector3(0.063,0.1,0.44),bronze)
			3:
				for j in 3: box(seal,Vector3(0,0.10+j*0.025,(j-1)*0.14),Vector3(0.36,0.052,0.092),bronze)
			4: seal.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(0.16,0.24,48,303),AshGardenShape.material(bronze),0.095))
			5: box(seal,Vector3(0,0.12,0),Vector3(0.23,0.16,0.34),bronze).rotation.y=0.55
			6: seal.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(0.16,0.27,0,216),AshGardenShape.material(bronze),0.095))
			7:
				box(seal,Vector3(0,0.098,0),Vector3(0.31,0.08,0.22),bronze)
				for j in 4: box(seal,Vector3((j-1.5)*0.076,0.11,-0.16),Vector3(0.057,0.095,0.16),bronze)
	soldier=Native.instantiate() as Node3D
	add_child(post)
	post.position=S.ORDER_POINT
	post.add_child(soldier)
	soldier.position=Vector3(0,0,1.10)
	soldier.rotation.y=PI
	var anim:=soldier.find_child("AnimationPlayer",true,false) as AnimationPlayer
	anim.play("Idle")
	anim.seek(0.32,true)
	for s:int in [-1,1]:
		box(post,Vector3(s*0.73,0.78,0.3),Vector3(0.09,1.55,0.09),Color("937451"))
		box(post,Vector3(s*0.73,1.15,0.31),Vector3(0.42,0.49,0.055),Color("65515b"))
	post.hide()
	city.name="SameLitWindows"
	add_child(city)
	city.position=S.CITY_LANDMARK
	for i in 5:
		for j in 2:
			var loc:=Vector3((i-2)*0.42,j*0.61,0)
			box(city,loc,Vector3(0.40,0.60,0.19),Color("5c524d"))
			var lamp:=box(city,loc+Vector3(0,0,0.13),Vector3(0.22,0.41,0.06),Color("e9c997"))
			var mat:=lamp.material_override as StandardMaterial3D
			mat.emission_enabled=true
			mat.emission=Color("d5ad76")
			mat.emission_energy_multiplier=0.45
	# A gate for the standing retinue changes when the order is actually stored.
	shutter=Node3D.new()
	add_child(shutter)
	shutter.position=S.ORDER_POINT+Vector3(0,0,-3)
	for i in 5: box(shutter,Vector3((i-2)*0.4,0.55,0),Vector3(0.13,1.1,0.12),Color("8b7963"))
	exit_bearers.name="LeavingWithTheirWounded"
	add_child(exit_bearers)
	exit_bearers.position=S.ORDER_POINT+Vector3(-1.15,0,-2.6)
	for j in 2:
		var bearer:=Native.instantiate() as Node3D
		exit_bearers.add_child(bearer)
		bearer.position=Vector3(0,0,(j-0.5)*1.35)
		var walk:=bearer.find_child("AnimationPlayer",true,false) as AnimationPlayer
		walk.play("Walk")
		walk.seek(j*0.25,true)
	box(exit_bearers,Vector3(0.45,0.76,0),Vector3(0.7,0.13,1.62),Color("9d917d"))
	box(exit_bearers,Vector3(0.45,0.91,-0.1),Vector3(0.54,0.23,1.04),Color("77717a"))
	exit_bearers.hide()
	Look.dress(self)
func withdraw(delta:float)->void:
	exit_bearers.show()
	retreat_time=minf(1.8,retreat_time+delta)
	exit_bearers.position=S.ORDER_POINT+Vector3(-1.15,0,-2.6+retreat_time*1.55)

func show_proof(proof:Gate.Verdict)->void:
	for i in 8: inlays[i].visible=proof.earned.has(Gate.IDS[i])
func take_crown(player:Node)->void:
	if is_instance_valid(crown): return
	crown=Node3D.new()
	crown.name="TransferredCrown"
	var host:Node3D=player.motor
	for sk:Skeleton3D in player.find_children("*","Skeleton3D",true,false):
		for bone:StringName in [&"hand_l",&"handslot.l",&"LeftHand"]:
			if sk.find_bone(bone)>=0:
				var attach:=BoneAttachment3D.new()
				attach.bone_name=bone
				sk.add_child(attach)
				host=attach
				break
		if host!=player.motor: break
	host.add_child(crown)
	crown.position=Vector3(0.0,0.02,0.12) if host!=player.motor else Vector3(-0.4,0.18,-0.18)
	# Reuse the exact broken-six-point crown on the true left-hand recipient.
	# Regalia is cosmetic; only this route-owned transfer places it on Kane.
	var circlet:=Kit.crown(crown,Kit.metal())
	circlet.position.y=0.02
func _solid(id:String,at:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new()
	body.name=id
	add_child(body,true)
	body.position=at
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	col.shape=shape
	body.add_child(col)
	box(body,Vector3.ZERO,size,Color("504a48"))
static func box(parent:Node3D,at:Vector3,size:Vector3,tint:Color)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var shown:=AshGardenShape.instance(mesh,AshGardenShape.material(tint))
	parent.add_child(shown)
	shown.position=at
	return shown
