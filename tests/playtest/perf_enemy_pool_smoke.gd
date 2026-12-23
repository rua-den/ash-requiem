extends SceneTree

# Headless: enemies are pre-built and recycled (spawn hitch), recycled enemies are fully reset, and the
# node count stays flat across many spawn/kill cycles (no accumulation).

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _nodes() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func _kill(g: Node) -> void:
	g.get_node("HitReceiver").apply_damage({"damage": 99999.0, "style_event": "light"})

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _step(5)
	arena.set("ready_ok", false) # stop the wave logic: this test spawns by hand
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	var pool: AshEnemyPool = arena._pool
	var grunt_scene: PackedScene = arena._grunt_scene
	_check(pool != null and pool.free_count(grunt_scene) >= 1, "arena pre-builds a grunt pool at load (%d)" % (pool.free_count(grunt_scene) if pool != null else -1))

	# Clear whatever the wave logic spawned so counts start clean.
	for g in arena.grunts.duplicate():
		_kill(g)
	await _step(70)
	_check(arena.grunts.is_empty(), "arena cleared")
	var free_before := pool.free_count(grunt_scene)

	# Spawn does no construction: no new nodes, and it is fast.
	var n0 := _nodes()
	var times: Array = []
	var first: Node = null
	for i in 5:
		var t := Time.get_ticks_usec()
		arena._spawn_grunt()
		times.append(float(Time.get_ticks_usec() - t) / 1000.0)
		if i == 0:
			first = arena.grunts[0]
	times.sort()
	# Load on the machine only ever adds time, so the fastest spawn is the honest cost; a spawn that builds or
	# loads something is slow all five times (and the node count above catches construction without a clock).
	var fastest: float = times[0]
	_check(_nodes() == n0, "spawning 5 grunts allocates no nodes (%d -> %d)" % [n0, _nodes()])
	_check(fastest < 5.0, "fastest spawn call %.2f ms < 5 ms (%s)" % [fastest, str(times)])
	_check(pool.free_count(grunt_scene) == free_before - 5 or free_before < 5, "spawns came from the pool")
	await _step(3)

	# Recycle: kill -> dissolve -> back in the pool, reset on reuse.
	var burn_status: EnemyStatus = first.get("status")
	burn_status.apply_burn(5.0, 3.0)
	first.get_node("HitReceiver").apply_damage({"damage": 10.0, "style_event": "light"})
	await _step(3)
	_kill(first)
	await _step(70)
	_check(not first.visible and first.process_mode == Node.PROCESS_MODE_DISABLED, "dead grunt parked (hidden, disabled)")
	_check(not arena.grunts.has(first) and pool.is_pooled(first), "dead grunt left the live list but stays pooled")
	# The pool is LIFO: the grunt that just finished is the next one handed out.
	arena._spawn_grunt()
	var again: Node = arena.grunts.back()
	if again != first:
		again = null
	_check(again != null, "recycled grunt is handed out again")
	if again != null:
		var rec: HitReceiver = again.get_node("HitReceiver")
		_check(rec.health == rec.max_health and rec.hit_count == 0, "recycled grunt has full health, hit count 0")
		_check(again.state == AshGrunt.State.APPROACH and again.alive and again.visible, "recycled grunt alive, visible, approaching")
		_check(again.get_node("Hurtbox").collision_layer != 0 and again.get_node("Hurtbox").enabled, "recycled hurtbox restored")
		_check(not again.status.is_burning() and again.status.shatter_count == 0, "recycled status cleared")
		var dissolve_ok := true
		for m in again._all_mats:
			if float((m as ShaderMaterial).get_shader_parameter(&"dissolve")) != 0.0:
				dissolve_ok = false
		_check(dissolve_ok, "recycled materials undissolved")
		_check(not again.get_node("HealthBar").visible, "recycled health bar hidden")
		_check(again.get_node("Body").scale.is_equal_approx(again._body_rest_scale), "recycled body scale restored")

	# Soak: many cycles, node count must not grow.
	for g in arena.grunts.duplicate():
		_kill(g)
	await _step(70)
	var base := _nodes()
	for cycle in 12:
		arena._spawn_grunt()
		arena._spawn_grunt()
		await _step(20)
		for g in arena.grunts.duplicate():
			_kill(g)
		await _step(75)
	await _step(60)
	_check(_nodes() <= base + 4, "node count flat over 12 spawn/kill cycles (%d -> %d)" % [base, _nodes()])

	# Elite recycles too (state reset).
	if arena._elite_scene != null:
		var elite_scene: PackedScene = arena._elite_scene
		var e_free := pool.free_count(elite_scene)
		arena._spawn_grunt(elite_scene)
		var elite: AshElite = arena.grunts.back()
		_check(pool.is_pooled(elite) and pool.free_count(elite_scene) == maxi(e_free - 1, 0), "elite comes from the pool")
		elite.add_posture(40.0)
		_kill(elite)
		await _step(75)
		_check(pool.free_count(elite_scene) >= 1 and not elite.visible, "dead elite parked")
		arena._spawn_grunt(elite_scene)
		var elite2: AshElite = arena.grunts.back()
		_check(elite2.posture == 0.0 and elite2.alive and elite2.state == AshGrunt.State.APPROACH, "reused elite posture/state reset")

	print("PERF_POOL_SMOKE failed=%d" % _fail)
	quit(1 if _fail > 0 else 0)
