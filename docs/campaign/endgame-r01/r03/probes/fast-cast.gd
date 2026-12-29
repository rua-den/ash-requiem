extends SceneTree
## Native production-camera comparison of staged encounters, not a campaign clear.
## Use a fresh ASH_GALLERY_PROFILE as APPDATA (Windows) or XDG_DATA_HOME (Linux), with a .ash-gallery-test marker.
## godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tests/tools/capture/campaign_gallery.gd -- <output-directory> [--1080p]
## For native frame timing, remove --fixed-fps 60 and add --profile after the output directory.

const ThroneFixture := preload("res://tests/playtest/support/throne_home_fixture.gd")
const Profile := preload("res://.agent-work/stats.gd")
const VIEWS: Array[Array] = [
 ["V1",VeyrChapter.MAP_ONE_SCENE,Vector3(3.5,0,-3)],
 ["V2",VeyrChapter.MAP_ONE_SCENE,Vector3(-16,-2,-51)],
 ["V3",VeyrChapter.MAP_ONE_SCENE,"bridge_gate"],
 ["V4",VeyrChapter.MAP_TWO_SCENE,Vector3(0,12,-94)],
 ["V5",VeyrChapter.MAP_TWO_SCENE,Vector3(0,8,-13)],
 ["G1",GardenChapter.MAP_THREE_SCENE,Vector3(-1,0,-112)],
 ["G2",GardenChapter.MAP_FOUR_SCENE,"U2"],
 ["G3",GardenChapter.MAP_FOUR_SCENE,"D2"],
 ["G4",GardenChapter.MAP_FOUR_SCENE,"Garden.09.01"],
 ["G5",GardenChapter.MAP_FOUR_SCENE,Vector3(-3,4,-97)],
 ["M1",MorthisChapter.MAP_FIVE_SCENE,Vector3(-1,3.5,-20)],
 ["M2",MorthisChapter.MAP_FIVE_SCENE,Vector3(-10,2.5,-46)],
 ["M3",MorthisChapter.MAP_FIVE_SCENE,Vector3(6,1,-71)],
 ["M4",MorthisChapter.MAP_FIVE_SCENE,Vector3(-1.8,0,-100)],
 ["M5",MorthisChapter.MAP_FIVE_SCENE,Vector3(-2,3.5,-31.0)],
]
var _frame_size: Vector2i = Vector2i(1280, 720)
var _capture_size: Vector2i
var _profile: bool = false
var _stages: Dictionary = {}
var _placements: Dictionary = {}
var _overrides: Dictionary = {}
var _cold_start_usec: int = Time.get_ticks_usec()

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
	if _profile and "--fixed-fps" in OS.get_cmdline_args():
		push_error("The process delta is fixed. Omit --fixed-fps for profiling.")
		quit(1)
		return
	var output: String = ProjectSettings.globalize_path(args[0]).simplify_path()
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Could not create campaign gallery output: " + output)
		quit(1)
		return
	if OS.has_environment("ASH_R03_SHOTS"):
		var overrides: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ASH_R03_SHOTS")))
		if not overrides is Dictionary:
			quit(1)
			return
		_overrides = overrides
	IsolatedUserConfig.begin("campaign_gallery")
	GameSettings.set_effects_level(AshEnvQuality.HIGH)
	GameSettings.set_camera_zoom(float(OS.get_environment("RZOOM")) if OS.has_environment("RZOOM") else AshCombatCamera.ZOOM_DEFAULT)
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
		if view[0] not in OS.get_environment("VIEWS").split(","):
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
	root.size = _frame_size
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
	if _overrides.has(view[0]):
		var xyz: Array = _overrides[view[0]]
		spot = Vector3(xyz[0], xyz[1], xyz[2])
	var player: Node3D = arena.get("player")
	var motor: AshPlayerMotor = player.get("motor")
	var camera_rig: AshCombatCamera = arena.get("camera_rig")
	if not spot.is_finite():
		push_error("Missing spot " + view[0])
		return false
	motor.global_position = spot + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	camera_rig.teleport_to_floor(spot.y)
	for tick: int in 36:
		await physics_frame
	arena.get("hud").flash("", 0.0)
	var cam: Camera3D = root.get_camera_3d()
	_placements[view[0]] = {"placement_xyz": [spot.x, spot.y, spot.z], "hero_xyz": [motor.global_position.x,motor.global_position.y,motor.global_position.z],
		"camera_xyz": [cam.global_position.x,cam.global_position.y,cam.global_position.z], "camera_size":cam.size,
		"camera_euler_degrees":[cam.global_rotation_degrees.x,cam.global_rotation_degrees.y,cam.global_rotation_degrees.z],
		"placement_to_first_sample_process_seconds": (Time.get_ticks_usec()-_cold_start_usec)/1000000.0}
	var ablated: int = _ablate(arena,OS.get_environment("ASH_R03_ABLATE"))
	if not OS.get_environment("ASH_R03_ABLATE").is_empty() and ablated == 0:
		push_error("No ablation targets in scene: " + OS.get_environment("ASH_R03_ABLATE"))
		return false
	_placements[view[0]]["ablation_node_count"] = ablated
	if _profile and not await _measure(String(view[0]), arena, motor, camera_rig):
		return false
	for _warm in 3:
		RenderingServer.force_draw(false)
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
	RenderingServer.set_render_loop_enabled(true)
	var metrics: Dictionary = await Profile.measure(root)
	RenderingServer.set_render_loop_enabled(false)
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
		and DisplayServer.window_get_size() == _frame_size and root.size == _frame_size and root.msaa_3d == Viewport.MSAA_4X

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
		"stages": _stages, "placements":_placements, "seed": 27, "ablation":OS.get_environment("ASH_R03_ABLATE"),
	}, "\t") + "\n")
	var saved: bool = file.get_error() == OK
	file.close()
	if not saved:
		push_error("Could not save gallery profile: " + path)
	return saved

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

## Each diagnostic is reversible and runs alone. No mutation to production scene files.
func _ablate(arena: Node, mode: String) -> int:
	if mode.is_empty():
		return 0
	var n: int = 0
	if mode in ["cast-static","cast-hero","cast-companion"]:
		var route: RefCounted = arena.get("_campaign_route")
		var group: Node
		match mode:
			"cast-static": group = route.get("layout").get_node("MorthisArt")
			"cast-hero": group = arena.get("player")
			"cast-companion": group = route.get("companion")
		if not is_instance_valid(group):
			return 0
		for node: Node in group.find_children("*","MeshInstance3D",true,false):
			var item := node as MeshInstance3D
			if item.is_visible_in_tree() and item.mesh != null and item.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n += 1
		print("R03_DIAG_CAST_GROUP ",mode," ",group.get_path()," visible-caster-nodes=",n)
		return n
	for node: Node in arena.find_children("*", "", true, false):
		if mode == "shadows" and node is DirectionalLight3D and node.shadow_enabled:
			node.shadow_enabled = false
			n += 1
		if node is not MeshInstance3D:
			continue
		var mesh_node := node as MeshInstance3D
		var label: String = String(mesh_node.name)
		var replacement: StandardMaterial3D
		var mat: Material = mesh_node.get_active_material(0) if mesh_node.mesh and mesh_node.mesh.get_surface_count() else null
		var source: String = mat.shader.resource_path if mat is ShaderMaterial and mat.shader else ""
		match mode:
			"floor":
				if "morthis_floor" not in source:
					continue
				replacement = StandardMaterial3D.new()
				replacement.vertex_color_use_as_albedo = true
				mesh_node.material_override = replacement
			"masonry":
				if "morthis_opaque_stone" not in source:
					continue
				replacement = StandardMaterial3D.new()
				replacement.vertex_color_use_as_albedo = true
				mesh_node.material_override = replacement
			"mist":
				if not label.begins_with("Mist"):
					continue
				mesh_node.visible = false
			"shafts":
				if not label.begins_with("Shaft"):
					continue
				mesh_node.visible = false
			_: continue
		n += 1
	return n
