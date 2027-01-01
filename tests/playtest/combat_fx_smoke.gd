extends SceneTree

# Combat VFX: real arena binds them to the player and enemies, every effect stays under its live cap and ends by itself.
#   godot --headless --path . --script res://tests/playtest/combat_fx_smoke.gd

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 60:
		await physics_frame
	var found := arena.get_children().filter(func(c: Node) -> bool: return c is AshCombatFx)
	_check(found.size() == 1, "the arena owns one combat FX node")
	if found.is_empty():
		quit(1)
		return
	var fx: AshCombatFx = found[0]
	var player: Node3D = arena.get("player")
	var grunt: Node3D = (arena.get("grunts") as Array)[0]
	_check(player.issen_performed.is_connected(fx._on_issen), "Issen is heard")
	_check(grunt.hit_taken.is_connected(fx._on_hit) and grunt.died.is_connected(fx._on_died), "enemy hits and deaths are heard")
	var health: float = grunt.get_node("HitReceiver").health
	var pos: Vector3 = grunt.global_position
	var nodes := fx.pool.get_child_count()
	for i in 40:
		fx.issen(pos, Vector3.RIGHT, i % 2 == 0)
		fx.heavy_hit(pos, Vector3.RIGHT, true)
		fx.light_hit(pos, Vector3.RIGHT)
		fx.death(pos, Vector3.RIGHT)
		fx.launch(pos)
		fx.rank_up(5)
	_check(fx.pool.get_child_count() == nodes, "a burst of effects builds no new node (%d)" % nodes)
	var over := 0
	for kind: StringName in AshFxPool.CAPS:
		if fx.pool.live(kind) > int(AshFxPool.CAPS[kind]):
			over += 1
	_check(over == 0 and fx.pool.live(&"stroke") > 0, "live effects stay under their caps")
	_check(grunt.get_node("HitReceiver").health == health and grunt.global_position == pos, "effects write no combat state")
	# A reused effect must be drawn where it was put, not sliding over from where it was last used.
	await physics_frame
	var far := pos + Vector3(9, 0, -9)
	var moved := fx.pool.stroke(far, 0.0, 2.0, 0.3, 0.3)
	var strayed := 0.0
	for i in 4:
		await process_frame
		strayed = maxf(strayed, moved.get_global_transform_interpolated().origin.distance_to(far))
	_check(strayed < 0.01, "a reused effect is drawn where it is put (off by %.2f m)" % strayed)
	for i in 200:
		await process_frame
	await create_timer(3.0).timeout
	var left := 0
	for kind: StringName in [&"stroke", &"arc", &"ring", &"crack", &"crown"]:
		left += fx.pool.live(kind)
	_check(left == 0, "every mesh effect has ended (%d left)" % left)
	current_scene = null
	arena.queue_free()
	await process_frame
	await process_frame
	_check(not is_instance_valid(fx), "leaving the scene frees the effects")
	print("%d checks, %d failures" % [_checks, _failures.size()])
	quit(1 if not _failures.is_empty() else 0)
