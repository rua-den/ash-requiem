extends SceneTree

# Windowed capture of the rigged enemy models: a close-up line-up next to the player, the in-game camera
# view, telegraph / hit flash / stagger / ash death poses.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/enemy_models_capture.gd -- <out_dir> <prefix>
# Writes <prefix>_lineup.png, _lineup_side.png, _game_idle.png, _game_walk.png, _windup_*.png, _hit.png,
# _stagger.png, _death.png, _air.png.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
var _out := "user://"
var _prefix := "em"

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _prefix, name])
	print("SAVED ", name)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _spawn(arena: Node, scene_path: String, pos: Vector3, id: int, player: Node) -> Node3D:
	var e: Node3D = (load(scene_path) as PackedScene).instantiate()
	arena.add_child(e)
	e.global_position = pos
	e.call("setup", player, null, id, 14.0)
	return e

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_prefix = args[1]
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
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
	for layer in arena.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	await _frames(2)

	# 1. Static line-up (no player target: they stand), own perspective camera.
	var base := pp + Vector3(0, 0, -5.0)
	var grunt := _spawn(arena, "res://game/enemy/grunt.tscn", base + Vector3(-2.2, 0, 0), 800, null)
	var elite := _spawn(arena, "res://game/enemy/elite.tscn", base + Vector3(0.2, 0, 0), 801, null)
	var caster := _spawn(arena, "res://game/enemy/caster/caster.tscn", base + Vector3(2.6, 0, 0), 802, null)
	for e in [grunt, elite, caster]:
		e.rotation.y = 0.0
		e.rotation.y = PI # face the camera
	motor.global_position = base + Vector3(-4.4, 0, 0.0)
	await _frames(30)
	var cam := Camera3D.new()
	arena.add_child(cam)
	cam.global_position = base + Vector3(-0.5, 2.0, 7.0)
	cam.look_at(base + Vector3(-0.5, 1.1, 0.0))
	cam.fov = 40.0
	cam.current = true
	await _frames(4)
	await _shot("lineup")
	cam.global_position = base + Vector3(7.0, 2.0, 3.0)
	cam.look_at(base + Vector3(0.0, 1.1, 0.0))
	await _frames(3)
	await _shot("lineup_side")
	cam.global_position = base + Vector3(-1.0, 1.6, 4.2)
	cam.look_at(base + Vector3(-1.0, 1.2, 0.0))
	cam.fov = 32.0
	await _frames(3)
	await _shot("closeup")
	# Pose strip: grunt windup start / mid / strike, elite combo, caster windup, hit and death clips.
	grunt.global_position = base + Vector3(-1.2, 0, 1.5)
	elite.global_position = base + Vector3(1.4, 0, 0.5)
	caster.global_position = base + Vector3(-3.4, 0, 0.5)
	cam.global_position = base + Vector3(0.0, 2.4, 6.5)
	cam.look_at(base + Vector3(0.0, 1.0, 0.8))
	cam.fov = 42.0
	grunt.set("state", AshGrunt.State.WINDUP)
	grunt.set("_windup_len", 0.7)
	elite.call("_begin_windup", "combo")
	caster.set("state", AshCaster.State.WINDUP)
	for step in [[0.05, "pose_a"], [0.5, "pose_b"], [0.95, "pose_c"]]:
		var p: float = step[0]
		grunt.set("_timer", 0.7 * p)
		elite.set("_timer", elite.get("_windup_len") * p)
		caster.set("_timer", 0.9 * p)
		await _frames(4)
		await _shot(step[1])
	grunt.set("state", AshGrunt.State.HITSTUN)
	grunt.set("_timer", 5.0)
	elite.set("state", AshGrunt.State.STAGGER)
	elite.set("_timer", 5.0)
	caster.set("state", AshCaster.State.HITSTUN)
	caster.set("_timer", 5.0)
	await _frames(8)
	await _shot("pose_hit")
	grunt.set("state", AshGrunt.State.APPROACH)
	elite.set("state", AshGrunt.State.APPROACH)
	caster.set("state", AshCaster.State.REPOSITION)
	cam.current = false
	cam.queue_free()

	# 2. In-game camera: enemies near the player, approaching.
	motor.global_position = pp
	grunt.queue_free()
	elite.queue_free()
	caster.queue_free()
	await _frames(3)
	var g1 := _spawn(arena, "res://game/enemy/grunt.tscn", pp + Vector3(-3.0, 0, -4.5), 810, arena.player)
	var g2 := _spawn(arena, "res://game/enemy/grunt.tscn", pp + Vector3(3.5, 0, -5.5), 811, arena.player)
	var el := _spawn(arena, "res://game/enemy/elite.tscn", pp + Vector3(0.0, 0, -8.0), 812, arena.player)
	var ca := _spawn(arena, "res://game/enemy/caster/caster.tscn", pp + Vector3(-5.0, 0, -7.5), 813, arena.player)
	await _frames(25)
	await _shot("game_walk")
	await _frames(40)
	await _shot("game_walk2")

	# 3. Telegraph tint / windup pose: force the grunt into mid windup.
	g1.global_position = pp + Vector3(-1.5, 0, -3.0)
	g1.set("state", AshGrunt.State.WINDUP)
	g1.set("_timer", 0.5)
	g1.set("_windup_len", 0.7)
	g2.queue_free()
	await _frames(2)
	await _shot("windup_grunt")
	g1.set("_timer", 0.6)
	await _frames(1)
	await _shot("windup_grunt_cue")
	g1.call("_end_attack")
	g1.set("state", AshGrunt.State.APPROACH)
	# Hit flash.
	g1.get_node("HitReceiver").apply_damage({"damage": 5.0, "style_event": "light_1"})
	await _frames(2)
	await _shot("hit")
	await _frames(30)
	# Elite sweep windup + posture break.
	el.global_position = pp + Vector3(1.5, 0, -3.5)
	el.call("_begin_windup", "sweep")
	await _frames(40)
	await _shot("elite_sweep")
	el.call("_end_attack")
	el.call("add_posture", 100.0)
	await _frames(20)
	await _shot("elite_broken")
	# Caster windup.
	ca.global_position = pp + Vector3(-3.0, 0, -5.0)
	ca.set("state", AshCaster.State.WINDUP)
	ca.set("_timer", 0.5)
	await _frames(2)
	await _shot("caster_windup")
	# Death dissolve (mid).
	g1.get_node("HitReceiver").apply_damage({"damage": 999.0, "style_event": "light_1"})
	await _frames(22)
	await _shot("death")
	quit(0)
