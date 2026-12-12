extends SceneTree

# A pooled enemy that is parked while it holds the director's attack token (the arena's despawn_enemy and _remove_fallen hand a
# living enemy to its recycler) must give the token back: with max_attackers = 1 a stale holder would stop every other enemy
# from attacking until director.reset().

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_payload: Dictionary) -> String:
		return "miss"
	func is_dead() -> bool:
		return false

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

func _until_token(director: AshGruntDirector, e: Node, frames: int) -> bool:
	for i in frames:
		if director.has_token(e):
			return true
		await _step(1)
	return director.has_token(e)

func _recycle(e: Node) -> void:
	var recycler: Callable = e.get("recycler")
	if recycler.is_valid():
		recycler.call(e)
	else:
		e.call("park")

func _holder_case(scene: PackedScene, label: String) -> void:
	var r := Node3D.new()
	root.add_child(r)
	var pl := FakePlayer.new()
	r.add_child(pl)
	var director := AshGruntDirector.new()
	r.add_child(director)
	var pool := AshEnemyPool.new(r)
	pool.prewarm(scene, 2)
	var a: Node = pool.acquire(scene)
	a.call("unpark", Vector3(3, 0, 0))
	a.call("setup", pl, director, 11, 14.0)
	var b: Node = pool.acquire(scene)
	b.call("unpark", Vector3(-3, 0, 0))
	b.call("setup", pl, director, 12, 14.0)
	var holder: Node = null
	for i in 900:
		await _step(1)
		if director.has_token(a):
			holder = a
			break
		if director.has_token(b):
			holder = b
			break
	_check(holder != null and director.attacker_count() == 1, "%s: one enemy holds the attack token" % label)
	var other: Node = b if holder == a else a
	_recycle(holder) # what despawn_enemy and _remove_fallen do to a living enemy
	_check(not director.has_token(holder) and director.attacker_count() == 0, "%s: a parked holder gives the token back (holders %d)" % [label, director.attacker_count()])
	_check(await _until_token(director, other, 900), "%s: the other enemy can take a token afterwards" % label)
	r.queue_free()
	await _step(2)

func _run() -> void:
	await _holder_case(GRUNT, "grunt")
	await _holder_case(ELITE, "elite")
	# Through the real arena path: despawn_enemy while the enemy holds the token.
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	IsolatedUserConfig.begin("enemy_token_park")
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _step(5)
	arena.set("ready_ok", false)
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	for g in arena.grunts.duplicate():
		arena.despawn_enemy(g)
	var e: Node = arena.spawn_enemy(&"grunt", Vector3(4, 0, 0))
	var director: AshGruntDirector = arena.director
	director.reset()
	_check(await _until_token(director, e, 900), "arena: a spawned grunt takes the attack token")
	arena.despawn_enemy(e)
	_check(director.attacker_count() == 0, "arena: despawn_enemy leaves no stale holder (holders %d)" % director.attacker_count())
	print("ENEMY_TOKEN_PARK_FAILS %d" % _fail)
	quit(1 if _fail > 0 else 0)
