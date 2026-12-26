extends RefCounted
## Appearance only. No hurtbox, controller, AI, soldier motion, new blades or palm models.
const Flesh:=preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const Armor:=preload("res://game/characters/models/quaternius_armor/armor_kit.gd")
const Hands:=preload("res://game/campaign/azrakar/art/stone_hands.gd")
const PIECES:=[&"hair_cap",&"cowl",&"cuirass_light",&"belt_light",&"pouches",&"wrap_arm",&"wrap_leg",&"boot_leather",&"tabard_front",&"tabard_back"]
const MAT_KEY:=&"azrakar_palm_stone"
const HUMAN_KEY:=&"azrakar_unarmed_look"

static func palm(model:Node3D,side:int=-1)->void: Hands.palm(model,side)

static func soldier(actor:Node3D)->void:
	if actor.has_meta(HUMAN_KEY):return
	var rig:=actor.find_child("Skeleton3D",true,false) as Skeleton3D
	if rig==null:push_error("The mercy soldier must already have his native motion rig.");return
	for n:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):n.hide()
	# The stock guard's merged outfit includes a rigid sword + buckler. A dropped prop alone cannot remove that sword.
	# Reuse the existing genuinely unarmed mesh with matching bones. It kneels and walks on the *same* existing rig.
	var ref:=Flesh.instantiate() as Node3D
	var donor:=ref.find_child("Skeleton3D",true,false) as Skeleton3D
	for original:MeshInstance3D in donor.find_children("*","MeshInstance3D",true,false):
		var part:=MeshInstance3D.new();part.name="Unarmed_"+String(original.name)
		part.mesh=original.mesh;part.skin=original.skin;part.skeleton=NodePath("..");part.transform=original.transform;rig.add_child(part)
	ref.free()
	Armor.apply(rig,&"light_hood",{
		"pieces":PIECES,"cloth":{"base":Color("3a474a"),"trim":Color("736d5f"),"wear":Color("817665")},
		"metal":{"base":Color("42484a"),"trim":Color("9e8c71"),"rough":0.84},
		"leather":{"base":Color("604b3e"),"trim":Color("87705a")},"hair":{"base":Color("54443d"),"trim":Color("877364")},
		"under":{"top":Color("464d4b"),"bottom":Color("4c4947")},"rim":Color("564c44")})
	# The regular combat armor rim is tuned for a hero. Do not turn the rescued living human into a white apparition.
	for visible_part:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		if not visible_part.is_visible_in_tree() or not visible_part.mesh:continue
		for surface in visible_part.mesh.get_surface_count():
			var dye:=visible_part.get_active_material(surface) as ShaderMaterial
			if dye!=null and dye.shader in [Armor.SHADER,Armor.BODY_SHADER]:
				dye.set_shader_parameter("rim_strength",0.14);dye.set_shader_parameter("fill_strength",0.05);dye.set_shader_parameter("lift",0.98)
	actor.set_meta(HUMAN_KEY,true)
	# Use real mercy signals; the visual does not ask which pair or side gameplay chose or affect whether Guard succeeds.
	var encounter:=actor.get_parent()
	if encounter!=null and encounter.has_signal("braced") and encounter.has_signal("escaped") and encounter.has_signal("saved"):
		encounter.connect("braced",_view.bind(encounter,true));encounter.connect("escaped",_view.bind(encounter,false));encounter.connect("saved",_view.bind(encounter,false))

static func _view(encounter:Node,on:bool)->void:
	var field=encounter.get("_field");var player=encounter.get("_player")
	if not is_instance_valid(field) or not is_instance_valid(player):return
	var focus:Vector3=player.motor.global_position+Vector3.UP*0.30
	for hand:Node3D in field.hands:
		var mesh_root:Node3D=hand.get("model")
		var danger:Node3D=hand.get("shadow")
		var selected:=on and danger.is_visible_in_tree()
		var mats:Array=mesh_root.get_meta(MAT_KEY,[])
		for mat:ShaderMaterial in mats:
			mat.set_shader_parameter("guard_world",focus);mat.set_shader_parameter("shelter_view",selected)
