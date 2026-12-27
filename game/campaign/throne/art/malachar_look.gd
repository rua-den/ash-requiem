extends RefCounted
## Same live AshElite skeleton, animation and receiver. Phase changes only costume, body pose and the held blade.
const Flesh:=preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const Armor:=preload("res://game/characters/models/quaternius_armor/armor_kit.gd")
const ArmHold:=preload("res://game/enemy/models/enemy_arm_hold.gd")
const Kit:=preload("res://game/campaign/throne/art/king_regalia.gd")
const NAME:=&"malachar_visual_state"
const HOLD:=[&"upperarm_l",&"lowerarm_l",&"hand_l"]
const PIECES:=[&"hair_cap",&"gorget",&"gorget_trim",&"pauldron_heavy",&"pauldron_trim",&"cuirass_heavy",&"cuirass_trim",&"belt",&"buckle",&"fauld",&"skirt_plate",&"tabard_front",&"cape_upper",&"cape_lower",&"vambrace",&"cuisse",&"greave",&"boot"]

class KingState extends RefCounted:
	var body:AshEnemyModel
	var rig:Skeleton3D
	var crown:Node3D
	var sword:Node3D
	var wings:Array[Node3D]=[]
	var hold:ArmHold
	var city:WeakRef
	var current:=-1
	func reach(_delta:float)->void:
		var town:=city.get_ref() as Node3D if city!=null else null
		if current==2 or not is_instance_valid(town):
			hold.want=0.0;return
		var shoulder:=rig.get_bone_global_pose(rig.find_bone(HOLD[0])).origin
		var vector:=rig.to_local(town.global_position+Vector3.UP*0.26)-shoulder
		# An outward elbow and bent wrist keep the off-hand readable even when the actual city is behind a turning fighter.
		# Never touch the blade arm, spine, camera, actor heading, or anyone's target selection.
		var target:=shoulder+vector.normalized()*0.39+Vector3(0.055,0.10,0)
		hold.want=0.88;hold.aim(0,target)

static func dress(actor:Node3D)->void:
	if actor.has_meta(NAME):return
	var model:=actor.get_node_or_null("Body/Model") as AshEnemyModel
	if model==null or model.skeleton==null:
		push_error("The throne king needs the live AshElite skeleton before dress.");return
	var k:=KingState.new();k.body=model;k.rig=model.skeleton
	actor.set_meta(NAME,k)
	# The baked elite outfit includes rigid geometry in its merged mesh. Hide it, don't layer a second sword or helmet over the first.
	for m:MeshInstance3D in model.visual.find_children("*","MeshInstance3D",true,false): m.hide()
	# Character source already used by the project, supplied unarmed. Reattach its *skinned meshes*, not another actor, skeleton or animation player.
	var source:=Flesh.instantiate() as Node3D
	var donor:=source.find_child("Skeleton3D",true,false) as Skeleton3D
	for raw:MeshInstance3D in donor.find_children("*","MeshInstance3D",true,false):
		var shown:=MeshInstance3D.new();shown.name="Royal_"+String(raw.name);shown.mesh=raw.mesh;shown.skin=raw.skin
		shown.skeleton=NodePath("..");shown.transform=raw.transform;k.rig.add_child(shown)
	source.free()
	Armor.apply(k.rig,&"heavy_plate",{
		"pieces":PIECES,
		"metal":{"base":Color("514650"),"trim":Color("8c7764"),"wear":Color("b0a697"),"rough":0.66},
		"cloth":{"base":Color("642d37"),"trim":Color("8f654b"),"wear":Color("8f6862"),"rough":0.90},
		"accent":{"base":Color("9c7a53"),"trim":Color("b7986c"),"wear":Color("d6c197"),"rough":0.49},
		"hair":{"base":Color("8b8078"),"trim":Color("c6bbb0"),"wear":Color("766b65")},
		"under":{"top":Color("433b44"),"bottom":Color("332e33")},"rim":Color("a88873")})
	var mat:=Kit.metal()
	var head:=Kit.mount(k.rig,&"Head","KingHead")
	Kit.age(head,mat);k.crown=Kit.crown(head,mat)
	var back:=Kit.mount(k.rig,&"spine_03","KingBack")
	k.wings=Kit.wings(back,mat)
	k.sword=Kit.blade(k.rig,mat)
	var hand:=Kit.mount(k.rig,&"hand_l","CityCuff");Kit.cuff(hand,mat)
	k.hold=ArmHold.new();k.hold.name="BraceTheActualCity";k.rig.add_child(k.hold);k.hold.frame=k.rig
	k.hold.add_arm(k.rig,HOLD,Vector3(0.51,1.50,0.12),Vector3(0.76,-0.67,-0.18))
	k.hold.want=0.0;k.hold.weight=0.0;k.hold.drive=k.reach
	phase(actor,0)

static func bind_city(actor:Node3D,landmark:Node3D)->void:
	var k:=actor.get_meta(NAME,null) as KingState
	if k==null or not is_instance_valid(landmark):return
	k.city=weakref(landmark);k.reach(0.0)

static func phase(actor:Node3D,kind:int)->void:
	var k:=actor.get_meta(NAME,null) as KingState
	if k==null or kind not in [0,1,2] or k.current==kind:return
	k.current=kind
	k.crown.visible=kind!=2
	k.sword.visible=kind==0
	for s:Node3D in k.wings:s.visible=kind==1
	# The open wings supply the larger silhouette. Do not enlarge the actor, receiver or arena sweep lengths.
	# The defeated human relaxes at his feet. The original gesture and held crown now belong to the true player, not this rig.
	k.body.visual.scale=Vector3.ONE*k.body.model_scale*(0.85 if kind==2 else 1.0)
	k.body.visual.rotation.x=-0.13 if kind==2 else 0.0
	k.reach(0.0)
