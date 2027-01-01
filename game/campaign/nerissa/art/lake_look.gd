extends RefCounted
## Dry shale under Kane, dark water round it. Fixed scenery never marks an exit, paints an active tell or casts a collision.
## The challenge (not this shader) owns the interruption of Kane's wrong reflection and every actionable whip/loop/mask.
const Facade := preload("res://game/campaign/nerissa/art/drowned_facade.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const SHALE := preload("res://game/campaign/nerissa/art/lake_shale.gdshader")
const WATER := preload("res://game/campaign/nerissa/art/lake_mirror.gdshader")
const ARCH := preload("res://game/campaign/veyr/terrain/modules/broken_arch.glb")
const PIER := preload("res://game/campaign/veyr/terrain/modules/ashlar_pillar.glb")
const TOWER := preload("res://game/campaign/veyr/terrain/modules/weir_tower.glb")
const MASONRY := preload("res://game/campaign/morthis/art/morthis_stone.gdshader")
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const HeroLook := preload("res://game/campaign/garden/art/garden_look.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const BASALT := Color("5f6876")
const PALE := Color("acb7bc")
const SILL := Color("6b7680")
const MOSS := Color("555c5d")

static func dress(layout: Node3D) -> void:
	if layout.has_node("DrownedShoreArt"):
		return
	var art := Node3D.new()
	art.name = "DrownedShoreArt"
	layout.add_child(art)
	var noise := FastNoiseLite.new()
	noise.seed = 505
	noise.frequency = 0.17
	noise.fractal_octaves = 2
	var tex := ImageTexture.create_from_image(noise.get_seamless_image(256,256))
	var shale := ShaderMaterial.new()
	shale.shader = SHALE
	shale.set_shader_parameter("grain", tex)
	# Keep original colliders and routes. Their editor-box placeholder materials must not survive in a finished shore.
	for name_id: String in ["Shale","DryFooting","TowerPier","WestShore","EastShore","EastShoreFar","Head"]:
		var floor := layout.get_node_or_null(name_id)
		if floor == null: continue
		for original: Node in floor.get_children():
			if not original is MeshInstance3D: continue
			if name_id in ["WestShore","EastShore","EastShoreFar","Head"]:
				(original as MeshInstance3D).hide() # below: battered visible coping at the same impassable waterline
			else:
				var surface := shale.duplicate() as ShaderMaterial
				surface.set_shader_parameter("dry_stone",name_id!="Shale")
				(original as MeshInstance3D).material_override = surface
	var water := MeshInstance3D.new()
	water.name = "OutsideTheFooting"
	var plane := PlaneMesh.new()
	plane.size = Vector2(74,170) # reaches back under the tide wharf (z +65)
	water.mesh = plane
	var surface := _water_material(WATER, tex)
	water.material_override = surface
	water.position = Vector3(0,-0.51,13)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.add_child(water)
	_lighting(art)
	_follow_light(art)
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed=5250
	# These are bounded rocks (layout metres), not the cemetery's six-metre outcrop module.
	# In particular the actor at x=±5.1 and the real grip at ±3.2 remain in open shore/sightline.
	for side:int in [-1,1]:
		for i:int in 26:
			var z:=4.1-i*2.2
			var edge:=Vector3(side*(8.03+rng.randf_range(-0.04,0.15)),0,z)
			var h:=0.66 if i%5==0 and side<0 else 0.41 if i%3==0 else 0.23
			# Nothing stands in the mouth of the east shelf.
			if side>0 and z>Posts.LAKE_MOUTH.x-0.5 and z<Posts.LAKE_MOUTH.y+0.5: h=0.04
			batch.clump(&"base",edge-Vector3.UP*0.035,Vector3(0.48,h,0.95),SILL,rng)
			batch.clump(&"base",edge+Vector3(side*0.45,-0.12,0.61),Vector3(0.60,h*0.81,0.76),BASALT,rng)
	for i:int in 10:
		batch.clump(&"base",Vector3(-7.91+i*1.75,-0.04,-53.05),Vector3(0.92,0.45,0.50),SILL,rng)
	# All tall forms are on the far bank. Each main landmark is reflected under its own foot.
	for spec: Array in [[Vector3(-12.3,-3.1,-36.0),1.34,0.09],[Vector3(0.9,-3.3,-57.2),1.39,-0.075]]:
		var foot: Vector3 = spec[0]
		var big: float = spec[1]
		var transform := Transform3D(Basis(Vector3.BACK,spec[2]).scaled_local(Vector3(big,big,big)),foot)
		batch.module(&"stone",TOWER,transform,_tint)
		var roof := transform*Vector3(0,6.22,0)
		batch.limb(&"stone",roof,roof + Vector3(0.32,2.15*big,0.07),1.29*big,0.025,BASALT.darkened(0.25),6)
	for spec: Array in [[Vector3(-10.8,-1.85,-2.0),1.38,1.51],[Vector3(-10.1,-1.42,-10.4),1.0,1.31],
			[Vector3(-10.7,-2.13,-28.2),1.29,1.62],[Vector3(-11.6,-2.05,-45.3),1.48,1.19],[Vector3(-4.8,-1.55,-56.0),1.1,0.28]]:
		var transform := Transform3D(Basis(Vector3.UP,spec[2]).scaled_local(Vector3.ONE*float(spec[1])),spec[0])
		batch.module(&"stone",ARCH,transform,_tint)
	# Submerged pilings and a broken gutter guide the eye up the dry shore, not around the wrong half of the boss ring.
	for z: float in [3.0,-4.0,-15.4,-23.0,-31.5,-39.0,-49.0]:
		var scale_p := Vector3(0.65,0.60,0.65)
		# A piling under the east shelf would stand up through its floor.
		if not Posts.LAKE_SHELF.grow(0.8).has_point(Vector2(9.35,z)):
			batch.module(&"stone",PIER,Transform3D(Basis(Vector3.BACK,0.06).scaled_local(scale_p),Vector3(9.35,-1.85,z)),_tint)
		for side: float in [-1.0,1.0]:
			var c := Vector3(side*8.45,-0.18,z)
			batch.box(&"stone",c,Vector3(0.65,0.39,4.5),BASALT,0.015*side)
			batch.box(&"stone",c+Vector3(0.10*side,0.022,1.62),Vector3(0.80,0.42,0.55),SILL)
	# A simple, immersed roof vault above the real TowerPier block, not a second blocking body.
	var pier := Vector3(5.8,1.2,-16)
	batch.box(&"stone",pier + Vector3.UP*0.035,Vector3(3.98,0.07,4.98),SILL)
	for i: int in 5:
		batch.box(&"stone",pier + Vector3(0,0.12,-1.9+i*0.95),Vector3(3.6,0.16,0.84),MOSS.lerp(BASALT,float(i%2)*0.5))
	var stone := ShaderMaterial.new()
	stone.shader = MASONRY
	stone.set_shader_parameter("grain_map",tex)
	var bankstone := ShaderMaterial.new()
	bankstone.shader=SHALE
	bankstone.set_shader_parameter("grain",tex)
	bankstone.set_shader_parameter("dry_stone",true)
	batch.commit(art,{&"stone":stone,&"base":bankstone})
	Facade.dress(art, stone, bankstone)

## Dress the route's single existing puddle; harmless/committed ripples and the ghost stay in the challenge.
static func water_imprint(pool: MeshInstance3D) -> void:
	var mark:=ShaderMaterial.new()
	mark.shader=WATER
	mark.set_shader_parameter("imprint",true)
	pool.material_override=mark
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _water_material(shader: Shader, tex: Texture2D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",tex)
	return mat

static func _tint(m: Material) -> Color:
	var value := (m as StandardMaterial3D).albedo_color.get_luminance() if m is StandardMaterial3D else 0.4
	return BASALT.lerp(PALE,clampf(value,0.0,0.82))

static func _lighting(art: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("21343c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bbd4da")
	env.ambient_light_energy = 0.68
	var air := WorldEnvironment.new()
	air.environment = env
	art.add_child(air)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-51,24,0)
	key.light_color = Color("d4e7e9")
	key.light_energy = 0.95
	key.shadow_enabled = AshEnvQuality.level() != AshEnvQuality.LOW
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 44
	art.add_child(key)

## The existing Garden/Morthis camera-relative, non-shadow fill/rim rig.
## Own it under this lake's art only. It follows the live player visually;
## neither the invisible mask nor the true gap is lit or selected by a new rule.
static func _follow_light(art: Node3D) -> void:
	var look := HeroLook.new()
	look.hero_fill = Color("c7d9e9")
	look.hero_fill_energy = 1.24
	look.hero_back = Color("d6ddbf")
	look.hero_back_energy = 1.66
	look.hero_plate_metallic_cap = 0.42
	var hero := HeroLight.new()
	hero.name = "LakeHeroLight"
	art.add_child(hero)
	hero.setup(look)
