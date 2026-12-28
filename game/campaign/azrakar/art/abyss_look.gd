extends RefCounted
## Tilted fossil colonnades and rising ash; no decorative hands, falling shadows, historical slab or additional seal slots.
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const MercyFigures:=preload("res://game/campaign/azrakar/art/mercy_figures.gd")
const Batch:=preload("res://game/campaign/garden/art/garden_batch.gd")
const SOIL:=preload("res://game/campaign/azrakar/art/abyss_floor.gdshader")
const ROCK:=preload("res://game/campaign/azrakar/art/abyss_rock.gdshader")
const NIGHT:=Color("62545a")
const CLAY:=Color("836f68")
const RUIN:=Color("9c897a")

static func dress(layout:Node3D)->void:
	if layout.has_node("TheFirstAbyss"):return
	var art:=Node3D.new();art.name="TheFirstAbyss";layout.add_child(art)
	var rng:=RandomNumberGenerator.new();rng.seed=809
	var noise:=FastNoiseLite.new();noise.seed=833;noise.frequency=0.19;noise.fractal_octaves=3
	var sediment:=ShaderMaterial.new();sediment.shader=SOIL;sediment.set_shader_parameter("scree",ImageTexture.create_from_image(noise.get_seamless_image(128,128)))
	var b:=Batch.new()
	for c:Node in layout.get_children():
		if not c is StaticBody3D:continue
		var slot:=c as StaticBody3D;var id:=String(c.name)
		if id.begins_with("Pillar"):
			for obj:Node in c.get_children():
				if obj is MeshInstance3D:(obj as MeshInstance3D).hide()
			_pylon(b,Vector3(slot.position.x,0,slot.position.z),2.26,0.49,0.21*signf(-slot.position.x),rng)
		elif id in ["AshStone","Cliff-1","Cliff1","Rear","CrownDoor","Rib"]:
			for obj:Node in c.get_children():
				if obj is MeshInstance3D:(obj as MeshInstance3D).material_override=sediment
	for z:float in [3.0,-6.0,-12.4,-20.2,-27.5,-35.0,-41.6,-49.4,-56.0]:
		# Beyond the real western wall: tall, inward leaning pillars against the abyss, never near the rescue lane.
		_pylon(b,Vector3(-11.3-rng.randf_range(0,1.8),-0.93,z),rng.randf_range(4.8,7.2),rng.randf_range(0.67,0.89),1.32,rng)
		_pylon(b,Vector3(10.22,-0.43,z-0.5),rng.randf_range(0.91,1.70),0.67,-0.15,rng)
	for s:int in [-1,1]:
		for i:int in 17:
			var p:=Vector3(s*(8.41+rng.randf_range(0,0.64)),-0.17,3.8-i*3.66)
			b.clump(&"stone",p,Vector3(rng.randf_range(0.56,0.84),rng.randf_range(0.24,0.59),1.23),NIGHT,rng)
	var rock:=ShaderMaterial.new();rock.shader=ROCK;b.commit(art,{&"stone":rock})
	# A few pieces of ordinary ash drift UP as the paired palms approach, not down onto the warning shadow.
	var dust:=CPUParticles3D.new();dust.name="AshRising";dust.amount=26;dust.lifetime=3.25;dust.preprocess=2.1
	dust.position=Vector3(-2.2,0.19,-6);dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;dust.emission_box_extents=Vector3(2.2,0.17,1.5)
	dust.direction=Vector3.UP;dust.spread=8.0;dust.gravity=Vector3(0,0.07,0);dust.initial_velocity_min=0.48;dust.initial_velocity_max=0.81
	var flake:=BoxMesh.new();flake.size=Vector3(0.047,0.081,0.042)
	var mote:=StandardMaterial3D.new();mote.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mote.albedo_color=Color("a79a89");flake.material=mote
	dust.mesh=flake;dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;art.add_child(dust)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("30252a");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9abba");env.ambient_light_energy=0.67
	var air:=WorldEnvironment.new();air.environment=env;art.add_child(air)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-50,29,0);sun.light_color=Color("eeb294");sun.light_energy=1.05
	sun.shadow_enabled=AshEnvQuality.level()!=AshEnvQuality.LOW;sun.directional_shadow_max_distance=44;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL;art.add_child(sun)
	HeroLight.mount(art, Color("d6c2d9"), Color("f4a17e"), Vector2(0.44, 0.90))

static func _pylon(b:RefCounted,base:Vector3,h:float,r:float,lean:float,rng:RandomNumberGenerator)->void:
	var last:=base;var prev:=r*1.08
	for j:int in 4:
		var u:float=(j+1)/4.0
		var top:=base+Vector3(lean*u*u,h*u,0.09*sin(u*2.85))
		var rad:float=r*(1.0-0.33*u)
		b.limb(&"stone",last,top,prev,rad,CLAY.lerp(RUIN,0.08+0.09*(j%2)),8)
		b.limb(&"stone",top-Vector3.UP*0.072,top+Vector3.UP*0.032,rad*1.1,rad*1.10,NIGHT,8)
		prev=rad;last=top
	for i:int in 4:
		var a:=i*TAU/4.0+0.23
		var root:=base+Vector3(cos(a)*r*0.79,0.02,sin(a)*r*0.79)
		b.limb(&"stone",root,root+Vector3(cos(a)*r*0.62,h*rng.randf_range(0.24,0.48),sin(a)*r*0.23),r*0.22,0.053,CLAY,5)

static func dress_soldier(actor:Node3D)->void: MercyFigures.soldier(actor)
static func dress_palm(model:Node3D,side:int=-1)->void: MercyFigures.palm(model,side)
