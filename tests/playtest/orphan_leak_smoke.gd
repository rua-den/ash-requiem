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

func _cycle(make: Callable) -> int:
	var host := Node3D.new()
	root.add_child(host)
	host.add_child(make.call())
	for i in 4:
		await process_frame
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
	await _cycle(make_warm)
	var warm_base := await _cycle(make_warm)
	for i in 3:
		await _cycle(make_warm)
	var warm_after := await _cycle(make_warm)
	_check(warm_after == warm_base, "VFX warmup entries leave the orphan count flat (%d -> %d)" % [warm_base, warm_after])
	IsolatedUserConfig.end()
	print("ORPHAN_LEAK_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
