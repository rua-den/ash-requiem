extends RefCounted
## Broken effigy along the west bank. All pieces join the same opaque scenery chunks.
## Zero vertex alpha selects uncut stone in morthis_masonry.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const MARBLE := Color("aca7a5")
const RIND := Color("827b7e")
const IRON := Color("554641")
const BRASS := Color("8e7155")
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


## The tilted face is half sunk in the bank. Local +Z faces the camera.
func mourner(at: Vector3) -> void:
	var pose := Basis(Vector3.UP, 0.86) * Basis(Vector3.RIGHT, -0.65) * Basis(Vector3.BACK, 1.0)
	_stone(at - pose.z * 1.06, Vector3(5.8, 7.2, 4.1), RIND, pose)
	_stone(at, Vector3(4.6, 6.0, 4.0), MARBLE, pose)
	_stone(at + pose * Vector3(0, -0.24, 2.0), Vector3(0.52, 1.32, 0.69), MARBLE, pose)
	for side: float in [-1.0, 1.0]:
		var tilt := pose * Basis(Vector3.BACK, side * -0.12)
		_stone(at + pose * Vector3(side * 0.88, 0.3, 1.78), Vector3(1.08, 0.34, 0.23), RIND.darkened(0.28), tilt)
		_stone(at + pose * Vector3(side * 0.88, 0.43, 1.82), Vector3(1.15, 0.44, 0.29), MARBLE, tilt)
		_stone(at + pose * Vector3(side * 0.26, -1.16, 1.78), Vector3(0.67, 0.15, 0.20), MARBLE.darkened(0.25), tilt)
		for i: int in 3:
			var base: Vector3 = Vector3(side * (2.03 + i * 0.29), 0.52 - i * 0.4, 0.51 - i * 0.2)
			_stone(at + pose * base, Vector3(0.81, 5.5, 1.32), RIND.lightened(0.13 - i * 0.05), tilt)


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
	_stone(at + Vector3(-0.44, -3.0, 0), Vector3(3.8, 8.2, 4.9), RIND)
	_stone(at, Vector3(3.6, 3.7, 6.0), MARBLE.darkened(0.18))
	for i: int in 4:
		var root: Vector3 = at + Vector3(0, 0.87, (i - 1.5) * 1.25)
		var height: float = [3.8, 4.65, 4.15, 3.05][i]
		var joint: Vector3 = root + Vector3(-0.6, height * 0.53, (i - 1.5) * 0.44)
		var bend: Vector3 = joint + Vector3(0.6, height * 0.31, 0.0)
		var tip: Vector3 = bend + Vector3(0.79, height * 0.16, 0.0)
		_finger(root, joint, bend, tip, 1.03 - 0.05 * i)
	_finger(at + Vector3(0.6, 0.0, 2.0), at + Vector3(1.15, 0.9, 3.0),
		at + Vector3(1.55, 1.95, 3.2), at + Vector3(1.9, 2.3, 2.8), 1.25)


func _finger(root: Vector3, joint: Vector3, bend: Vector3, tip: Vector3, width: float) -> void:
	_rod(root, joint, width, MARBLE.darkened(0.07))
	_stone(joint, Vector3.ONE * width * 1.08, MARBLE)
	_rod(joint, bend, width * 0.92, MARBLE)
	_stone(bend, Vector3.ONE * width * 0.96, MARBLE)
	_rod(bend, tip, width * 0.78, MARBLE)
	_stone(tip, Vector3.ONE * width * 0.78, MARBLE)


func chain(start: Vector3, end: Vector3, width: float) -> void:
	var turn := Basis(Quaternion(Vector3.UP, start.direction_to(end)))
	var count: int = maxi(2, roundi(start.distance_to(end) / (width * 1.05)))
	for i: int in count:
		var twist := Basis(Vector3.UP, 0.25 + PI * 0.5 * (i % 2))
		var axes := turn * twist * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, 1, 1.6) * width)
		_batch.add(&"winch", _link, Transform3D(axes, start.lerp(end, float(i) / count)), IRON.lightened(0.11))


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
	bell(at, Vector3(0.8, 0.44, 0.58), 1.29)


## A hollow casting with a flared lip. Lathe sections run along the fallen bell's axis.
func bell(at: Vector3, axis: Vector3, scale: float) -> void:
	var orient := Basis(Quaternion(Vector3.UP, axis.normalized()))
	var profile: Array[Vector2] = [Vector2(0.04, -1.8), Vector2(0.82, -1.6), Vector2(1.04, -1.3),
		Vector2(1.1, -0.5), Vector2(1.24, 0.52), Vector2(1.48, 1.1), Vector2(1.86, 1.42),
		Vector2(1.86, 1.59), Vector2(1.63, 1.59), Vector2(1.13, 0.64), Vector2(0.9, -1.1), Vector2(0.01, -1.24)]
	for i: int in profile.size() - 1:
		var shell := CylinderMesh.new()
		shell.radial_segments = 20
		shell.rings = 0
		shell.cap_top = false
		shell.cap_bottom = false
		shell.flip_faces = i >= 8
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		shell.top_radius = (b.x if i < 8 else a.x) * scale
		shell.bottom_radius = (a.x if i < 8 else b.x) * scale
		shell.height = maxf(absf(b.y - a.y), 0.01) * scale
		var color: Color = BRASS if i in [1, 5, 7] else (Color("241d21") if i >= 8 else Color("655449"))
		_batch.add(&"winch", shell.get_mesh_arrays(), Transform3D(orient, at + orient.y * (a.y + b.y) * 0.5 * scale), color)
	var clapper: Vector3 = at + orient.y * 1.1 * scale + Vector3.DOWN * 0.35 * scale
	_rod(at - orient.y * scale, clapper, scale * 0.21, IRON, &"winch")
	_batch.add(&"winch", _orb, Transform3D(Basis.from_scale(Vector3.ONE * 0.67 * scale), clapper), BRASS)


## Break up the straight parapet silhouette without extending the walkable plane.
func rubble(a: Vector3, b: Vector3, outside: Vector3) -> void:
	var n: int = ceili(a.distance_to(b) / 0.8)
	for i: int in n:
		var t: float = (i + 0.5) / n
		var depth: float = 0.22 + 0.87 * pow(sin(t * 5.0 + a.z), 2.0)
		var at: Vector3 = a.lerp(b, t) + outside * depth * 0.48 - Vector3.UP * _rng.randf_range(0.30, 0.63)
		var span: float = _rng.randf_range(0.23, 0.68)
		var radius := Vector3(span, _rng.randf_range(0.16, 0.46), span) + outside.abs() * depth * 0.47
		_batch.clump(&"base", at, radius, Color(SHALE.lightened(_rng.randf_range(0.02, 0.17)), 0), _rng)
