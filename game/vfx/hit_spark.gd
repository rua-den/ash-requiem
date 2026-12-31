class_name AshHitSpark
extends CPUParticles3D
## One-shot struck sparks: a few hair-thin needles of uneven length along their flight. Nodes are pooled per particle count: building a CPUParticles3D
## (mesh/multimesh assignment) costs 10+ ms on the main thread, so it must never happen mid-fight.
## The emitter is positioned BEFORE it starts emitting, otherwise the first burst is emitted at
## the origin (the "yellow blobs in the arena centre" bug).

const BASE_RADIUS := 0.14

static var _pool: Dictionary = {} # amount -> Array[AshHitSpark] (outside the tree, ready to reuse)
static var _mesh: ArrayMesh
static var _ramp: Gradient
static var _shrink: Curve
## Acquires that found the pool empty and built a node mid-fight (the hitch the pool exists to avoid).
static var pool_misses := 0

## World position captured at the moment emission started (test hook).
var emit_origin := Vector3(INF, INF, INF)
var _pooled := false

## A needle along +Y (the velocity): a narrow bright head and a tail that fades to nothing.
static func _shared_mesh() -> ArrayMesh:
	if _mesh == null:
		var w := BASE_RADIUS * 0.11
		var h := BASE_RADIUS * 2.6
		var verts := PackedVector3Array()
		var colors := PackedColorArray()
		for side: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var head := Vector3(0, h, 0)
			var belly := Vector3(0, h * 0.55, 0)
			var tail := Vector3(0, -h, 0)
			for v: Array in [[head, 0.9], [belly + side * w, 1.0], [belly - side * w, 1.0],
					[belly - side * w, 1.0], [belly + side * w, 1.0], [tail, 0.0]]:
				verts.append(v[0])
				colors.append(Color(1, 1, 1, v[1]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = colors
		_mesh = ArrayMesh.new()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh.surface_set_material(0, mat)
		# Cools as it flies: pale, then orange, then a dull red that goes out.
		_ramp = Gradient.new()
		_ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		_ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1.0, 0.82, 0.55, 1.0), Color(0.85, 0.36, 0.16, 0.85),
			Color(0.4, 0.08, 0.04, 0.0)])
		_shrink = Curve.new()
		_shrink.add_point(Vector2(0.0, 1.0))
		_shrink.add_point(Vector2(0.6, 0.7))
		_shrink.add_point(Vector2(1.0, 0.2))
	return _mesh

static func _make(amount: int) -> AshHitSpark:
	var s := AshHitSpark.new()
	s.emitting = false
	s.amount = amount
	s.lifetime = 0.36
	s.lifetime_randomness = 0.65
	s.one_shot = true
	s.explosiveness = 1.0
	s.local_coords = false
	s.spread = 55.0
	s.particle_flag_align_y = true
	s.damping_min = 5.0
	s.damping_max = 14.0
	s.gravity = Vector3(0, -13.0, 0)
	s.mesh = _shared_mesh()
	s.color_ramp = _ramp
	s.scale_amount_curve = _shrink
	s.finished.connect(s.recycle, CONNECT_DEFERRED)
	return s

static func _acquire(amount: int) -> AshHitSpark:
	var arr: Array = _pool.get(amount, [])
	while not arr.is_empty():
		var s: Variant = arr.pop_back()
		if is_instance_valid(s) and not (s as Node).is_inside_tree():
			(s as AshHitSpark)._pooled = false
			return s
	pool_misses += 1
	return _make(amount)

## Pre-builds `count` nodes for `amount` so the first fight hit does not allocate.
static func prewarm(amount: int, count: int) -> void:
	var arr: Array = _pool.get(amount, [])
	for i in count:
		var s := _make(amount)
		s._pooled = true
		arr.append(s)
	_pool[amount] = arr

static func spawn(parent: Node, pos: Vector3, direction: Vector3, color := Color(1.0, 0.85, 0.3), amount := 18, speed := 6.0, size := 0.14) -> AshHitSpark:
	if parent == null or not is_instance_valid(parent):
		return null
	AshCombatCamera.request_shake(clampf(float(amount) / 70.0, 0.15, 1.0))
	# Callers size their bursts generously; half as many thin needles reads as struck metal, not confetti.
	amount = maxi(int(round(float(amount) * 0.5 * GameSettings.effects_scale())), 4)
	var s := _acquire(amount)
	s.emitting = false
	var dir := direction
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	dir.y = 0.5
	s.direction = dir.normalized()
	s.initial_velocity_min = speed * 0.45
	s.initial_velocity_max = speed * 1.9
	s.scale_amount_min = 0.4 * size / BASE_RADIUS
	s.scale_amount_max = 1.25 * size / BASE_RADIUS
	s.color = color * Color(1.0, 0.9, 0.72) # pure white reads as paper
	parent.add_child(s)
	s.global_position = pos
	s.emit_origin = s.global_position
	s.restart()
	s.emitting = true
	return s

## Stops, detaches and returns the node to the pool.
func recycle() -> void:
	if _pooled:
		return
	_pooled = true
	emitting = false
	var p := get_parent()
	if p != null:
		p.remove_child(self)
	var arr: Array = _pool.get(amount, [])
	arr.append(self)
	_pool[amount] = arr

## Recycles every pooled VFX node under `node` (used when a hidden warmup holder goes away).
static func reclaim_under(node: Node) -> void:
	for c in node.get_children():
		if c is AshHitSpark:
			(c as AshHitSpark).recycle()
