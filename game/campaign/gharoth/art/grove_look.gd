extends RefCounted
## A petrified grove, not another stone room. Every branch here is cold dead scenery.
## Carts, household bowls, rope, live knots, transport pulses and their colliders belong solely to the route.
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Fibers := preload("res://game/campaign/gharoth/art/feeding_wood.gd")
const Bank := preload("res://game/campaign/gharoth/art/gorge_banks.gd")
const Route := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const SOIL := preload("res://game/campaign/gharoth/art/loam.gdshader")
const BARK := Color("61574b")
const SHALE := Color("756c5d")
const STONE := Color("9a8f7c")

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
	var soil_grain := noise.get_seamless_image(128, 128)
	soil_grain.generate_mipmaps()
	var grain := ImageTexture.create_from_image(soil_grain)
	var loam := ShaderMaterial.new()
	loam.shader = SOIL
	loam.set_shader_parameter("grain",grain)
	loam.set_shader_parameter("first_cart", Vector2(Route.FIRST_CART.x, Route.FIRST_CART.z))
	loam.set_shader_parameter("food_cart", Vector3(Route.CART_START.x, Route.CART_START.z, Route.CART_END.z))
	var bank := loam.duplicate() as ShaderMaterial
	bank.set_shader_parameter("upright",true)
	for id: String in ["Loam","SplitTrunk","Ravine-1","Ravine1","Hollow","Tangle"]:
		var original := layout.get_node_or_null(id)
		if original != null:
			for child: Node in original.get_children():
				if child is MeshInstance3D:
					var mesh := child as MeshInstance3D
					if id.begins_with("Ravine"):
						# Replace the box wall's silhouette with the banks. Its body still owns the boundary.
						mesh.hide()
					else:
						mesh.material_override = loam if id == "Loam" else bank
	var shelf := loam.duplicate() as ShaderMaterial
	shelf.set_shader_parameter("shale_shelf", true)
	Bank.dress(root, shelf)
	Fibers.dress(layout)
	var stat := Batch.new()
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
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.94
	stat.commit(root,{&"stone":mat})
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("302e29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c3c4ac")
	env.ambient_light_energy = 0.67
	var air := WorldEnvironment.new()
	air.environment=env
	root.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-51,29,0)
	sun.light_color = Color("e7d5b1")
	sun.light_energy = 0.98
	sun.shadow_enabled = AshEnvQuality.level()!=AshEnvQuality.LOW
	sun.directional_shadow_max_distance = 44
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)
	HeroLight.mount(root, Color("d2dcc8"), Color("cca778"), Vector2(0.40, 0.72))
