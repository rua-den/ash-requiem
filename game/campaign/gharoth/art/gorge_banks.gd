extends RefCounted
## Cold ravine scenery, entirely outside the existing road collision envelope.
## The floor, its shader and the original ledges/roots/collision are not changed.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const BARK := Color("514944")
const CREST := Color("6a6258")
const SPLIT := Color("302e30")
const LICHEN := Color("625e4d")
const STONE := Color("4b4849")
const SHALE := Color("514b47")
const DEEP := Color("3b383c")
const EDGE := 8.38

static func dress(art: Node3D) -> void:
	var root := Node3D.new()
	root.name = "OuterGorge"
	art.add_child(root)
	var b := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 62342
	# A camera-facing low wall is never added on the play lane. The terrain peels
	# down in broad stepped shoulders; taller fossil trunks stand on the distant left.
	for side: int in [-1, 1]:
		for station: int in 20:
			var z: float = 6.0 - station * 3.4 + rng.randf_range(-0.05,0.05)
			var y := rng.randf_range(-0.35, -0.13) if side == -1 else rng.randf_range(-0.70, -0.40)
			var stretch := rng.randf_range(3.07, 3.26)
			for tier: int in 3:
				var start := EDGE + tier * 1.62
				var width := 1.9 + 0.20 * tier
				var top := y - tier * 0.68
				var depth := rng.randf_range(1.10, 1.50)
				var color := SHALE.lerp(DEEP, tier * 0.31).darkened(rng.randf_range(0.04,0.23))
				_stratum(b, side, start, width, top, depth, z, stretch, color)
			if station % 2 == 0:
				var near_at := Vector3(side * (EDGE + 1.15),y - 0.10,z + 0.36)
				_outcrop(b, near_at, rng, side)
			if side < 0:
				var threshold := Vector3(-EDGE - 2.65, y - 0.15, z + rng.randf_range(-0.72,0.72))
				_deadwood(b, threshold, rng, 0.9 + rng.randf_range(0.03,0.37), station % 3 != 1)
				if station % 2 == 0:
					var far_at := Vector3(-EDGE - 6.2, y - 1.0, z - 1.18)
					_deadwood(b, far_at, rng, 1.3 + rng.randf_range(0.07,0.30), true)
			elif station % 3 == 0:
				# Low jagged stumps sit BELOW the near edge. Never hide an approaching player.
				_deadwood(b, Vector3(EDGE + 2.28, y - 0.40,z + 0.65), rng, 0.58, false)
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
	mat.albedo_color = Color("a59787")
	mat.roughness = 0.97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	b.commit(root, {&"stone":mat})

static func _stratum(b: RefCounted,side: int,start: float,width: float,top: float,depth: float,z: float,span: float,color: Color) -> void:
	var lo := side * start
	var hi := side * (start + width)
	var x0 := minf(lo,hi)
	var x1 := maxf(lo,hi)
	var half := span * 0.5
	# A broad solid slab tapers inward at the break and then a darker seam
	# separates the coarse layers. Every corner remains beyond +/− 8.38.
	var outer0 := x0 + (0.11 if side<0 else 0.17)
	var outer1 := x1 - (0.25 if side<0 else 0.05)
	var nose := 0.12*sin(z*0.9+x0*1.8)
	b.prism(&"stone",PackedVector3Array([
		Vector3(outer0,top,z+half-0.08),Vector3(outer1,top-0.085,z+half-0.20),
		Vector3(x1-0.08,top-0.05+nose,z-half+0.15),Vector3(x0+0.065,top+0.025,z-half+0.06),
		Vector3(x0+0.025,top-depth,z+half-0.07),Vector3(x1-0.02,top-depth+0.05,z+half-0.07),
		Vector3(x1-0.02,top-depth+0.05,z-half+0.06),Vector3(x0+0.025,top-depth,z-half+0.06)]),color)
	# Separate tapered rock flakes along the face. The local dark, narrow gaps
	# between adjacent solids are actual depth rather than overlapping triangles.
	for j in 3:
		var zz:=z-0.82+j*0.75+0.105*sin(z+j)
		var face_x:=side*(start+width-0.22)
		var at:=Vector3(face_x,top-depth*0.74,zz)
		var cap:=at+Vector3(-side*(0.25+0.05*j),depth*0.66,0.09*(j-1))
		b.limb(&"stone",at,cap,0.23,0.055,color.lightened(0.05+0.015*j),6)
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

static func _deadwood(b: RefCounted,base:Vector3,rng:RandomNumberGenerator,size:float,tall:bool)->void:
	var lean := Vector3(rng.randf_range(-0.46,0.46),0,rng.randf_range(-0.36,0.36))
	var segments: int = 5 if tall else 3
	var height: float = (rng.randf_range(3.4,5.0) if tall else rng.randf_range(0.85,1.20)) * size
	var radii: Array[float] = [0.43,0.37,0.31,0.27,0.21,0.16]
	for i in segments:
		var u := float(i)/segments
		var v := float(i+1)/segments
		var bottom := base + Vector3.UP * height*u + lean*u*u
		var top := base + Vector3.UP * height*v + lean*v*v
		var r1 := radii[i]*size
		var r2 := radii[i+1]*size if tall else r1*0.89
		b.limb(&"stone",bottom,top,r1,r2,BARK.darkened(0.20+0.05*(i%2)),10)
		# Wedge-shaped vertical ribs resist the familiar flat rail/tree silhouette.
		for k in 7:
			var a := TAU*k/7 + 0.22 + (i%2)*0.035
			var d := Vector3(cos(a),0,sin(a))
			var light := CREST.darkened(0.06*(k%4))
			b.limb(&"stone",bottom+d*r1*0.91,top+d*r2*0.93,r1*0.19,r2*0.13,light,5)
			if i%2 == 0:
				b.limb(&"stone",bottom+d.rotated(Vector3.UP,0.18)*r1*0.97,
					top+d.rotated(Vector3.UP,0.18)*r2*0.96,r1*0.035,r2*0.027,SPLIT,4)
	var tip := base + Vector3.UP*height + lean
	if not tall:
		for j in 3:
			var radius := radii[2]*size*(1.0-j*0.25)
			b.limb(&"stone",tip+Vector3.UP*(0.012*j),tip+Vector3.UP*(0.015*(j+1)),radius,radius*0.94,
				CREST.darkened(0.16*j),10)
		return
	# High crown forks mostly along the outer bank. Their angled silhouette
	# separates these dead things from the three low, warm live military knots.
	for j: int in 3:
		var seed := rng.randf_range(-0.32,0.32)
		var start := tip - Vector3.UP*(0.35+j*0.42)*size
		var along := Vector3(-0.60-0.18*j,0.48,(-1.0 if j%2 else 1.0)*(0.75+seed))
		var knee := start+along*size
		var end := knee+(along+Vector3.UP*0.48)*size
		b.limb(&"stone",start,knee,0.16*size,0.10*size,BARK,7)
		b.limb(&"stone",knee,end,0.095*size,0.009*size,CREST.darkened(0.20),6)
		b.clump(&"stone",knee,Vector3(0.16,0.08,0.22)*size,LICHEN,rng)
