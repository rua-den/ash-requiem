extends RefCounted
## Map 02 • Cinder Bellfoundry. Original, static Godot scenery for the Varkhan encounter.
## The arena controller owns all physics, camera, actors and progression. All raised
## scenery stays outside its 24 m square so the iron mold beneath Kane is truly traversable.
## Names and anchors below are intentional extension points for the authored map.

const ART_NAME := &"CinderBellfoundryArt"
const HALF := 12.0
const BELL_ANCHOR := Vector3(1.5, 0.0, -15.2)
const FLOOR_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx;
varying vec2 foundry_xz;
void vertex() { foundry_xz = VERTEX.xz; }
float ink(float d, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(d));
}
float ruled_segment(vec2 p, vec2 a, vec2 b) {
	vec2 u = b-a;
	return length(p-a-u*clamp(dot(p-a,u)/dot(u,u),0.0,1.0));
}
void fragment() {
	vec2 p = foundry_xz;
	float aa = max(0.0125, 0.75 * length(fwidth(p)));
	float r = length(p);
	float theta = atan(p.y, p.x + 0.000001);
	float edge = max(abs(p.x), abs(p.y));
	// A sand-cast bell mold at full scale: stepped castings with interrupted joins.
	// No pulsing rings/no hazard-red. Neutral center leaves combat warnings distinct.
	float collar = smoothstep(4.64, 4.66 + aa, r) * (1.0 - smoothstep(5.28, 5.30 + aa, r));
	float embossed = ink(r - 4.73, 0.027, aa) + ink(r - 5.19, 0.034, aa);
	float section_join = abs(sin(theta * 8.0)) * max(r, 0.001);
	float wedges = ink(section_join, 0.10, aa) * collar;
	float inner_disk = (1.0 - smoothstep(4.46, 4.48 + aa, r));
	float square_band = ink(edge - 10.95, 0.034, aa);
	vec2 board = p + vec2(1.45 * mod(floor((p.y + 1.5) / 3.0),2.0),1.5);
	vec2 cell = mod(board + vec2(1.5, 0.0), vec2(3.0));
	vec2 seam_xy = min(cell, 3.0 - cell);
	float plate_seam = ink(min(seam_xy.x, seam_xy.y), 0.018, aa) * (1.0 - collar);
	vec2 pin = min(cell, 3.0 - cell) - vec2(0.17,0.16);
	float rivet = 1.0 - smoothstep(0.047,0.047+aa,length(pin));
	float patina = 0.5 + 0.3 * sin(p.x*1.83+p.y*0.44) * sin(p.y*2.1-p.x*0.77)
		+ 0.2 * sin(p.x*4.61+p.y*2.35);
	vec3 iron = mix(vec3(0.108,0.128,0.158), vec3(0.141,0.156,0.184), patina);
	// The maker's stamp faces the default diagonal camera, not the world axes.
	vec2 face = vec2((p.x-p.y)*0.7071,(p.x+p.y)*0.7071);
	vec2 stamp = vec2(abs(face.x),face.y);
	float emblem = min(ruled_segment(stamp,vec2(0.15,-1.38),vec2(0.55,-1.00)),
		ruled_segment(stamp,vec2(0.55,-1.00),vec2(0.77,0.03)));
	emblem = min(emblem,ruled_segment(stamp,vec2(0.77,0.03),vec2(1.21,0.59)));
	emblem = min(emblem,ruled_segment(stamp,vec2(1.21,0.59),vec2(0.05,0.59)));
	emblem = min(emblem,ruled_segment(stamp,vec2(0.34,0.77),vec2(0.02,1.04)));
	emblem = min(emblem,ruled_segment(stamp,vec2(1.41,-0.16),vec2(1.94,-0.16)));
	emblem = min(emblem,ruled_segment(stamp,vec2(1.62,0.07),vec2(1.87,0.07)));
	iron = mix(iron, vec3(0.144,0.140,0.143), inner_disk*0.52);
	iron = mix(iron, vec3(0.146,0.117,0.095), collar*0.76);
	iron = mix(iron, vec3(0.235,0.177,0.111), clamp(embossed+square_band,0.0,1.0)*0.65);
	iron = mix(iron,vec3(0.224,0.187,0.143),ink(emblem,0.041,aa)*0.83);
	float keyways = ink(section_join,0.12,aa)*smoothstep(5.35,5.40,r)*(1.0-smoothstep(5.96,6.0,r));
	iron = mix(iron,vec3(0.074,0.085,0.099),keyways*0.67);
	iron *= 1.0 - 0.24*plate_seam - 0.17*wedges - 0.18*rivet;
	ALBEDO = iron;
	METALLIC = 0.13;
	ROUGHNESS = 0.86;
}
"""

## One draw batch per box finish; no per-rivet or per-grille nodes or frame callbacks.
class BoxBatch:
	var groups: Dictionary = {}

	func box(mat: Material, at: Vector3, dimensions: Vector3, axes: Basis = Basis.IDENTITY) -> void:
		if not groups.has(mat):
			groups[mat] = []
		var list: Array = groups[mat]
		list.append(Transform3D(axes * Basis.from_scale(dimensions), at))

	func bar(mat: Material, a: Vector3, b: Vector3, width: float, depth: float) -> void:
		var dy := b - a
		var y := dy.normalized()
		var guide := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.92 else Vector3.RIGHT
		var x := y.cross(guide).normalized()
		box(mat, (a+b)*0.5, Vector3(width, dy.length(), depth), Basis(x,y,x.cross(y)))

	func flush(parent: Node3D) -> void:
		var unit := BoxMesh.new()
		unit.size = Vector3.ONE
		for key: Variant in groups:
			var mat := key as Material
			var list: Array = groups[mat]
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = unit
			multi.instance_count = list.size()
			for i in list.size():
				multi.set_instance_transform(i, list[i])
			var node := MultiMeshInstance3D.new()
			node.name = "Cast_" + mat.resource_name
			node.multimesh = multi
			node.material_override = mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)

static func build(parent: Node3D) -> void:
	if parent == null or parent.get_node_or_null(NodePath(ART_NAME)) != null:
		return
	var root := Node3D.new()
	root.name = ART_NAME
	parent.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#29212b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d2c1cd")
	env.ambient_light_energy = 0.73
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.name = "FoundryWorld"
	world.environment = env
	root.add_child(world)
	var key := DirectionalLight3D.new()
	key.name = "PouringHallKey"
	key.rotation_degrees = Vector3(-56,37,0)
	key.light_color = Color("#ffdec3")
	key.light_energy = 1.35
	key.shadow_enabled = false
	root.add_child(key)

	var iron := _metal("WroughtIron", "#464b55")
	var dark := _metal("SmokedSlag", "#34303b")
	var brick := _metal("FiredBrick", "#684944")
	var bronze := _metal("AgedBronze", "#ad7851")
	var brass := _metal("WornRibs", "#c89b6b")
	var coal := _metal("Firebox", "#e27c43", 0.57)
	var hot := _metal("CoalHeart", "#ffc77a", 0.59)
	var pits := _metal("PitBottom", "#292630")
	var batch := BoxBatch.new()
	var field := PlaneMesh.new()
	field.size = Vector2(HALF * 2.0, HALF * 2.0)
	var shader := Shader.new()
	shader.code = FLOOR_SHADER
	var plates := ShaderMaterial.new()
	plates.shader = shader
	_prop(root,"CastingFloor",field,plates,Vector3(0,0.002,0))
	batch.box(pits, Vector3(0,-0.53,0),Vector3(81,0.35,81))
	# Flush black rims and drainage grilles. Even the near rim is lower than a boot.
	for sign_i in [-1.0,1.0]:
		var s := float(sign_i)
		batch.box(iron, Vector3(0,-0.05,s*12.15),Vector3(24.6,0.17,0.30))
		batch.box(iron, Vector3(s*12.15,-0.05,0),Vector3(0.30,0.17,24.6))
		for i in 42:
			var u := -11.8 + float(i)*0.575
			batch.box(dark, Vector3(u,-0.12,s*12.60),Vector3(0.20,0.11,0.65))
			batch.box(dark, Vector3(s*12.60,-0.12,u),Vector3(0.65,0.11,0.20))
	# Casting numerals at the four threshold fittings, not text labels or bright telegraphs.
	for n in 4:
		var axis := Basis(Vector3.UP, float(n)*PI*0.5)
		for j in n+1:
			var local := Vector3((float(j)-float(n)*0.5)*0.18,0.006,-11.50)
			batch.box(bronze,axis*local,Vector3(0.061,0.006,0.52),axis)
	_casting_hall(batch,iron,dark,brick,bronze,coal)
	_belfry(root,batch,iron,dark,bronze,brass)
	# Two crucibles on distant walls. Unit Z faces inward, never offset over playable floor.
	_furnace(batch,Transform3D(Basis.IDENTITY,Vector3(-6.2,0,-14.45)),dark,brick,iron,bronze,coal,hot)
	_furnace(batch,Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(-14.45,0,4.0)),dark,brick,iron,bronze,coal,hot)
	for spec in [Vector3(-10,5.9,-18),Vector3(9,8.5,-19),Vector3(-18,6.6,-5),Vector3(-18,4.8,8)]:
		var v: Vector3 = spec
		var chimney := CylinderMesh.new()
		chimney.radial_segments = 8
		chimney.rings = 1
		chimney.height = v.y
		chimney.top_radius = 0.53
		chimney.bottom_radius = 0.95
		_prop(root,"OctagonalChimney",chimney,brick,Vector3(v.x,v.y*0.5,v.z))
		batch.box(iron,Vector3(v.x,v.y-0.13,v.z),Vector3(1.30,0.26,1.30))
	batch.flush(root)

## Distant crane-service galleries knit the kilns and stacks into one building. Low
## machine pits and ducts in the foreground sit BELOW the floor, never in front of Kane.
static func _casting_hall(batch: BoxBatch, iron: Material, dark: Material, brick: Material, bronze: Material, coal: Material) -> void:
	for t in [Transform3D(Basis.IDENTITY,Vector3(0,0,-12)), Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(-12,0,0))]:
		var tform: Transform3D = t
		batch.box(dark,tform*Vector3(0,-0.22,-3.20),Vector3(31,0.35,6.12),tform.basis)
		batch.box(brick,tform*Vector3(0,0.78,-5.95),Vector3(31,1.65,0.56),tform.basis)
		batch.box(iron,tform*Vector3(0,1.66,-5.77),Vector3(31,0.18,0.73),tform.basis)
		batch.box(dark,tform*Vector3(0,0.42,-5.61),Vector3(31,0.23,0.20),tform.basis)
		for j in range(-5,6):
			var u := float(j)*2.83
			batch.box(iron,tform*Vector3(u,1.0,-5.57),Vector3(0.24,2.06,0.62),tform.basis)
			batch.box(bronze,tform*Vector3(u,1.69,-5.18),Vector3(0.28,0.12,0.10),tform.basis)
			batch.bar(dark,tform*Vector3(u-1.22,0.67,-5.58),tform*Vector3(u+1.22,1.45,-5.58),0.085,0.11)
		for j in range(-3,4):
			var u := float(j)*3.35
			batch.box(iron,tform*Vector3(u,-0.05,-1.55),Vector3(2.78,0.22,0.52),tform.basis)
			batch.box(coal,tform*Vector3(u-0.25,0.072,-1.55),Vector3(1.03,0.016,0.075),tform.basis)
	for k in [-1.0,1.0]:
		var s := float(k)
		batch.box(dark,Vector3(0,-0.25,s*13.08),Vector3(24.7,0.36,0.23))
		batch.box(dark,Vector3(s*13.08,-0.25,0),Vector3(0.23,0.36,24.7))

## Suspended great bell. Its unequal lip and the two moulding beads are actual geometry.
static func _belfry(root: Node3D, batch: BoxBatch, iron: Material, dark: Material, bronze: Material, brass: Material) -> void:
	var o := BELL_ANCHOR
	var profile := PackedVector2Array([
		Vector2(0.00,3.85),Vector2(0.60,3.85),Vector2(0.85,3.58),Vector2(0.99,3.48),
		Vector2(0.96,3.39),Vector2(1.12,3.10),Vector2(1.27,2.34),Vector2(1.43,1.52),
		Vector2(1.64,0.99),Vector2(1.92,0.68),Vector2(2.09,0.53),Vector2(2.20,0.50),
		Vector2(2.23,0.38),Vector2(2.14,0.31),Vector2(1.94,0.32),Vector2(1.77,0.58),
		Vector2(1.46,0.98),Vector2(1.17,1.71),Vector2(0.97,2.58),Vector2(0.70,3.25),
		Vector2(0.00,3.31)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 48
	for j in profile.size()-1:
		for i in segs:
			var a := TAU*float(i)/float(segs)
			var b := TAU*float(i+1)/float(segs)
			var p := _bell_point(profile[j],a)
			var q := _bell_point(profile[j],b)
			var r := _bell_point(profile[j+1],a)
			var s := _bell_point(profile[j+1],b)
			_bell_face(st,p,r,q)
			_bell_face(st,q,r,s)
	st.generate_normals()
	_prop(root,"CrackedGreatBell",st.commit(),bronze,o+Vector3.UP*1.26)
	for band in [Vector3(1.015,3.42,0.074),Vector3(1.14,3.08,0.066),Vector3(1.625,1.04,0.103)]:
		var v: Vector3 = band
		var tor := TorusMesh.new()
		tor.inner_radius = v.x - v.z
		tor.outer_radius = v.x + v.z
		tor.rings = 40
		tor.ring_segments = 6
		_prop(root,"CastMoulding",tor,brass if v.y > 3.40 else bronze,o+Vector3.UP*(1.26+v.y))
	# Casting split laid directly onto the lathed surface; not a screen-space mark.
	var split := SurfaceTool.new()
	split.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cracks := [Vector3(2.184,0.46,1.18),Vector3(1.985,0.64,1.21),
		Vector3(1.76,0.88,1.14),Vector3(1.61,1.12,1.205),Vector3(1.51,1.37,1.145),Vector3(1.445,1.62,1.19)]
	for i in cracks.size()-1:
		var a: Vector3 = cracks[i]
		var b: Vector3 = cracks[i+1]
		var w := 0.041*(1.0-float(i)/7.0)
		var p := _bell_point(Vector2(a.x+0.016,a.y),a.z-w)
		var q := _bell_point(Vector2(a.x+0.016,a.y),a.z+w)
		var r := _bell_point(Vector2(b.x+0.016,b.y),b.z-w*0.8)
		var t := _bell_point(Vector2(b.x+0.016,b.y),b.z+w*0.8)
		_bell_face(split,p,q,r)
		_bell_face(split,q,t,r)
	split.generate_normals()
	_prop(root,"CastingFault",split.commit(),dark,o+Vector3.UP*1.26)
	var ball := SphereMesh.new()
	ball.radius = 0.37
	ball.height = 0.73
	ball.radial_segments = 12
	ball.rings = 6
	_prop(root,"Striker",ball,iron,o+Vector3.UP*1.16)
	batch.box(iron,o+Vector3.UP*1.59,Vector3(0.17,0.90,0.17))
	batch.box(iron,o+Vector3.UP*5.56,Vector3(0.36,1.30,0.39))
	batch.box(brass,o+Vector3.UP*5.91,Vector3(0.53,0.22,0.52))
	for k in [-1.0,1.0]:
		var s := float(k)
		batch.bar(iron,o+Vector3(s*3.78,0.05,0),o+Vector3(s*3.16,6.38,0),0.46,0.60)
		batch.box(dark,o+Vector3(s*3.70,0.30,0),Vector3(1.34,0.63,1.28))
		batch.box(bronze,o+Vector3(s*3.52,2.73,0),Vector3(0.59,0.21,0.69))
		batch.bar(iron,o+Vector3(s*3.19,4.82,0),o+Vector3(s*1.77,6.27,0),0.23,0.35)
	batch.box(iron,o+Vector3.UP*6.32,Vector3(7.65,0.42,0.73))
	batch.box(brass,o+Vector3.UP*6.55,Vector3(7.82,0.095,0.66))
	for k in 13:
		batch.box(bronze,o+Vector3(-3.32+float(k)*0.55,6.31,0.39),Vector3(0.10,0.10,0.08))

static func _bell_point(p: Vector2, a: float) -> Vector3:
	var delta := absf(wrapf(a-1.16,-PI,PI))
	var chip := pow(maxf(0.0,1.0-delta/0.38),2.0)*maxf(0.0,1.40-p.y)*0.63
	var radius := p.x + maxf(0.0,1.0-absf(p.y-2.20)/1.28) * pow(maxf(0.0,cos(10.0*a)),3.0)*0.047
	return Vector3(radius*cos(a),p.y+chip,radius*sin(a))

static func _bell_face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b-a).cross(c-a).length_squared() > 0.0000001:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

## Recessed arched fire door with real voussoirs, a lintel and vertical iron fire bars.
static func _furnace(batch: BoxBatch, t: Transform3D, dark: Material, brick: Material,
	iron: Material, bronze: Material, coal: Material, hot: Material) -> void:
	batch.box(brick,t*Vector3(0,1.75,-0.60),Vector3(5.20,3.60,1.6),t.basis)
	batch.box(dark,t*Vector3(0,1.42,0.27),Vector3(3.27,2.77,0.17),t.basis)
	batch.box(coal,t*Vector3(0,1.05,0.40),Vector3(2.43,1.78,0.09),t.basis)
	batch.box(hot,t*Vector3(0,0.60,0.46),Vector3(2.40,0.61,0.08),t.basis)
	for i in 7:
		batch.box(iron,t*Vector3((float(i)-3.0)*0.365,1.09,0.62),Vector3(0.11,1.89,0.15),t.basis)
	for i in 11:
		var a := (float(i)+0.5)*PI/11.0
		var stone := bronze if i == 5 else brick
		batch.box(stone,t*Vector3(cos(a)*1.47,1.50+sin(a)*1.02,0.56),
			Vector3(0.48,0.35,0.38),t.basis*Basis(Vector3.BACK,a-PI/2.0))
	for k in [-1.0,1.0]:
		batch.box(iron,t*Vector3(float(k)*1.51,0.85,0.51),Vector3(0.33,1.68,0.33),t.basis)
	batch.box(iron,t*Vector3(0,3.54,-0.08),Vector3(5.45,0.19,1.21),t.basis)

static func _metal(label: String, hex: String, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = label
	m.albedo_color = Color(hex)
	m.roughness = 0.82
	m.metallic = 0.14
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = glow
	return m

static func _prop(root: Node3D, label: String, mesh: Mesh, material: Material, at: Vector3) -> void:
	var n := MeshInstance3D.new()
	n.name = label
	n.position = at
	n.mesh = mesh
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n,true)
