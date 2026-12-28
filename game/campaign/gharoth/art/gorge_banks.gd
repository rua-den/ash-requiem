extends RefCounted
## Broken, stepped bedrock covers the ravine boundary. Its near lip follows the road edge.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const BARK := Color("5a5047")
const CREST := Color("928471")
const SPLIT := Color("37323a")
const LICHEN := Color("77745a")
const STONE := Color("887c70")
const SHALE := Color("8d7b69")
const DEEP := Color("4e5154")
const EDGE := 7.98

static func dress(art: Node3D) -> void:
	var root := Node3D.new()
	root.name = "OuterGorge"
	art.add_child(root)
	var b := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 62342
	# The road edge falls away in three irregular shelves. Keep the positive-X side
	# low in the foreground and give the distant side room for overlapping crowns.
	for side: int in [-1, 1]:
		var leading_z := 5.0
		for station: int in 21:
			var span := rng.randf_range(2.9, 3.6)
			var z := leading_z - span * 0.5
			leading_z -= span
			var y := rng.randf_range(0.16, 0.51) if side < 0 else rng.randf_range(0.02, 0.20)
			for tier: int in 3:
				var setback := 0.0 if tier == 0 else rng.randf_range(-0.34, 0.40)
				var start := EDGE + tier * 1.61 + setback
				var width := rng.randf_range(2.01, 2.64)
				var top := y - tier * 0.68 - setback * 0.4
				var depth := rng.randf_range(0.97, 1.39)
				var color := SHALE.lerp(DEEP, tier * 0.37).darkened(rng.randf_range(0.04, 0.22))
				_stratum(b, side, start, width, top, depth, z, span + 0.46, color)
			var near_at := Vector3(side * (EDGE + 0.76), y - 0.12, z + 0.36)
			_outcrop(b, near_at, rng, side)
			if side < 0:
				var threshold := Vector3(-EDGE - rng.randf_range(1.45, 2.85), y - 0.44, z + rng.randf_range(-0.7, 0.7))
				_deadwood(b, threshold, rng, rng.randf_range(0.85, 1.39), station % 4 != 2)
				if station % 3 != 1:
					var far_at := Vector3(-EDGE - rng.randf_range(4.1, 5.7), y - 1.47, z - 1.18)
					_deadwood(b, far_at, rng, rng.randf_range(1.15, 1.67), true, 0.33)
			elif station % 3 == 0:
				_deadwood(b, Vector3(EDGE + 2.28, y - 0.64, z + 0.65), rng, 0.77, false)
	# Broken branches framing the far tunnel: placed beyond the wall, not inside
	# the legal movement lane, and never used as actual live root sockets.
	for side: int in [-1, 1]:
		var foot := Vector3(side*4.4,-0.4,-59.5)
		var knee := foot + Vector3(-side*0.46,3.6,0.10)
		var end := knee + Vector3(-side*3.5,1.07,0.42)
		b.limb(&"stone",foot,knee,1.08,0.68,BARK,10)
		b.limb(&"stone",knee,end,0.72,0.32,BARK,10)
		b.limb(&"stone",foot+Vector3(0,0,0.4),knee+Vector3(0,0,0.43),0.16,0.10,CREST,5)
		b.limb(&"stone",knee+Vector3(0,0,0.42),end+Vector3.UP*0.15,0.10,0.045,CREST,5)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color("d2c6b8")
	mat.roughness = 0.97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	b.commit(root, {&"stone":mat})

static func _stratum(b: RefCounted,side: int,start: float,width: float,top: float,depth: float,z: float,span: float,color: Color) -> void:
	var lo := side * start
	var hi := side * (start + width)
	var x0 := minf(lo,hi)
	var x1 := maxf(lo,hi)
	var half := span * 0.5
	# Sheared corners and overlapping edges give the strata a broken, solid profile.
	var outer0 := x0 + (0.12 if side < 0 else 0.02)
	var outer1 := x1 - (0.02 if side < 0 else 0.17)
	var nose := 0.19 * sin(z * 0.9 + x0 * 1.8)
	b.prism(&"stone",PackedVector3Array([
		Vector3(outer0,top,z+half-0.08),Vector3(outer1,top-0.085,z+half-0.20),
		Vector3(x1-0.08,top-0.05+nose,z-half+0.15),Vector3(x0+0.065,top+0.025,z-half+0.06),
		Vector3(x0+0.025,top-depth,z+half-0.07),Vector3(x1-0.02,top-depth+0.05,z+half-0.07),
		Vector3(x1-0.02,top-depth+0.05,z-half+0.06),Vector3(x0+0.025,top-depth,z-half+0.06)]),color)
	# Exposed flakes catch light at the break in each shelf.
	for j in 3:
		var zz:=z-0.82+j*0.75+0.105*sin(z+j)
		var face_x:=side*(start+width-0.22)
		var at:=Vector3(face_x,top-depth*0.74,zz)
		var cap:=at+Vector3(-side*(0.10+0.10*j),depth*0.74,0.25*(j-1))
		b.limb(&"stone",at,cap,0.35,0.07,color.lightened(0.07+0.024*j),5)
	for k in 2:
		var at:=Vector3((x0+x1)*0.5+0.03+k*0.24,top+0.012,z+0.66-0.31*k)
		b.limb(&"stone",at,at+Vector3(side*0.31,0.06,-0.22),0.072,0.009,color.darkened(0.16),6)

static func _outcrop(b: RefCounted,at:Vector3,rng:RandomNumberGenerator,side:int)->void:
	var scale:=rng.randf_range(0.76,1.17)
	for j in 3:
		var foot := at + Vector3(side*(0.28*j),-j*0.11,0.27*j)
		var cap := foot + Vector3(side*0.14, (0.56+0.10*(j%2))*scale, 0.13)
		b.limb(&"stone",foot,cap,0.48*scale,0.27*scale,STONE.lightened(j*0.065),7)
		b.limb(&"stone",cap,cap+Vector3(side*0.11,0.04,0.07),0.29*scale,0.22*scale,SHALE.darkened(j*0.07),7)

static func _deadwood(b: RefCounted,base:Vector3,rng:RandomNumberGenerator,size:float,tall:bool,depth_tint := 0.0)->void:
	var lean := Vector3(rng.randf_range(-0.90,0.42),0,rng.randf_range(-0.64,0.64))
	var segments: int = 5 if tall else 3
	var height: float = (rng.randf_range(3.4,5.0) if tall else rng.randf_range(0.85,1.20)) * size
	var radii: Array[float] = [0.43,0.37,0.31,0.27,0.21,0.16]
	var bark := BARK.lerp(DEEP, depth_tint)
	var crest := CREST.lerp(DEEP, depth_tint)
	for j: int in 3:
		var root_dir := Vector3(-0.18 - 0.21 * j, -0.07, float(j - 1) * 0.83)
		b.limb(&"stone", base + Vector3.UP * size * 0.56, base + root_dir * size,
			0.21 * size, 0.042 * size, bark, 6)
	for i in segments:
		var u := float(i)/segments
		var v := float(i+1)/segments
		var bottom := base + Vector3.UP * height*u + lean*u*u
		var top := base + Vector3.UP * height*v + lean*v*v
		var r1 := radii[i]*size
		var r2 := radii[i+1]*size if tall else r1*0.89
		b.limb(&"stone",bottom,top,r1,r2,bark.darkened(0.15+0.05*(i%2)),10)
		# Wedge-shaped vertical ribs resist the familiar flat rail/tree silhouette.
		for k in 7:
			var a := TAU*k/7 + 0.22 + (i%2)*0.035
			var d := Vector3(cos(a),0,sin(a))
			var light := crest.darkened(0.075*(k%4))
			b.limb(&"stone",bottom+d*r1*0.91,top+d*r2*0.93,r1*0.19,r2*0.13,light,5)
			if i%2 == 0:
				b.limb(&"stone",bottom+d.rotated(Vector3.UP,0.18)*r1*0.97,
					top+d.rotated(Vector3.UP,0.18)*r2*0.96,r1*0.035,r2*0.027,SPLIT,4)
	var tip := base + Vector3.UP*height + lean
	if not tall:
		for j in 3:
			var radius := radii[2]*size*(1.0-j*0.25)
			b.limb(&"stone",tip+Vector3.UP*(0.012*j),tip+Vector3.UP*(0.015*(j+1)),radius,radius*0.94,
				crest.darkened(0.16*j),10)
		return
	# High crown forks mostly along the outer bank. Their angled silhouette
	# separates these dead things from the three low, warm live military knots.
	for j: int in 3:
		var seed := rng.randf_range(-0.32,0.32)
		var start := tip - Vector3.UP*(0.35+j*0.42)*size
		var along := Vector3(-0.60-0.18*j,0.48,(-1.0 if j%2 else 1.0)*(0.75+seed))
		var knee := start+along*size
		var end := knee+(along+Vector3.UP*0.48)*size
		b.limb(&"stone",start,knee,0.16*size,0.10*size,bark,7)
		b.limb(&"stone",knee,end,0.095*size,0.009*size,crest.darkened(0.20),6)
		b.clump(&"stone",knee,Vector3(0.16,0.08,0.22)*size,LICHEN.lerp(DEEP, depth_tint),rng)
		if j != 1:
			var spur := knee + Vector3(-0.29, 0.93, 0.52 * (j - 1)) * size
			b.limb(&"stone",knee,spur,0.078*size,0.018*size,crest.darkened(0.09),5)
