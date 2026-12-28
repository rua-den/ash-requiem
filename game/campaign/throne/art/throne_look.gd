extends RefCounted
## The court around the stored seal, ward, transfer, order and withdrawal. No second lit window, glowing station,
## wall-sized barrier or interactive prop. The vacant chair beyond the far boundary is not a ninth checkpoint.
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Quarter := preload("res://game/campaign/throne/art/occupied_quarter.gd")
const Marble := preload("res://game/campaign/throne/art/throne_marble.gdshader")
const Pillar := preload("res://game/campaign/veyr/terrain/modules/ashlar_pillar.glb")
const DARK := Color("554c54")
const ASH := Color("857980")
const ROCK := Color("6c6067")
const BRONZE := Color("937b61")
const OLD_GOLD := Color("b19a78")
const VELVET := Color("5d3440")

static func dress(layout: Node3D) -> void:
	if layout.has_node("GalleryOfWithdrawnBanners"): return
	var art := Node3D.new()
	art.name = "GalleryOfWithdrawnBanners"
	layout.add_child(art)
	var stone := ShaderMaterial.new(); stone.shader = Marble
	var side := stone.duplicate() as ShaderMaterial; side.set_shader_parameter("upright",true)
	for id: String in ["CinderMarble","Outer-1","Outer1","Rear","Head"]:
		var collider := layout.get_node_or_null(id)
		if collider != null:
			for child: Node in collider.get_children():
				if child is MeshInstance3D: (child as MeshInstance3D).material_override = stone if id=="CinderMarble" else side
	var b := Batch.new()
	# The high blind arcade stays behind the far rail; the near edge is a low curb so no arch crosses the player's camera.
	for z: float in [-1.0,-13.0,-25.0,-37.0,-49.0]:
		_pilaster(b,Vector3(-8.85,-0.30,z))
		_pilaster(b,Vector3(-8.85,-0.30,z-5.5))
		_lancet(b,Vector3(-8.85,1.35,z-2.75),Vector3.FORWARD,2.75,3.15,ROCK)
		_lancet(b,Vector3(-8.85,1.42,z-2.75),Vector3.FORWARD,2.44,2.75,BRONZE,0.054)
		b.box(&"stone",Vector3(8.48,0.16,z-2.6),Vector3(0.37,0.34,6.4),ROCK)
		for zz: float in [-2.9,-1.9,0.1]:
			b.box(&"stone",Vector3(8.48,0.34,z+zz),Vector3(0.41,0.05,0.07),BRONZE)
	# Buttressed, unlit rooflines beyond the western edge. The ten game-owned living panes are the sole bright city pattern.
	for i: int in 16:
		var p := Vector3(-13.8-0.55*(i%3),-1.3,-48.4+float(i)*1.7)
		var h := 1.75 + 0.52*((i*3)%5)
		b.box(&"stone",p+Vector3.UP*h*0.5,Vector3(1.55,h,1.30),DARK)
		b.limb(&"stone",p+Vector3.UP*h,p+Vector3.UP*(h+0.9+0.28*(i%3)),0.96,0.02,ROCK,4)
	var live := layout.get_node_or_null("SameLitWindows") as Node3D
	if live: _city_window(art,live)
	# The king leaves a *vacant* high-backed bronze chair. Keep it over the back wall, never a prop the player walks through.
	_seat(b,Vector3(0,0,-55.4))
	var mass := StandardMaterial3D.new()
	mass.vertex_color_use_as_albedo=true;mass.vertex_color_is_srgb=true;mass.roughness=0.84
	b.commit(art,{&"stone":mass})
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("292730")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("b4bed0");env.ambient_light_energy=0.67
	var air:=WorldEnvironment.new();air.environment=env;art.add_child(air)
	var rim:=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-57,-24,0)
	rim.light_color=Color("e1d2bd");rim.light_energy=0.84;rim.shadow_enabled=AshEnvQuality.level()!=AshEnvQuality.LOW
	rim.directional_shadow_max_distance=37.0;rim.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL;art.add_child(rim)
	HeroLight.mount(art, Color("cad6e8"), Color("edd9a6"), Vector2(0.52, 0.95))

static func _city_window(art:Node3D,city:Node3D)->void:
	# One real landmark and the same ten lights for the entire fight and the order. The elevated east gallery
	# is in the regular human/ward/transfer/withdrawal camera, not parked above the top of the human-duel view.
	city.basis=Basis(Vector3.UP,PI*0.25)*Basis(Vector3.RIGHT,-0.22)
	for child:Node in city.get_children():
		var pane:=child as MeshInstance3D
		if pane==null:continue
		var mat:=pane.material_override as StandardMaterial3D
		if not mat:continue
		# These front and back blocks used transparent telegraph materials that could sort the opaque-looking
		# backing in FRONT of the emitted panes. Give each of the same actual objects an ordinary depth-writing surface.
		mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		mat.cull_mode=BaseMaterial3D.CULL_BACK
		if mat.emission_enabled:mat.emission_energy_multiplier=0.31
	var frame:=Node3D.new();frame.name="EastCityGallery";art.add_child(frame)
	frame.transform=city.transform
	Quarter.build(frame)

static func _pilaster(b: RefCounted,p:Vector3)->void:
	b.module(&"stone",Pillar,Transform3D(Basis.IDENTITY.scaled_local(Vector3(0.69,1.31,0.64)),p),_stone)
	for y:float in [0.38,1.88,2.52]:
		b.box(&"stone",p+Vector3.UP*y,Vector3(0.68,0.055,0.76),BRONZE)
static func _stone(m:Material)->Color:
	return DARK.lerp(ASH,clampf((m as StandardMaterial3D).albedo_color.get_luminance(),0.1,0.86) if m is StandardMaterial3D else 0.45)
static func _lancet(b:RefCounted,p:Vector3,span:Vector3,half:float,h:float,dye:Color,r:=0.135)->void:
	for s:int in [-1,1]:
		var q:=p+span*half*s
		for i:int in range(1,7):
			var k:=i/6.0
			var next:=p+span*s*half*(1.0-pow(k,1.67))+Vector3.UP*h*k
			b.limb(&"stone",q,next,r,r*(1.0-0.033*k),dye,8)
			q=next
static func _seat(b:RefCounted,at:Vector3)->void:
	b.box(&"stone",at+Vector3(0,0.55,-0.12),Vector3(2.75,1.1,1.68),ROCK)
	b.box(&"stone",at+Vector3(0,1.08,-0.08),Vector3(2.16,0.24,1.44),VELVET)
	b.box(&"stone",at+Vector3(0,2.05,-0.82),Vector3(1.97,2.2,0.25),VELVET)
	for s:int in [-1,1]:
		b.limb(&"stone",at+Vector3(s*1.13,0,-0.79),at+Vector3(s*1.13,3.25,-0.79),0.19,0.115,BRONZE,8)
		b.limb(&"stone",at+Vector3(s*1.07,1.38,0.72),at+Vector3(s*1.07,1.52,-0.77),0.13,0.11,OLD_GOLD,7)
		var p:=at+Vector3(s*0.86,1.16,-0.63)
		b.limb(&"stone",p,p+Vector3(0,2.11,0),0.066,0.05,BRONZE,8)
	_lancet(b,at+Vector3(0,3.10,-0.80),Vector3.RIGHT,1.14,1.18,OLD_GOLD,0.09)
	_lancet(b,at+Vector3(0,2.72,-0.63),Vector3.RIGHT,0.80,0.98,BRONZE,0.049)
