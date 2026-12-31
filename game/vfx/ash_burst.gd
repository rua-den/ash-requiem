class_name AshBurst
extends Node3D
## Death leftovers where a body gives way: soot that lingers, ash that sifts up and away, coals, a faint scorch.
## The particles live in the fight's effect pool (AshCombatFx); this node only marks the spot while they last.
## Pooled and pre-built (see AshVfxWarmup) so a kill allocates nothing.

const LIFETIME := 2.0

static var _pool: Array = []

var _age := 0.0
var _pooled := false

static func _make() -> AshBurst:
	var b := AshBurst.new()
	b.name = "AshBurst"
	b._pooled = true
	b.set_process(false)
	return b

static func prewarm(count: int) -> void:
	for i in count:
		_pool.append(_make())

static func spawn(parent: Node, pos: Vector3) -> AshBurst:
	if parent == null or not is_instance_valid(parent):
		return null
	var b: AshBurst = null
	while not _pool.is_empty():
		var c: Variant = _pool.pop_back()
		if is_instance_valid(c) and not (c as Node).is_inside_tree():
			b = c
			break
	if b == null:
		b = _make()
	b._pooled = false
	b._age = 0.0
	parent.add_child(b)
	b.global_position = pos
	b.set_process(true)
	var fx := AshCombatFx.find(b)
	if fx != null:
		_linger(fx.pool, pos)
	return b

static func _linger(pool: AshFxPool, at: Vector3) -> void:
	pool.begin()
	for i in 3:
		pool.wisp(at + Vector3((i - 1) * 0.2, 0.5 + 0.35 * i, 0), Vector3(0.25, 0.7 + 0.2 * i, 0.1), 0.7, 1.9, 1.5,
			Color(AshFxPool.SOOT, 0.6), at.y, 0.12 * i, 1.0, 0.25)
	pool.ash(at + Vector3(0, 0.9, 0), Vector3.UP, 75.0, 1.7, 20, at.y, 1.8, 0.1, 0.45)
	pool.embers(at + Vector3(0, 0.7, 0), Vector3.UP, 55.0, 1.4, 9, at.y, 1.4, AshFxPool.EMBER, 1.1, 0.15, 0.4)
	pool.scorch(at, 0.95, 2.6, 0.55, 0.1, 0.0)

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		recycle()

func recycle() -> void:
	if _pooled:
		return
	_pooled = true
	set_process(false)
	var p := get_parent()
	if p != null:
		p.remove_child(self)
	_pool.append(self)

static func reclaim_under(node: Node) -> void:
	for c in node.get_children():
		if c is AshBurst:
			(c as AshBurst).recycle()
