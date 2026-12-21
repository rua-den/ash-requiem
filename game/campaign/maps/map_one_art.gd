extends RefCounted
## Veyr, map I: the Masons' Causeway. The paving leads to the breached North Weir.
## Entirely original geometry, seeded once per entry, batched by surface. No simulation
## nodes, collision, external assets, frame callbacks or gameplay-dependent lighting.

class Stonework:
	extends RefCounted

	# Clockwise-wound geometry; outward normals are independent of transform/axis.
	var solid := SurfaceTool.new()
	var glow := SurfaceTool.new()
	var current := Transform3D.IDENTITY

	func _init() -> void:
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		glow.begin(Mesh.PRIMITIVE_TRIANGLES)

	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, tint: Color, lit: bool = false) -> void:
		var surface: SurfaceTool = glow if lit else solid
		var normal: Vector3 = current.basis * outward.normalized()
		var vertices: Array[Vector3] = [a,b,c,a,c,d]
		if (b - a).cross(c - a).dot(outward) > 0.0:
			vertices = [a,d,c,a,c,b]
		for point: Vector3 in vertices:
			surface.set_normal(normal)
			surface.set_color(tint)
			surface.add_vertex(current * point)

	func block(pos: Vector3, size: Vector3, tint: Color, lit: bool = false) -> void:
		var l: Vector3 = pos - size * 0.5
		var h: Vector3 = pos + size * 0.5
		var a := Vector3(l.x,l.y,l.z)
		var b := Vector3(h.x,l.y,l.z)
		var c := Vector3(h.x,l.y,h.z)
		var d := Vector3(l.x,l.y,h.z)
		var e := Vector3(l.x,h.y,l.z)
		var f := Vector3(h.x,h.y,l.z)
		var g := Vector3(h.x,h.y,h.z)
		var k := Vector3(l.x,h.y,h.z)
		face(e,f,g,k,Vector3.UP,tint,lit)
		face(b,c,g,f,Vector3.RIGHT,tint,lit)
		face(a,b,f,e,Vector3.FORWARD,tint,lit)
		face(d,c,g,k,Vector3.BACK,tint,lit)
		face(d,a,e,k,Vector3.LEFT,tint,lit)
		face(a,b,c,d,Vector3.DOWN,tint,lit)

	func plaque(x: float, z: float, w: float, length: float, tint: Color) -> void:
		# Horizontal diamond inlays are paint set into the road, never raised obstacles.
		var y := 0.012
		face(Vector3(x-w,y,z),Vector3(x,y,z-length),Vector3(x+w,y,z),
			Vector3(x,y,z+length),Vector3.UP,tint)

	func finish(parent: Node3D) -> void:
		var rock := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = STONE_SURFACE
		rock.shader = shader
		var grain := FastNoiseLite.new()
		grain.seed = 7331
		grain.frequency = 0.043
		grain.fractal_octaves = 3
		var pattern := grain.get_seamless_image(128,128)
		pattern.generate_mipmaps()
		rock.set_shader_parameter("stone_grain", ImageTexture.create_from_image(pattern))
		solid.set_material(rock)
		solid.index()
		var masonry := MeshInstance3D.new()
		masonry.name = "CausewayMasonry"
		masonry.mesh = solid.commit()
		parent.add_child(masonry)
		# Unshaded faces are the small coloured panes of original beacon lanterns,
		# not point lights. No dynamic shadow cost per lamp.
		var glass := StandardMaterial3D.new()
		glass.vertex_color_use_as_albedo = true
		glass.vertex_color_is_srgb = true
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.set_material(glass)
		glow.index()
		var panes := MeshInstance3D.new()
		panes.name = "WeirLanternGlass"
		panes.mesh = glow.commit()
		panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(panes)

	# Baked-once tile noise, then three filtered texture lookups across the complete
	# static sculpture. Distinct dry crowns, damp cart ruts and tide marks, rather
	# than uniformly lit box colours. Identical coordinates for every renderer.
	const STONE_SURFACE := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D stone_grain : repeat_enable, filter_linear_mipmap;
varying vec3 local_position;
varying vec3 stone_normal;
void vertex() {
	local_position = VERTEX;
	stone_normal = NORMAL;
}
void fragment() {
	vec3 n = abs(stone_normal);
	vec2 uv = n.y > 0.60 ? local_position.xz : (n.x > n.z ? local_position.zy : local_position.xy);
	float patch = texture(stone_grain, uv * 0.064 + vec2(0.16,0.38)).r;
	float grain = texture(stone_grain, uv * 0.56 + vec2(0.2)).r;
	float fleck = texture(stone_grain, uv * 2.55).r;
	vec3 pigment = COLOR.rgb;
	float ash = 0.63 + 0.37 * patch + 0.24 * grain + 0.07 * fleck;
	// Two broad wheel ruts worn through the middle of the causeway.
	float rut = (1.0 - smoothstep(0.08,0.40,abs(abs(local_position.x)-1.34)))
			* (1.0 - smoothstep(0.04,0.20,abs(local_position.y))) * smoothstep(0.25,0.68, patch);
	// Repeated inundation has darkened the base of the walls and raised stones.
	float tide = (1.0-smoothstep(0.05,1.20,local_position.y)) * (1.0-n.y);
	float fissure = (1.0-smoothstep(0.015,0.085,abs(grain*0.68+patch*0.32-0.52)))
			* smoothstep(0.44,0.68,patch);
	vec3 rgb = pow(pigment,vec3(1.17)) * ash * (0.81 - 0.20*rut - 0.20*tide - 0.045*fissure);
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	ROUGHNESS = 0.91-0.17*rut-0.13*tide;
	SPECULAR = 0.18;
}
"""

const MORTAR := Color("#303b40")
const BASALT := Color("#445258")
const SHADE := Color("#566972")
const LIMESTONE := Color("#93a3a3")
const COPPER := Color("#af7d4c")
const VERDIGRIS := Color("#4f8179")
const IRON := Color("#37434a")
const LAMP := Color("#ffcb83")

static func build(parent: Node3D) -> void:
	if parent == null or parent.has_node("VeyrCauseway"):
		return
	# Preserve the arena's original physics. Substitute visuals only on its four
	# wall bodies and floor; never recursively hide children of the player or enemies.
	var arena: Node = parent if parent.has_node("Floor") else parent.get_parent()
	if arena != null:
		for name: String in ["Floor","WallN","WallS","WallE","WallW"]:
			var body: Node = arena.get_node_or_null(name)
			if body is StaticBody3D:
				for child: Node in body.get_children():
					if child is MeshInstance3D:
						(child as MeshInstance3D).visible = false
	var root := Node3D.new()
	root.name = "VeyrCauseway"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90264
	var s := Stonework.new()
	_paving(s,rng)
	_north_weir(s)
	_west_aqueduct(s)
	_edge_caps(s)
	s.finish(root)
	_light(root)

static func _paving(s: Stonework, rng: RandomNumberGenerator) -> void:
	# A sunken ashlar road with a central pale traffic-worn spine, twin drainage
	# channels, and a finer paving rhythm near the old gate. Always flat at y=0.
	s.block(Vector3(0,-0.18,0),Vector3(25.1,0.30,25.1),MORTAR)
	var tones: Array[Color] = [Color("#626e70"),Color("#687375"),Color("#737c7c"),Color("#5d6a6d")]
	var carriage: Array[Color] = [Color("#8a8d84"),Color("#87897e"),Color("#7b8079"),Color("#7d827d")]
	var segments: Array[Vector2] = [Vector2(-12.25,-3.52),Vector2(-3.29,3.29),Vector2(3.52,12.25)]
	for row in range(24):
		var z: float = -12.24 + row * 1.02
		for band in range(3):
			var first: float = segments[band].x
			var last: float = segments[band].y
			var x: float = first
			while x < last - 0.02:
				var step: float = rng.randf_range(1.40,2.45) if band != 1 else rng.randf_range(1.60,2.75)
				if is_equal_approx(x,first) and row % 2 == 1:
					step *= 0.59
				var end: float = minf(x + step,last)
				if last - end < 0.42:
					end = last
				var tone: Color = (carriage if band == 1 else tones)[rng.randi_range(0,3)]
				var lo := Vector3(x + 0.022,0,z + 0.018)
				var hi := Vector3(end - 0.022,0,z + 1.005)
				# Two clipped corners catch light without a dense noise shader.
				var chip: float = minf(rng.randf_range(0.035,0.17),(hi.x-lo.x)*0.2)
				var a := Vector3(lo.x,0,lo.z+chip)
				var b := Vector3(lo.x+chip,0,lo.z)
				var c := Vector3(hi.x,0,lo.z)
				var d := Vector3(hi.x,0,hi.z-chip)
				var e := Vector3(hi.x-chip,0,hi.z)
				var f := Vector3(lo.x,0,hi.z)
				s.face(a,b,c,d,Vector3.UP,tone)
				s.face(a,d,e,f,Vector3.UP,tone)
				x = end
	# Municipal maker's seal: a broken bridge with three tide lines, inlaid in the
	# paving rather than a circular target (rings are reserved for combat cues).
	for q in range(4):
		var angle_a: float = PI*(q+0.06)/4.0
		var angle_b: float = PI*(q+0.94)/4.0
		var near_pt := Vector3(cos(angle_a),0,-sin(angle_a))
		var far_pt := Vector3(cos(angle_b),0,-sin(angle_b))
		var mark := Vector3(0,0.013,0.57)
		s.face(mark+near_pt*0.71,mark+near_pt*0.85,mark+far_pt*0.85,mark+far_pt*0.71,
			Vector3.UP,Color("#615e52"))
	for i in range(3):
		s.block(Vector3(0,0.007,0.71+i*0.16),Vector3(1.25-i*0.30,0.01,0.06),Color("#686656"))
	# Copper distance markers and regularly spaced drainage grates at road edge.
	for sign: int in [-1,1]:
		var x: float = 3.405 * sign
		s.block(Vector3(x,-0.010,0),Vector3(0.20,0.022,24.48),Color("#445555"))
		for i in range(60):
			s.block(Vector3(x,0.003,-12.0+i*0.404),Vector3(0.212,0.009,0.045),Color("#71837e"))
		for i in range(5):
			s.plaque(x*0.87,-9.3+i*4.5,0.115,0.25,COPPER.darkened(0.12))

static func _arch(s: Stonework, radius: float, spring: float, thickness: float, depth: float, count: int, start: int, end: int) -> void:
	# Independent wedge stones, including soffits and exposed break faces. Piers are
	# separate so the missing eastern span is recognisable from the gameplay camera.
	for i in range(start,end):
		var a: float = PI * i / count + 0.007
		var b: float = PI * (i+1) / count - 0.007
		var rr: float = radius + thickness + (0.13 if i == count/2 else 0.0)
		var tint: Color = LIMESTONE.lerp(SHADE,0.14 * (i%4))
		var corners: Array[Vector3] = [
			Vector3(cos(a)*radius,spring+sin(a)*radius,depth/2),
			Vector3(cos(b)*radius,spring+sin(b)*radius,depth/2),
			Vector3(cos(b)*rr,spring+sin(b)*rr,depth/2),
			Vector3(cos(a)*rr,spring+sin(a)*rr,depth/2)]
		var delta := Vector3(0,0,-depth)
		var radial := Vector3(cos((a+b)*0.5),sin((a+b)*0.5),0)
		s.face(corners[0],corners[1],corners[2],corners[3],Vector3.BACK,tint)
		s.face(corners[0]+delta,corners[1]+delta,corners[2]+delta,corners[3]+delta,Vector3.FORWARD,tint)
		s.face(corners[0],corners[1],corners[1]+delta,corners[0]+delta,-radial,tint.darkened(0.1))
		s.face(corners[3],corners[2],corners[2]+delta,corners[3]+delta,radial,tint)
		s.face(corners[0],corners[3],corners[3]+delta,corners[0]+delta,Vector3(sin(a),-cos(a),0),tint)
		s.face(corners[1],corners[2],corners[2]+delta,corners[1]+delta,Vector3(-sin(b),cos(b),0),tint)

static func _pier(s: Stonework, x: float, height: float, width: float, depth: float) -> void:
	s.block(Vector3(x,0.22,0),Vector3(width+0.48,0.44,depth+0.48),BASALT)
	for i in range(4):
		var h: float = (height-0.43)/4.0
		s.block(Vector3(x,0.43+h*(i+0.5),0),Vector3(width,h-0.025,depth),SHADE.lerp(LIMESTONE,0.08*(i%3)))
	s.block(Vector3(x,height-0.03,0),Vector3(width+0.32,0.20,depth+0.30),LIMESTONE)

static func _lantern(s: Stonework, base: Vector3, height: float) -> void:
	s.block(base+Vector3(0,0.10,0),Vector3(0.46,0.2,0.46),BASALT)
	s.block(base+Vector3(0,height*0.50,0),Vector3(0.14,height,0.14),IRON)
	s.block(base+Vector3(0,height,0),Vector3(0.54,0.12,0.54),COPPER)
	s.block(base+Vector3(0,height+0.29,0),Vector3(0.35,0.49,0.35),LAMP,true)
	for side: int in [-1,1]:
		for front: int in [-1,1]:
			s.block(base+Vector3(side*0.172,height+0.29,front*0.172),Vector3(0.038,0.52,0.038),IRON)
	s.block(base+Vector3(0,height+0.57,0),Vector3(0.55,0.10,0.55),VERDIGRIS)
	s.block(base+Vector3(0,height+0.71,0),Vector3(0.29,0.18,0.29),COPPER)

static func _north_weir(s: Stonework) -> void:
	var center := Vector3(0,0,-13.12)
	s.current = Transform3D(Basis.IDENTITY,center)
	for side: int in [-1,1]:
		_pier(s,side*2.68,2.63,0.94,1.76)
		_lantern(s,Vector3(side*3.88,0,0.68),2.22)
		# Sloped-wing buttress stepped into the ground like a canal lock.
		for i in range(3):
			var h: float = 1.84 - 0.44*i
			s.block(Vector3(side*(3.75+0.72*i),h/2,-0.3),Vector3(0.79,h,1.82),BASALT)
			s.block(Vector3(side*(3.75+0.72*i),h,-0.3),Vector3(0.82,0.14,1.94),SHADE)
	_arch(s,2.19,2.63,0.96,1.65,13,0,13)
	# Bond-stone facing in aged copper inside the larger arch, not a glowing portal.
	s.current.origin = center+Vector3(0,0,0.82)
	_arch(s,2.21,2.63,0.16,0.14,13,0,13)
	s.current.origin = Vector3(0,0,-18.1)
	for side: int in [-1,1]:
		_pier(s,side*2.38,2.20,0.76,1.15)
	_arch(s,2.04,2.20,0.63,1.08,11,0,11)
	s.current = Transform3D.IDENTITY
	# The continuation is visible *through* the open arch, never a painted door.
	s.block(Vector3(0,-0.24,-17.2),Vector3(5.9,0.46,10),SHADE)
	for i in range(5):
		s.block(Vector3(0,0.012,-12.8-i*1.4),Vector3(5.5,0.055,0.14),BASALT)

static func _west_aqueduct(s: Stonework) -> void:
	# Ruined west aqueduct runs along -X, leaving both near sides open to the +X/+Z camera.
	var turned := Basis(Vector3.UP,PI*0.5)
	for i in range(3):
		var z: float = -8.1 + i*5.45
		s.current = Transform3D(turned,Vector3(-13.85,0,z))
		_pier(s,-2.72,2.12,0.85,1.48)
		if i == 0:
			_pier(s,2.72,2.12,0.85,1.48)
		if i != 2:
			_arch(s,2.29,2.12,0.73,1.32,11,0,11)
			s.block(Vector3(0,5.18,0),Vector3(5.45,0.21,1.53),SHADE)
			s.block(Vector3(0,5.38,0),Vector3(5.45,0.18,1.69),VERDIGRIS)
		else:
			_arch(s,2.29,2.12,0.73,1.32,11,0,2)
			_arch(s,2.29,2.12,0.73,1.32,11,7,11)
	s.current = Transform3D.IDENTITY
	# Fallen keystone fragments and spare slabs tell which span collapsed. All are
	# outboard of the collision envelope; not hazards or blocking set dressing.
	for j in range(8):
		var jf := float(j)
		var pos_r := Vector3(-12.97-0.72*(j%3),0.18+0.09*(j%2),1.2+jf*0.70)
		s.current = Transform3D(Basis(Vector3.UP,jf*0.82),pos_r)
		s.block(Vector3.ZERO,Vector3(0.63+0.20*(j%3),0.34+0.16*(j%2),0.79),LIMESTONE.lerp(BASALT,0.42))
	s.current = Transform3D.IDENTITY
	# Distant ash roofs supply a jagged skyline; each is a ridge, never a box roof.
	for i in range(6):
		var pos := Vector3(-17.6-2.1*(i%2),0,-12.8+5.15*i)
		var h: float = 2.8+0.64*((i+1)%4)
		var tint := Color("#4b5358").lerp(Color("#596065"),float(i%3)/3.0)
		s.block(pos+Vector3(0,h/2,0),Vector3(4.0,h,4.14),tint)
		var left: Vector3 = pos+Vector3(-2.3,h,0)
		var right: Vector3 = pos+Vector3(2.3,h,0)
		var ridge: Vector3 = pos+Vector3(-0.32,h+1.96,0)
		var v := Vector3(0,0,2.36)
		s.face(left-v,left+v,ridge+v,ridge-v,Vector3(-0.85,1,0),BASALT)
		s.face(right-v,right+v,ridge+v,ridge-v,Vector3(0.77,1,0),SHADE)
		s.face(left+v,ridge+v,right+v,left+v,Vector3.BACK,BASALT)
		s.face(left-v,ridge-v,right-v,left-v,Vector3.FORWARD,BASALT)
		s.block(pos+Vector3(-0.32,h+1.99,0),Vector3(0.2,0.13,4.79),VERDIGRIS)
		s.block(pos+Vector3(0.95,h+1.22,-0.88),Vector3(0.48,2.22,0.49),SHADE)
		# Roofing courses, moulded eaves and paired recessed false shutters on the
		# camera-facing facade give these silhouette buildings a human scale.
		for course in range(1,6):
			var amount: float = course/6.0
			var pt: Vector3 = right.lerp(ridge,amount)
			s.block(pt,Vector3(0.095,0.08,4.76),BASALT)
		s.block(pos+Vector3(2.02,h-0.035,0),Vector3(0.23,0.18,4.49),VERDIGRIS)
		for side: int in [-1,1]:
			var frame: Vector3 = pos+Vector3(2.018,h*0.57,0.95*side)
			s.block(frame,Vector3(0.08,0.98,0.62),IRON)
			s.block(frame+Vector3(0.06,0.46,0),Vector3(0.09,0.09,0.78),LIMESTONE)
			s.block(frame+Vector3(0.06,-0.49,0),Vector3(0.10,0.08,0.77),SHADE)
			s.block(frame+Vector3(0.042,0,0),Vector3(0.05,0.90,0.071),VERDIGRIS)

static func _edge_caps(s: Stonework) -> void:
	for i in range(12):
		var along: float = -11.0+2.0*i
		for side: int in [-1,1]:
			for axis in range(2):
				if axis == 1 and side == -1 and absf(along) <= 2.1:
					continue # mouth of the north weir
				var h: float = 0.35 if side > 0 else 0.66
				var p := Vector3(12.09*side,0,along) if axis == 0 else Vector3(along,0,12.09*side)
				var broad := Vector3(0.46,h,1.95) if axis == 0 else Vector3(1.95,h,0.46)
				s.block(p+Vector3.UP*h*0.50,broad,BASALT)
				broad.y = 0.065
				s.block(p+Vector3.UP*h,broad+Vector3(0.042,0,0.042),SHADE)
	for z: float in [-6.15,5.5]:
		_lantern(s,Vector3(-12.55,0,z),1.80)
	# Far ground around the street, under all buildings. No collision or playable area.
	s.block(Vector3(0,-0.93,0),Vector3(115,0.25,115),Color("#41484a"))
	# Both weir and roof foundations meet the outboard embankment; no hanging
	# buildings or floating heels when a player walks to the northern camera limit.
	s.block(Vector3(-18.4,-0.44,0),Vector3(12.5,0.87,36.0),BASALT)
	s.block(Vector3(1.5,-0.44,-16.6),Vector3(29.0,0.87,9.0),BASALT)

static func _light(parent: Node3D) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#697b83")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c9d9e5")
	environment.ambient_light_energy = 0.63
	environment.ambient_light_sky_contribution = 0.0
	environment.fog_enabled = true
	environment.fog_density = 0.004
	environment.fog_light_color = Color("#83989d")
	var world := WorldEnvironment.new()
	world.name = "VeyrMorning"
	world.environment = environment
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "WeirDaybreak"
	sun.light_color = Color("#ffe4ba")
	sun.light_energy = 0.88
	sun.rotation_degrees = Vector3(-64,-28,0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 34
	parent.add_child(sun)
