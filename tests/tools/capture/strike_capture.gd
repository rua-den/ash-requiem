extends "res://tests/playtest/support/smoke_base.gd"
## The pose each swing holds in hitstop, at the real arena camera: one sheet per fighter, a row per weapon, a column
## per move (light chain, neutral heavy, dash attack), each captured a tick after the blow connects. Needs a renderer:
##   godot --path . --fixed-fps 60 --resolution 1280x720 --script res://tests/tools/capture/strike_capture.gd -- <out_dir> <prefix>

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const FIGHTERS: Array[StringName] = [&"ronin", &"kagari"]
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip"]
## The crop around the fighter in the captured picture, shown twice the size.
const CROP := Vector2i(180, 160)
const CELL := Vector2i(360, 320)
const COLUMNS := 7

var _player: Node3D

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var prefix := args[1] if args.size() > 1 else "now"
	DirAccess.make_dir_recursive_absolute(out)
	IsolatedUserConfig.begin("strike_capture")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	var arena := ARENA.instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	arena.set_physics_process(false)  # no waves
	_player = arena.player
	input_target = _player
	await _frames(20)
	for enemy: Node in arena.grunts.duplicate():
		arena.despawn_enemy(enemy)
	var home: Vector3 = _player.motor.global_position
	var ahead: Vector3 = _player.camera_right
	var director := AshGruntDirector.new()
	root.add_child(director)
	for fighter in FIGHTERS:
		CharacterRegistry.apply_to(_player, fighter)
		var sheet := Image.create(CELL.x * COLUMNS, CELL.y * WEAPONS.size(), false, Image.FORMAT_RGBA8)
		for row in WEAPONS.size():
			var def := WeaponRegistry.get_def(WEAPONS[row])
			var moves: Array[StringName] = def.light_chain.duplicate()
			moves.append(def.charge_release_ids[0] if def.charge_action_id == def.neutral_heavy_id else def.neutral_heavy_id)
			moves.append(def.dash_action_id)
			for column in mini(moves.size(), COLUMNS):
				_player.reset_player()
				_player.set_loadout(WeaponRegistry.build_loadout([def.id]))
				_player.motor.global_position = home
				_player.motor.velocity = Vector3.ZERO
				_player.motor.facing = ahead
				await _frames(30)
				var grunt: Node3D = GRUNT.instantiate()
				root.add_child(grunt)
				var runner: ActionRunner = _player.action_runner
				runner.force_start(moves[column])
				var reach := maxf(runner.current_action.arc_min_distance + 0.3, 1.4)
				grunt.global_position = home * Vector3(1, 0, 1) + ahead * reach
				grunt.setup(_player, director, 700, 5000.0)
				grunt.set_physics_process(false)
				_player.set_target_candidates([grunt])
				var hit := false
				for i in 60:
					await physics_frame
					if _player.melee_hitbox.is_feedback_held():
						hit = true
						break
				grunt.visible = false  # the blade ends inside the body; show the pose without it
				await physics_frame
				await RenderingServer.frame_post_draw
				sheet.blit_rect(_crop(), Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, row * CELL.y))
				var animator := _player.find_child("SkeletalAnimator", true, false) as SkeletalAnimator
				print("STRIKE %s %s %s hit=%s tick=%d clip=%s at=%.3f" % [fighter, def.id, moves[column], hit, runner.elapsed_ticks,
					animator.current_clip, animator.animation_player.current_animation_position / maxf(animator.animation_player.current_animation_length, 0.001)])
				grunt.queue_free()
				await _frames(20)
		sheet.save_png("%s/%s_strike_%s.png" % [out, prefix, fighter])
	IsolatedUserConfig.end()
	quit(0)

func _crop() -> Image:
	var image := root.get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var camera := root.get_viewport().get_camera_3d()
	var scale := Vector2(image.get_size()) / root.get_viewport().get_visible_rect().size
	var at := Vector2i(camera.unproject_position(_player.motor.global_position) * scale)
	var cell := image.get_region(Rect2i(at - CROP / 2, CROP))
	cell.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return cell
