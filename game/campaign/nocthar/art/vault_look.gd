extends RefCounted
## Parallel pillars, low lamp housings, and quiet slate beneath the trial. No imitation footprints,
## extra attack marks, or independent blackouts. The five fixed lamps respond only to the actual shutter fraction.
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Batch:=preload("res://game/campaign/garden/art/garden_batch.gd")
const SURFACE:=preload("res://game/campaign/nocthar/art/vault_slate.gdshader")
const COLUMN:=preload("res://game/campaign/veyr/terrain/modules/ashlar_pillar.glb")
const ARCH:=preload("res://game/campaign/veyr/terrain/modules/broken_arch.glb")
const PUMICE:=Color("847b76")
const NIGHT:=Color("544e50")
const ANGLE:=Color("9b8d7b")
const COPPER:=Color("9c8067")
const NAME:="VaultOfAsh"
const LAMPS:="shutter_driven_lights"

static func dress(layout:Node3D)->void:
	if layout.has_node(NAME):return
	var art:=Node3D.new();art.name=NAME;layout.add_child(art)
	var noise:=FastNoiseLite.new();noise.seed=702;noise.frequency=0.21;noise.fractal_octaves=3
	var grain:=ImageTexture.create_from_image(noise.get_seamless_image(128,128))
	var paving:=ShaderMaterial.new();paving.shader=SURFACE;paving.set_shader_parameter("grit",grain)
	var wall:=paving.duplicate() as ShaderMaterial;wall.set_shader_parameter("wall",true)
	var b:=Batch.new()
	for item:Node in layout.get_children():
		if not item is StaticBody3D:continue
		var solid:=item as StaticBody3D
		var label:=String(item.name)
		if label.begins_with("Pier"):
			for child:Node in solid.get_children():
				if child is MeshInstance3D:(child as MeshInstance3D).hide()
			_column(b,Vector3(solid.position.x,0,solid.position.z))
		elif label in ["Slate","Side1","Side-1","Rear","Apse"]:
			for child:Node in solid.get_children():
				if child is MeshInstance3D:(child as MeshInstance3D).material_override=paving if label=="Slate" else wall
	# The only large arches sit behind the far colonnade / apse; nothing crosses the player's camera or the three heel lanes.
	for z:float in [-9.2,-20.0,-33.2,-45.2]:
		var at:=Vector3(-9.65,-0.85,z)
		b.module(&"stone",ARCH,Transform3D(Basis(Vector3.UP,PI/2).scaled_local(Vector3(1.36,1.19,0.79)),at),_ash)
	for x:float in [-4.5,0.0,4.5]:
		b.module(&"stone",ARCH,Transform3D(Basis.IDENTITY.scaled(Vector3(0.92,1.0,0.8)),Vector3(x,-0.35,-55.8)),_ash)
	# The balcony note sits at +5.2,-22: a restrained stone rail behind—not over—the object's front approach.
	var balcony:=Vector3(6.48,0,-22.0)
	b.box(&"stone",balcony+Vector3(0,0.63,0),Vector3(0.15,0.09,3.25),ANGLE)
	for zz:float in [-1.44,0.0,1.44]:
		b.limb(&"stone",balcony+Vector3(0,0,zz),balcony+Vector3(0,0.61,zz),0.085,0.06,PUMICE,6)
	var standard:=StandardMaterial3D.new();standard.vertex_color_use_as_albedo=true;standard.vertex_color_is_srgb=true;standard.roughness=0.89
	b.commit(art,{&"stone":standard})
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("212332")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("acb7d0");env.ambient_light_energy=0.64
	var air:=WorldEnvironment.new();air.environment=env;art.add_child(air)
	var sky:=DirectionalLight3D.new();sky.rotation_degrees=Vector3(-55,-22,0);sky.light_color=Color("c4cee4");sky.light_energy=0.78
	sky.shadow_enabled=AshEnvQuality.level()!=AshEnvQuality.LOW;sky.directional_shadow_max_distance=36;sky.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL;art.add_child(sky)
	HeroLight.mount(art, Color("c6d6f1"), Color("c3a9d8"), Vector2(0.40, 0.79))
	# Use the exact live shutter pane transforms; a stale center/endroom hardcode would leak the wrong light during a blackout.
	var sources:Array[OmniLight3D]=[]
	if "shutters" in layout:
		for pane:MeshInstance3D in layout.get("shutters"):
			var flame:=OmniLight3D.new()
			flame.name="ShutterLight";flame.position=art.to_local(pane.global_position)+Vector3.UP*0.13
			flame.light_color=Color("e3ad72");flame.light_energy=1.13;flame.omni_range=4.6
			flame.shadow_enabled=false;art.add_child(flame,true);sources.append(flame)
	art.set_meta(LAMPS,sources)
	art.set_meta(&"air",env)
	light(layout,1.0)

static func light(layout:Node3D,fraction:float)->void:
	var art:=layout.get_node_or_null(NAME)
	if not art or not art.has_meta(LAMPS):return
	var gain:=clampf(fraction,0.0,1.0)
	var air:=art.get_meta(&"air") as Environment
	air.ambient_light_energy=lerpf(0.51,0.64,gain)
	for lamp:OmniLight3D in art.get_meta(LAMPS):
		lamp.light_energy=1.13*gain

static func _column(b:RefCounted,at:Vector3)->void:
	# The collision is 0.7×2.8×0.85 m. Our 2.8m plinth never covers a second route socket.
	b.module(&"stone",COLUMN,Transform3D(Basis.IDENTITY.scaled(Vector3(0.52,1.21,0.62)),at),_ash)
	for y:float in [0.14,2.45,2.68]:
		b.box(&"stone",at+Vector3.UP*y,Vector3(0.72,0.072,0.84),COPPER.darkened(0.16))

static func _ash(m:Material)->Color:
	var tone:float=(m as StandardMaterial3D).albedo_color.get_luminance() if m is StandardMaterial3D else 0.4
	return NIGHT.lerp(PUMICE,clampf(tone,0,1))
