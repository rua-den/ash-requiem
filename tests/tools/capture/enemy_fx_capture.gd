extends SceneTree

# Windowed capture of hit sparks, enemy bars and the ash death in the real arena.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/enemy_fx_capture.gd -- <out_dir>
# Writes fx_spark.png, fx_bars.png, fx_death_a.png, fx_death_b.png, fx_death_c.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

var _out := "user://"

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(_out + "/" + name + ".png")
	var crop := img.get_region(Rect2i(940, 340, 320, 100))
	crop.resize(1280, 400, Image.INTERPOLATE_NEAREST)
	crop.save_png(_out + "/" + name + "_elite_crop.png")
	print("SAVED ", name)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(40)
	arena.player.set("health", 100000.0)
	arena.player.set("max_health", 100000.0)
	var motor := arena.player.get_node("Motor") as Node3D
	var pp := motor.global_position
	# Park the wave and place our own cast so the shots are deterministic.
	for g in arena.grunts.duplicate():
		g.queue_free()
	arena.grunts.clear()
	arena.set_physics_process(false)
	await _frames(2)

	# 1. spark far from the fight: must appear exactly at its spawn point.
	AshHitSpark.spawn(arena, pp + Vector3(6, 1, 6), Vector3.FORWARD, Color(1.0, 0.9, 0.2), 60, 3.0, 0.2)
	AshHitSpark.spawn(arena, pp + Vector3(-5, 1, 4), Vector3.RIGHT, Color(1.0, 0.5, 0.1), 60, 3.0, 0.2)
	await _frames(4)
	await _shot("fx_spark")
	await _frames(40)

	# 2. bars: grunt (damaged), grunt (untouched), elite (posture high).
	var scene := load("res://game/enemy/grunt.tscn") as PackedScene
	var cast: Array = []
	var offsets := [Vector3(-3.5, 0, -3), Vector3(0, 0, -4), Vector3(3.5, 0, -3)]
	for i in 2:
		var g: AshGrunt = scene.instantiate()
		arena.add_child(g)
		g.global_position = pp + offsets[i]
		g.setup(null, null, 400 + i, 12.0)
		cast.append(g)
	var e: AshElite = (load("res://game/enemy/elite.tscn") as PackedScene).instantiate()
	arena.add_child(e)
	e.global_position = pp + offsets[2]
	e.setup(null, null, 410, 12.0)
	await _frames(5)
	cast[0].get_node("HitReceiver").apply_damage({"damage": 22.0, "style_event": "light_1"})
	e.get_node("HitReceiver").apply_damage({"damage": 40.0, "style_event": "light_1"})
	e.add_posture(70.0)
	await _frames(12)
	e.add_posture(15.0) # >= 0.8 -> flashing near-full posture
	await _frames(20)
	await _shot("fx_bars")
	# elite BREAK
	e.add_posture(30.0)
	await _frames(14)
	await _shot("fx_break")

	# 3. ash death of the damaged grunt.
	cast[0].get_node("HitReceiver").apply_damage({"damage": 999.0, "style_event": "light_1"})
	await _frames(8)
	await _shot("fx_death_a")
	await _frames(14)
	await _shot("fx_death_b")
	await _frames(20)
	await _shot("fx_death_c")
	await _frames(70)
	await _shot("fx_death_d")
	quit(0)
