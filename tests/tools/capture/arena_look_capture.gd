extends SceneTree

# Windowed capture of the arena look: player, two grunts and an elite, one telegraph in flight.
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/arena_look_capture.gd -- <out_dir> <prefix> [effects_level]
# Writes <prefix>_combat.png (telegraph live), <prefix>_empty.png (floor only) and a 2x centre crop of each.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
var _out := "user://"
var _prefix := "look"

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [_out, _prefix, name])
	var crop := img.get_region(Rect2i(560, 250, 520, 360))
	crop.resize(1040, 720, Image.INTERPOLATE_LANCZOS)
	crop.save_png("%s/%s_%s_crop.png" % [_out, _prefix, name])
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
	if args.size() > 2:
		AshEnvQuality.forced_level = int(args[2])
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(40)
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	var pp := (arena.player.get_node("Motor") as Node3D).global_position
	for g in arena.grunts.duplicate():
		g.queue_free()
	arena.grunts.clear()
	arena.set_physics_process(false)
	await _frames(30)
	await _shot("empty")
	var g1: AshGrunt = (load("res://game/enemy/grunt.tscn") as PackedScene).instantiate()
	arena.add_child(g1)
	g1.global_position = pp + Vector3(-1.5, 0, -3.2)
	g1.setup(arena.player, null, 500, 12.0)
	var g2: AshGrunt = (load("res://game/enemy/grunt.tscn") as PackedScene).instantiate()
	arena.add_child(g2)
	g2.global_position = pp + Vector3(4.5, 0, -1.5)
	g2.setup(arena.player, null, 502, 12.0)
	var e: AshElite = (load("res://game/enemy/elite.tscn") as PackedScene).instantiate()
	arena.add_child(e)
	e.global_position = pp + Vector3(2.5, 0, 3.5)
	e.setup(arena.player, null, 501, 12.0)
	arena.grunts.append_array([g1, g2, e])
	await _frames(3)
	e.call("_begin_windup", "sweep")
	var guard := 0
	var done := false
	while not done and guard < 900:
		guard += 1
		await process_frame
		var p: float = e._timer / e._windup_len
		if p > 0.8:
			await _shot("combat")
			done = true
	quit(0)
