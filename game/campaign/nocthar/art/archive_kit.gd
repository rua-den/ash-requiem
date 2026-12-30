extends RefCounted
## No colliders, triggers, timers, or additional target indicators. The only moving glass, cover
## and letters belong to the existing route props. Peripheral bays are opaque, batched scenery.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const BASALT := Color("38343e")
const SHALE := Color("635c66")
const ASHLAR := Color("807780")
const LEAD := Color("384145")
const BRONZE := Color("906d4d")
const RIM := Color("ba9169")
const OXIDE := Color("576b66")
const HIDE := Color("523840")
const OAK := Color("624944")
const INK := Color("3d3339")
const VELLUM := Color("ecdcb3")
const WAX := Color("9c3547")

static func amber() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("efbb73")
	mat.roughness = 0.31
	mat.emission_enabled = true
	mat.emission = Color("e89b48")
	mat.emission_energy_multiplier = 0.55
	return mat

static func moving_glass(owner: Node3D, at: Vector3, mat: Material) -> MeshInstance3D:
	var pane := MeshInstance3D.new()
	pane.name = "LiveAmberPane"
	var gem := CylinderMesh.new()
	gem.radial_segments = 8
	gem.rings = 0
	gem.top_radius = 0.238
	gem.bottom_radius = 0.205
	gem.height = 0.56
	pane.mesh = gem
	pane.material_override = mat
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(pane, true)
	pane.position = at + Vector3.UP * 1.5
	return pane

static func _material(metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.metallic = metal
	m.roughness = rough
	return m

static func _palette() -> Dictionary:
	return {&"stone":_material(0.02,0.90), &"base":_material(0.04,0.81), &"winch":_material(0.48,0.57), &"glass":_material(0.02,0.53)}

static func _disc(b: RefCounted, bin: StringName, at: Vector3, lower: float, upper: float, height: float, tint: Color, sides: int = 8, scale_z: float = 1.0) -> void:
	var cyl := CylinderMesh.new()
	cyl.radial_segments = sides
	cyl.rings = 0
	cyl.top_radius = upper
	cyl.bottom_radius = lower
	cyl.height = height
	b.add(bin, cyl.surface_get_arrays(0), Transform3D(Basis.IDENTITY.scaled(Vector3(1,1,scale_z)), at), tint)

static func _lantern(b: RefCounted, origin: Vector3) -> void:
	# A stepped oil reservoir, sloped eight-sided hood, open iron cage, weathered finial.
	# Crucially, there is no static flame. The negative space between the ribs really empties.
	# Keep the aperture cheeks/ribs dark, not luminous bronze. The original
	# moving amber glass can read both open and compressed against the cage.
	var up := Vector3.UP
	_disc(b,&"stone",origin+up*0.06,0.37,0.33,0.12,SHALE)
	_disc(b,&"winch",origin+up*0.17,0.27,0.18,0.15,OXIDE)
	_disc(b,&"winch",origin+up*0.58,0.14,0.10,0.70,LEAD)
	_disc(b,&"winch",origin+up*0.96,0.14,0.16,0.09,RIM)
	_disc(b,&"winch",origin+up*1.12,0.15,0.32,0.24,OXIDE.darkened(0.08))
	_disc(b,&"winch",origin+up*1.245,0.33,0.31,0.055,LEAD)
	for k in 4:
		var a: float = PI*0.125+TAU*k/4.0
		var unit := Vector3(cos(a),0,sin(a))
		var bottom := origin+up*1.24+unit*0.25
		var bow := origin+up*1.56+unit*0.31
		var top := origin+up*1.77+unit*0.27
		b.limb(&"winch",bottom,bow,0.045,0.036,LEAD,5)
		b.limb(&"winch",bow,top,0.036,0.047,OXIDE.darkened(0.08),5)
	_disc(b,&"winch",origin+up*1.80,0.41,0.38,0.075,LEAD)
	_disc(b,&"winch",origin+up*1.94,0.405,0.14,0.235,OXIDE)
	_disc(b,&"winch",origin+up*2.065,0.155,0.092,0.065,BRONZE)
	_disc(b,&"winch",origin+up*2.19,0.082,0.008,0.22,RIM,6)

static func _bay_box(b: RefCounted, frame: Transform3D, yaw: float, bin: StringName, at: Vector3, dimensions: Vector3, tint: Color) -> void:
	b.box(bin,frame*at,dimensions,tint,yaw)

static func _arch_stone(b: RefCounted, t: Transform3D, a: float, aa: float, keystone: bool, tint: Color) -> void:
	var v := PackedVector3Array()
	for r: float in [1.57+(0.11 if keystone else 0.0),1.205]:
		for corner: Vector2 in [Vector2(a,0.39),Vector2(aa,0.39),Vector2(aa,-0.28),Vector2(a,-0.28)]:
			v.append(t*Vector3(cos(corner.x)*r,1.08+sin(corner.x)*r,corner.y+0.09 if keystone else corner.y))
	b.prism(&"stone",v,tint)

static func _folio_bay(b: RefCounted, at: Vector3, yaw: float, index: int) -> void:
	# A recessed scriptorium bay, not another playable platform. Bound records sit in
	# deep shadow behind the arch. Only the hand-held treaties use bright ivory paper.
	var t := Transform3D(Basis(Vector3.UP,yaw),at)
	_bay_box(b,t,yaw,&"base",Vector3(0,0.95,-0.41),Vector3(3.25,3.55,0.42),BASALT)
	for side: int in [-1,1]:
		_bay_box(b,t,yaw,&"stone",Vector3(1.42*side,0.35,0.11),Vector3(0.44,1.63,0.75),SHALE)
		_bay_box(b,t,yaw,&"stone",Vector3(1.42*side,1.05,0.11),Vector3(0.54,0.17,0.85),ASHLAR)
		_bay_box(b,t,yaw,&"winch",Vector3(1.42*side,-0.21,0.31),Vector3(0.51,0.08,0.47),OXIDE)
	for k in 9:
		var a := PI-PI*k/9.0-0.012
		var next := PI-PI*(k+1)/9.0+0.012
		_arch_stone(b,t,a,next,k==4,SHALE.lerp(ASHLAR,0.25+float((index+k)%4)*0.18))
	for level in 2:
		var foot := -0.05+0.69*level
		_bay_box(b,t,yaw,&"base",Vector3(0,foot,-0.04),Vector3(2.42,0.105,0.44),OAK)
		for j in 8:
			if (j+2*index+level)%7==0: continue
			var height := 0.30+0.065*((j+index+level)%4)
			var x := -1.04 + j*0.295
			var book_tint := HIDE.lerp(OXIDE,float((j+level+index)%5)*0.17)
			_bay_box(b,t,yaw,&"base",Vector3(x,foot+height*0.5+0.06,-0.055),Vector3(0.20,height,0.28),book_tint)
			if (j+index)%3==0:
				_bay_box(b,t,yaw,&"winch",Vector3(x,foot+height*0.54+0.06,0.092),Vector3(0.12,0.055,0.024),BRONZE.darkened(0.13))
	_bay_box(b,t,yaw,&"stone",Vector3(0,-0.32,0.22),Vector3(3.37,0.22,0.85),SHALE)

static func dress(owner: Node3D, panes: Array[MeshInstance3D]) -> void:
	var decor := Node3D.new()
	decor.name = "RecessedDispatchArchive"
	owner.add_child(decor)
	var b := Batch.new()
	for pane in panes:
		_lantern(b,pane.position-Vector3.UP*1.5)
	# Continuous lower foundations replace the floating rectangular strip. No new
	# geometry is inside the playable bounds, over the station, or atop the three traces.
	b.box(&"base",Vector3(0,-4.10,-24.5),Vector3(76,0.7,97),Color("35343c"))
	for side: int in [-1,1]:
		var x := float(side)
		b.box(&"stone",Vector3(x*10.52,-0.86,-24.55),Vector3(4.42,0.55,61.8),BASALT)
		b.box(&"base",Vector3(x*12.14,-1.62,-24.55),Vector3(6.0,0.8,64.8),SHALE.darkened(0.18))
		for i in 17:
			var z := 4.14-i*3.53
			b.box(&"stone",Vector3(x*8.45,-0.18,z),Vector3(1.0,0.48,3.47),SHALE.lerp(ASHLAR,float(i%4)*0.12))
			b.box(&"winch",Vector3(x*8.06,0.099,z),Vector3(0.10,0.055,3.40),OXIDE)
			if i%2==0:
				b.box(&"stone",Vector3(x*9.05,-0.52,z),Vector3(1.2,1.02,0.45),SHALE)
	# The two tall silhouettes only occupy the side away from the camera and the apse.
	# No tall frontage on camera-near (+X,+Z) walls can hide Kane when he hugs an edge.
	for i in 12:
		_folio_bay(b,Vector3(-11.35,0.02,2.0-4.90*i),PI*0.5,i)
	b.box(&"base",Vector3(-12.3,0.40,-25.0),Vector3(1.0,3.75,62.3),BASALT)
	for i in 5:
		_folio_bay(b,Vector3(-8.8+4.25*i,0.34,-55.9),0.0,i+4)
	b.box(&"base",Vector3(-0.3,0.70,-57.65),Vector3(23.0,3.0,1.30),BASALT)
	for i in 7:
		var x := -14.2+4.55*i
		var height := 5.0+float((i*3)%4)*0.56
		b.box(&"stone",Vector3(x,height*0.5-2.0,-62.8),Vector3(2.57,height,2.5),BASALT)
		b.box(&"stone",Vector3(x,height-2.11,-62.8),Vector3(2.92,0.38,2.84),SHALE)
	b.commit(decor,_palette())

static func _letter(parent: Node3D, at: Vector3, roll: float, paper: Color, materials: Dictionary) -> void:
	var packet := Node3D.new()
	packet.name = "IntactPetition"
	parent.add_child(packet, true)
	packet.position = at
	packet.rotation = Vector3(0.23, 0.31, roll)
	var b := Batch.new()
	b.box(&"base", Vector3.ZERO, Vector3(0.60, 0.058, 0.76), paper.darkened(0.18))
	b.box(&"base", Vector3(0, 0.037, 0), Vector3(0.58, 0.024, 0.74), paper)
	# The closed flap has stronger physical edges; both still end underneath
	# one intact seal rather than separating into an open sheet.
	for side: float in [-1.0, 1.0]:
		b.limb(&"base", Vector3(0.264 * side, 0.056, -0.305), Vector3(0, 0.056, 0.035), 0.022, 0.022, HIDE.darkened(0.10), 5)
	# Address marks are on the outside; the petition does not need to be opened.
	b.box(&"base", Vector3(0.025, 0.052, 0.251), Vector3(0.24, 0.005, 0.018), INK)
	b.box(&"base", Vector3(0.051, 0.052, 0.286), Vector3(0.15, 0.005, 0.015), INK)
	# Widen the existing three stacked wax sections within the same packet.
	# Dark wax and a round pressed center read against the pale vellum.
	_disc(b, &"glass", Vector3(0, 0.064, 0.02), 0.158, 0.174, 0.040, Color("602637"), 12)
	_disc(b, &"glass", Vector3(0, 0.091, 0.02), 0.160, 0.146, 0.030, Color("89404b"), 12)
	_disc(b, &"glass", Vector3(0, 0.112, 0.02), 0.088, 0.079, 0.013, Color("ad5c65"), 10)
	b.commit(packet, materials)

static func courier(body: Node3D, cover: Node3D, pin: Node3D, letters: Node3D) -> void:
	var m := _palette()
	var b := Batch.new()
	# Dark leather and iron make the open package legible against the vellum. Opaque,
	# depth-writing surfaces replace the old telegraph material that hid the papers.
	b.box(&"stone",Vector3(0,0.10,0.02),Vector3(2.32,0.20,1.33),BASALT)
	b.box(&"base",Vector3(0,0.39,0),Vector3(2.04,0.46,1.12),HIDE)
	b.box(&"base",Vector3(0,0.605,0),Vector3(1.94,0.065,1.045),INK)
	for x: float in [-0.83,0.83]:
		b.box(&"winch",Vector3(x,0.42,0.558),Vector3(0.125,0.51,0.07),BRONZE)
		b.box(&"winch",Vector3(x,0.57,0.00),Vector3(0.135,0.08,1.13),OXIDE)
	b.box(&"winch",Vector3(0,0.45,0.60),Vector3(0.40,0.18,0.075),RIM)
	b.commit(body,m)
	b = Batch.new()
	b.box(&"base",Vector3(0,0.038,0.455),Vector3(2.10,0.125,1.13),OAK)
	b.box(&"base",Vector3(0,-0.034,0.45),Vector3(1.76,0.044,0.80),HIDE.darkened(0.20))
	for x: float in [-0.84,0.84]:
		b.box(&"winch",Vector3(x,0.112,0.46),Vector3(0.135,0.035,1.13),BRONZE)
	for z: float in [-0.095,1.005]:
		b.box(&"winch",Vector3(0,0.090,z),Vector3(2.09,0.052,0.074),OXIDE)
	b.commit(cover,m)
	b = Batch.new()
	# Diamond-section steel pin rising out of the closed lid, crossguard, wrapped grip and pommel.
	_disc(b,&"glass",Vector3.UP*0.39,0.015,0.165,0.77,Color("b7c7c9"),4,0.40)
	b.limb(&"winch",Vector3(-0.39,0.74,0),Vector3(-0.10,0.82,0),0.047,0.085,RIM,6)
	b.limb(&"winch",Vector3(0.10,0.82,0),Vector3(0.39,0.88,0),0.085,0.047,RIM,6)
	_disc(b,&"winch",Vector3.UP*0.84,0.135,0.088,0.12,OXIDE)
	_disc(b,&"base",Vector3.UP*1.06,0.080,0.076,0.34,HIDE)
	for n in 3: _disc(b,&"winch",Vector3.UP*(0.94+0.092*n),0.082,0.083,0.025,BRONZE)
	_disc(b,&"winch",Vector3.UP*1.28,0.133,0.071,0.14,RIM,6)
	b.commit(pin,m)
	# The packets lie in a stepped tray. Camera-near packets sit lowest so each
	# closure has its own pale silhouette when the lid lifts during inspection.
	_letter(letters, Vector3(-0.64, 0.78, 0.01), -0.08, VELLUM, m)
	_letter(letters, Vector3(0.0, 0.75, 0.11), 0.02, Color("f2e2c2"), m)
	_letter(letters, Vector3(0.63, 0.72, 0.19), 0.10, Color("ead8ad"), m)
