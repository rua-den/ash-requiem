extends SceneTree
## Cost of the enemy models in the real arena: four live enemies around the player on the game camera, vsync off,
## warm-up excluded. Uses only real scenes, so the same file measures an older checkout for comparison.
##   godot --path . -s res://tests/tools/diagnostics/enemy_model_bench.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
const ENEMIES := [
	["res://game/enemy/grunt.tscn", Vector3(-3.0, 0.1, -1.5)],
	["res://game/enemy/caster/caster.tscn", Vector3(2.5, 0.1, -4.0)],
	["res://game/campaign/veyr/logic/shield.tscn", Vector3(3.0, 0.1, 0.0)],
	["res://game/campaign/veyr/logic/heavy.tscn", Vector3(-1.0, 0.1, -3.5)],
]
const WARMUP_SECONDS := 4.0
const SAMPLE_SECONDS := 12.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena: Node3D = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	await create_timer(1.0).timeout
	for enemy: Node in arena.get("grunts").duplicate():
		arena.call("despawn_enemy", enemy)
	var player: Node3D = arena.get("player")
	var motor := player.get("motor") as Node3D
	motor.global_position = Vector3(0, 0.1, 0)
	var spawned: Array[Node3D] = []
	for row: Array in ENEMIES:
		spawned.append(arena.call("_spawn_grunt", load(row[0]) as PackedScene, row[1]) as Node3D)
	Engine.max_fps = 0
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await create_timer(WARMUP_SECONDS).timeout
	var frames: Array[float] = []
	var gpu := 0.0
	var cpu := 0.0
	var draws := 0.0
	var primitives := 0.0
	var last := Time.get_ticks_usec()
	var until := last + int(SAMPLE_SECONDS * 1e6)
	while last < until:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		# The player is only here to be attacked: keep it alive and in place.
		player.set("health", player.get("max_health"))
	var n := frames.size()
	var total := 0.0
	for value in frames:
		total += value
	frames.sort()
	var alive := spawned.filter(func(e: Node3D) -> bool: return is_instance_valid(e) and e.visible).size()
	print("BENCH frames=%d enemies=%d frame_avg=%.3fms frame_p50=%.3fms frame_p95=%.3fms gpu=%.3fms render_cpu=%.3fms draws=%.0f primitives=%.0f video_mem=%.1fMB tex_mem=%.1fMB" % [
		n, alive, total / n, frames[n / 2], frames[int(n * 0.95)], gpu / n, cpu / n, draws / n, primitives / n,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	quit(0)
