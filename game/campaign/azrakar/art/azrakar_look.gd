extends RefCounted
## One colossus chest; three bilateral shoulder sockets. The six moving palms and their six actual two-segment links
## are owned by Pairs, never cloned here. Core and weapon do not receive hits, spare a soldier or grant a seal.
const Batch:=preload("res://game/campaign/garden/art/garden_batch.gd")
const BASALT:=preload("res://game/campaign/azrakar/art/abyss_rock.gdshader")
const NODE:=NodePath("Body/FirstStone")
const DARK:=Color("584d50")
const IRON:=Color("74645f")
const SEAM:=Color("a08b78")
const CHALK:=Color("a89880")
const SPAR:=Color("917c6c")

class KeeperStone extends Node3D:
	var chest:Node3D
	var bolts:Array[Node3D]=[]
	var rod:Node3D
	var palm:WeakRef
	var yielded:=false
	var landing:Tween
	func _process(_delta:float)->void:
		if yielded or palm==null or not is_instance_valid(rod):return
		var node:=palm.get_ref() as Node3D
		if not is_instance_valid(node):return
		var hand:=node.global_transform
		# Art must not inherit changing impact-footprint dimensions from the wielder's mechanical palm.
		var rot:=hand.basis.orthonormalized()
		rod.global_transform=Transform3D(rot*Basis(Vector3.UP,0.16)*Basis(Vector3.FORWARD,0.13),hand.origin+rot*Vector3(0.025,-0.04,-0.44))

static func dress(body:Node3D)->void:
	if body.has_node(NODE):return
	var original:=body.get_node_or_null("Body/Model") as AshEnemyModel
	if original==null:push_error("Azrakar requires the real keeper actor before dress.");return
	original.hide()
	var skin:=KeeperStone.new()
	skin.name="FirstStone";body.get_node("Body").add_child(skin)
	var chest:=Node3D.new();chest.name="FoldedMass";skin.add_child(chest);skin.chest=chest
	var stone:=ShaderMaterial.new();stone.shader=BASALT
	var rng:=RandomNumberGenerator.new();rng.seed=8005
	var b:=Batch.new()
	# A tapered standing monolith and two weight-bearing buttresses, not an eight-armed creature.
	b.clump(&"stone",Vector3(0,1.98,0.12),Vector3(1.20,1.78,0.72),DARK,rng)
	b.clump(&"stone",Vector3(0,3.35,0.075),Vector3(1.52,1.17,0.83),IRON,rng)
	for side:int in [-1,1]:
		var s:=float(side)
		b.limb(&"stone",Vector3(s*0.90,0.07,0.29),Vector3(s*0.65,1.64,0.16),0.48,0.52,IRON,8)
		b.limb(&"stone",Vector3(s*0.65,1.64,0.16),Vector3(s*0.73,2.16,0.09),0.53,0.55,DARK,8)
		b.clump(&"stone",Vector3(s*0.88,0.16,0.18),Vector3(0.62,0.22,0.70),IRON,rng)
		# Six incoming ribs frame a pale core; their endpoints are shoulders, not ivory hands decorating the center.
		for i:int in 3:
			var y:=2.25+i*0.61
			var flank:=Vector3(s*(1.05+i*0.12),y,0.05)
			var brow:=Vector3(s*(0.59+0.13*(2-i)),y-0.10,-0.59)
			var root:=Vector3(s*0.42,y-0.29,-0.64)
			b.limb(&"stone",flank,brow,0.39,0.29,IRON.lerp(SPAR,i*0.16),9)
			b.limb(&"stone",brow,root,0.295,0.105,SEAM.darkened(0.17+i*0.04),8)
		b.limb(&"stone",Vector3(s*1.25,3.63,0.1),Vector3(s*0.62,4.06,-0.27),0.39,0.31,SPAR,8)
		b.limb(&"stone",Vector3(s*0.64,4.03,-0.27),Vector3(s*0.21,3.91,-0.71),0.28,0.08,IRON,7)
	# No conventional head/face: the brow of layered obsidian and the cracked ivory center identify the keeper in B08A.
	b.clump(&"stone",Vector3(0,4.06,0.26),Vector3(0.60,0.35,0.57),DARK,rng)
	b.commit(chest,{&"stone":stone})
	var seed:=MeshInstance3D.new();seed.name="IvoryHeart"
	var shape:=SphereMesh.new();shape.radius=0.56;shape.height=1.65;shape.radial_segments=24;shape.rings=13
	seed.mesh=shape;seed.scale.z=0.61;seed.position=Vector3(0,2.80,-0.64)
	var ivory:=ShaderMaterial.new();ivory.shader=BASALT;ivory.set_shader_parameter("core",true)
	seed.material_override=ivory;chest.add_child(seed)
	for pair:int in 3:
		for side:int in [-1,1]:
			var bolt:=Node3D.new();bolt.name="Socket%s%s" % [pair,"W" if side<0 else "E"]
			chest.add_child(bolt);bolt.position=Vector3(-side*(1.02+pair*0.065),3.73-pair*0.78,0.07+0.15*pair)
			skin.bolts.append(bolt)
			var collar:=Batch.new()
			collar.clump(&"stone",Vector3.ZERO,Vector3(0.27,0.29,0.33),DARK,rng)
			collar.limb(&"stone",Vector3(-side*0.08,0,0),Vector3(-side*0.20,0,0),0.30,0.26,SEAM,9)
			collar.commit(bolt,{&"stone":stone})
	var stave:=Node3D.new();stave.name="KeeperStave";skin.add_child(stave);skin.rod=stave
	var wood:=Batch.new()
	wood.limb(&"stone",Vector3(0,-1.04,0),Vector3(0.04,0.77,0.03),0.071,0.092,IRON,9)
	wood.limb(&"stone",Vector3(0.04,0.77,0.03),Vector3(0.21,1.27,0),0.11,0.16,SEAM,8)
	wood.limb(&"stone",Vector3(0.21,1.27,0),Vector3(0.12,1.53,-0.05),0.155,0.052,SPAR,7)
	wood.limb(&"stone",Vector3(0.19,1.26,0.02),Vector3(-0.12,1.26,0.015),0.12,0.086,IRON,6)
	wood.limb(&"stone",Vector3(-0.12,1.26,0.015),Vector3(-0.21,1.07,0.025),0.087,0.055,SEAM,6)
	wood.commit(stave,{&"stone":stone})
	stave.hide() # cannot hang beside an absent keeper hand
	var bar:=body.get_node_or_null("PostureBar") as Node3D
	if bar!=null: bar.position.y=4.92 # actual existing HP bar, above the tall crown instead of across the exposed core

static func arm_origin(body:Node3D,pair:int,side:int)->Vector3:
	var skin:=body.get_node_or_null(NODE) as KeeperStone
	if skin==null:return body.global_position
	return skin.bolts[clampi(pair,0,2)*2+int(side>0)].global_position

static func bind_stave(body:Node3D,palm_model:Node3D)->void:
	var skin:=body.get_node_or_null(NODE) as KeeperStone
	if skin==null or skin.yielded or not is_instance_valid(palm_model):return
	skin.palm=weakref(palm_model)
	skin.rod.show()
	skin._process(0.0)

static func set_yielded(body:Node3D,on:bool)->void:
	var skin:=body.get_node_or_null(NODE) as KeeperStone
	if skin==null:return
	var bar:=body.get_node_or_null("PostureBar") as AshEnemyBar
	if skin.yielded==on:return
	if bar:
		if on:bar.set_dead()
		else:bar.reset()
		bar.set_process(not on);bar.visible=not on
	skin.yielded=on
	if skin.landing!=null and skin.landing.is_valid():skin.landing.kill()
	if not on:
		skin.chest.rotation.x=0.0
		if skin.palm!=null:skin._process(0.0)
		else:skin.rod.hide()
		return
	skin.chest.rotation.x=-0.10
	# On a cold surrender resume there is no handoff animation to fake; the staff is already on its own ground.
	var start:=skin.rod.position
	var land:=Vector3(2.04,0.18,-0.86)
	var on_floor:=Vector3(0.09,-0.24,1.529)
	if skin.palm==null or not skin.rod.visible:
		skin.rod.position=land;skin.rod.rotation=on_floor;skin.rod.show();return
	land=Vector3(start.x,0.18,start.z)
	# No new target, hit, FX cue, route flag or audio on this cosmetic drop.
	skin.landing=skin.create_tween().set_parallel(true)
	skin.landing.tween_property(skin.rod,"position",land,0.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	skin.landing.tween_property(skin.rod,"rotation",on_floor,0.31)
