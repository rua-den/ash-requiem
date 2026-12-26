extends RefCounted
## Original, bone-local late-Part-I regalia. We retain the existing native armor kit and licensed bare actor mesh;
## only the damaged circlet, king's grey beard, the worn blade and two carved stone vanes are new.
const Batch:=preload("res://game/campaign/garden/art/garden_batch.gd")
const STONE:=Color("7c7277")
const EDGE:=Color("ae9a83")
const DARK:=Color("51484f")
const BRASS:=Color("ad8e62")
const GOLD:=Color("d9bb81")
const RUST:=Color("876546")
const IRON:=Color("685c5e")
const STEEL:=Color("b0b8b5")

static func metal()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=0.55;m.metallic=0.16;return m

static func mount(sk:Skeleton3D,key:StringName,label:String)->Node3D:
	var idx:=sk.find_bone(key)
	var bone:=BoneAttachment3D.new();bone.bone_name=key;bone.name=label
	sk.add_child(bone)
	var upright:=Node3D.new();bone.add_child(upright)
	upright.basis=sk.get_bone_global_rest(idx).basis.orthonormalized().inverse()
	return upright

static func crown(head:Node3D,mat:Material)->Node3D:
	var r:=Node3D.new();r.name="BrokenSixPointCrown";head.add_child(r)
	r.position.y=0.19
	var b:=Batch.new()
	for i in 36:
		var a:=i*TAU/36;var q:=(i+1)*TAU/36
		var p:=Vector3(0.143*cos(a),0,0.133*sin(a)+0.005)
		var n:=Vector3(0.143*cos(q),0,0.133*sin(q)+0.005)
		b.limb(&"stone",p,n,0.026,0.026,BRASS,7)
		b.limb(&"stone",p+Vector3.UP*0.037,n+Vector3.UP*0.037,0.010,0.010,GOLD,6)
	for i in 6:
		# Same six attachment places / shortened prong index as the mechanical crown that is later put in Kane's hand.
		var a:=i*TAU/6;var radial:=Vector3(cos(a),0,sin(a))
		var p:=Vector3(0.141*cos(a),0.015,0.131*sin(a)+0.005)
		var height:=0.049 if i==2 else 0.159+0.022*float(i%2)
		b.limb(&"stone",p,p+Vector3.UP*height+radial*0.023,0.032,0.017 if i==2 else 0.004,GOLD,5)
	b.commit(r,{&"stone":mat})
	return r

static func age(head:Node3D,mat:Material)->void:
	var b:=Batch.new()
	# A broad silver jaw, temples and brows read well above the dark gorget. Never cover both eyes with an opaque mask.
	for i in 11:
		var a:=lerpf(-1.26,1.26,i/10.0)
		var x:=0.102*sin(a);var z:=0.086*cos(a)+0.032
		var top:=Vector3(x,0.077+0.041*absf(sin(a)),z)
		var bottom:=Vector3(x*0.67,-0.087+0.084*absf(sin(a)),z*0.88+0.022)
		b.limb(&"stone",top,bottom,0.031,0.008,Color("a89c91").darkened(0.055*(i%3)),6)
	for s:int in [-1,1]:
		b.limb(&"stone",Vector3(0.096*s,0.17,-0.013),Vector3(0.102*s,0.097,0.058),0.040,0.021,Color("9f9187"),7)
		b.limb(&"stone",Vector3(0.017*s,0.129,0.119),Vector3(0.077*s,0.136,0.083),0.010,0.007,Color("b7aea4"),6)
	b.commit(head,{&"stone":mat})

static func blade(sk:Skeleton3D,mat:Material)->Node3D:
	var h:=BoneAttachment3D.new();h.name="KingSwordGrip";h.bone_name=&"hand_r";sk.add_child(h)
	var b:=Batch.new()
	b.limb(&"stone",Vector3(0,0,-0.13),Vector3(0,0,0.16),0.032,0.036,IRON,8)
	b.limb(&"stone",Vector3(0,0,-0.15),Vector3(0,0,-0.09),0.054,0.041,BRASS,8)
	for s:int in [-1,1]:
		b.limb(&"stone",Vector3(0,0,0.156),Vector3(s*0.18,0,0.111),0.046,0.021,GOLD,7)
	b.commit(h,{&"stone":mat})
	var t:=SurfaceTool.new();t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:Array[Vector3]=[Vector3(-0.065,0,0.18),Vector3(0,0.022,0.18),Vector3(0.065,0,0.18),Vector3(0,-0.022,0.18)]
	var upper:Array[Vector3]=[Vector3(-0.046,0,0.91),Vector3(-0.006,0.018,0.91),Vector3(0.043,0,0.91),Vector3(-0.006,-0.018,0.91)]
	for i in 4:
		var n:=(i+1)%4;var tint:=STEEL if i%2==0 else IRON
		tri(t,ring[i],ring[n],upper[n],tint);tri(t,ring[i],upper[n],upper[i],tint)
		tri(t,upper[i],upper[n],Vector3(-0.023,0,1.13),tint)
	mesh(h,t,mat,"OldEdge")
	return h

static func wings(back:Node3D,mat:Material)->Array[Node3D]:
	var result:Array[Node3D]=[]
	for s:int in [-1,1]:
		var side:=Node3D.new();side.name="StoneWingWest" if s<0 else "StoneWingEast"
		side.position=Vector3(s*0.12,0.085,-0.13);back.add_child(side);result.append(side)
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var spar:=Batch.new()
		# Each rising shoulder produces one connected elbow and one descending scalloped trailing edge.
		# Five *overlapping blades of that same wing* replace feathers; no extra wings, hands, hurtboxes or projectiles.
		var root:=Vector3.ZERO;var mid:=Vector3(s*0.53,0.38,-0.10);var elbow:=Vector3(s*1.03,0.52,-0.21);var tip:=Vector3(s*1.55,0.29,-0.35)
		spar.limb(&"stone",root,mid,0.13,0.10,EDGE,7);spar.limb(&"stone",mid,elbow,0.105,0.075,STONE,7);spar.limb(&"stone",elbow,tip,0.078,0.016,EDGE,6)
		for j in 5:
			var f:=float(j)/5.0
			var x:=0.20+f*1.31
			var a:=Vector3(s*x,0.21+0.65*sin((f+0.09)*PI*0.78),-0.11-f*0.22)
			var b:=a+Vector3(s*0.38,0.10-0.18*f,-0.025)
			var q:=Vector3(s*(x+0.35),-0.53+0.24*f,-0.55-0.14*f)
			var shoulder:=a+Vector3(s*0.10,-0.20,-0.13)
			var ridge:=a+Vector3(s*0.19,-0.18,0.050)
			var dye:=STONE.lerp(EDGE,0.19*(j%3))
			tri(st,a,b,ridge,dye.lightened(0.08));tri(st,b,q,ridge,dye)
			tri(st,q,shoulder,ridge,DARK.lerp(dye,0.42));tri(st,shoulder,a,ridge,dye.darkened(0.18))
			tri(st,b,a,q,DARK)
		mesh(side,st,mat,"JoinedStonePrimaries");spar.commit(side,{&"stone":mat})
	return result

static func cuff(hand:Node3D,mat:Material)->void:
	# A local facet on the *one actual wrist*. No line all the way across the arena to compete with Kagari's local ward.
	var b:=Batch.new()
	for i in 18:
		var a:=TAU*i/18;var z:=TAU*(i+1)/18
		b.limb(&"stone",Vector3(0.068*cos(a),0.035,0.060*sin(a)),Vector3(0.068*cos(z),0.035,0.060*sin(z)),0.014,0.014,BRASS,6)
	b.limb(&"stone",Vector3(0,0.015,0.054),Vector3(0.005,0.050,0.141),0.037,0.014,Color("b4c8ca"),5)
	b.commit(hand,{&"stone":mat})

static func tri(t:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,dye:Color)->void:
	var norm:=(c-a).cross(b-a).normalized()
	for vertex:Vector3 in [a,b,c]:
		t.set_normal(norm);t.set_color(dye);t.add_vertex(vertex)
static func mesh(parent:Node3D,t:SurfaceTool,mat:Material,id:String)->void:
	var m:=MeshInstance3D.new();m.name=id;m.mesh=t.commit();m.material_override=mat;parent.add_child(m)
