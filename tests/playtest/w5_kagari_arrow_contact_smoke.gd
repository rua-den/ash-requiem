extends "res://tests/playtest/garden_save_base.gd"
## Seed an earned M4_STEPS and then Seal II through the real chapter transactions. Contact
## is observed on the spawned boss/player in the actual map, never by calling the hit test.
var _arena: Node
var _boss: AshGardenKagari
var _player: Node
var _route_name := ""
var _photos := OS.get_environment("ASH_KAGARI_CAPTURE")

func _run() -> void:
	if not _photos.is_empty():
		# Still simulate every tick. Native llvmpipe draws only the eight witnessed frames.
		RenderingServer.render_loop_enabled = false
	IsolatedUserConfig.begin("w5_kagari")
	if not _photos.is_empty():
		GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720", "render_scale": 1.0, "vsync": false})
		print("W5_RENDER ", Engine.get_version_info().string, " ", DisplayServer.get_name(), " ", RenderingServer.get_video_adapter_name())
	_setup("w5_kagari")
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	PlaytestLogger.log_dir = "user://iso_w5_kagari_logs"
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 27
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = GardenChapter.ID
	var run := Run.new(_save_path)
	_check(run.start_new(), "start fixture")
	_clear_all(run, ["07a","07b","07c","07d","07e","07f","07g"])
	_check(run.change_map(4), "reach Garden map four")
	_clear_all(run, ["08a","08b","U1","U2","U3","08c","08d"])
	_check(run.local_checkpoint() == "M4_STEPS" and GardenChapter.resume() == OK, "resume earned steps")
	_route_name = "campaign"
	change_scene_to_file(GardenChapter.destination())
	await _court()
	# Progress the saved campaign through its own seal transaction, not a forged unlock.
	_clear(run, "09")
	_check(run.finish_rebirth() and GardenChapter.ID in BossRematch.beaten(), "finished Garden unlocks rematch")
	var seal_sha := FileAccess.get_sha256(_save_path)
	_route_name = "rematch"
	BossRematch.start(self, GardenChapter.ID)
	await _court()
	_check(BossRematch.active() and FileAccess.get_sha256(_save_path) == seal_sha, "rematch leaves earned Garden save byte-identical")
	_veyr_untouched("both routes")
	CampaignBook.reset()
	GardenChapter.save_path = Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = Veyr.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	_wipe()
	IsolatedUserConfig.end()
	_finish("W5_KAGARI_ARROW_CONTACT")

func _court() -> void:
	var old := _arena
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			break
	_arena = current_scene
	if _arena == null or _arena == old or not bool(_arena.get("ready_ok")):
		_check(false, _route_name + " failed to enter map four")
		return
	_player = _arena.player
	input_target = _player
	await _frames(12)
	var field: Variant = _arena._campaign_route.field
	_place(_arena._campaign_route.layout.point("09") + Vector3.FORWARD)
	for i in 120:
		await physics_frame
		if is_instance_valid(field.boss):
			break
	_boss = field.boss
	if not is_instance_valid(_boss):
		_check(false, _route_name + " failed to wake 09")
		return
	_boss.auto_attack = false
	var intro := _boss._entry_arrow
	var hp: float = _player.health
	_check(is_instance_valid(intro) and intro.slipped, _route_name + " actual intro is a harmless picture")
	if not is_instance_valid(intro):
		return
	await _frames(12)
	_check(not _has_shape(intro, "FlightWake"), _route_name + " intro has no live wake")
	await _photo("intro", intro)
	# Cross the actual non-damaging opening arrow, then leave it alone for its remaining dialogue.
	_place(Vector3(intro.global_position.x, _boss.global_position.y, intro.global_position.z))
	await _frames(3)
	_check(is_equal_approx(_player.health, hp), _route_name + " touching opening arrow costs no HP")
	var toward := AshGardenShape.flat_dir(_arena._campaign_route.layout.point("09") - _boss.global_position)
	_place(_boss.global_position + toward * 6.0)
	for i in 240:
		await physics_frame
		if not _boss.is_entering():
			break
	_boss.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
	for i in 180:
		await physics_frame
		if _boss.phase == 2 and _boss.state == AshGardenKagari.State.IDLE:
			break
	_check(_boss.phase == 2, _route_name + " reached signature via first health gate")
	await _volley(toward, false)
	if _photos.is_empty():
		await _volley(toward, true)
		await _high_crossing(toward)

## At the same X/Z as the middle lane, a real jump may clear the arrow. Measure the
## height when it actually crosses, not at the start or end of the animation.
func _high_crossing(line: Vector3) -> void:
	_place(_boss.global_position + line * 6.0)
	await _frames(3)
	var hp: float = _player.health
	_check(_boss.perform(&"held_arrows"), _route_name + " high crossing draws")
	for i in 180:
		await physics_frame
		if _boss.arrows.size() == 3:
			break
	if _boss.arrows.size() != 3:
		_check(false, _route_name + " high crossing no volley")
		return
	var arrow := _boss.arrows[1]
	var jumped := false
	var above := false
	var height_delta := INF
	for i in 220:
		await physics_frame
		if not is_instance_valid(arrow) or arrow.state == AshGardenArrow.State.GONE:
			break
		if arrow.state == AshGardenArrow.State.FLYING and not jumped:
			jumped = true
			_tap(KEY_SPACE)
		if jumped and AshGardenShape.flat(arrow.global_position - _player.motor.global_position).length() <= arrow.def.hit_radius_m:
			height_delta = arrow.global_position.y - _player.motor.global_position.y
			above = above or height_delta < -0.2
	print("W5_ARROW route=", _route_name, " phase=", _boss.phase, " state=FLYING case=jumped_over dy=", height_delta, " hp=", hp, "->", _player.health)
	_check(above and is_equal_approx(_player.health, hp), _route_name + " wrong height during actual jump costs no HP")
	for i in 180:
		await physics_frame
		if _boss.is_free():
			break

func _place(floor_pos: Vector3) -> void:
	var motor: CharacterBody3D = _player.motor
	motor.global_position = floor_pos + Vector3.UP * AshPlayerAerial.STAND_HEIGHT
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _has_shape(arrow: AshGardenArrow, path: String) -> bool:
	var mesh := arrow.get_node_or_null(path) as MeshInstance3D
	return mesh != null and mesh.visible and mesh.mesh != null and mesh.get_aabb().size.length() > 0.05

func _steer(v: Vector3) -> void:
	var x := v.dot(_player.camera_right)
	var z := v.dot(_player.camera_back)
	_key(KEY_D, x > 0.38)
	_key(KEY_A, x < -0.38)
	_key(KEY_S, z > 0.38)
	_key(KEY_W, z < -0.38)

func _volley(line: Vector3, walking: bool) -> void:
	var spot := _boss.global_position + line * 6.0
	var side := line.cross(Vector3.UP)
	_place(spot)
	await _frames(3)
	var hp: float = _player.health
	_check(_boss.perform(&"held_arrows"), _route_name + " phase two draws")
	for i in 180:
		await physics_frame
		if _boss.arrows.size() == 3:
			break
	if _boss.arrows.size() != 3:
		_check(false, _route_name + " no volley")
		return
	var middle := _boss.arrows[1]
	if not walking:
		await _photo("held", middle)
		_place(Vector3(middle.global_position.x, _boss.global_position.y, middle.global_position.z))
		await _frames(2)
		_check(middle.is_held() and is_equal_approx(_player.health, hp), _route_name + " actual held contact harmless")
	_place(spot - side * (1.0 if walking else 0.0))
	var snap := {"from": middle.global_position, "to": middle.global_position, "feet": _player.motor.global_position,
		"before": hp, "after": hp, "guard": false, "iframe": false, "outcome": "", "count": 0}
	middle.resolved.connect(func(outcome: String) -> void:
		snap.to = middle.global_position
		snap.feet = _player.motor.global_position
		snap.after = _player.health
		snap.outcome = outcome
		snap.count += 1)
	var warned := false
	var released := false
	var start_walk := Vector3.ZERO
	for i in 260:
		await physics_frame
		if not is_instance_valid(middle) or middle.state == AshGardenArrow.State.GONE:
			break
		snap.from = middle.global_position
		snap.guard = _player.is_guarding()
		snap.iframe = _player.get_feedback_state().invulnerable
		if middle.is_blinking() and not warned:
			warned = true
			_check(_has_shape(middle, "ReleaseNock") and not _has_shape(middle, "FlightWake"), _route_name + " hanging warning has separate nock silhouette, no flight wake")
			if not walking:
				await _photo("nock", middle)
		if middle.state == AshGardenArrow.State.FLYING and not released:
			released = true
			_check(_has_shape(middle, "FlightWake") and not _has_shape(middle, "ReleaseNock"), _route_name + " live release has solid flight wake, nock gone")
			if walking:
				start_walk = _player.motor.global_position
				_steer(side)
		if not walking and released and middle.travelled_m > 1.0:
			await _photo("flight", middle)
	_steer(Vector3.ZERO)
	var delta_hp: float = hp - _player.health
	var travel: float = AshGardenShape.flat(_player.motor.global_position - start_walk).length() if walking else 0.0
	var distance := AshGardenShape.distance_to_segment(AshGardenShape.flat(snap.feet), AshGardenShape.flat(snap.from), AshGardenShape.flat(snap.to))
	var dy: float = snap.to.y - snap.feet.y
	print("W5_ARROW route=", _route_name, " phase=", _boss.phase, " state=FLYING walking=", walking, " from=", snap.from, " to=", snap.to, " player=", snap.feet, " height_delta=", dy, " segment_dist=", distance, " movement=", travel, " guard=", snap.guard, " iframe=", snap.iframe, " result=", snap.outcome, " hp=", hp, "->", snap.after)
	_check(released and warned and not snap.guard and not snap.iframe and snap.count == 1 and snap.outcome == "hit" and is_equal_approx(delta_hp, 13.8), "%s walking=%s single authored hit (%s, %.3f)" % [_route_name, walking, snap.outcome, delta_hp])
	_check(dy >= -0.2 and dy <= AshGardenArrow.PLAYER_HEIGHT and distance <= _boss.tuning.arrow.hit_radius_m + 0.01, _route_name + " real accepted segment and target height")
	if walking:
		_check(travel > 0.45, _route_name + " real motor crossed into shot")
	for i in 220:
		await physics_frame
		if _boss.is_free():
			break
	await _frames(30)

func _photo(label: String, arrow: AshGardenArrow) -> void:
	if _photos.is_empty():
		return
	var file := _photos.path_join(_route_name + "-" + label + ".png")
	if FileAccess.file_exists(file):
		return
	DirAccess.make_dir_recursive_absolute(_photos)
	RenderingServer.force_draw(false)
	var im := root.get_texture().get_image()
	_check(im != null and im.get_size() == Vector2i(1280, 720) and im.save_png(file) == OK, "native frame " + file)
	var cam := root.get_camera_3d()
	var px := cam.unproject_position(arrow.global_position) * Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size
	_check(not cam.is_position_behind(arrow.global_position) and Rect2(0, 0, 1280, 720).has_point(px), "arrow actually in gameplay view: " + file)
	print("W5_NATIVE ", _route_name, " ", label, " pos=", arrow.global_position, " screen=", px, " state=", arrow.state, " ticks=", arrow.hold_left)
