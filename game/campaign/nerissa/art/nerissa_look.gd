extends RefCounted
## Porcelain and wet silver veils on the native animated rig. The old soldier sword belongs to the reflection,
## not Nerissa: hide only the stock mesh surfaces, while retaining the skeleton, threat shapes, receiver and HUD.
## set_exposed() opens the two real mask pieces; it cannot open, extend or award the damage window.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const DYE := preload("res://game/campaign/nerissa/art/veil_porcelain.gdshader")
const FACE := &"nerissa_mask_faces"
const PEARL := Color("d6d4c8")
const SHADE := Color("afb8c3")
const CRACK := Color("383343")
const SEAM := Color("bca58f")
const SILVER := Color("778c95")
const INK := Color("353541")
const VEIL := Color("60566c")
const UNDER := Color("363848")
const MAIL := Color("69666b")

static func dress(body: Node3D) -> void:
	if body.has_meta(FACE):
		return
	var model := body.get_node_or_null("Body/Model") as AshEnemyModel
	if model == null or model.skeleton == null:
		push_error("Nerissa requires the live enemy skeleton before dress().")
		return
	for mesh: MeshInstance3D in model.visual.find_children("*","MeshInstance3D",true,false):
		mesh.hide()
	var rig := model.skeleton
	var fabric := ShaderMaterial.new()
	fabric.shader = DYE
	var ceramic := ShaderMaterial.new()
	ceramic.shader = DYE
	ceramic.set_shader_parameter("ceramic",true)
	var dress_foot := _bone(rig, &"pelvis")
	_drape(dress_foot, fabric, 0.24,-0.86,0.145,0.295,0.79,0.0,TAU,UNDER,0)
	var mantle := _bone(rig, &"spine_03")
	_drape(mantle,fabric,0.23,-0.57,0.123,0.27,0.75,0.0,TAU,VEIL,1)
	# Front slit leaves the chipped mask and humanlike hands legible; two long diagonal panels fall behind.
	_drape(mantle,fabric,0.17,-0.87,0.142,0.32,0.73,1.07,TAU-1.07,SILVER,2)
	var head := _bone(rig, &"Head")
	_drape(head,fabric,0.245,-0.22,0.080,0.209,0.83,1.07,TAU-1.07,VEIL.darkened(0.25),3)
	var skull := Batch.new()
	skull.limb(&"stone",Vector3(0,-0.05,0.025),Vector3(0,0.205,0.035),0.100,0.146,CRACK,12)
	skull.limb(&"stone",Vector3(0,0.198,0.035),Vector3(0,0.282,0.03),0.147,0.04,INK,12)
	skull.commit(head,{&"stone":ceramic})
	var halves: Array[Node3D] = []
	for side: int in [-1,1]:
		var part := Node3D.new()
		part.name = "PorcelainLeft" if side < 0 else "PorcelainRight"
		head.add_child(part)
		part.scale = Vector3(1.31,1.22,1.24)
		part.rotation.x = -0.47 # porcelain temple tipped toward the high-angle camera, away from the hood
		_mask(part,ceramic,side)
		halves.append(part)
	for side: String in ["l","r"]:
		var sleeve := _bone(rig, "upperarm_" + side)
		_drape(sleeve,fabric,0.035,-0.21,0.076,0.09,0.90,0.0,TAU,MAIL,1)
		var hand := _bone(rig, "hand_" + side)
		var fingers := Batch.new()
		fingers.limb(&"stone",Vector3(0,-0.07,0),Vector3(0,0.09,0.008),0.045,0.061,PEARL.darkened(0.23),7)
		for i: int in 4:
			var x := (i-1.5)*0.022
			fingers.limb(&"stone",Vector3(x*0.84,-0.045,0),Vector3(x,-0.129-0.012*(1-absf(i-1.5)),0.024),
				0.015,0.008,SHADE,5)
		fingers.commit(hand,{&"stone":ceramic})
	body.set_meta(FACE,halves)
	set_exposed(body,false)

static func set_exposed(body: Node3D,open: bool) -> void:
	if not body.has_meta(FACE):
		return
	var halves: Array = body.get_meta(FACE)
	for i: int in 2:
		var part := halves[i] as Node3D
		var sign_x := -1.0 if i == 0 else 1.0
		part.position = Vector3(sign_x*0.048,0.024 if i==0 else -0.009,0.030) if open else Vector3.ZERO
		part.rotation.z = sign_x * 0.14 if open else 0.0

static func _bone(rig: Skeleton3D, name_id: StringName) -> Node3D:
	var mount := BoneAttachment3D.new()
	mount.bone_name = name_id
	mount.name = "VeilMount_" + String(name_id)
	rig.add_child(mount)
	var upright := Node3D.new()
	mount.add_child(upright)
	upright.basis = rig.get_bone_global_rest(rig.find_bone(name_id)).basis.orthonormalized().inverse()
	return upright

## Elongated crescent panels instead of a perfect disc or a transparent full-body halo.
static func _drape(parent: Node3D, mat: Material, top: float, bottom: float, r0: float, r1: float, depth: float,
		start: float, end: float, dye: Color, style: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STITCHES := 30
	for i: int in STITCHES:
		var a := lerpf(start,end,float(i)/STITCHES)
		var b := lerpf(start,end,float(i+1)/STITCHES)
		var dark := dye.darkened(0.07+0.06*(1+cos(6*a+style)))
		var l0 := _cloth_point(a,0.0,top,bottom,r0,r1,depth,style)
		var r_top := _cloth_point(b,0.0,top,bottom,r0,r1,depth,style)
		var l1 := _cloth_point(a,0.47,top,bottom,r0,r1,depth,style)
		var r_mid := _cloth_point(b,0.47,top,bottom,r0,r1,depth,style)
		var l2 := _cloth_point(a,1.0,top,bottom,r0,r1,depth,style)
		var r_bot := _cloth_point(b,1.0,top,bottom,r0,r1,depth,style)
		_join(tool,l0,r_top,r_mid,l1,dark)
		_join(tool,l1,r_mid,r_bot,l2,dark.lightened(0.045))
		_join(tool,l2,r_bot,r_bot+Vector3.DOWN*0.012,l2+Vector3.DOWN*0.012,dye.lerp(PEARL,0.44))
	_mesh(parent,mat,tool)

static func _cloth_point(a: float,t: float,top: float,bottom: float,r0: float,r1: float,depth: float,style: int) -> Vector3:
	var r := lerpf(r0,r1,t) + (0.008 + 0.018*t)*sin(10*a+style+t*0.7)
	var hem := 0.045*cos(3*a+style) + (0.085 if style == 2 else 0.028)*sin(a)
	return Vector3(sin(a)*r,lerpf(top,bottom+hem,t),cos(a)*r*depth - 0.036*t*(1.0-cos(a)))

static func _mask(parent: Node3D,mat: Material,side: int) -> void:
	var heights: Array[float] = [-0.088,0.010,0.113,0.207,0.255]
	var widths: Array[float] = [0.023,0.100,0.150,0.144,0.067]
	var depths: Array[float] = [0.085,0.143,0.170,0.149,0.108]
	var breaks: Array[float] = [0.16,-0.11,0.19,-0.16,0.13]
	var clay := SurfaceTool.new()
	clay.begin(Mesh.PRIMITIVE_TRIANGLES)
	var details := Batch.new()
	for j: int in 4:
		var crown := Vector3.ZERO
		var chin := Vector3.ZERO
		for i: int in 7:
			var u0 := i/7.0
			var u1 := (i+1)/7.0
			# The parting runs temple to chin rather than cutting a ruler-straight doll face.
			var angles: Array[float] = [
				lerpf(breaks[j+1]+0.029*side,side*1.94,u0),lerpf(breaks[j+1]+0.029*side,side*1.94,u1),
				lerpf(breaks[j]+0.029*side,side*1.94,u1),lerpf(breaks[j]+0.029*side,side*1.94,u0)]
			var points: Array[Vector3] = []
			for n: int in 4:
				var k := j+1 if n<2 else j
				points.append(Vector3(sin(angles[n])*widths[k],heights[k],cos(angles[n])*depths[k]+0.043))
			var paint := PEARL.lerp(SHADE,u0*0.55)
			if side<0:
				_join(clay,points[1],points[0],points[3],points[2],paint)
			else:
				_join(clay,points[0],points[1],points[2],points[3],paint)
			if i == 0:
				crown = points[0]; chin = points[3]
		details.limb(&"stone",chin+Vector3.BACK*0.003,crown+Vector3.BACK*0.003,0.011,0.008,CRACK,5)
	var s := float(side)
	details.limb(&"stone",Vector3(0.037*s,0.137,0.207),Vector3(0.102*s,0.150,0.169),0.011,0.006,CRACK,5)
	details.commit(parent,{&"stone":mat})
	_mesh(parent,mat,clay)

static func _join(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for v: Vector3 in [a,b,c,a,c,d]:
		tool.set_normal(normal)
		tool.set_color(tint)
		tool.add_vertex(v)

static func _mesh(parent: Node3D,mat: Material,tool: SurfaceTool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	parent.add_child(node)
