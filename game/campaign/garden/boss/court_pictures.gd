extends SceneTree
## Review pictures of the whole Kagari fight in the fountain court at the combat camera, driven through the fight's own
## entry, gates and defeat. Needs a real window:
##   godot --path . --script res://game/campaign/garden/boss/court_pictures.gd -- <output_dir>

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
## Screen right and screen down on the floor (the combat camera looks along yaw 45).
const RIGHT := Vector3(0.7071068, 0.0, -0.7071068)
const DOWN := Vector3(0.7071068, 0.0, 0.7071068)

var _out := ""
var _room: Node3D
var _boss: AshGardenKagari


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("garden")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	_room = ROOM.instantiate() as Node3D
	_room.court = true
	root.add_child(_room)
	current_scene = _room
	_boss = _room.boss
	_boss.auto_attack = false
	_room.camera_rig.set_zoom_target(AshCombatCamera.ZOOM_DEFAULT)  # not whatever this machine last used
	await _frames(60)
	print("camera size ", _room.camera_rig.camera.size, " (default ", AshCombatCamera.ZOOM_DEFAULT, ")")
	_stand(Vector2(1.5, 1.0), Vector2(-4.0, -1.0))
	await _entry()
	await _phase_one()
	await _burst()
	await _hops()
	await _gate("04_gate1", &"held_arrows")
	await _phase_two()
	await _gate("08_gate2", &"still_zone")
	await _phase_three()
	await _defeat()
	quit(0)


## Screen-relative spot: x to the right, y down, from the court's middle.
func _at(spot: Vector2) -> Vector3:
	return _room.center + RIGHT * spot.x + DOWN * spot.y


func _frames(count: int) -> void:
	for i in count:
		_room.player.health = _room.player.max_health
		await physics_frame


func _until(condition: Callable, limit := 600) -> void:
	for i in limit:
		if condition.call():
			return
		await _frames(1)


func _shot(file: String) -> void:
	paused = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SHOT ", file, " err=", root.get_texture().get_image().save_png(_out.path_join(file + ".png")))
	paused = false


## Kane and her, put down where the picture needs them, the camera settled on Kane.
func _stand(kane: Vector2, her: Vector2) -> void:
	_room.player.reset_player()
	_boss.global_position = _at(her)
	_boss.set_meta(&"veyr_ground", _room.center.y)
	var to_her := _at(her) - _at(kane)
	_room.place_player(_at(kane), to_her)
	_boss.rotation.y = AshGardenShape.yaw_of(-to_her)
	_room.camera_rig.reset_pose()


func _entry() -> void:
	_stand(Vector2(2.0, 1.0), Vector2(-4.0, -1.5))
	await _frames(10)
	_boss.begin()
	await _frames(70)
	await _shot("00_entry")
	await _frames(100)


func _phase_one() -> void:
	_stand(Vector2(0.5, 0.5), Vector2(-2.8, -0.5))
	await _frames(12)
	_boss.perform(&"low_arc")
	await _frames(34)
	await _shot("01_p1_arc_warning")
	await _until(func() -> bool: return _boss.state == AshGardenKagari.State.RECOVERY)
	await _frames(2)
	await _shot("02_p1_arc_strike")
	await _until(func() -> bool: return _boss.state == AshGardenKagari.State.IDLE)
	_stand(Vector2(0.5, 0.5), Vector2(-2.8, -0.5))
	await _frames(12)
	_boss.perform(&"low_arc")
	await _until(func() -> bool: return _boss.get_state_label() == "windup:low_arc" and _boss.arc.warn_ticks == 30.0)
	_room.place_player(_at(Vector2(-2.5, 2.5)), -DOWN)
	await _frames(18)
	await _shot("03_p1_return_sweep")
	await _until(func() -> bool: return _boss.state == AshGardenKagari.State.IDLE)


## The point-blank burst: warning just up, nearly full, and struck.
func _burst() -> void:
	_stand(Vector2(0.5, 0.5), Vector2(-0.3, 0.2))
	await _frames(30)
	_stand(Vector2(0.5, 0.5), Vector2(-0.3, 0.2))
	await _frames(2)
	_boss.perform(&"low_arc")
	await _frames(10)
	await _shot("19_burst_warning_early")
	await _frames(30)
	await _shot("20_burst_warning_late")
	await _until(func() -> bool: return _boss.state != AshGardenKagari.State.BURST)
	await _frames(1)
	await _shot("21_burst_strike")
	await _until(func() -> bool: return _boss.state == AshGardenKagari.State.IDLE)


## Crowded in the open (she hops straight back), then pinned in a corner (she goes over or around Kane).
func _hops() -> void:
	for spec: Array in [["15_hop_open", Vector2(0.5, 0.5), Vector2(-0.3, 0.2)], ["17_hop_corner", Vector2(0.0, -14.4), Vector2(0.0, -15.3)]]:
		_stand(spec[1], spec[2])
		await _frames(30)
		_stand(spec[1], spec[2])
		await _frames(2)
		_boss.perform(&"low_arc")
		await _until(func() -> bool: return _boss.state == AshGardenKagari.State.HOP)
		await _frames(9)
		await _shot(spec[0])
		await _until(func() -> bool: return _boss.state == AshGardenKagari.State.WINDUP)
		await _frames(20)
		await _shot(spec[0] + "_landed")
		await _until(func() -> bool: return _boss.state == AshGardenKagari.State.IDLE)


func _gate(file: String, signature: StringName) -> void:
	_stand(Vector2(1.5, 1.0), Vector2(-2.0, -0.5))
	_boss.auto_attack = false
	await _frames(12)
	_boss.receiver.apply_damage({"damage": 9999.0})
	await _frames(40)
	await _shot(file)
	await _until(func() -> bool: return _boss.state == AshGardenKagari.State.IDLE)
	print("after gate: ", _boss.get_state_label(), " phase ", _boss.phase, " next ", signature)


func _phase_two() -> void:
	_stand(Vector2(2.5, 1.0), Vector2(-4.0, -1.0))
	await _frames(12)
	_boss.perform(&"held_arrows")
	await _frames(30)
	await _shot("05_p2_draw")
	await _until(func() -> bool: return _boss.arrows.size() == 3)
	await _frames(8)
	await _shot("06_p2_hung")
	await _until(func() -> bool: return _boss.arrows.size() > 1 and _boss.arrows[1].state == AshGardenArrow.State.FLYING)
	await _frames(6)
	await _shot("07_p2_release")
	await _until(func() -> bool: return _boss.is_free())


func _phase_three() -> void:
	_stand(Vector2(3.0, 1.0), Vector2(-4.0, -1.0))
	await _frames(12)
	_boss.perform(&"still_zone")
	await _frames(26)
	await _shot("09_p3_rim_forming")
	await _until(func() -> bool: return is_instance_valid(_boss.zone) and _boss.zone.held_count() == 5)
	await _frames(20)
	await _shot("10_p3_held")
	await _until(func() -> bool: return _boss.zone.phase == AshGardenStillZone.Phase.CRACK)
	await _frames(17)
	await _shot("11_p3_rim_cracking")
	await _until(func() -> bool: return _boss.zone == null or not is_instance_valid(_boss.zone))
	await _frames(8)
	await _shot("12_p3_release")
	await _until(func() -> bool: return _boss.is_free())


func _defeat() -> void:
	_stand(Vector2(1.5, 0.8), Vector2(-1.8, -0.4))
	await _frames(12)
	_boss.receiver.apply_damage({"damage": 9999.0})
	await _frames(45)
	await _shot("13_defeat")
	await _frames(150)
	await _shot("14_defeat_later")
