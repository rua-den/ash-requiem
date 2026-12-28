extends RefCounted
## Original fractured anatomy in the SAME normalized heel -> tip coordinates as Palm.
## No extra moving hands, hitboxes, warning shadows or gameplay state; the caller's
## existing six model roots and twelve stretched links are the sole transforms.
const Patina:=preload("res://game/campaign/azrakar/art/palm_patina.gdshader")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const STONE:=Color("766b67")
const BACK:=Color("9c8f80")
const JOINT:=Color("49454a")
const WEATHER:=Color("777879")
const COPPER:=Color("bc865d")
const MAT_KEY:=&"azrakar_palm_stone"
static var _hands:Dictionary={}
static var _arms:Dictionary={}

static func footprint(host: Node3D, side: int) -> void:
	var b := Batch.new()
	var ink := Color("292427")
	var lip := Color("c1a188")
	# In the same heel-to-tip frame as the palm, the narrow wrist leads into
	# a broad palm and four separate dark fingers. The ochre lip picks out their tips.
	b.limb(&"base", Vector3(0, 0.045, 0.01), Vector3(0, 0.045, -0.38), 0.31, 0.52, ink, 6)
	b.limb(&"base", Vector3(0, 0.045, -0.38), Vector3(0, 0.045, -0.73), 0.52, 0.59, ink, 6)
	for index: int in 4:
		var x: float = -0.46 + 0.30 * index
		var length: float = [0.87, 1.035, 1.005, 0.91][index if side < 0 else 3 - index]
		b.box(&"base", Vector3(x, 0.058, (-0.62 - length) * 0.5), Vector3(0.23, 0.03, length - 0.62), ink)
		b.box(&"base", Vector3(x, 0.059, -length + 0.035), Vector3(0.25, 0.036, 0.085), lip)
	var thumb := float(side) * 0.54
	b.box(&"base", Vector3(thumb, 0.05, -0.39), Vector3(0.19, 0.025, 0.33), ink, -float(side) * 0.36)
	b.box(&"base", Vector3(thumb * 1.07, 0.06, -0.51), Vector3(0.16, 0.035, 0.075), lip.darkened(0.14), -float(side) * 0.36)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var mark := Node3D.new()
	mark.name = "PairedHandShadow"
	host.add_child(mark)
	b.commit(mark, {&"base": mat})
	# Flatten the tapered body without altering the paired pose or any contact math.
	mark.position.y = 0.054
	mark.scale.y = 0.037

static func pressure_outline(border: MeshInstance3D, span: float, radius: float) -> void:
	# Match contains(): two end caps around the heel and tip joined by straight
	# sides. The painted line lies inside the true area instead of extending it.
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for cap: int in 2:
		var center := Vector3(0, 0.042, -span * cap)
		for step: int in 17:
			var angle := PI * (float(cap) + float(step) / 16.0 - 0.5)
			var rim := Vector3(sin(angle), 0, cos(angle))
			outer.append(center + rim * radius)
			inner.append(center + rim * (radius - 0.052))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in outer.size():
		var next := (index + 1) % outer.size()
		for vertex: Vector3 in [outer[index], outer[next], inner[next], outer[index], inner[next], inner[index]]:
			surface.add_vertex(vertex)
	border.mesh = surface.commit()
	border.scale = Vector3(1.0 / (radius * 1.45), 1.0, 1.06 / span)

static func palm(host:Node3D,side:int)->void:
	if host.has_meta(MAT_KEY): return
	var sign_x:= -1 if side<0 else 1
	if not _hands.has(sign_x): _hands[sign_x]=_hand_mesh(sign_x)
	var part:=MeshInstance3D.new()
	part.name="CarvedAnatomicalPalm"
	part.mesh=_hands[sign_x]
	var material:=ShaderMaterial.new()
	material.shader=Patina
	part.material_override=material
	host.add_child(part)
	# Keep the existing actual-brace renderer's cutaway contract: it modifies
	# only these materials on the original selected palm after valid Guard.
	host.set_meta(MAT_KEY,[material])

static func arm_piece(segment:int)->MeshInstance3D:
	var idx:=clampi(segment,0,1)
	if not _arms.has(idx): _arms[idx]=_arm_mesh(idx)
	var part:=MeshInstance3D.new()
	part.name="CarvedUpperArm" if idx==0 else "CarvedForearm"
	part.mesh=_arms[idx]
	var material:=ShaderMaterial.new()
	material.shader=Patina
	part.material_override=material
	return part

static func _hand_mesh(side:int)->ArrayMesh:
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s:=float(side)
	# A narrowing wrist and heel, broad curved metacarpal mass, four scalloped
	# knuckles. The local end is still -1.06, the existing aim() span.
	_tube(t,[Vector3(0,0,0.015),Vector3(s*0.025,0,-0.13),Vector3(s*0.035,0.015,-0.35),Vector3(0,0.005,-0.57),Vector3(-s*0.035,-0.005,-0.71)],
		[Vector2(0.27,0.13),Vector2(0.40,0.20),Vector2(0.60,0.23),Vector2(0.62,0.19),Vector2(0.53,0.13)],STONE,0.31)
	# Four separate irregular knuckles, with a tapered first/second phalanx,
	# spatial gaps, and clipped chip planes rather than four square toes.
	for i in 4:
		var x:float=-0.46+0.30*i
		var length:float=[0.87,1.035,1.005,0.91][i if side<0 else 3-i]
		var p:=Vector3(x*0.91,0.03,-0.59)
		var q:=Vector3(x,-0.005,-0.78)
		var r:=Vector3(x*1.04,-0.07,-length)
		var rad:=0.123-0.009*absf(i-1.5)
		_tube(t,[p,p.lerp(q,0.43),q],[Vector2(rad*0.90,0.095),Vector2(rad*1.28,0.145),Vector2(rad,0.11)],BACK,2.14+i)
		_tube(t,[q.lerp(r,0.02),q.lerp(r,0.39),r],[Vector2(rad*0.84,0.10),Vector2(rad*0.94,0.12),Vector2(rad*0.66,0.075)],STONE.lerp(WEATHER,0.22),1.13+i)
		_tube(t,[q-Vector3(0.001,0.006,0.018),q+Vector3(0,0,0.019)],[Vector2(rad*0.89,0.092),Vector2(rad*0.89,0.092)],JOINT,0.3+i)
		var crack:=p.lerp(q,0.53)+Vector3(0,0.143,0)
		_tube(t,[crack+Vector3(-rad*0.78,-0.025,0.012),crack+Vector3(0.005,0.009,-0.018),crack+Vector3(rad*0.62,-0.018,-0.041)],[Vector2(0.010,0.012),Vector2(0.014,0.010),Vector2(0.006,0.007)],COPPER,0.6)
	# Opposable thumb is set back beside the heel and rises as its own joint.
	var thumb_base:=Vector3(s*0.43,-0.015,-0.23)
	var thumb_joint:=Vector3(s*0.71,0.015,-0.37)
	var thumb_tip:=Vector3(s*0.83,-0.068,-0.57)
	_tube(t,[thumb_base,thumb_base.lerp(thumb_joint,0.62),thumb_joint],[Vector2(0.17,0.16),Vector2(0.19,0.17),Vector2(0.145,0.13)],BACK,2.7)
	_tube(t,[thumb_joint,thumb_joint.lerp(thumb_tip,0.63),thumb_tip],[Vector2(0.13,0.12),Vector2(0.145,0.105),Vector2(0.09,0.073)],STONE,3.2)
	# Dry mineral faults on the dorsum, not emissive danger tells.
	_tube(t,[Vector3(s*0.29,0.187,-0.18),Vector3(s*0.12,0.235,-0.32),Vector3(-s*0.15,0.224,-0.43),Vector3(-s*0.34,0.157,-0.53)],
		[Vector2(0.021,0.012),Vector2(0.018,0.014),Vector2(0.016,0.011),Vector2(0.008,0.008)],COPPER,1.22)
	_tube(t,[Vector3(s*0.11,0.235,-0.33),Vector3(s*0.19,0.215,-0.46),Vector3(s*0.34,0.17,-0.54)],
		[Vector2(0.011,0.009),Vector2(0.014,0.01),Vector2(0.005,0.006)],COPPER.darkened(0.15),0.4)
	return t.commit()

static func _arm_mesh(segment:int)->ArrayMesh:
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Unit link retains the existing basis and endpoints. The sculpted profile
	# itself is slightly curved and tapered; no re-reaching or wider hit area.
	var upper:=segment==0
	var bend:=0.12 if upper else -0.105
	var center:=Vector3(bend,0.04,0.02)
	_tube(t,[Vector3(0,0,0.50),Vector3(bend*0.5,0.025,0.35),center,Vector3(bend*0.39,-0.015,-0.30),Vector3(0,0,-0.50)],
		[Vector2(0.65,0.55),Vector2(0.78 if upper else 0.63,0.68),Vector2(0.59,0.53),Vector2(0.44,0.43),Vector2(0.46,0.44)],STONE,1.45+segment)
	# Mortised rough elbow/wrist collar and a narrow unlit copper fault.
	_tube(t,[Vector3(bend*0.28,-0.01,-0.37),Vector3(0,0,-0.47),Vector3(0,0,-0.50)],
		[Vector2(0.45,0.43),Vector2(0.56,0.48),Vector2(0.43,0.40)],JOINT,0.51)
	_tube(t,[Vector3(bend*0.39,0.42,-0.115),Vector3(bend+0.05,0.52,0.035),Vector3(bend-0.18,0.49,0.21)],
		[Vector2(0.045,0.025),Vector2(0.036,0.023),Vector2(0.010,0.015)],COPPER,2.1)
	return t.commit()

static func _tube(t:SurfaceTool,points:Array[Vector3],radii:Array[Vector2],tone:Color,phase:float)->void:
	const SIDES:=8
	var rings:Array[PackedVector3Array]=[]
	for i in points.size():
		var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var right:=tangent.cross(Vector3.UP).normalized()
		if right.length_squared()<0.01: right=tangent.cross(Vector3.RIGHT).normalized()
		var up:=right.cross(tangent).normalized()
		var ring:=PackedVector3Array()
		for k in SIDES:
			var a:=TAU*(float(k)+0.5)/SIDES
			var chip:=1.0+0.075*sin(float(k)*2.71+float(i)*1.73+phase)
			var off:=right*cos(a)*radii[i].x+up*sin(a)*radii[i].y
			ring.append(points[i]+off*chip)
		rings.append(ring)
	for i in points.size()-1:
		for k in SIDES:
			var n:=(k+1)%SIDES
			var a:Vector3=rings[i][k]
			var b:Vector3=rings[i+1][k]
			var c:Vector3=rings[i+1][n]
			var d:Vector3=rings[i][n]
			var outward:Vector3=(a+b+c+d)*0.25-(points[i]+points[i+1])*0.5
			var shade:Color=tone.darkened(0.04+0.12*absf(sin(float(k)*1.45+phase)))
			_tri(t,a,b,c,outward,shade)
			_tri(t,a,c,d,outward,shade.lightened(0.045))
	for end in [0,points.size()-1]:
		var toward:=points[end]-points[1 if end==0 else end-1]
		for k in SIDES:
			_tri(t,points[end],rings[end][k],rings[end][(k+1)%SIDES],toward,tone.darkened(0.20))

static func _tri(t:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,outward:Vector3,tone:Color)->void:
	var n:=(c-a).cross(b-a).normalized()
	if n.dot(outward)<0:
		n=-n
		var swap:=b;b=c;c=swap
	for v:Vector3 in [a,b,c]:
		t.set_normal(n)
		t.set_color(tone)
		t.add_vertex(v)
