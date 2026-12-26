extends Node3D
## A travelling household, not two enemies: their original cart-local foot anchors never move.
## A single household bowl rides the cart until this same cart has actually reached safety.
const MOTION:=preload("res://game/enemy/models/baked/guard.scn")
const FLESH:=preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const OUTFIT:=[preload("res://game/characters/models/third_party/quaternius_fantasy_outfits/Male_Peasant_Body.gltf"),
	preload("res://game/characters/models/third_party/quaternius_fantasy_outfits/Male_Peasant_Arms.gltf"),
	preload("res://game/characters/models/third_party/quaternius_fantasy_outfits/Male_Peasant_Legs.gltf"),
	preload("res://game/characters/models/third_party/quaternius_fantasy_outfits/Male_Peasant_Feet.gltf")]
const ALT:=preload("res://game/characters/models/third_party/quaternius_fantasy_outfits/T_Peasant_2_BaseColor.png")
const ARMOR:=preload("res://game/characters/models/quaternius_armor/armor_kit.gd")
const REACH:=preload("res://game/enemy/models/enemy_arm_hold.gd")
const HEAD:=preload("res://game/campaign/gharoth/art/civilian_head.gd")
const DISH:=preload("res://game/campaign/gharoth/art/wooden_bowl.gd")
const BED:=Vector3(-0.51,1.035,0.57)
const CHILD_GRIP:=Vector3(-0.032,1.16,0.35)
var bowl:MeshInstance3D
var child:Node3D
var child_reach:REACH
var motions:Array[AnimationPlayer]=[]
var _returned:=false
var _blend:=0.0
var _walking:=false

func dress()->void:
	if bowl!=null:return
	name="FoodCartFamily"
	_person(false);child=_person(true)
	bowl=DISH.make();add_child(bowl);bowl.position=BED

func _person(small:bool)->Node3D:
	var figure:=MOTION.instantiate() as Node3D
	figure.name="ChildPushing" if small else "Carter"
	add_child(figure)
	figure.position=Vector3(-0.9 if small else 1.05,0,0.58)
	figure.scale=Vector3.ONE*(0.76 if small else 1.02)
	figure.rotation.y=0.87 if small else -0.76
	var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
	# The baked stock guard contains an inseparable blade and buckler. It donates motions/bones ONLY.
	for prior:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		prior.hide()
		rig.remove_child(prior)
		prior.free()
	# The same rig drives actual skin, fabric sleeves, linen shirt, trousers, belt and leather shoes.
	_mount(FLESH,rig,false,small)
	var cream:=Color("c6a276") if small else Color("829184")
	ARMOR.apply(rig,&"light_hood",{"pieces":([&"hair_cap",&"hood_ragged",&"scarf",&"scarf_tail_back"] if small else [&"hair_cap",&"hair_braid",&"cowl",&"scarf_tail_back"]),
		"cloth":{"base":Color("a04931") if small else Color("3e665f"),"trim":cream,"wear":Color("a39476"),"rough":0.96},
		"hair":{"base":Color("473629") if small else Color("635a50"),"trim":Color("736450")},
		"under":{"top":cream,"bottom":Color("493c36")},"rim":Color("756450")})
	for shown:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		if not shown.mesh:continue
		for surface in shown.mesh.get_surface_count():
			var pigment:=shown.get_active_material(surface) as ShaderMaterial
			if pigment!=null and pigment.shader in [ARMOR.SHADER,ARMOR.BODY_SHADER]:
				pigment.set_shader_parameter("rim_strength",0.16);pigment.set_shader_parameter("fill_strength",0.065)
	for part:PackedScene in OUTFIT:_mount(part,rig,true,small)
	var anim:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
	motions.append(anim);anim.play(&"Idle");anim.advance(0.1 if small else 0.32)
	var arms:=REACH.new();arms.name="HouseholdHands";arms.frame=figure
	arms.add_arm(rig,["upperarm_l","lowerarm_l","hand_l"],Vector3(0.20,1.12,0.38),Vector3(1,-0.44,-0.4))
	arms.add_arm(rig,["upperarm_r","lowerarm_r","hand_r"],Vector3(-0.20,1.12,0.38),Vector3(-1,-0.44,-0.4))
	rig.add_child(arms)
	if small:
		child_reach=arms
		arms.placed=_place_bowl
	return figure

func _mount(scene:PackedScene,rig:Skeleton3D,clothes:bool,small:bool)->void:
	var original:=scene.instantiate() as Node3D
	var donor:=original.find_child("Skeleton3D",true,false) as Skeleton3D
	for raw:MeshInstance3D in donor.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=raw.mesh if clothes else HEAD.from_skin(raw.mesh,raw.skin,rig)
		if mesh.get_surface_count()==0:continue
		var part:=MeshInstance3D.new();part.name=raw.name;part.mesh=mesh;part.skin=raw.skin
		part.transform=raw.transform;part.skeleton=NodePath("..");rig.add_child(part,true)
		if not clothes:continue
		for index in part.mesh.get_surface_count():
			var src:=part.get_active_material(index) as StandardMaterial3D
			if src==null:continue
			var dyed:=src.duplicate() as StandardMaterial3D;dyed.roughness=0.93
			if small:dyed.albedo_texture=ALT
			dyed.albedo_color=Color("f5e4ca") if small else Color("d4e2da")
			part.set_surface_override_material(index,dyed)
	original.free()

func present(pulled:bool,returned:bool)->void:
	if bowl==null:return
	_returned=returned
	if _walking!=pulled:
		_walking=pulled
		for i in motions.size():
			var clip:=&"Walk" if pulled and motions[i].has_animation(&"Walk") else &"Idle"
			motions[i].play(clip,0.17,0.72 if i==0 else 0.96)

func _process(delta:float)->void:
	if bowl==null or not is_visible_in_tree():return
	_blend=move_toward(_blend,1.0 if _returned else 0.0,delta*2.1)
	var u:=smoothstep(0.0,1.0,_blend)
	# The child cradles the one shallow dish below its rim. Pose targets are hand-local presentation, not interactive sockets.
	child.rotation.y=lerp_angle(0.87,-0.74,u) # push the cart, then turn outwards with the recovered dish
	bowl.rotation=Vector3(-0.05-0.15*u,0.32,0.08)
	for i in 2:
		var sign_x:=1.0 if i==0 else -1.0
		var push:=Vector3(sign_x*0.22,1.17,0.49)
		var hold:=CHILD_GRIP+Vector3(sign_x*0.27,-0.008,-0.065)
		child_reach.aim(i,push.lerp(hold,u))

func _place_bowl()->void:
	if not is_instance_valid(child) or not is_instance_valid(bowl) or not is_visible_in_tree():return
	# Read the actually posed wrists inside SkeletonModifier3D, before Godot restores the undriven skeleton.
	# The human hands, rather than their requested IK points, are authoritative for visual contact.
	var l:=child_reach.bone_in_frame("hand_l").origin
	var r:=child_reach.bone_in_frame("hand_r").origin
	var socket:=to_local(child.to_global((l+r)*0.5+Vector3(0,-0.018,0.055)))
	var u:=smoothstep(0.0,1.0,_blend)
	bowl.position=BED.lerp(socket,u)+Vector3.UP*sin(u*PI)*0.12
