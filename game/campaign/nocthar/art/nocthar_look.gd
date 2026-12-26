extends RefCounted
## Same rig + same costume + same short blade for every form. Never read the socket, shape index, or real/fake flag.
## The actual body and boots stay on the skeleton and keep sharing the same manual Idle/Sword_Attack sample.
const Batch:=preload("res://game/campaign/garden/art/garden_batch.gd")
const CLOTH:=preload("res://game/campaign/nocthar/art/shade_cloth.gdshader")
const WOOL:=Color("504855")
const INK:=Color("39333e")
const SEAM:=Color("8b807f")
const TRIM:=Color("9a8a72")
const ASH:=Color("c6bfb1")
const LEFT:=Color("b5aa97")
const RIGHT:=Color("897e78")
const PLATE:=Color("68626a")
const HOLLOW:=Color("312c31")

static func dress(form:Node3D)->void:
	if form.has_meta(&"vault_dressed"):return
	var root:=form.get_node_or_null("Rig") as Node3D
	var sk:=root.find_child("Skeleton3D",true,false) as Skeleton3D if root else null
	if sk==null:
		push_error("Nocthar must be dressed after its native rig is present.");return
	var thread:=ShaderMaterial.new();thread.shader=CLOTH
	var metal:=_metal()
	var coat:=StandardMaterial3D.new();coat.albedo_color=Color("49434a");coat.roughness=0.92
	# Preserve true rigged legs/soles. A blanket floor-length cone would hide the one displaced dust lip on Low.
	for mesh:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=coat
		if String(mesh.name).to_lower().contains("eye"):mesh.hide()
	var hip:=_mount(sk,&"pelvis")
	_mantle(hip,thread,0.19,-0.65,0.176,0.345,0.73,0.0,TAU,INK.lerp(WOOL,0.19),false)
	var shoulder:=_mount(sk,&"spine_03")
	_mantle(shoulder,thread,0.17,-0.58,0.22,0.327,0.70,0.0,TAU,WOOL,false)
	_mantle(shoulder,thread,0.12,-1.005,0.20,0.392,0.76,0.97,TAU-0.97,INK,true)
	# Knife-like, desaturated collar points on the side of the shoulders, framing rather than concealing the narrow face.
	var collar:=SurfaceTool.new();collar.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:int in [-1,1]:
		var s:=float(side)
		var a:=Vector3(0.07*s,0.095,0.115);var b:=Vector3(0.19*s,0.10,-0.04)
		var c:=Vector3(0.31*s,0.20,-0.115);var peak:=Vector3(0.49*s,0.36,-0.18)
		var rim:=Vector3(0.245*s,0.195,0.037)
		_tri(collar,a,b,rim,PLATE);_tri(collar,b,c,rim,INK);_tri(collar,c,peak,rim,PLATE);_tri(collar,peak,a,rim,TRIM)
	_mesh(shoulder,metal,collar,"HighSplitCollar")
	var head:=_mount(sk,&"Head")
	_mantle(head,thread,0.225,-0.11,0.064,0.171,0.76,1.05,TAU-1.05,INK,false)
	var m:=SurfaceTool.new();m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:int in [-1,1]:
		var s:=float(side)
		var win:=Vector3(0.011*s,0.261 if side<0 else 0.224,0.115)
		var brow:=Vector3(0.132*s,0.188 if side<0 else 0.155,0.089)
		var rim:=Vector3(0.108*s,0.025,0.128)
		var point:=Vector3(0.016*s,-0.122 if side<0 else -0.076,0.167)
		var cheek:=Vector3(0.057*s,0.080,0.231)
		var nose:=Vector3(0.013*s,0.124 if side<0 else 0.097,0.207)
		var dye:=LEFT if side<0 else RIGHT
		_tri(m,win,brow,nose,dye.lightened(0.11));_tri(m,nose,brow,cheek,dye)
		_tri(m,brow,rim,cheek,dye.darkened(0.18));_tri(m,nose,cheek,point,dye.darkened(0.03));_tri(m,rim,point,cheek,dye.darkened(0.22))
		_tri(m,Vector3(0.032*s,0.124,0.212),Vector3(0.114*s,0.145,0.117),Vector3(0.072*s,0.106,0.205),HOLLOW)
	_mesh(head,metal,m,"DividedCourierVisor")
	# The attack animation already expects a hilt on hand_r. One compact knife follows the raw bone +Z tangent through its clip.
	var grip:=BoneAttachment3D.new();grip.name="CourierKnifeGrip";grip.bone_name=&"hand_r";sk.add_child(grip)
	var blade:=SurfaceTool.new();blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h:=Vector3(0,0,0.13);var l:=h+Vector3(-0.051,0,0.02);var r:=h+Vector3(0.073,0,0.02)
	var bend:=h+Vector3(0.122,0,0.28);var inside:=h+Vector3(0.015,0,0.25);var tip:=h+Vector3(0.102,0,0.62)
	var ridge:=h+Vector3(0.066,0.024,0.29)
	_tri(blade,l,r,ridge,ASH);_tri(blade,r,bend,ridge,PLATE);_tri(blade,bend,tip,ridge,SEAM);_tri(blade,l,ridge,inside,ASH);_tri(blade,inside,ridge,tip,TRIM)
	_mesh(grip,metal,blade,"CourierKnife")
	var fittings:=Batch.new()
	fittings.limb(&"stone",Vector3(0,0,-0.12),Vector3(0,0,0.15),0.029,0.041,INK,7)
	fittings.limb(&"stone",Vector3(-0.115,0,0.13),Vector3(0.127,0,0.17),0.034,0.009,TRIM,7)
	fittings.commit(grip,{&"stone":metal})
	form.set_meta(&"vault_dressed",true)

static func _mount(sk:Skeleton3D,key:StringName)->Node3D:
	var bone:=BoneAttachment3D.new();bone.bone_name=key;bone.name="Courier_"+String(key);sk.add_child(bone)
	var right_side:=Node3D.new();bone.add_child(right_side)
	right_side.basis=sk.get_bone_global_rest(sk.find_bone(key)).basis.orthonormalized().inverse()
	return right_side

static func _mantle(parent:Node3D,mat:Material,top:float,low:float,r0:float,r1:float,depth:float,a0:float,a1:float,shade:Color,tails:bool)->void:
	var cloth:=SurfaceTool.new();cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in 24:
		var a:=lerpf(a0,a1,i/24.0);var b:=lerpf(a0,a1,(i+1)/24.0)
		for j:int in 2:
			var t:=j*0.5;var u:=(j+1)*0.5
			var p:=_pleat(a,t,top,low,r0,r1,depth,tails);var q:=_pleat(b,t,top,low,r0,r1,depth,tails)
			var r:=_pleat(b,u,top,low,r0,r1,depth,tails);var s:=_pleat(a,u,top,low,r0,r1,depth,tails)
			var dye:=shade.lerp(SEAM,0.14 if i%3==0 else 0.032)
			_tri(cloth,p,q,r,dye);_tri(cloth,p,r,s,dye)
			if tails and j==1:
				_tri(cloth,s,r,r+Vector3.DOWN*0.011,TRIM);_tri(cloth,s,r+Vector3.DOWN*0.011,s+Vector3.DOWN*0.011,TRIM)
	_mesh(parent,mat,cloth,"PleatedShroud")

static func _pleat(a:float,t:float,top:float,low:float,r0:float,r1:float,depth:float,tails:bool)->Vector3:
	var rad:=lerpf(r0,r1,t)+(0.008+0.019*t)*cos(8*a+0.34*t)
	var hem:=0.075*sin(3*a+0.33)+0.06*cos(a)
	if tails:hem+=0.11*cos(5*a)
	return Vector3(sin(a)*rad,lerpf(top,low+hem,t),cos(a)*rad*depth-0.049*t*(1-cos(a)))

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,shade:Color)->void:
	var normal:=(c-a).cross(b-a).normalized()
	for v:Vector3 in [a,b,c]:
		st.set_color(shade);st.set_normal(normal);st.add_vertex(v)

static func _mesh(parent:Node3D,material:Material,st:SurfaceTool,label:String)->void:
	var shown:=MeshInstance3D.new();shown.name=label;shown.mesh=st.commit();shown.material_override=material;parent.add_child(shown,true)

static func _metal()->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=CLOTH;mat.set_shader_parameter("mask_metal",true);return mat
