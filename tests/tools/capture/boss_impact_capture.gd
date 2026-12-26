extends "res://tests/tools/morthis_bot/pictures.gd"
## Staged render reference through the gameplay cameras. Needs a real window.
## godot --fixed-fps 60 --path . --script res://tests/tools/capture/boss_impact_capture.gd -- <output_dir> [effects: 0-2] [zoom: 5-24]

const BELLFOUNDRY_BOSS := preload("res://game/campaign/veyr/logic/boss.tscn")
const GARDEN_COURT := preload("res://game/campaign/garden/boss/test_room.tscn")
var _failed: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Boss impact capture needs a window.")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = ProjectSettings.globalize_path(args[0] if args.size() > 0 else "res://.agent-work/previews/boss-impacts")
	_scratch = _out.path_join("scratch")
	if DirAccess.make_dir_recursive_absolute(_scratch) != OK:
		push_error("Could not create boss impact capture directory: " + _scratch)
		quit(1)
		return
	IsolatedUserConfig.begin("boss_impacts")
	GameSettings.set_effects_level(int(args[1]) if args.size() > 1 else 0)
	GameSettings.set_camera_zoom(float(args[2]) if args.size() > 2 else AshCombatCamera.ZOOM_DEFAULT)
	GameSettings.set_shake_percent(0)
	PlaytestSession.fixed_seed = 1
	PlaytestSession.intro_seen = true
	PlaytestLogger.log_dir = _scratch.path_join("logs")
	VeyrChapter.save_path = _scratch.path_join("veyr.cfg")
	MorthisChapter.save_path = _scratch.path_join("morthis.cfg")
	root.size = Vector2i(1280, 720)
	await _varkhan_impact()
	await _kagari_impact()
	await _morthis_impact()
	IsolatedUserConfig.end()
	quit(1 if _failed else 0)

func _when(condition: Callable, description: String, limit: int = 240) -> bool:
	for i: int in limit:
		if condition.call():
			return true
		await _wait(1)
	push_error("Capture did not reach " + description)
	_failed = true
	return false

func _shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var error: Error = root.get_texture().get_image().save_png(_out.path_join(filename + ".png"))
	print("SHOT ", filename, " err=", error)
	_failed = _failed or error != OK

func _varkhan_impact() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = VeyrChapter.ID
	VeyrChapter.reset_opening()
	change_scene_to_file(VeyrChapter.MAP_TWO_SCENE)
	for i: int in 600:
		await process_frame
		if current_scene != null and bool(current_scene.get("ready_ok")):
			break
	_arena = current_scene
	if _arena == null or not bool(_arena.get("ready_ok")):
		push_error("Bellfoundry did not load.")
		_failed = true
		return
	_player = _arena.player
	var at: Vector3 = _arena._campaign_route.layout.point("Veyr.06.01")
	_go(at + Vector3.BACK * 2.8)
	var boss: AshElite = _arena._spawn_grunt(BELLFOUNDRY_BOSS, at)
	boss.set_meta(&"veyr_ground", at.y)
	boss.set_physics_process(false)
	await _wait(30)
	_arena.camera_rig.reset_pose()
	boss._begin_windup("veyr_slam")
	boss.set_physics_process(true)
	await _wait(45)
	await _shot("01_varkhan_tell")
	if not await _when(func() -> bool: return boss.state == AshGrunt.State.ACTIVE, "Varkhan's slam"):
		return
	await _wait(2)
	await _shot("02_varkhan_impact")
	await _wait(18)
	await _shot("03_varkhan_fade")

func _kagari_impact() -> void:
	var court: Node3D = GARDEN_COURT.instantiate()
	court.court = true
	if is_instance_valid(current_scene):
		current_scene.free()
	root.add_child(court)
	current_scene = court
	_arena = court
	_player = court.player
	var boss: AshGardenKagari = court.boss
	boss.auto_attack = false
	boss.reset_fight()
	boss.global_position = court.center + Vector3.LEFT * 5.0
	boss.reset_physics_interpolation()
	court.place_player(court.center + Vector3.LEFT * 2.0, Vector3.LEFT)
	court.camera_rig.reset_pose()
	await _wait(22)
	boss.perform(&"low_arc")
	await _wait(31)
	await _shot("04_kagari_tell")
	if not await _when(func() -> bool: return boss.state == AshGardenKagari.State.RECOVERY, "Kagari's whip release"):
		return
	await _wait(5)
	await _shot("05_kagari_whip")
	await _wait(24)
	await _shot("06_kagari_fade")

func _morthis_impact() -> void:
	await _load(ORDER + ["W"])
	_go(_point("10z") + Vector3.FORWARD * 3.5)
	if not await _when(func() -> bool: return is_instance_valid(_route.field.boss) and not _route.field.boss.strung_bodies().is_empty(), "Morthis and his strings"):
		return
	var boss: AshMorthis = _route.field.boss
	boss.auto_attack = false
	boss._end_attack()
	boss._enter(AshMorthis.State.IDLE)
	for held: Node3D in boss.strung_bodies():
		held.practice_dummy = true
	_go(boss.global_position + Vector3.BACK * 2.8)
	_arena.camera_rig.reset_pose()
	boss.perform(AshMorthis.TOLL)
	await _wait(30)
	await _shot("07_morthis_tell")
	if not await _when(func() -> bool: return boss.state != AshMorthis.State.TELL, "Morthis' toll"):
		return
	await _wait(5)
	await _shot("08_morthis_ripple")
	await _wait(16)
	await _shot("09_morthis_fade")
	var targets: Array = boss.strung_bodies().filter(func(body: Node) -> bool: return not body.uncuttable)
	if targets.is_empty():
		push_error("No cuttable string in view")
		_failed = true
		return
	var held: Node3D = targets[0]
	_go(held.global_position + Vector3.BACK * 2.25)
	_arena.camera_rig.reset_pose()
	await _wait(15)
	held.receiver.apply_damage({"damage": 999.0, "style_event": "issen_true"})
	await _wait(3)
	if not held.is_dead() or float(held.get_node("Thread").get("_snap")) < 0.0:
		push_error("Expected cut string recoil")
		_failed = true
		return
	await _shot("10_morthis_thread_cut")
