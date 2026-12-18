extends SceneTree
## Renders each weapon's real rig on the armory stage (transparent, no ring) to a square PNG used as list / picker art.
##   godot --path . --resolution 800x800 --script res://tests/tools/capture/weapon_icon_capture.gd -- <out_dir>
## Needs a real renderer (not --headless). Default out_dir is res://game/ui/art/loadout.

const SIZE := 1024

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://game/ui/art/loadout")
	DirAccess.make_dir_recursive_absolute(out)
	var stage := AshArmoryStage.new()
	stage.custom_minimum_size = Vector2(SIZE, SIZE)
	stage.size = Vector2(SIZE, SIZE)
	root.add_child(stage)
	stage.stretch = false
	stage.viewport.size = Vector2i(SIZE, SIZE)
	stage.viewport.msaa_3d = Viewport.MSAA_8X
	for id in WeaponRegistry.ALL:
		var def := WeaponRegistry.get_def(id)
		if def == null or def.rig_scene == null:
			continue
		var pieces: Array[Node3D] = [def.rig_scene.instantiate() as Node3D]
		if def.offhand_rig_scene != null:
			pieces.append(def.offhand_rig_scene.instantiate() as Node3D)
		stage.show_pieces(pieces, true)  # also runs each rig's prepare_for_display()
		stage._plinth.visible = false
		stage.zoom = 1.0
		stage.pitch = 0.0
		stage._apply_camera()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := stage.viewport.get_texture().get_image()
		var rect := img.get_used_rect()
		if rect.has_area():
			var side := int(maxf(rect.size.x, rect.size.y) * 1.08)
			var square := Image.create(side, side, false, Image.FORMAT_RGBA8)
			square.blit_rect(img, rect, Vector2i((side - rect.size.x) / 2, (side - rect.size.y) / 2))
			square.resize(512, 512, Image.INTERPOLATE_LANCZOS)
			img = square
		img.save_png("%s/%s.png" % [out, String(id)])
		print("saved ", id)
	quit(0)
