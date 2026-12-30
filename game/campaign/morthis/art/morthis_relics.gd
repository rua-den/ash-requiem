extends RefCounted
## Broken effigy along the west bank. All pieces join the same opaque scenery chunks.
## Zero vertex alpha selects uncut stone in morthis_masonry.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const MARBLE := Color("9e9c9c")
const MOURNER_SURFACE := Color("9e9c9c08")
const VEIL := Color("827e7f")
const RIND := Color("666364")
const IRON := Color("4b3d35")
const BRASS := Color("7b6043")
const BELL_BAND := Color("907556")
const SHALE := Color("615961")
var _batch: Batch
var _orb: Array
var _flame: Array
var _blocks: Array
var _tube: Array
var _link: Array
var _rng := RandomNumberGenerator.new()


func _init(batch: Batch) -> void:
	_batch = batch
	_blocks = BoxMesh.new().get_mesh_arrays()
	_rng.seed = 837
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	_orb = sphere.get_mesh_arrays()
	sphere.radial_segments = 5
	sphere.rings = 2
	_flame = sphere.get_mesh_arrays()
	var barrel := CylinderMesh.new()
	barrel.radial_segments = 12
	barrel.rings = 0
	_tube = barrel.get_mesh_arrays()
	var ring := TorusMesh.new()
	ring.rings = 12
	ring.ring_segments = 5
	ring.inner_radius = 0.29
	ring.outer_radius = 0.5
	_link = ring.get_mesh_arrays()


func _stone(at: Vector3, size: Vector3, color: Color, axes: Basis = Basis.IDENTITY) -> void:
	_batch.add(&"stone", _orb, Transform3D(axes * Basis.from_scale(size), at), Color(color, 0.0))


func _rod(a: Vector3, b: Vector3, width: float, tint: Color, bin: StringName = &"stone") -> void:
	var axis: Vector3 = b - a
	var basis := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_batch.add(bin, _tube, Transform3D(basis * Basis.from_scale(Vector3(width, axis.length() / 2.0, width)), (a + b) * 0.5), Color(tint, 0.0))


static func mourner_pose(at: Vector3) -> Transform3D:
	var turn := Basis(Vector3.UP, 0.78) * Basis(Vector3.RIGHT, -0.70) * Basis(Vector3.BACK, 0.66)
	return Transform3D(turn * Basis.from_scale(Vector3(1.53, 1.58, 1.36)), at)


## Carved in a tilted head, the facial planes share one surface with the eyelids and lips.
func mourner(at: Vector3) -> void:
	var pose: Transform3D = mourner_pose(at)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 54
	const LANES := 52
	var points := PackedVector3Array()
	for row: int in ROWS + 1:
		var latitude: float = lerpf(-1.49, 1.49, float(row) / ROWS)
		var y: float = sin(latitude) * 2.87
		var width: float = _mourner_width(y)
		for lane: int in LANES + 1:
			var longitude: float = lerpf(-PI * 0.5, PI * 0.5, float(lane) / LANES)
			var x: float = width * sin(longitude)
			points.append(Vector3(x, y, _mourner_depth(x, y)))
	for row: int in ROWS:
		for lane: int in LANES:
			var a: int = row * (LANES + 1) + lane
			var b: int = a + LANES + 1
			for index: int in [a, b, b + 1, a, b + 1, a + 1]:
				face.add_vertex(points[index])
	face.index()
	face.generate_normals()
	_batch.add(&"stone", face.commit_to_arrays(), pose, MOURNER_SURFACE)
	_stone(pose * Vector3(0, 0, -1.02), Vector3(4.45, 5.78, 2.66), RIND, pose.basis)
	_mourner_veil(pose)


func _mourner_width(y: float) -> float:
	return 2.28 * sqrt(maxf(0.0, 1.0 - pow(y / 2.87, 2))) * (0.91 + y * 0.034)


func _mourner_depth(x: float, y: float) -> float:
	var radius: float = sqrt(maxf(0.0, 1.0 - pow(y / 2.87, 2)))
	var z: float = sqrt(maxf(0.0, 1.0 - pow(x / _mourner_width(y), 2))) * radius * 1.80
	var d: float = absf(x)
	var eye: float = y - (0.23 - (d - 0.82) * 0.18 - pow(d - 0.82, 2) * 0.44)
	z += 0.29 * _plane(d - 0.89, y - 0.69, 0.68, 0.24)
	z -= 0.30 * _plane(d - 0.86, y - 0.32, 0.68, 0.29)
	z += 0.12 * _plane(d - 0.83, eye - 0.03, 0.48, 0.13)
	z -= 0.27 * _plane(d - 0.89, eye + 0.037, 0.48, 0.059)
	z += 0.34 * _plane(d - 1.05, y + 0.32, 0.66, 0.37)
	z += 0.39 * _plane(x, y - 0.04, 0.25, 0.89)
	z += 0.55 * _plane(x, y + 0.45, 0.30, 0.25)
	z += 0.22 * _plane(d - 0.29, y + 0.52, 0.15, 0.15)
	z -= 0.20 * _plane(d - 0.24, y + 0.64, 0.13, 0.082)
	var lip: float = y + 1.20 + 0.12 * x * x
	z += 0.23 * _plane(x, lip - 0.12, 0.62, 0.13) + 0.18 * _plane(x, lip + 0.17, 0.58, 0.13)
	z -= 0.19 * _plane(x, lip, 0.63, 0.075)
	z += 0.29 * _plane(x, y + 1.91, 0.79, 0.36)
	return z


func _plane(x: float, y: float, width: float, height: float) -> float:
	return exp(-pow(x / width, 2) - pow(y / height, 2))


## One vaulted drapery with a carved, double lip above the face and deep folds sweeping to the torn hem.
func _mourner_veil(pose: Transform3D) -> void:
	var veil := SurfaceTool.new()
	veil.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PANELS := 78
	const FOLDS := 10
	var points := PackedVector3Array()
	for row: int in FOLDS + 1:
		var u: float = row / float(FOLDS)
		for i: int in PANELS + 1:
			var t: float = lerpf(-1.0, 1.0, float(i) / PANELS)
			var theta: float = t * 2.46 + sin(t * 4.7) * u * 0.16
			var ripple: float = sin(theta * 10.5 + u * 2.4) * (0.075 + 0.12 * u)
			ripple += sin(theta * 23.0 + u * 4.0) * (0.026 + 0.04 * u)
			var cuff: float = exp(-pow((u - 0.08) / 0.075, 2)) * 0.20 + exp(-pow((u - 0.29) / 0.07, 2)) * 0.12
			var splay: float = pow(u, 0.84) * (0.34 + 0.18 * absf(t))
			var x: float = sin(theta) * (1.94 + splay + ripple + cuff)
			var y: float = cos(theta) * (2.50 + splay + ripple + cuff) + 0.19 - u * absf(t) * 0.56
			var z: float = 1.01 - 2.62 * u - absf(t) * (0.10 + 0.37 * u)
			z += ripple * 0.23 + cuff * 0.36 + pow(u, 4.0) * 0.23 * sin(theta * 17.0)
			points.append(Vector3(x, y, z))
	for row: int in FOLDS:
		for lane: int in PANELS:
			var a: int = row * (PANELS + 1) + lane
			var b: int = a + PANELS + 1
			for index: int in [b, b + 1, a + 1, b, a + 1, a]:
				veil.add_vertex(points[index])
	veil.index()
	veil.generate_normals()
	_batch.add(&"stone", veil.commit_to_arrays(), pose, Color(VEIL, 0.0))


## Slabs and wax at the feet of the relics join them to the exposed bank.
func bank(start: Vector3, length: float) -> void:
	for i: int in ceili(length * 1.4):
		var pos: Vector3 = start + Vector3(-_rng.randf_range(0.7, 1.8), -0.65, -i * 0.7)
		var size := Vector3(1.2, _rng.randf_range(0.65, 1.52), 1.15)
		_batch.clump(&"base", pos, size, Color(SHALE.lightened(_rng.randf_range(0.0, 0.25)), 0), _rng)
		if i % 5 == 1:
			for j: int in 3:
				var foot := Vector3(start.x - 0.24 - 0.13 * j, start.y, pos.z + j * 0.2)
				var wick: Vector3 = foot + Vector3.UP * _rng.randf_range(0.13, 0.32)
				_rod(foot, wick, 0.11, MARBLE)
				_batch.add(&"glow", _flame, Transform3D(Basis.from_scale(Vector3(0.08, 0.19, 0.08)), wick + Vector3.UP * 0.075), Color("ffcf80"))


## A toppled guardian folded over its knees in the ash of the well bank.
func sentinel(at: Vector3) -> void:
	var pose := Transform3D(Basis(Vector3.UP, 0.66), at)
	var scale := Basis(Vector3.RIGHT, -0.36)
	var plate := Color("7a7473")
	var hem := Color("50373d")
	_stone(pose * Vector3(0, 0.72, -0.07), Vector3(1.85, 1.82, 1.22), SHALE, pose.basis * scale)
	_stone(pose * Vector3(0, 1.72, -0.33), Vector3(1.03, 1.14, 0.94), plate.darkened(0.18), pose.basis * scale)
	_stone(pose * Vector3(0, 1.68, 0.06), Vector3(0.66, 0.74, 0.31), Color("27232b"), pose.basis * scale)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.75, 1.17, -0.17)
		var elbow := Vector3(side * 0.96, 0.53, 0.33)
		var glove := Vector3(side * 0.63, 0.31, 0.84)
		var knee := Vector3(side * 0.58, 0.35, 0.64)
		_stone(pose * shoulder, Vector3(0.71, 0.59, 0.73), plate, pose.basis * scale)
		_rod(pose * shoulder, pose * elbow, 0.28, SHALE)
		_rod(pose * elbow, pose * glove, 0.25, plate)
		_stone(pose * knee, Vector3(0.66, 0.56, 0.85), plate.darkened(0.20), pose.basis)
		_rod(pose * knee, pose * Vector3(side * 0.77, 0.13, 1.24), 0.24, SHALE)
		for fold: int in 4:
			var root := Vector3(side * (0.43 + 0.12 * fold), 0.99 - 0.09 * fold, -0.53)
			var fall := Vector3(side * (0.59 + fold * 0.22), 0.02, -1.29 + fold * 0.12)
			_rod(pose * root, pose * fall, 0.17, hem.darkened(0.07 * fold), &"base")


func hand(at: Vector3) -> void:
	var pose := Transform3D(Basis(Vector3.UP, 0.17), at)
	_stone(pose * Vector3(-0.44, -3.0, -0.13), Vector3(3.4, 8.2, 4.55), RIND, pose.basis)
	_stone(pose * Vector3(0.02, 0.04, 0.0), Vector3(2.8, 3.39, 5.12), MARBLE.darkened(0.18), pose.basis)
	for i: int in 4:
		var finger_height: float = [3.3, 4.5, 4.07, 3.38][i]
		var row: float = (i - 1.5) * 1.06
		var root: Vector3 = pose * Vector3(0.18, 0.52, row)
		var joint: Vector3 = pose * Vector3(-0.21, finger_height * 0.53, row * 1.12)
		var bend: Vector3 = pose * Vector3(0.21, finger_height * 0.88, row * 1.23)
		var tip: Vector3 = pose * Vector3(0.92, finger_height * 1.02, row * 1.33)
		_finger(root, joint, bend, tip, 1.16 - 0.085 * i)
	_finger(pose * Vector3(0.56, -0.10, 1.13), pose * Vector3(1.08, 0.37, 2.08),
		pose * Vector3(1.58, 1.35, 2.52), pose * Vector3(1.79, 1.83, 2.28), 1.28)


func _finger(root: Vector3, joint: Vector3, bend: Vector3, tip: Vector3, width: float) -> void:
	var sweep := SurfaceTool.new()
	sweep.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centers: Array[Vector3] = [root, root.lerp(joint, 0.65), joint, joint.lerp(bend, 0.55),
		bend, bend.lerp(tip, 0.65), tip, tip + bend.direction_to(tip) * width * 0.10]
	var radii: Array[float] = [0.45, 0.36, 0.40, 0.31, 0.34, 0.29, 0.26, 0.045]
	const FACETS := 8
	var rings := PackedVector3Array()
	for i: int in centers.size():
		var along: Vector3 = centers[maxi(i - 1, 0)].direction_to(centers[mini(i + 1, centers.size() - 1)])
		var across: Vector3 = along.cross(Vector3.BACK).normalized()
		var dorsal: Vector3 = across.cross(along).normalized()
		for facet: int in FACETS:
			var angle: float = facet * TAU / FACETS
			var radius: float = radii[i] * width * _rng.randf_range(0.94, 1.06)
			rings.append(centers[i] + (across * cos(angle) * 0.83 + dorsal * sin(angle)) * radius)
	for i: int in centers.size() - 1:
		for facet: int in FACETS:
			var a: int = i * FACETS + facet
			var b: int = i * FACETS + (facet + 1) % FACETS
			for index: int in [a, b, b + FACETS, a, b + FACETS, a + FACETS]:
				sweep.add_vertex(rings[index])
	sweep.index()
	sweep.generate_normals()
	_batch.add(&"stone", sweep.commit_to_arrays(), Transform3D.IDENTITY, Color(MARBLE, 0.0))


func chain(start: Vector3, end: Vector3, width: float) -> void:
	var turn := Basis(Quaternion(Vector3.UP, start.direction_to(end)))
	var count: int = maxi(2, roundi(start.distance_to(end) / (width * 1.12)))
	for i: int in count:
		var twist := Basis(Vector3.UP, 0.25 + PI * 0.5 * (i % 2))
		var axes := turn * twist * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, 1, 1.6) * width)
		_batch.add(&"winch", _link, Transform3D(axes, start.lerp(end, float(i) / count)), Color(IRON.lightened(0.04 + 0.12 * absf(sin(i * 1.7))), 0.0))


## The belfry is slipping into the street. Its torn ribs bracket the mouth of the bell.
func belfry(at: Vector3) -> void:
	var lean := Basis(Vector3.BACK, -0.38)
	var post := lean * Basis.from_scale(Vector3(0.68, 8.4, 0.62))
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = at + Vector3(-1.26, -0.86, side * 2.5)
		_batch.add(&"base", _blocks, Transform3D(post, foot), RIND)
		for h: float in [1.4, 2.8, 3.13]:
			_batch.add(&"base", _blocks, Transform3D(lean * Basis.from_scale(Vector3(0.97, 0.17, 1.0)), foot + lean.y * h), MARBLE)
		var end: Vector3 = foot + lean.y * 4.15
		_rod(end, end + Vector3(0.08, 0.45, -side * 1.2), 0.43, RIND)
		_stone(foot + Vector3(0.69, -0.17, 0), Vector3(2.3, 2.4, 1.7), SHALE)
	_rod(at + Vector3(-1.9, -4.0, 0), at + Vector3(-1.1, -0.1, 0), 2.9, SHALE)
	for side: float in [-1.0, 1.0]:
		var root := at + Vector3(-1.32, 0.14, side * 2.01)
		var knee := at + Vector3(-0.78, 1.97, side * 1.64)
		var shoulder := at + Vector3(-0.26, 3.03, side * 0.83)
		var tip := at + Vector3(0.04, 3.48, side * 0.35)
		_rod(root, knee, 0.33, RIND.lightened(0.17))
		_rod(knee, shoulder, 0.28, RIND.lightened(0.35))
		_rod(shoulder, tip, 0.24, RIND.lightened(0.23))
		for j: int in 3:
			var sill: Vector3 = root.lerp(knee, float(j) / 3.0)
			_batch.add(&"base", _blocks, Transform3D(lean * Basis.from_scale(Vector3(0.72, 0.13, 0.48)),
				sill + Vector3(0.16, -0.25, 0.11)), Color(RIND, 0.0))
	bell(at + Vector3(0.06, -0.15, 0), Vector3(0.76, -0.64, 0.11), 1.24)


## A hollow casting with a flared lip. Lathe sections run along the fallen bell's axis.
func bell(at: Vector3, axis: Vector3, scale: float) -> void:
	var orient := Basis(Quaternion(Vector3.UP, axis.normalized()))
	var outside: Array[Vector2] = [
		Vector2(0.04, -1.80), Vector2(0.82, -1.60), Vector2(1.04, -1.30), Vector2(1.09, -0.81),
		Vector2(1.15, -0.77), Vector2(1.15, -0.68), Vector2(1.10, -0.61), Vector2(1.10, -0.50),
		Vector2(1.24, 0.52), Vector2(1.48, 1.10), Vector2(1.73, 1.31), Vector2(1.88, 1.40),
		Vector2(1.91, 1.47), Vector2(1.90, 1.57), Vector2(1.85, 1.59), Vector2(1.63, 1.59),
	]
	var inside: Array[Vector2] = [
		Vector2(0.01, -1.24), Vector2(0.90, -1.10), Vector2(1.13, 0.64), Vector2(1.63, 1.59),
	]
	var pose := Transform3D(orient.scaled(Vector3.ONE * scale), at)
	for i: int in outside.size() - 1:
		var tint: Color = Color("65544900")
		if i in [4, 11, 13, 14]:
			tint = Color(BELL_BAND, 0.41)
		elif i in [1, 5, 10, 12]:
			tint = Color(BRASS, 0.18)
		_bell_ring(pose, outside[i], outside[i + 1], tint, false)
	for i: int in inside.size() - 1:
		_bell_ring(pose, inside[i], inside[i + 1], Color("241d2100"), true)
	var clapper: Vector3 = at + orient.y * 1.1 * scale + Vector3.DOWN * 0.35 * scale
	_rod(at - orient.y * scale, clapper, scale * 0.21, IRON, &"winch")
	_batch.add(&"winch", _orb, Transform3D(Basis.from_scale(Vector3.ONE * 0.67 * scale), clapper), Color(BRASS.darkened(0.20), 0.0))


## One course of the casting. The inside is a darker concave shell.
func _bell_ring(pose: Transform3D, a: Vector2, b: Vector2, tint: Color, hollow: bool) -> void:
	var shell := CylinderMesh.new()
	shell.radial_segments = 24
	shell.rings = 0
	shell.cap_top = false
	shell.cap_bottom = false
	shell.flip_faces = hollow
	shell.top_radius = b.x
	shell.bottom_radius = a.x
	shell.height = maxf(b.y - a.y, 0.01)
	_batch.add(&"winch", shell.get_mesh_arrays(),
		pose * Transform3D(Basis.IDENTITY, Vector3.UP * (a.y + b.y) * 0.5), tint)
