extends SceneTree

# Windowed spawn-hitch profiler (not a smoke): times arena._spawn_grunt() and the frames after it.
#   godot --path . --resolution 1600x900 --script res://tests/tools/diagnostics/spawn_profile.gd -- [spawns] [elite]

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _frame_ms() -> float:
	var t := Time.get_ticks_usec()
	await process_frame
	return float(Time.get_ticks_usec() - t) / 1000.0

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var spawns := int(args[0]) if args.size() > 0 else 6
	var elite := args.size() > 1 and String(args[1]) == "elite"
	var natural := args.size() > 1 and String(args[1]) == "natural"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 120:
		await process_frame
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	if natural:
		await _run_natural(arena, spawns)
		return
	var worst_call := 0.0
	var worst_frame := 0.0
	for k in spawns:
		# Remove existing grunts so every spawn starts from the same state.
		for g in arena.grunts.duplicate():
			if is_instance_valid(g):
				g.queue_free()
		arena.grunts.clear()
		for i in 20:
			await process_frame
		var n0 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var t := Time.get_ticks_usec()
		if elite:
			arena._spawn_grunt(arena._elite_scene)
		else:
			arena._spawn_grunt()
		var call_ms := float(Time.get_ticks_usec() - t) / 1000.0
		var frames: Array = []
		for i in 8:
			frames.append(snappedf(await _frame_ms(), 0.1))
		var n1 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		print("SPAWN ", k, " call_ms ", snappedf(call_ms, 0.01), " next_frames ", frames, " nodes+", n1 - n0)
		if k > 0:
			worst_call = maxf(worst_call, call_ms)
			worst_frame = maxf(worst_frame, frames.max())
	print("SPAWN_WORST (excluding first) call_ms ", snappedf(worst_call, 0.01), " frame_ms ", worst_frame)
	quit(0)

## Kills the live grunt and lets the arena spawn the next one through its normal wave timer.
func _run_natural(arena: Node, spawns: int) -> void:
	var worst := 0.0
	for k in spawns:
		for g in arena.grunts.duplicate():
			if is_instance_valid(g):
				g.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light"})
		var frames: Array = []
		var before: int = arena.grunts.size()
		var spawned := false
		var guard := 0
		while guard < 400 and frames.size() < 12:
			guard += 1
			var ms: float = await _frame_ms()
			if not spawned and arena.grunts.size() > 0 and before == 0:
				spawned = true
			if spawned:
				frames.append(snappedf(ms, 0.1))
			before = arena.grunts.size()
		print("SPAWN natural ", k, " frames_from_spawn ", frames)
		if k > 0 and not frames.is_empty():
			worst = maxf(worst, frames.max())
	print("SPAWN_WORST natural (excluding first) frame_ms ", worst)
	quit(0)
