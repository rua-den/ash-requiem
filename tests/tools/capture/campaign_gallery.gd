extends SceneTree
## Native production-camera comparison of staged encounters, not a campaign clear.
## Use a fresh ASH_GALLERY_PROFILE as APPDATA (Windows) or XDG_DATA_HOME (Linux).
## godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tests/tools/capture/campaign_gallery.gd -- <output-directory>

const ThroneFixture := preload("res://tests/playtest/support/throne_home_fixture.gd")
const FRAME_SIZE := Vector2i(1280, 720)
const VIEWS: Array[Array] = [
	["01-veyr-causeway", VeyrChapter.MAP_ONE_SCENE, "01a"],
	["02-veyr-bellfoundry", VeyrChapter.MAP_TWO_SCENE, "05a"],
	["03-garden-ash-road", GardenChapter.MAP_THREE_SCENE, "07a"],
	["04-garden-terraces", GardenChapter.MAP_FOUR_SCENE, "08a"],
	["05-morthis", MorthisChapter.MAP_FIVE_SCENE, "10a"],
	["06-bragor", BragorChapter.MAP, Vector3(0, 0, -7)],
	["07-nerissa", NerissaChapter.MAP, Vector3(0, 0, -16)],
	["08-gharoth", GharothChapter.MAP, Vector3(0, 0, -17)],
	["09-nocthar", NoctharChapter.MAP, Vector3(0, 0, -17)],
	["10-azrakar", AzrakarChapter.MAP, Vector3(0, 0, -4)],
	["11-throne", ThroneChapter.MAP, Vector3(0, 0, -30)],
]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile: String = OS.get_environment("ASH_GALLERY_PROFILE").replace("\\", "/").simplify_path()
	var data_dir: String = OS.get_user_data_dir().replace("\\", "/").simplify_path()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not profile.is_absolute_path() or not data_dir.begins_with(profile + "/") or args.size() != 1 or DisplayServer.get_name() == "headless":
		push_error("Campaign gallery requires a native window, an isolated profile and an output directory.")
		quit(1)
		return
	var output: String = ProjectSettings.globalize_path(args[0]).simplify_path()
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Could not create campaign gallery output: " + output)
		quit(1)
		return
	IsolatedUserConfig.begin("campaign_gallery")
	GameSettings.set_effects_level(AshEnvQuality.NORMAL)
	GameSettings.set_camera_zoom(AshCombatCamera.ZOOM_DEFAULT)
	GameSettings.set_shake_percent(0)
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720", "render_scale": 1.0, "vsync": false})
	PlaytestSession.fixed_seed = 27
	PlaytestSession.intro_seen = true
	print("GALLERY staged fixtures, renderer=", RenderingServer.get_current_rendering_method(), " size=", FRAME_SIZE)
	var failed: bool = false
	for view: Array in VIEWS:
		CampaignBook.reset()
		PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
		seed(27)
		var proof: ThroneFixture = ThroneFixture.new()
		if view[1] == ThroneChapter.MAP and not proof.setup():
			push_error("Could not stage the Throne seal proof.")
			proof.close()
			failed = true
			continue
		var saved: bool = await _capture(view, output)
		proof.close()
		failed = failed or not saved
	IsolatedUserConfig.end()
	quit(1 if failed else 0)

func _capture(view: Array, output: String) -> bool:
	var stage_path: String = view[1]
	if change_scene_to_file(stage_path) != OK:
		push_error("Could not enter " + stage_path)
		return false
	await scene_changed
	var arena: Node = current_scene
	if arena == null or not bool(arena.get("ready_ok")):
		push_error("Arena setup failed for " + stage_path)
		return false
	for frame: int in AshVfxWarmup.LIFETIME_FRAMES + 3:
		await process_frame
	var stage: int = arena.get("campaign_stage")
	var route: RefCounted = arena.get("_campaign_route")
	if not _stage_checkpoint(stage, route):
		push_error("Could not stage the encounter in " + stage_path)
		return false
	var spot: Vector3 = view[2] if view[2] is Vector3 else route.get("layout").call("point", view[2]) + Vector3.FORWARD * 0.5
	var player: Node3D = arena.get("player")
	var motor: AshPlayerMotor = player.get("motor")
	var camera_rig: AshCombatCamera = arena.get("camera_rig")
	motor.global_position = spot + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	camera_rig.teleport_to_floor(spot.y)
	for tick: int in 36:
		await physics_frame
	arena.get("hud").flash("", 0.0)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var camera: Camera3D = root.get_camera_3d()
	var hero_px: Vector2 = camera.unproject_position(motor.global_position)
	var file: String = output.path_join(view[0] + ".png")
	if image == null or image.get_size() != FRAME_SIZE or not root.get_visible_rect().has_point(hero_px) or image.save_png(file) != OK:
		push_error("Invalid gallery frame %s, viewport=%s hero=%s" % [file, root.get_visible_rect(), hero_px])
		return false
	var grunts: Array = arena.get("grunts")
	print("GALLERY ", view[0], " hero=", hero_px, " tracked_foes=", grunts.size(), " msaa=", root.msaa_3d, " screen_aa=", root.screen_space_aa)
	return true

func _stage_checkpoint(stage: int, route: RefCounted) -> bool:
	var run: RefCounted = route.get("run")
	match stage:
		8:
			if not bool(run.call("clear_demo")):
				return false
		9:
			if not bool(run.call("read_lamp")):
				return false
			route.get("watch").finish_lamp()
		11:
			if not bool(run.call("pass_gate")):
				return false
		_:
			return true
	route.call("_sync")
	return true
