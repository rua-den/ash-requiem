extends SceneTree
## Arena entries must not leak non-pooled Nodes: the bow rig used to build (and drop) a spare Node3D every time
## AshBowMesh was created, so the orphan count rose by one per entry. Pooled VFX nodes are parentless by design and
## reach their steady size in the first cycle, so the check compares later cycles.
##   godot --headless --path . --script res://tests/playtest/orphan_leak_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

## With `self_freeing` the entry lives until the node has reclaimed itself (bounded), like a real arena entry.
func _cycle(make: Callable, self_freeing := false) -> int:
	var host := Node3D.new()
	root.add_child(host)
	var entry: Node = make.call()
	host.add_child(entry)
	for i in 4:
		await process_frame
	if self_freeing:
		for i in 120:
			if not is_instance_valid(entry):
				break
			await process_frame
		_check(not is_instance_valid(entry), "VFX warmup finished and freed itself")
	host.queue_free()
	for i in 3:
		await process_frame
	return _orphans()

func _run() -> void:
	IsolatedUserConfig.begin("orphan_leak")
	var bow_scene := load("res://game/weapons/bow/bow_rig.tscn") as PackedScene
	var make_bow := func() -> Node: return bow_scene.instantiate()
	await _cycle(make_bow) # first cycle may warm static caches
	var base := await _cycle(make_bow)
	for i in 5:
		await _cycle(make_bow)
	var after := await _cycle(make_bow)
	_check(after == base, "bow rig entries leave the orphan count flat (%d -> %d over 6 cycles)" % [base, after])
	# The mesh builder alone: build and discard must not strand a spare node.
	var before := _orphans()
	for i in 6:
		var mesh := AshBowMesh.build()
		mesh.root.free()
		mesh.arrow = null
	_check(_orphans() == before, "AshBowMesh.build leaves no stray Node3D (%d -> %d)" % [before, _orphans()])
	# Warmup (steam, sparks, bursts, weapon rigs): later entries add no orphans.
	var make_warm := func() -> Node: return AshVfxWarmup.new()
	await _cycle(make_warm, true)
	var warm_base := await _cycle(make_warm, true)
	for i in 3:
		await _cycle(make_warm, true)
	var warm_after := await _cycle(make_warm, true)
	_check(warm_base > before, "a finished warmup leaves its pooled nodes parked (%d -> %d)" % [before, warm_base])
	_check(warm_after == warm_base, "VFX warmup entries leave the orphan count flat (%d -> %d)" % [warm_base, warm_after])
	# Warmup really holds separate steam puffs and the spark sizes that landing and guard rings use.
	var full := AshVfxWarmup.new()
	root.add_child(full)
	for i in AshVfxWarmup.LIFETIME_FRAMES + 3: # let it finish and hand its nodes back
		await process_frame
	var puffs := {}
	for c in AshStatusFx._steam_pool:
		puffs[c] = true
	_check(puffs.size() >= AshVfxWarmup.STEAM_PUFFS, "warmup pools %d separate steam puffs" % puffs.size())
	var misses := AshHitSpark.pool_misses
	var spark_host := Node3D.new()
	root.add_child(spark_host)
	for amount in [16, 16, 40]:
		AshHitSpark.spawn(spark_host, Vector3.ZERO, Vector3.UP, Color.WHITE, amount)
	_check(AshHitSpark.pool_misses == misses, "landing and guard-ring sparks come from the warmed pool (%d misses)" % (AshHitSpark.pool_misses - misses))
	AshHitSpark.reclaim_under(spark_host)
	spark_host.free()
	IsolatedUserConfig.end()
	print("ORPHAN_LEAK_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
