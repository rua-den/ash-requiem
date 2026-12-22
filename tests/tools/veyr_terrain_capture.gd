extends SceneTree
## Linux rendered review using the production combat camera and Kane in the authored terrain.
## godot --path . --rendering-method gl_compatibility --script tests/tools/veyr_terrain_capture.gd

const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const OUTPUT := "res://.agent-work/previews/veyr-terrain"
const VIEWS := {
	1: {"fork": "CPR", "canal": "A1", "weir": "B3", "court": "04b"},
	2: {"bellfoundry": "05b", "banner_court": "Veyr.06.01"},
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var dressed: bool = "--blockout" not in OS.get_cmdline_user_args()
	var output: String = ProjectSettings.globalize_path(OUTPUT + ("" if dressed else "-blockout"))
	DirAccess.make_dir_recursive_absolute(output)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var layout := Layout.new()
	viewport.add_child(layout)
	var kane: Node3D = PLAYER.instantiate()
	viewport.add_child(kane)
	CharacterRegistry.apply_to(kane, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	kane.process_mode = Node.PROCESS_MODE_DISABLED
	var motor: AshPlayerMotor = kane.motor
	var failures: int = 0
	for stage: int in VIEWS:
		layout.build(stage, dressed)
		for label: String in VIEWS[stage]:
			var feet: Vector3 = layout.point(VIEWS[stage][label])
			motor.global_position = feet + 0.91 * Vector3.UP
			motor.reset_physics_interpolation()
			var camera: AshCombatCamera = CAMERA.instantiate()
			viewport.add_child(camera)
			camera.camera.size = AshCombatCamera.ZOOM_DEFAULT
			camera.set_process(false)
			camera.bind_anchors(motor, null, feet.y)
			for frame: int in range(8):
				await physics_frame
			for resolution: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
				viewport.size = resolution
				await process_frame
				viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				var image: Image = viewport.get_texture().get_image()
				var filename: String = "%s/%s-%dp.png" % [output, label, resolution.y]
				var save_error: Error = image.save_png(filename)
				var screen_point: Vector2 = camera.camera.unproject_position(motor.global_position)
				if save_error != OK or not Rect2(Vector2.ZERO, Vector2(resolution)).has_point(screen_point):
					failures += 1
				print("Veyr terrain capture ", filename, " screen point=", screen_point, " error=", save_error)
			viewport.remove_child(camera)
			camera.queue_free()
	quit(failures)
