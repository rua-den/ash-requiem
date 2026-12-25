class_name AshHitSpark
extends CPUParticles3D
## One-shot unshaded spark burst. Nodes are pooled per particle count: building a CPUParticles3D
## (mesh/multimesh assignment) costs 10+ ms on the main thread, so it must never happen mid-fight.
## The emitter is positioned BEFORE it starts emitting, otherwise the first burst is emitted at
## the origin (the "yellow blobs in the arena centre" bug).

const BASE_RADIUS := 0.14

static var _pool: Dictionary = {} # amount -> Array[AshHitSpark] (outside the tree, ready to reuse)
static var _pool_closed: bool = false
static var _mesh: SphereMesh
static var _ramp: Gradient
## Acquires that found the pool empty and built a node mid-fight (the hitch the pool exists to avoid).
static var pool_misses := 0

## World position captured at the moment emission started (test hook).
var emit_origin := Vector3(INF, INF, INF)
var _pooled := false

static func _shared_mesh() -> SphereMesh:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = BASE_RADIUS
		_mesh.height = BASE_RADIUS * 2.0
		_mesh.radial_segments = 6
		_mesh.rings = 3
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		_mesh.material = mat
		_ramp = Gradient.new()
		_ramp.set_color(0, Color(1, 1, 1, 1))
		_ramp.set_color(1, Color(1, 1, 1, 0.0))
	return _mesh

static func _make(amount: int) -> AshHitSpark:
	var s := AshHitSpark.new()
	s.emitting = false
	s.amount = amount
	s.lifetime = 0.4
	s.one_shot = true
	s.explosiveness = 1.0
	s.local_coords = false
	s.spread = 55.0
	s.gravity = Vector3(0, -9.0, 0)
	s.mesh = _shared_mesh()
	s.color_ramp = _ramp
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
	if _pool_closed:
		return
	_watch_pool()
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
	amount = maxi(int(round(float(amount) * GameSettings.effects_scale())), 4)
	var s := _acquire(amount)
	s.emitting = false
	var dir := direction
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	dir.y = 0.5
	s.direction = dir.normalized()
	s.initial_velocity_min = speed * 0.5
	s.initial_velocity_max = speed
	s.scale_amount_min = 0.6 * size / BASE_RADIUS
	s.scale_amount_max = 1.2 * size / BASE_RADIUS
	s.color = color
	parent.add_child(s)
	s.global_position = pos
	s.emit_origin = s.global_position
	s.restart()
	s.emitting = true
	return s

## Stops, detaches and returns the node to the pool.
func recycle() -> void:
	if _pooled or _pool_closed or is_queued_for_deletion():
		return
	_watch_pool()
	_pooled = true
	emitting = false
	var p := get_parent()
	if p != null:
		p.remove_child(self)
	var arr: Array = _pool.get(amount, [])
	arr.append(self)
	_pool[amount] = arr

static func _watch_pool() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and not tree.root.tree_exiting.is_connected(_close_pool):
		tree.root.tree_exiting.connect(_close_pool)

## Idle nodes have no parent to free them. Close first so a late recycle leaves live nodes with their owner.
static func _close_pool() -> void:
	_pool_closed = true
	for sparks: Array in _pool.values():
		for spark: Variant in sparks:
			if is_instance_valid(spark):
				spark.free()
	_pool.clear()
	_mesh = null
	_ramp = null

## Recycles every pooled VFX node under `node` (used when a hidden warmup holder goes away).
static func reclaim_under(node: Node) -> void:
	for c in node.get_children():
		if c is AshHitSpark:
			(c as AshHitSpark).recycle()
