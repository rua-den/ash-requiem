extends RefCounted
## A quadruped made from petrified bark. Its sole aperture is the shell's circular, folded front rim.
## No hurtboxes/HP/steering live here. Real cart feeder IDs drive the three bulges; actual dot phase drives swelling.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const SURFACE := preload("res://game/campaign/gharoth/art/gharoth_bark.gdshader")
const IRON := Color("685b4d")
const DEEP := Color("403a34")
const BARK := Color("897662")
const EDGE := Color("a2947e")
const RIDGE := Color("bbac93")
const WELL := Color("332a27")
const PATH := NodePath("Body/GharothBody")
const KEYS: Array[StringName] = [&"wheel",&"flank",&"high"]

class Carapace extends Node3D:
	var legs: Array[Node3D] = []
	var ribs: Dictionary = {}
	var connected: Array[StringName] = []
	var shutters: Array[Node3D] = []
	var last_world := Vector3.INF
	var stride := 0.0
	var rocking := 0.0
	func _process(delta:float) -> void:
		# The walk is driven by the body's observed travel; idling next to a stationary cart never plays a walk cycle.
		var at:=global_position
		if not last_world.is_finite():
			last_world=at
			return
		var distance:=Vector2(at.x-last_world.x,at.z-last_world.z).length()
		last_world=at
		if distance>0.85: distance=0.0 # respawn/scene heal is not a sprint
		stride+=distance*3.05
		rocking=move_toward(rocking,clampf(distance/maxf(delta,0.001)/3.7,0.0,1.0),delta*6.0)
		for i:int in legs.size():
			legs[i].rotation.x=sin(stride+([0.0,PI,PI,0.0][i] as float))*0.235*rocking

static func dress(body:Node3D) -> void:
	if body.has_node(PATH): return
	var model:=body.get_node_or_null("Body/Model") as AshEnemyModel
	if model==null:
		push_error("Gharoth requires the real elite body.")
		return
	model.hide() # the ordinary standing biped's meshes only; root/Hurtbox/receiver/HUD and attack marks are untouched
	var frame:=Carapace.new()
	frame.name="GharothBody"
	body.get_node("Body").add_child(frame)
	var bark:=ShaderMaterial.new()
	bark.shader=SURFACE
	var rng:=RandomNumberGenerator.new()
	rng.seed=6401
	var form:=Batch.new()
	form.clump(&"stone",Vector3(0,1.32,0.06),Vector3(0.92,0.69,1.20),IRON,rng)
	form.clump(&"stone",Vector3(0,1.16,0.77),Vector3(0.73,0.55,0.94),BARK,rng)
	form.clump(&"stone",Vector3(0,1.46,-0.57),Vector3(0.84,0.53,0.74),DEEP,rng)
	# Layered spalls follow the animal's long axis. Splinters point back, well below the physical warning markers.
	for i:int in 7:
		var z:=-0.74+i*0.33
		var half:=0.66+0.16*cos(z*1.5)
		for side:int in [-1,1]:
			var edge:=Vector3(half*side,1.37-0.055*absf(z),z)
			var ridge:=Vector3(0.23*side,1.99-0.13*absf(z),z+0.12)
			form.limb(&"stone",edge,ridge,0.125,0.19,BARK.lerp(EDGE,0.32 if i%2==0 else 0.14),7)
			form.limb(&"stone",ridge,ridge+Vector3(-side*0.09,0.13,0.28+0.05*(i%3)),0.19,0.018,EDGE,6)
			form.limb(&"stone",edge+Vector3(0,-0.22,0.02),edge+Vector3(0.035*side,0.11,0.22),0.08,0.15,IRON,6)
	form.commit(frame,{&"stone":bark})
	for fore:bool in [true,false]:
		for side:int in [-1,1]:
			_leg(frame,bark,rng,side,fore)
	# The three uptake ribs occupy different regions, not three imitation mouths or damage targets.
	for i:int in 3:
		var id:=KEYS[i]
		var base:Vector3=[Vector3(-0.79,1.09,-0.545),Vector3(0.82,1.22,0.26),Vector3(-0.425,1.73,0.72)][i]
		var anchor:=Node3D.new()
		anchor.name="Rib_"+String(id); frame.add_child(anchor); anchor.position=base
		var ribmat:=ShaderMaterial.new();ribmat.shader=SURFACE
		var rib:=Batch.new()
		rib.clump(&"stone",Vector3.ZERO,Vector3(0.235,0.27,0.42),BARK,rng)
		var side:float=-1.0 if i!=1 else 1.0
		for j:int in 4:
			var z:=-0.32+j*0.20
			rib.limb(&"stone",Vector3(0.11*side,-0.18,z),Vector3(0.17*side,0.045,z+0.048),0.066,0.078,EDGE,6)
			rib.limb(&"stone",Vector3(0.17*side,0.045,z+0.048),Vector3(0.018*side,0.23,z+0.13),0.078,0.033,BARK,6)
		rib.commit(anchor,{&"stone":ribmat})
		frame.ribs[id]=[anchor,ribmat]
	var face:=Node3D.new()
	face.name="SingleRadialMaw"
	frame.add_child(face)
	face.position=Vector3(0,1.27,-0.915)
	face.rotation.x=0.40 # front and subtly upward; not hidden from the regular high player camera
	for open:bool in [false,true]:
		var iris:=Node3D.new()
		iris.name="OpenIris" if open else "ArmoredIris"
		face.add_child(iris)
		_iris(iris,bark,open)
		frame.shutters.append(iris)
	set_exposed(body,false)
	feeds(body,[])

static func _leg(frame:Carapace,bark:Material,rng:RandomNumberGenerator,side:int,front:bool)->void:
	var leg:=Node3D.new()
	leg.name=("%s%s" % ["Fore" if front else "Hind","Left" if side<0 else "Right"])
	frame.add_child(leg); frame.legs.append(leg)
	leg.position=Vector3((0.66 if front else 0.57)*side,1.32 if front else 1.17,-0.48 if front else 0.86)
	var joint:=Vector3((0.39 if front else 0.34)*side,-0.50,0.11 if front else -0.22)
	var ankle:=Vector3((0.56 if front else 0.48)*side,-1.13 if front else -1.00,-0.24 if front else 0.29)
	var paw:=Vector3(ankle.x,-leg.position.y+0.13,ankle.z-0.11)
	var limb:=Batch.new()
	limb.limb(&"stone",Vector3.ZERO,joint,0.31 if front else 0.26,0.215,BARK,9)
	limb.clump(&"stone",joint,Vector3(0.26,0.24,0.245),EDGE,rng)
	limb.limb(&"stone",joint,ankle,0.23,0.14,IRON,8)
	limb.limb(&"stone",joint+Vector3(0.10*side,0.08,-0.05),ankle+Vector3(0.085*side,0,0.015),0.1,0.045,EDGE,5)
	limb.clump(&"stone",paw,Vector3(0.27,0.15,0.245),BARK,rng)
	for j:int in 3:
		var from:=paw+Vector3((j-1)*0.127,0,-0.065)
		var end:=from+Vector3((j-1)*0.094,-0.09,-0.25+j*0.015)
		limb.limb(&"stone",from,end,0.091,0.012,RIDGE,6)
	limb.commit(leg,{&"stone":bark})

static func _iris(parent:Node3D,bark:Material,open:bool)->void:
	var clay:=SurfaceTool.new()
	clay.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PETALS:=12
	var radii:Array[float]=[0.81,0.77,0.67,0.48,0.29 if open else 0.089]
	var depth:Array[float]=[0.02,-0.12,-0.30,-0.44,-0.29 if open else -0.475]
	for i:int in PETALS:
		var a:=TAU*i/PETALS
		for j:int in 4:
			var twist0:=0.66*j/4.0
			var twist1:=0.66*(j+1)/4.0
			var vo:=_rad(a+twist0+0.012,radii[j],depth[j])
			var wo:=_rad(a+twist0+TAU/PETALS-0.012,radii[j],depth[j])
			var vi:=_rad(a+twist1+0.019,radii[j+1],depth[j+1])
			var wi:=_rad(a+twist1+TAU/PETALS-0.019,radii[j+1],depth[j+1])
			var crest:=(vo+wo+vi+wi)*0.25+Vector3.FORWARD*(0.032+0.024*(j%2))
			var dye:=BARK.lerp(RIDGE,0.29+0.13*(i%3))
			_tri(clay,vo,wo,crest,dye.lightened(0.04)); _tri(clay,wo,wi,crest,dye.darkened(0.15))
			_tri(clay,wi,vi,crest,dye.darkened(0.24)); _tri(clay,vi,vo,crest,dye)
		# Inner well, an actual recess behind the unclasped shutters; no luminous eye.
		var ra:=radii[4]
		var az:=a+0.66
		_tri(clay,_rad(az,ra,depth[4]+0.01),_rad(az+TAU/PETALS,ra,depth[4]+0.01),Vector3(0,0,-0.015),WELL)
	var parts:=MeshInstance3D.new()
	parts.name="MawPetals";parts.mesh=clay.commit();parts.material_override=bark;parent.add_child(parts)

static func _rad(a:float,r:float,z:float)->Vector3:
	return Vector3(cos(a)*r,sin(a)*r*0.91,z)
static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,shade:Color)->void:
	var norm:=(c-a).cross(b-a).normalized()
	if norm.z>0: norm=-norm
	for v:Vector3 in [a,b,c]:
		st.set_color(shade);st.set_normal(norm);st.add_vertex(v)

static func set_exposed(body:Node3D,open:bool)->void:
	var skin:=body.get_node_or_null(PATH) as Carapace
	if skin==null:return
	skin.shutters[0].visible=not open;skin.shutters[1].visible=open

static func feeds(body:Node3D,remaining:Array[StringName])->void:
	var skin:=body.get_node_or_null(PATH) as Carapace
	if skin==null:return
	skin.connected.clear()
	for key:StringName in KEYS:
		if remaining.has(key): skin.connected.append(key)
	flow(body,0.0)

static func flow(body:Node3D,phase:float)->void:
	var skin:=body.get_node_or_null(PATH) as Carapace
	if skin==null:return
	var pulse:=smoothstep(0.71,0.95,fposmod(phase,1.0))
	for key:StringName in KEYS:
		var row:Array=skin.ribs[key];var node:=row[0] as Node3D;var dye:=row[1] as ShaderMaterial
		var fed:=skin.connected.has(key)
		var inch:=0.09+0.27*pulse if fed else 0.0
		node.scale=Vector3(1+inch,1+inch*0.82,1+inch*0.20)
		dye.set_shader_parameter("feed",0.20+0.78*pulse if fed else 0.0)
