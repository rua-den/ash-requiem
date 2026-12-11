extends SceneTree

# Windowed capture of enemy attack telegraphs against the floor ritual ring.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/telegraph_capture.gd -- <out_dir> <prefix>
# Writes <prefix>_floor.png, <prefix>_grunt_early/late.png, <prefix>_elite_sweep_early/late.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
var _out := "user://"
var _prefix := "tele"

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _prefix, name])
	print("SAVED ", name)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_prefix = args[1]
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true  # capture the arena, not the premise card
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(40)
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	var motor := arena.player.get_node("Motor") as Node3D
	var pp := motor.global_position
	for g in arena.grunts.duplicate():
		g.queue_free()
	arena.grunts.clear()
	arena.set_physics_process(false)
	await _frames(2)
	await _shot("floor")
	var g: AshGrunt = (load("res://game/enemy/grunt.tscn") as PackedScene).instantiate()
	arena.add_child(g)
	g.global_position = pp + Vector3(-1.5, 0, -3.2)
	g.setup(arena.player, null, 500, 12.0)
	var e: AshElite = (load("res://game/enemy/elite.tscn") as PackedScene).instantiate()
	arena.add_child(e)
	e.global_position = pp + Vector3(2.5, 0, 3.5)
	e.setup(arena.player, null, 501, 12.0)
	await _frames(3)
	var shots := 0
	var guard := 0
	while shots < 2 and guard < 900:
		guard += 1
		await process_frame
		if g.state == AshGrunt.State.WINDUP:
			var p: float = g._timer / g._windup_len
			if shots == 0 and p > 0.3:
				await _shot("grunt_early")
				shots = 1
			elif shots == 1 and p > 0.72:
				await _shot("grunt_late")
				shots = 2
	g.queue_free()
	await _frames(2)
	e.global_position = pp + Vector3(0, 0, -1.0)
	e.call("_begin_windup", "sweep")
	shots = 0
	guard = 0
	while shots < 2 and guard < 900:
		guard += 1
		await process_frame
		var p2: float = e._timer / e._windup_len
		if shots == 0 and p2 > 0.4:
			await _shot("elite_sweep_early")
			shots = 1
		elif shots == 1 and p2 > 0.85:
			await _shot("elite_sweep_late")
			shots = 2
	quit(0)
