extends SceneTree
## Native production-camera comparison of staged encounters, not a campaign clear.
## Use a fresh ASH_GALLERY_PROFILE as APPDATA (Windows) or XDG_DATA_HOME (Linux), with a .ash-gallery-test marker.
## godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tests/tools/capture/campaign_gallery.gd -- <output-directory> [--1080p]
## For native frame timing, remove --fixed-fps 60 and add --profile after the output directory.

const ThroneFixture := preload("res://tests/playtest/support/throne_home_fixture.gd")
const Profile := preload("res://tests/tools/capture/campaign_gallery_profile.gd")
const PROFILE_STAGES: Array[String] = ["03-garden-ash-road", "04-garden-terraces", "07-nerissa"]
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

var _frame_size: Vector2i = Vector2i(1280, 720)
var _capture_size: Vector2i
var _profile: bool = false
var _stages: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not _valid_profile():
		push_error("Set ASH_GALLERY_PROFILE and APPDATA or XDG_DATA_HOME to the same absolute directory with a .ash-gallery-test marker.")
		quit(1)
		return
	if args.is_empty() or DisplayServer.get_name() == "headless" or not _read_options(args.slice(1)):
		push_error("Use a native window with <output-directory> [--1080p] [--profile]. Omit --fixed-fps for profiling.")
		quit(1)
		return
	if _profile and not await _realtime_clock():
		push_error("The process delta is fixed. Omit --fixed-fps for profiling.")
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
	var display: Dictionary = {
		"window_mode": GameSettings.MODE_WINDOWED,
		"resolution": "%dx%d" % [_frame_size.x, _frame_size.y],
		"render_scale": 1.0,
		"vsync": false,
	}
	if _profile:
		display["max_fps"] = 0
	GameSettings.set_display(display)
	PlaytestSession.fixed_seed = 27
	PlaytestSession.intro_seen = true
	print("GALLERY staged fixtures, renderer=", RenderingServer.get_current_rendering_method(), " size=", _frame_size, " profile=", _profile)
	var failed: bool = false
	for view: Array in VIEWS:
		if _profile and view[0] not in PROFILE_STAGES:
			continue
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
	if _profile:
		var report_saved: bool = _save_profile(output)
		failed = failed or not report_saved
	IsolatedUserConfig.end()
	quit(1 if failed else 0)

func _valid_profile() -> bool:
	var windows: bool = OS.get_name() == "Windows"
	var profile: String = OS.get_environment("ASH_GALLERY_PROFILE").replace("\\", "/").simplify_path().trim_suffix("/")
	var effective: String = OS.get_environment("APPDATA" if windows else "XDG_DATA_HOME").replace("\\", "/").simplify_path().trim_suffix("/")
	var data_dir: String = OS.get_user_data_dir().replace("\\", "/").simplify_path()
	if not profile.is_absolute_path() or not FileAccess.file_exists(profile.path_join(".ash-gallery-test")):
		return false
	if windows:
		return profile.nocasecmp_to(effective) == 0 and data_dir.to_lower().begins_with(profile.to_lower() + "/")
	return profile == effective and data_dir.begins_with(profile + "/")

func _read_options(options: PackedStringArray) -> bool:
	for option: String in options:
		match option:
			"--1080p": _frame_size = Vector2i(1920, 1080)
			"--profile": _profile = true
			_: return false
	return true

func _realtime_clock() -> bool:
	# Godot consumes --fixed-fps before exposing the remaining arguments to scripts.
	await process_frame
	var first_delta: float = root.get_process_delta_time()
	for frame: int in 15:
		await process_frame
		if root.get_process_delta_time() != first_delta:
			return true
	return false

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
	if not _profile:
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
	if _profile and not await _measure(String(view[0]), arena, motor, camera_rig):
		return false
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var camera: Camera3D = root.get_camera_3d()
	var hero_px: Vector2 = camera.unproject_position(motor.global_position)
	var file: String = output.path_join(view[0] + ".png")
	if image == null or image.get_size() != _frame_size or not root.get_visible_rect().has_point(hero_px) or image.save_png(file) != OK:
		push_error("Invalid gallery frame %s, viewport=%s hero=%s" % [file, root.get_visible_rect(), hero_px])
		return false
	_capture_size = image.get_size()
	var grunts: Array = arena.get("grunts")
	print("GALLERY ", view[0], " hero=", hero_px, " tracked_foes=", grunts.size(), " msaa=", root.msaa_3d, " screen_aa=", root.screen_space_aa)
	return true

func _measure(label: String, arena: Node, motor: AshPlayerMotor, camera_rig: AshCombatCamera) -> bool:
	if not _profile_display_ready():
		push_error("Profiling needs the requested window size, native render scale, VSync off and no frame cap.")
		return false
	# Stage for the same number of physics ticks in each run. Keep the real camera,
	# actors, tells and renderer visible while the fight and telemetry are held still.
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	var logger: Node = arena.get("logger")
	if logger != null:
		logger.process_mode = Node.PROCESS_MODE_DISABLED
	arena.reset_physics_interpolation()
	var hero_at: Vector3 = motor.global_position
	var camera_at: Transform3D = camera_rig.global_transform
	var metrics: Dictionary = await Profile.measure(root)
	if motor.global_position != hero_at or camera_rig.global_transform != camera_at or not _profile_display_ready():
		push_error("Camera, hero or display changed while profiling " + label)
		return false
	metrics["msaa_3d"] = root.msaa_3d
	metrics["screen_space_aa"] = root.screen_space_aa
	_stages[label] = metrics
	print("GALLERY_PROFILE ", label, " frame_ms=", metrics["frame_ms"], " gpu_ms=", metrics["viewport_render_gpu_ms"])
	return true

func _profile_display_ready() -> bool:
	return Engine.max_fps == 0 and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED \
		and is_equal_approx(GameSettings.render_scale(), 1.0) and is_equal_approx(root.scaling_3d_scale, 1.0) \
		and DisplayServer.window_get_size() == _frame_size

func _save_profile(output: String) -> bool:
	var path: String = output.path_join("profile.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not open gallery profile: " + path)
		return false
	var window: Vector2i = DisplayServer.window_get_size()
	file.store_string(JSON.stringify({
		"fixture": "staged encounter, simulation held during measurement",
		"engine": Engine.get_version_info()["string"],
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"window_px": [window.x, window.y],
		"capture_px": [_capture_size.x, _capture_size.y],
		"render_scale": root.scaling_3d_scale,
		"vsync_mode": DisplayServer.window_get_vsync_mode(),
		"fps_cap": Engine.max_fps,
		"effects_level": GameSettings.effects_level(),
		"camera_zoom": GameSettings.camera_zoom(),
		"stages": _stages,
	}, "\t") + "\n")
	var saved: bool = file.get_error() == OK
	file.close()
	if not saved:
		push_error("Could not save gallery profile: " + path)
	return saved

func _stage_checkpoint(stage: int, route: RefCounted) -> bool:
	var run: RefCounted = route.get("run")
	# Chapters IV to VIII open on a required leg; these frames stage the ground past it.
	var leg: Variant = route.get("leg")
	if leg != null and not leg.skip():
		return false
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
