extends SmokeBase
## B01C in the live Bellfoundry: the seal is saved before the scene, rides Varkhan's palm onto the stone,
## the ash really stops, and a full play, a skip or an interruption all leave the arena as it was found.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
const Subdual := preload("res://game/campaign/veyr/subdual.gd")
const VARKHAN_DODGE_OBJECTIVE := "Varkhan   /   Sidestep the rush, back away from the sweep"
const VARKHAN_SWEEP_RECOVERY_OBJECTIVE := "Varkhan   /   Sweep recovery"

var _committed: PackedByteArray

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("veyr_seal_scene")
	VeyrChapter.save_path = "user://veyr_seal_%d.cfg" % OS.get_process_id()
	await _live_play()
	if not _committed.is_empty():
		# Skip with the real key at several beats, and on the very first frame through the route itself.
		for moment: float in [-1.0, 0.0, 1.0, 2.8, 3.7, 5.8, 8.2]:
			await _skip_after_reload(moment)
		await _interrupt_twice()
		await _cover_holds_the_clock()
		await _real_cover_releases_itself()
		await _pause_and_focus_loss()
		await _leave_to_menu()
		await _outro_write_fails()
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("VEYR_SEAL_SCENE")

func _live_play() -> void:
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Begin isolated chapter")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	if not await Journey.new(self, current_scene, _check).cross():
		_check(false, "Could not reach the Bellfoundry")
		return
	await scene_changed
	var map := current_scene
	var journey := Journey.new(self, map, _check)
	if not await journey.forge(false):
		_check(false, "Could not reach Varkhan")
		return
	var route = journey.route
	var standard := _standard(route.layout)
	var before := _state(map)
	var tilt := standard.rotation.z
	var boss: AshElite = route.field.boss
	_check_sweep_objective(route, boss)
	var souls_before: int = map.souls.rules._next_id # ids, as the live count is capped
	# The boss's death cannot be written the first time: no scene until a retry gets it onto disk.
	_block_writes(route, true)
	boss.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
	_check(route._objective() == VARKHAN_DODGE_OBJECTIVE, "Fatal damage ends the sweep hint before the death reaction")
	for i in 60:
		if not route._pending.is_empty():
			break
		await physics_frame
	await _frames(5)
	_check(route._subdual == null and not route._pending.is_empty() and not route.run.chapter_complete,
		"A death that cannot be saved starts no scene")
	await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key) # still blocked
	_check(route._subdual == null and not map.results.visible, "A failed retry changes nothing")
	_block_writes(route, false)
	await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	for i in 60: # the stock death reaction is delayed
		if route._subdual != null:
			break
		await physics_frame
	var scene: Subdual = route._subdual
	_check(scene != null and scene.boss == boss, "The scene takes over the live Varkhan")
	if scene == null:
		return
	var disk := VeyrChapter.Run.new(VeyrChapter.save_path)
	_check(disk.load_save() == OK and disk.has_entitlement(disk.SEAL_I) and not disk.outro_seen, "Seal is on disk before the scene plays")
	_committed = FileAccess.get_file_as_bytes(VeyrChapter.save_path)
	_check(map.souls.rules._next_id == souls_before + 1, "Varkhan's soul is still awarded")
	_check(_visible_souls(map) == 0, "No soul pickup is drawn beside the seal (%d visible)" % _visible_souls(map))
	_check(scene.clock < 0.5 and not scene.finished, "The retry press does not also skip the scene")
	_check(Subdual.LENGTH >= 7.0 and Subdual.LENGTH <= 10.0, "Scene length is within 7-10 s")

	var carry_gap := 0.0
	var rest_error := 0.0
	var taken_gap := 0.0
	var open_bend := INF
	var closed_bend := INF
	var moved_before := false
	var moved_after := 0.0
	var frozen: Array[Vector3] = []
	var last := Vector3.INF
	var scale_ok := true
	var tip_low := INF
	var tip_high := -INF
	var chapter_shown := false
	var chapter_left := false
	var palm_at_rest := 0.0
	var grasp_gap := INF
	for i in 700:
		if scene.finished:
			break
		var t := scene.clock
		var skeleton: Skeleton3D = scene.boss.model.skeleton
		var seal: Vector3 = scene.seal.global_position
		scale_ok = scale_ok and is_equal_approx(Engine.time_scale, 1.0)
		if i % 60 == 30:
			_check(_visible_souls(map) == 0, "Souls stay hidden at %.1f" % t)
		if t >= Subdual.DRAWN_AT and t <= Subdual.RESTS_AT:
			carry_gap = maxf(carry_gap, seal.distance_to(Subdual.Pose.palm(skeleton, "l")))
		if t >= Subdual.RESTS_AT and t <= Subdual.GRASP_AT:
			rest_error = maxf(rest_error, seal.distance_to(scene._stone))
		if t >= Subdual.RESTS_AT and t <= Subdual.RELEASE_AT:
			palm_at_rest = maxf(palm_at_rest, seal.distance_to(Subdual.Pose.palm(skeleton, "l")))
		if absf(t - Subdual.GRASP_AT) < 0.05:
			grasp_gap = minf(grasp_gap, scene._stone.distance_to(Subdual.Pose.palm(scene._kane.skeleton, "r")))
		if absf(t - (Subdual.GRASP_AT - 0.25)) < 0.05:
			open_bend = _finger_bend(scene._kane.skeleton)
		if t >= Subdual.TAKEN_AT and t <= Subdual.TAKEN_AT + 0.5:
			closed_bend = minf(closed_bend, _finger_bend(scene._kane.skeleton))
		if t >= Subdual.TAKEN_AT:
			taken_gap = maxf(taken_gap, seal.distance_to(Subdual.Pose.palm(scene._kane.skeleton, "r")))
		if t >= 1.7:
			var tip: float = scene.blade_tip().y - scene.boss.global_position.y
			tip_low = minf(tip_low, tip)
			tip_high = maxf(tip_high, tip)
		chapter_shown = chapter_shown or (t < 2.0 and scene.chapter.modulate.a > 0.99)
		chapter_left = chapter_left or (t > 3.2 and is_zero_approx(scene.chapter.modulate.a))
		var now: Array[Vector3] = [scene.gate.fleck(0), scene.gate.fleck(101), scene.gate.grain.position, scene.gate.petal.position]
		if t < Subdual.FREEZE_AT - 0.1:
			moved_before = moved_before or (last.is_finite() and not now[0].is_equal_approx(last))
			last = now[0]
		elif t > Subdual.FREEZE_AT + 0.05:
			if frozen.is_empty():
				frozen = now
			for index in now.size():
				moved_after = maxf(moved_after, now[index].distance_to(frozen[index]))
		await physics_frame
	var floor_gap: float = scene._stone.y - scene.boss.global_position.y
	_check(floor_gap > 0.03 and floor_gap < 0.1, "The seal's resting place is flush on the floor (%.3f m)" % floor_gap)
	_check(carry_gap < 0.3, "The seal stays in his palm on the way down (%.2f m)" % carry_gap)
	_check(palm_at_rest < 0.2, "His palm is on the seal when it rests (%.2f m)" % palm_at_rest)
	_check(rest_error < 0.001, "The seal lies still on the stone until Kane takes it (%.3f m)" % rest_error)
	_check(grasp_gap < 0.2, "Kane's hand reaches the seal on the stone (%.2f m)" % grasp_gap)
	_check(taken_gap < 0.1, "Kane carries it in his palm (%.2f m)" % taken_gap)
	print("SEAL_GAPS carry=%.3f rest=%.3f grasp=%.3f taken=%.3f floor=%.3f" % [carry_gap, palm_at_rest, grasp_gap, taken_gap, floor_gap])
	_check(closed_bend > 1.5 and open_bend < 0.8,
		"Kane's fingers close around the seal (bend %.2f -> %.2f rad)" % [open_bend, closed_bend])
	_check(moved_before and not frozen.is_empty() and moved_after < 0.0001, "Ash, grain and petal drift, then really stop (%.5f m)" % moved_after)
	_check(scale_ok, "No global time-scale change")
	_check(tip_low > -0.03 and tip_high < 0.15, "The yielded sword's point rests on the stone (%.3f to %.3f m)" % [tip_low, tip_high])
	_check(chapter_shown and chapter_left, "The chapter line fades once the standard is down")
	await _frames(8)
	_check(scene.finished and map.results.visible, "A full play ends in Results")
	_check(_visible_souls(map) == map.souls.get_child_count() - _non_pickups(map), "Soul pickups are shown again after the scene")
	_check_clean(map, scene, before, "full play")
	_check(is_equal_approx(standard.rotation.z, tilt), "Standard is restored after the scene")
	_check_saved("full play")

func _check_sweep_objective(route: RefCounted, boss: AshElite) -> void:
	boss._begin_windup("veyr_slam")
	boss._finish_active()
	route.advance(0.0)
	_check(boss.state == AshGrunt.State.RECOVERY and route._hint.text == VARKHAN_DODGE_OBJECTIVE,
		"Slam recovery keeps the Varkhan dodge objective")
	boss._end_attack()
	boss._begin_windup("sweep")
	route.advance(0.0)
	_check(route._hint.text == VARKHAN_DODGE_OBJECTIVE, "Sweep windup keeps the Varkhan dodge objective")
	boss._begin_active(null, INF, Vector3.FORWARD)
	route.advance(0.0)
	_check(route._hint.text == VARKHAN_DODGE_OBJECTIVE, "The active sweep keeps the Varkhan dodge objective")
	boss._finish_active()
	route.advance(0.0)
	_check(boss.state == AshGrunt.State.RECOVERY and route._hint.text == VARKHAN_SWEEP_RECOVERY_OBJECTIVE,
		"The HUD calls out the live sweep recovery")
	boss._timer = AshDifficulty.recovery(boss._recovery_len())
	boss._physics_process(1.0 / 60.0)
	route.advance(0.0)
	_check(boss.state == AshGrunt.State.APPROACH and route._hint.text == VARKHAN_DODGE_OBJECTIVE,
		"The dodge objective returns when sweep recovery expires")
	# Give the pending fatal-hit check a live recovery to interrupt.
	boss._begin_windup("sweep")
	boss._finish_active()

func _skip_after_reload(moment: float) -> void:
	var map := await _reload()
	var route = map._campaign_route
	var scene: Subdual = route._subdual
	var label := "skip at %.1f" % moment
	_check(scene != null and not scene.finished and scene.boss != null and scene.is_ancestor_of(scene.boss),
		label + ": reload replays the scene with its own Varkhan")
	if scene == null:
		return
	if moment < 0.0:
		route._finish_outro()
	else:
		for i in 700:
			if scene.clock >= moment:
				break
			await physics_frame
		_check(not scene.finished, label + ": still playing when the key is pressed")
		_key_event(InputSettings.current_key(AshCampaignInteract.ACTION) as Key, true)
		await process_frame
		await _frames(3)
		_key_event(InputSettings.current_key(AshCampaignInteract.ACTION) as Key, false)
	await _frames(8)
	_check(scene.finished and scene.clock < Subdual.LENGTH and map.results.visible, label + ": ends early in Results")
	var rig: Node = map.camera_rig
	_check(rig.process_mode == Node.PROCESS_MODE_INHERIT and map.player.process_mode == Node.PROCESS_MODE_INHERIT
		and map.hud.visible and not scene.seal.visible and not scene.gate.visible and Engine.time_scale == 1.0
		and map.player.motor.get_node("ArmRig").visible and is_equal_approx(rig.camera.size, rig.zoom_target()),
		label + ": camera, control, HUD, blade and props are back")
	_check_saved(label)

func _interrupt_twice() -> void:
	for round in 2:
		var map := await _reload()
		var scene: Subdual = map._campaign_route._subdual
		await _frames(150 + round * 250)
		_check(scene != null and not scene.finished, "Interrupting mid-scene, round %d" % round)
		map.queue_free() # quitting to the menu or closing the game
		await _frames(3)
		_check(FileAccess.get_file_as_bytes(VeyrChapter.save_path) == _committed, "An interrupted scene writes nothing, round %d" % round)
	var last := await _reload()
	_check(last._campaign_route._subdual != null and last.grunts.is_empty(), "Still no boss to kill again")
	last._campaign_route._finish_outro()
	await _frames(5)
	_check_saved("after interruptions")

## A loading cover over the arena: neither the clock nor the skip key runs until the view is visible.
func _cover_holds_the_clock() -> void:
	var map := await _reload()
	var route = map._campaign_route
	var scene: Subdual = route._subdual
	var cover := CanvasLayer.new()
	cover.layer = AshLoadingScreen.LAYER
	cover.add_child(AshLoadingScreen.new())
	map.add_child(cover)
	cover.get_child(0).set_process(false) # a still picture: it must not load or leave by itself
	var clock := scene.clock
	var left: float = route._outro_left
	await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	await _frames(40)
	_check(not scene.finished and is_equal_approx(scene.clock, clock) and is_equal_approx(route._outro_left, left),
		"A covered view holds the scene (%.2f -> %.2f)" % [clock, scene.clock])
	cover.queue_free()
	await _frames(30)
	_check(scene.clock > clock + 0.3 and not scene.finished, "The scene starts once the view is visible")
	# finish() hands back the whole bone transform it borrowed, scale included.
	var kane := _kane_skeleton(map)
	var bone := kane.find_bone("hand_l")
	var borrowed := scene._kane_pose[bone]
	kane.set_bone_pose_scale(bone, Vector3.ONE * 1.4)
	route._finish_outro()
	_check(kane.get_bone_pose_scale(bone).is_equal_approx(borrowed.basis.get_scale()), "Kane's bone scale is given back")

## The arena's own cover (built by hand: `cover_until_freed` skips headless) watching a real warmup: it holds
## the scene, then removes itself. Another layer at the same depth is not a cover.
func _real_cover_releases_itself() -> void:
	_partial_rig_keeps_its_hand()
	var map := await _reload()
	var scene: Subdual = map._campaign_route._subdual
	var warmup := AshVfxWarmup.new()
	warmup.process_mode = Node.PROCESS_MODE_DISABLED
	map.add_child(warmup)
	var cover := CanvasLayer.new()
	cover.layer = AshLoadingScreen.LAYER
	var screen := AshLoadingScreen.new()
	screen._watch = warmup
	screen._covering = true
	cover.add_child(screen)
	map.add_child(cover)
	await _frames(5)
	_check(scene.covered(), "The real loading cover covers the scene")
	warmup.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 120:
		if not is_instance_valid(cover):
			break
		await physics_frame
		await process_frame
	_check(not is_instance_valid(cover) and not scene.covered(), "The cover releases itself and the view is clear")
	var other := CanvasLayer.new()
	other.layer = AshLoadingScreen.LAYER
	map.add_child(other)
	var clock := scene.clock
	await _frames(20)
	_check(not scene.covered() and scene.clock > clock, "A layer without a loading screen holds nothing")
	other.queue_free()

func _partial_rig_keeps_its_hand() -> void:
	var rig := Skeleton3D.new()
	for bone_name: String in ["hand_r", "thumb_01_r", "index_01_r"]:
		rig.add_bone(bone_name)
	rig.set_bone_parent(1, 0)
	rig.set_bone_parent(2, 0)
	var posed := Quaternion(Vector3.RIGHT, 0.4)
	rig.set_bone_pose_rotation(2, posed)
	Subdual.Pose.curl(rig, "r", 1.0, 1.0)
	_check(rig.get_bone_pose_rotation(2).is_equal_approx(posed), "A partial rig is left as the clip posed it")
	rig.free()

func _pause_and_focus_loss() -> void:
	var map := await _reload()
	var route = map._campaign_route
	var scene: Subdual = route._subdual
	await _frames(100)
	map.pause_menu.open()
	_check(paused and map.pause_menu.is_open(), "Pause opens in the middle of the scene")
	var clock := scene.clock
	var left: float = route._outro_left
	await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	await _frames(40)
	_check(not scene.finished and is_equal_approx(scene.clock, clock) and is_equal_approx(route._outro_left, left),
		"Pause holds the scene and ignores the skip key")
	map.pause_menu.resume()
	await _frames(30)
	_check(not scene.finished and scene.clock > clock + 0.3 and not map.hud.visible, "Resume carries on, HUD still hidden")
	map.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(20)
	map.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(20)
	_check(not scene.finished and map.player.process_mode == Node.PROCESS_MODE_DISABLED, "Focus loss breaks nothing")
	for i in 700:
		if scene.finished:
			break
		await physics_frame
	await _frames(8)
	_check(scene.finished and map.results.visible and map.hud.visible, "It still ends in Results")
	_check_saved("pause and focus loss")

func _leave_to_menu() -> void:
	var map := await _reload()
	await _frames(200)
	map.pause_menu.open()
	map.pause_menu._menu()
	await scene_changed
	await _frames(5)
	_check(not paused and Engine.time_scale == 1.0 and current_scene.scene_file_path == PlaytestSession.MENU_SCENE,
		"Main Menu mid-scene leaves cleanly")
	_check(FileAccess.get_file_as_bytes(VeyrChapter.save_path) == _committed, "Leaving mid-scene writes nothing")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN

## The ending cannot be marked seen: the player retries, and it finishes exactly once.
func _outro_write_fails() -> void:
	for moment: float in [2.0, Subdual.LENGTH]:
		var map := await _reload()
		var route = map._campaign_route
		var scene: Subdual = route._subdual
		var label := "blocked at %.1f" % moment
		_block_writes(route, true)
		if moment < Subdual.LENGTH:
			await _frames(int(moment * 60))
			await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
		else:
			for i in 700:
				if route._blocked:
					break
				await physics_frame
		await _frames(5)
		_check(route._blocked and not scene.finished and not map.finished and route._hint.is_visible_in_tree()
			and route._hint.text.begins_with("SAVE FAILED"), label + ": the failure is shown and nothing finishes")
		_check(not scene.captions.visible, label + ": the captions make room for the warning")
		await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
		await _frames(5)
		_check(route._blocked and not scene.finished and not map.finished, label + ": a failed retry is safe")
		_block_writes(route, false)
		await _tap(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
		await _frames(10)
		_check(scene.finished and map.finished and map.results.visible and not route._blocked, label + ": the retry finishes")
		_check(map.player.process_mode == Node.PROCESS_MODE_INHERIT and map.camera_rig.process_mode == Node.PROCESS_MODE_INHERIT
			and map.hud.visible and map.player.motor.get_node("ArmRig").visible and not route._hint.visible, label + ": all restored")
		_check_saved(label)

func _block_writes(route: RefCounted, blocked: bool) -> void:
	var staging: String = route.run._store._staging_path
	if blocked:
		DirAccess.make_dir_absolute(staging)
	else:
		DirAccess.remove_absolute(staging)

func _tap(code: Key) -> void:
	_key_event(code, true)
	await _frames(3)
	_key_event(code, false)
	await _frames(2)

func _kane_skeleton(map: Node) -> Skeleton3D:
	return (map.player.motor.get_node("Body/" + CharacterRegistry.MODEL_NODE) as SkeletalCharacterModel).skeleton

func _visible_souls(map: Node) -> int:
	return map.souls.get_children().filter(func(n: Node) -> bool: return n is AshSoulPickup and n.visible).size()

## Turn from the first to the last segment of his middle and index fingers, the smaller of the two.
func _finger_bend(skeleton: Skeleton3D) -> float:
	var least := INF
	for finger: String in ["index", "middle"]:
		var at: Array[Vector3] = []
		for joint: String in ["_01_r", "_02_r", "_03_r", "_04_leaf_r"]:
			at.append(skeleton.get_bone_global_pose(skeleton.find_bone(finger + joint)).origin)
		least = minf(least, (at[1] - at[0]).angle_to(at[3] - at[2]))
	return least

func _non_pickups(map: Node) -> int:
	return map.souls.get_children().filter(func(n: Node) -> bool: return not n is AshSoulPickup).size()

## Closing and reopening the game: only what is on disk survives.
func _reload() -> Node:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await _frames(3)
	var file := FileAccess.open(VeyrChapter.save_path, FileAccess.WRITE)
	file.store_buffer(_committed)
	file.close()
	VeyrChapter.reset_opening()
	_check(VeyrChapter.resume(), "Resume from disk")
	change_scene_to_file(VeyrChapter.destination())
	await scene_changed
	return current_scene

func _key_event(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _standard(layout: Node) -> Node3D:
	for part: Node in layout.get_node("Geometry").get_children():
		if part.scene_file_path == layout.STANDARD.resource_path and part.position.is_equal_approx(layout.point("banner")):
			return part
	return null

func _state(map: Node) -> Dictionary:
	return {"camera_mode": map.camera_rig.process_mode, "size": map.camera_rig.camera.size,
		"player_mode": map.player.process_mode, "hud": map.hud.visible,
		"blade": map.player.motor.get_node("ArmRig").visible, "tweens": get_processed_tweens().size()}

func _check_clean(map: Node, scene: Subdual, before: Dictionary, label: String) -> void:
	_check(map.camera_rig.process_mode == before.camera_mode and is_equal_approx(map.camera_rig.camera.size, before.size),
		label + ": camera restored")
	_check(map.player.process_mode == before.player_mode and map.player.is_physics_processing()
		and map.player.motor.get_node("ArmRig").visible == before.blade and map.hud.visible == before.hud,
		label + ": player, blade and HUD restored")
	_check(not scene.seal.visible and not scene.gate.visible and not scene.is_physics_processing()
		and is_equal_approx(Engine.time_scale, 1.0), label + ": props hidden, clock stopped, time scale 1")

func _check_saved(label: String) -> void:
	var disk := VeyrChapter.Run.new(VeyrChapter.save_path)
	_check(disk.load_save() == OK and disk.has_entitlement(disk.SEAL_I) and disk.chapter_complete and disk.outro_seen,
		label + ": seal kept exactly once, ending marked seen")
