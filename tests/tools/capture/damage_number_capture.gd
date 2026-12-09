extends SceneTree

# Windowed capture of damage-number tiers and simultaneous-hit stacking in the real arena.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/damage_number_capture.gd -- <out_dir> <prefix>
# Writes <prefix>_numbers.png (crop, 2x).

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://"
	var prefix := args[1] if args.size() > 1 else "dn"
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(40)
	var pp := (arena.player.get_node("Motor") as Node3D).global_position
	for g in arena.grunts.duplicate():
		g.queue_free()
	arena.grunts.clear()
	arena.set_physics_process(false)
	await _frames(2)
	var base := pp + Vector3(-3.0, 2.0, -2.0)
	# a flurry of simultaneous normal hits, then a big, then a crit and an issen, side by side
	for v in [12, 14, 11, 13]:
		AshDamageNumber.spawn(arena, base, float(v))
	AshDamageNumber.spawn(arena, pp + Vector3(0, 2.0, -3.0), 38.0, true)
	await _frames(12)
	AshDamageNumber.spawn(arena, pp + Vector3(2.5, 2.0, -2.0), 164.0, true, Color(1.0, 0.25, 0.2), true)
	AshDamageNumber.spawn(arena, pp + Vector3(2.5, 2.0, 0.5), 91.0, true, Color(0.7, 0.92, 1.0), true)
	AshDamageNumber.spawn(arena, pp + Vector3(-1.0, 2.0, 1.0), 120.0, false, Color(1, 1, 1, 1), true)
	await _frames(14)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s_numbers.png" % [out, prefix])
	print("SAVED")
	quit(0)
