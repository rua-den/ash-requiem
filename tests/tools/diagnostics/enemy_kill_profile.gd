extends SceneTree

# Windowed kill-hitch profiler (not a smoke).
#   godot --path . --resolution 1280x720 --script res://tests/tools/diagnostics/enemy_kill_profile.gd -- [kills]
# Kills grunts one by one via HitReceiver.apply_damage and prints the worst frame time around each kill.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _frame_ms() -> float:
	var t := Time.get_ticks_usec()
	await process_frame
	return float(Time.get_ticks_usec() - t) / 1000.0

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var kills := int(args[0]) if args.size() > 0 else 6
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 90:
		await process_frame
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	for i in kills:
		arena._spawn_grunt()
	for i in 60:
		await process_frame
	var base := 0.0
	var sum := 0.0
	for i in 60:
		var d: float = await _frame_ms()
		sum += d
		base = maxf(base, d)
	print("BASELINE avg_ms ", snappedf(sum / 60.0, 0.01), " max_ms ", snappedf(base, 0.01))
	var worst := 0.0
	var worst_i := -1
	var k := 0
	for g in arena.grunts.duplicate():
		if not is_instance_valid(g) or g.state == 8:
			continue
		var rec: Node = g.get_node("HitReceiver")
		var gref = weakref(g)
		var frames: Array = []
		rec.apply_damage({"damage": 9999.0, "style_event": "light"})
		for i in 30:
			frames.append(await _frame_ms())
		var m := 0.0
		for f in frames:
			m = maxf(m, f)
		print("KILL ", k, " dead=", not is_instance_valid(g) or g.state == 8, " worst_ms ", snappedf(m, 0.01), " first5 ", frames.slice(0, 5).map(func(x): return snappedf(x, 0.1)))
		if m > worst:
			worst = m
			worst_i = k
		k += 1
	print("WORST_KILL_FRAME ms ", snappedf(worst, 0.01), " kill ", worst_i, " baseline_max ", snappedf(base, 0.01))
	quit(0)
