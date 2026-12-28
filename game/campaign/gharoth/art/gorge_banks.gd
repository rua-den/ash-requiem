extends RefCounted
## Broken, stepped bedrock covers the ravine boundary. Its near lip follows the road edge.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const BARK := Color("5a5047")
const CREST := Color("928471")
const SPLIT := Color("37323a")
const LICHEN := Color("77745a")
const STONE := Color("757d7e")
const SHALE := Color("595e62")
const DEEP := Color("4e5154")
const EDGE := 8.0

static func dress(art: Node3D, shelf: ShaderMaterial) -> void:
	var root := Node3D.new()
	root.name = "OuterGorge"
	art.add_child(root)
	var b := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 62342
	# Adjacent banks share their cross section, so a continuous broken ledge
	# replaces the row of individual rectangular slabs.
	for side: int in [-1, 1]:
		var leading_z := 5.0
		var leading := _profile(side, leading_z, rng)
		for station: int in 21:
			var span := rng.randf_range(2.4, 3.9)
			var z := leading_z - span * 0.5
			leading_z -= span
			var trailing := _profile(side, leading_z, rng)
			_stratum(b, leading, trailing, rng)
			var crest := leading[1].lerp(trailing[1], 0.5)
			var bench := leading[4].lerp(trailing[4], 0.5)
			if station % 4 != 1:
				_outcrop(b, crest, rng, side)
			if station % 3 != 0:
				_outcrop(b, bench, rng, side)
			leading = trailing
			if side < 0:
				var threshold := bench + Vector3(-0.21, -0.18, rng.randf_range(-0.7, 0.7))
				_deadwood(b, threshold, rng, rng.randf_range(0.85, 1.39), station % 4 != 2)
				if station % 3 != 1:
					var far_at := Vector3(-EDGE - rng.randf_range(4.1, 5.7), -1.72, z - 1.18)
					_deadwood(b, far_at, rng, rng.randf_range(1.15, 1.67), true, 0.33)
			elif station % 3 == 0:
				_deadwood(b, bench + Vector3(0.12, -0.15, 0.65), rng, 0.77, false)
	# Broken branches framing the far tunnel: placed beyond the wall, not inside
	# the legal movement lane, and never used as actual live root sockets.
	for side: int in [-1, 1]:
		var foot := Vector3(side * (EDGE + 4.5), -0.4, -59.5)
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
	b.commit(root, {&"stone": mat, &"floor": shelf})

static func _profile(side: int, z: float, rng: RandomNumberGenerator) -> PackedVector3Array:
	var lift := 0.12 if side < 0 else 0.0
	var fold := rng.randf_range(-0.27, 0.46)
	var profile := PackedVector3Array([Vector3(side * EDGE, 0.018, z)])
	for point: Vector2 in [Vector2(0.77, 0.17), Vector2(1.33, 0.02), Vector2(1.81, -0.65),
			Vector2(2.55, -0.81), Vector2(3.06, -1.36), Vector2(4.71, -1.55), Vector2(6.21, -2.45)]:
		var x := side * (EDGE + point.x + fold + rng.randf_range(-0.2, 0.2))
		var y := point.y + lift + rng.randf_range(-0.14, 0.16)
		profile.append(Vector3(x, y, z + rng.randf_range(-0.42, 0.42)))
	return profile

static func _stratum(b: RefCounted, leading: PackedVector3Array, trailing: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for i: int in leading.size() - 1:
		var a := leading[i]
		var c := trailing[i + 1]
		for triangle: PackedVector3Array in [PackedVector3Array([a, leading[i + 1], c]), PackedVector3Array([a, c, trailing[i]])]:
			var normal := (triangle[2] - triangle[0]).cross(triangle[1] - triangle[0]).normalized()
			if normal.y < 0.0:
				var swap := triangle[1]
				triangle[1] = triangle[2]
				triangle[2] = swap
				normal = -normal
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = triangle
			arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([normal, normal, normal])
			var tone := rng.randf_range(0.38, 0.66)
			b.add(&"floor", arrays, Transform3D.IDENTITY, Color(tone, tone, tone))

static func _outcrop(b: RefCounted, at: Vector3, rng: RandomNumberGenerator, side: int) -> void:
	var size := rng.randf_range(0.45, 1.10)
	for j: int in rng.randi_range(2, 5):
		var radius := size * rng.randf_range(0.26, 0.64) / (1.0 + 0.22 * j)
		var center := at + Vector3(side * (0.19 + 0.18 * j), -0.035, rng.randf_range(-0.86, 0.86))
		center.x = side * maxf(absf(center.x), EDGE + radius * 1.3)
		var shape := Vector3(radius, radius * rng.randf_range(0.27, 0.62), radius * rng.randf_range(0.78, 1.53))
		b.clump(&"stone", center, shape, SHALE.lerp(STONE, rng.randf_range(0.16, 0.85)), rng)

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
