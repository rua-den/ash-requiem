extends RefCounted
## Re-skins the exact live socket/pulse mesh instances. The route continues to own each
## receiver, root's size and transform, track endpoints, pulse position/visibility and cut.
## No second knot, signal, collider, action, glow marker on the road or ground mesh.
const DARK:=Color("69594a")
const BARK:=Color("967c59")
const VEIN:=Color("c19b64")
const PULSE:=Color("dabc87")

static func dress(layout:Node3D)->void:
	# A pure art-only contract fixture can build the background without making a route.
	if not layout.has_method("show_cart"):return
	var sockets:Dictionary=layout.get("roots")
	var pods:Dictionary=layout.get("roots_mat")
	var tracks:Dictionary=layout.get("tracks")
	var pulses:Dictionary=layout.get("pulses")
	var bark:=StandardMaterial3D.new()
	bark.vertex_color_use_as_albedo=true
	bark.vertex_color_is_srgb=true
	bark.roughness=0.89
	bark.albedo_color=Color("896c54")
	bark.cull_mode=BaseMaterial3D.CULL_DISABLED
	var pod_pigment:=bark.duplicate() as StandardMaterial3D
	pod_pigment.albedo_color=Color("b99165")
	var flash:=bark.duplicate() as StandardMaterial3D
	flash.albedo_color=Color.WHITE
	flash.emission_enabled=true
	flash.emission=Color("ab8354")
	flash.emission_energy_multiplier=0.49
	var track:=_fiber(false)
	var knot:=_knot()
	var pulse:=_fiber(true)
	for id:StringName in sockets:
		var pod:=pods[id] as MeshInstance3D
		var line:=tracks[id][0] as MeshInstance3D
		var bead:=pulses[id] as MeshInstance3D
		pod.mesh=knot;pod.material_override=pod_pigment
		line.mesh=track;line.material_override=bark
		bead.mesh=pulse;bead.material_override=flash
		# Original little branches, joined to that same real pod. Non-mesh
		# children are the original root receiver/zone: never modify them.
		for child:Node in (sockets[id] as Node3D).get_children():
			if child is MeshInstance3D and child!=pod:
				(child as MeshInstance3D).mesh=track
				(child as MeshInstance3D).material_override=bark

static func _fiber(light:bool)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides:=10
	var rows:=12
	for j in rows:
		for i in sides:
			var n:=(i+1)%sides
			var a:=_stem(j,i,rows,sides,light)
			var b:=_stem(j,n,rows,sides,light)
			var c:=_stem(j+1,n,rows,sides,light)
			var d:=_stem(j+1,i,rows,sides,light)
			# A single thin mineral seam in a tapered cross section. Most of the
			# width is rough bark, not a straight glowing objective line.
			var color:=PULSE if light else (VEIN if i in [2,7] else DARK.lerp(BARK,0.16+0.13*((j+i)%4)))
			_quad(st,a,b,c,d,color)
	return st.commit()

static func _stem(row:int,side:int,rows:int,sides:int,light:bool)->Vector3:
	var u:=float(row)/rows
	var p:=TAU*float(side)/sides+0.09*sin(u*TAU*2)
	var taper:=sin(u*PI) if light else 0.78+0.16*sin(u*PI)
	var radius:=maxf(0.025,0.45*taper)*(0.94+0.10*sin(p*3.0+u*10.0))
	var cx:=0.035*sin(u*PI*3.0)
	return Vector3(cos(p)*radius+cx,sin(p)*radius,u-0.5)

static func _knot()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=10;var sides:=16
	for r:int in rows:
		for i:int in sides:
			var n:=(i+1)%sides
			var a:=_bud(r,i,rows,sides);var b:=_bud(r,n,rows,sides)
			var c:=_bud(r+1,n,rows,sides);var d:=_bud(r+1,i,rows,sides)
			var seam:=i in [2,7,12]
			var pigment:=VEIN.lerp(BARK,0.14+0.07*(r%3)) if seam else DARK.lerp(BARK,0.38+0.10*((r+i)%3))
			_quad(st,a,b,c,d,pigment)
	return st.commit()

static func _bud(r:int,i:int,rows:int,sides:int)->Vector3:
	var v:=float(r)/rows
	var a:=TAU*i/sides
	var cap:=maxf(0.025,0.47*sin(v*PI))
	var corrugation:=1.0+0.11*cos(a*5.0+v*1.2)
	var radius:=minf(0.494,cap*corrugation)
	return Vector3(cos(a)*radius,0.49-v*0.98,sin(a)*radius)

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	for tri:Array in [[a,b,c],[a,c,d]]:
		var p:Vector3=tri[0];var q:Vector3=tri[1];var r:Vector3=tri[2]
		var normal:=(r-p).cross(q-p).normalized()
		for vertex:Vector3 in tri:
			st.set_normal(normal);st.set_color(color);st.add_vertex(vertex)
