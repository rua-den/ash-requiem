extends SceneTree

# Windowed first-second profiler (not a smoke): frame times from arena instantiation onward.
#   godot --path . --resolution 1600x900 --script res://tests/tools/diagnostics/startup_profile.gd -- [frames]

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var frames := int(args[0]) if args.size() > 0 and String(args[0]).is_valid_int() else 120
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var packed := load(ARENA_SCENE) as PackedScene
	var t0 := Time.get_ticks_usec()
	var arena: Node = packed.instantiate()
	root.add_child(arena)
	if args.has("nowarm"):
		for c in arena.get_children():
			if c is AshVfxWarmup:
				c.queue_free()
	print("STARTUP instantiate+add_child_ms ", snappedf(float(Time.get_ticks_usec() - t0) / 1000.0, 0.1))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var times: Array = []
	var render_cpu: Array = []
	var proc: Array = []
	var pfs: Array = []
	var phys: Array = []
	var elapsed := 0.0
	for i in frames:
		var t := Time.get_ticks_usec()
		var pf := Engine.get_physics_frames()
		await process_frame
		pfs.append(Engine.get_physics_frames() - pf)
		var ms := float(Time.get_ticks_usec() - t) / 1000.0
		times.append(snappedf(ms, 0.1))
		render_cpu.append(snappedf(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()), 0.1))
		proc.append(snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1))
		phys.append(snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1))
		elapsed += ms
	var first_second: Array = []
	var acc := 0.0
	for ms in times:
		acc += float(ms)
		if acc > 1000.0:
			break
		first_second.append(ms)
	print("STARTUP frames ", times.slice(0, 40))
	print("STARTUP first_second frames=", first_second.size(), " max_ms=", first_second.max(), " sum_over_16.7=", snappedf(first_second.reduce(func(a: float, b: float) -> float: return a + maxf(0.0, b - 16.7), 0.0), 0.1))
	print("STARTUP physics_ticks ", pfs.slice(0, 8))
	print("STARTUP proc_ms ", proc.slice(0, 8), " phys_ms ", phys.slice(0, 8))
	print("STARTUP render_cpu_ms ", render_cpu.slice(0, 8))
	print("STARTUP later max_ms ", times.slice(first_second.size()).max() if times.size() > first_second.size() else 0)
	quit(0)
