extends RefCounted
## A petrified grove, not another stone room. Every branch here is cold dead scenery.
## Carts, household bowls, rope, live knots, transport pulses and their colliders belong solely to the route.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const OUTCROP := preload("res://game/campaign/veyr/terrain/modules/ash_outcrop.glb")
const SOIL := preload("res://game/campaign/gharoth/art/loam.gdshader")
const BARK := Color("61574b")
const SHALE := Color("756c5d")
const STONE := Color("9a8f7c")
const WOOD := Color("605048")
const MOSS := Color("776c48")

static func dress(layout: Node3D) -> void:
	if layout.has_node("PetrifiedGorge"):
		return
	var root := Node3D.new()
	root.name = "PetrifiedGorge"
	layout.add_child(root)
	var noise := FastNoiseLite.new()
	noise.seed = 609
	noise.frequency = 0.208
	noise.fractal_octaves = 3
	var grain := ImageTexture.create_from_image(noise.get_seamless_image(128,128))
	var loam := ShaderMaterial.new()
	loam.shader = SOIL
	loam.set_shader_parameter("grain",grain)
	var bank := loam.duplicate() as ShaderMaterial
	bank.set_shader_parameter("upright",true)
	for id: String in ["Loam","SplitTrunk","Ravine-1","Ravine1","Hollow","Tangle"]:
		var original := layout.get_node_or_null(id)
		if original != null:
			for child: Node in original.get_children():
				if child is MeshInstance3D:
					(child as MeshInstance3D).material_override = loam if id=="Loam" else bank
	var rng := RandomNumberGenerator.new()
	rng.seed = 62342
	var stat := Batch.new()
	# Trees start outside collision bounds. On the near bank use cut stumps only, so they never veil a cart or knot.
	for i: int in 11:
		var z := 4.0-6.2*i
		var at := Vector3(-9.4-rng.randf_range(0.1,1.3),0,z)
		_trunk(stat,rng,at,1.0+rng.randf_range(-0.14,0.22),false)
		if i%2==0:
			_trunk(stat,rng,Vector3(9.4+rng.randf_range(0.2,0.9),-0.15,z-1.6),0.58,true)
		# Shale shelves and scattered leaf impressions follow only the quiet outside shoulders, never the playable feeders.
		for side: int in [-1,1]:
			var slide := Vector3(9.25*side,-0.2,z+1.0)
			var basis := Basis(Vector3.UP,0.3+1.7*i).scaled_local(Vector3(0.40,0.31 if side==1 else 0.46,0.55))
			stat.module(&"stone",OUTCROP,Transform3D(basis,slide),_granite)
			for j: int in 9:
				var peb := slide+Vector3(side*rng.randf_range(-1.2,0.38),0.22,rng.randf_range(-2.6,2.6))
				stat.clump(&"stone",peb,Vector3(0.12,0.075,0.19)*rng.randf_range(0.38,1.5),SHALE,rng)
	# Stretched rings and flush cuts on the real bridge obstruction. No visual branch crosses its walkable gap.
	var log_mid := Vector3(-1.7,0.69,-30.3)
	stat.limb(&"stone",log_mid-Vector3.RIGHT*2.76,log_mid+Vector3.RIGHT*2.76,0.81,0.70,BARK,10)
	for side: int in [-1,1]:
		var cut := log_mid+Vector3.RIGHT*(2.77*side)
		for i: int in 4:
			stat.limb(&"stone",cut+Vector3.RIGHT*(0.008*i*side),cut+Vector3.RIGHT*(0.008*(i+1)*side),
				0.58-i*0.12,0.58-i*0.12,STONE.darkened(i*0.095),12)
		for j: int in 4:
			var a := TAU*j/4+0.35
			stat.limb(&"stone",cut+Vector3(0,cos(a),sin(a))*0.55,log_mid+Vector3(0,cos(a+0.16),sin(a+0.16))*0.69,0.07,0.085,SHALE,5)
	# Far tunnel landmark, made from opposing bent fossil trunks. The quiet aperture is behind the final wall, not an exit trigger.
	for side: int in [-1,1]:
		var foot := Vector3(side*3.9,-0.3,-59.4)
		var knuckle := foot+Vector3(-side*0.44,3.7,0.32)
		stat.limb(&"stone",foot,knuckle,1.18,0.85,BARK,9)
		stat.limb(&"stone",knuckle,knuckle+Vector3(-side*3.75,1.14,0.22),0.89,0.43,SHALE,9)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.94
	stat.commit(root,{&"stone":mat})
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("332c2b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9bdad")
	env.ambient_light_energy = 0.67
	var air := WorldEnvironment.new()
	air.environment=env
	root.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-51,29,0)
	sun.light_color = Color("eedcca")
	sun.light_energy = 0.98
	sun.shadow_enabled = AshEnvQuality.level()!=AshEnvQuality.LOW
	sun.directional_shadow_max_distance = 44
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)

static func _granite(mat: Material) -> Color:
	var lum := (mat as StandardMaterial3D).albedo_color.get_luminance() if mat is StandardMaterial3D else 0.4
	return WOOD.lerp(STONE,clampf(lum,0,0.86))

static func _trunk(b: RefCounted,rng: RandomNumberGenerator,foot: Vector3,size_m:float,stump:bool) -> void:
	var mid := foot+Vector3(0.36,2.1,0.2)*size_m
	var crown := mid+Vector3(-0.2,2.33,-0.31)*size_m
	b.limb(&"stone",foot,mid,0.85*size_m,0.55*size_m,BARK,8)
	if not stump:
		b.limb(&"stone",mid,crown,0.60*size_m,0.37*size_m,SHALE,8)
	for j: int in 6:
		var a := j*TAU/6.0+rng.randf_range(-0.18,0.18)
		var dir := Vector3(sin(a),0,cos(a))
		var toe := foot+dir*size_m*rng.randf_range(1.6,2.5)
		# Keep visible roots on the bank rather than pointing toward or impersonating a gameplay knot.
		if foot.x<0: toe.x=minf(toe.x,-7.85)
		else: toe.x=maxf(toe.x,7.85)
		b.limb(&"stone",mid+dir*0.31*size_m,foot+dir*0.61*size_m,0.15*size_m,0.32*size_m,SHALE,6)
		b.limb(&"stone",foot+dir*0.61*size_m,toe,0.32*size_m,0.03*size_m,WOOD,5)
		if not stump:
			var joint := crown+Vector3(dir.x*1.31,0.55,dir.z*1.19)*size_m
			var tip := joint+Vector3(dir.x*1.25,0.89+0.42*(j%3),dir.z*1.1)*size_m
			b.limb(&"stone",crown-Vector3.UP*(j%3)*0.29*size_m,joint,0.29*size_m,0.17*size_m,SHALE,7)
			b.limb(&"stone",joint,tip,0.17*size_m,0.022*size_m,BARK,5)
			if j%3==0: b.clump(&"stone",joint,Vector3(0.47,0.20,0.33)*size_m,MOSS,rng)
