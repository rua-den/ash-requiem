extends RefCounted
## Turned wood, not a filled sphere: an actual underside, hollow dark well, rubbed light lip and missing crescent.
## One original mesh with woodgrain baked as restrained variation between adjacent staves.
const RINGS:=[[0.071,0.002],[0.133,0.017],[0.208,0.073],[0.255,0.132],[0.260,0.158],[0.225,0.158],[0.212,0.118],[0.17,0.077],[0.088,0.038],[0.001,0.032]]
const WOOD:=Color("997047")
const EDGE:=Color("b58c63")
const WELL:=Color("65452f")

static func make()->MeshInstance3D:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=36
	for j in RINGS.size()-1:
		for i in n:
			var next:=(i+1)%n
			var a:=_point(j,i,n);var b:=_point(j,next,n)
			var c:=_point(j+1,next,n);var d:=_point(j+1,i,n)
			var grain:=0.06*sin(i*1.71)+0.043*sin(i*0.62+j*0.30)
			var dye:=WOOD if j<3 else (EDGE if j in [3,4] else WELL)
			if j==5:dye=Color("ae7a50")
			dye=dye.lightened(grain) if grain>=0.0 else dye.darkened(-grain)
			_tri(st,a,b,c,dye);_tri(st,a,c,d,dye)
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true
	mat.roughness=0.88;mat.cull_mode=BaseMaterial3D.CULL_BACK
	var result:=MeshInstance3D.new();result.name="ChippedHouseholdBowl";result.mesh=st.commit();result.material_override=mat
	return result

static func _point(r:int,i:int,n:int)->Vector3:
	var radius:float=RINGS[r][0];var y:float=RINGS[r][1]
	# The missing triangle cuts below the rim on the camera-facing edge, not just a painted blemish.
	var notch:=maxf(0.0,1.0-absf(i-5.0)/2.0)
	if r in [3,4,5,6]: y-=0.071*notch;radius-=0.020*notch
	var a:=TAU*i/n
	return Vector3(cos(a)*radius,y,sin(a)*radius)
static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,dye:Color)->void:
	var normal:=(c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c]:
		st.set_normal(normal);st.set_color(dye);st.add_vertex(p)
