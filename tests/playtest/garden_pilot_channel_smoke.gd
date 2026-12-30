extends "res://tests/playtest/garden_save_base.gd"
## A local D2 fixture. Time the first wave's defeat like the native trace, then use stock movement and Vesper.
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Field := preload("res://game/campaign/garden/route/garden_field.gd")
const Layout := preload("res://game/campaign/garden/terrain/layout.gd")
const GUARD_ID := "Garden.D2.03"
const EAST := Vector3(20.1, -1, -56.2)
const INTERIOR := Vector3(16.25, -1, -56.25)
const FUSE_OBJECTIVE := "East channel   /   Watch the fuse"
const ACTIVE_OBJECTIVE := "East channel   /   The centre slows the guard"
const GUARD_OBJECTIVE := "East channel   /   Clear the guard"

var _arena: Node3D
var _route: RefCounted
var _run_now: Run
var _motor: AshPlayerMotor

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 1
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	IsolatedUserConfig.begin("garden_pilot_channel")
	_setup("garden_pilot_channel")
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	CampaignBook.chapter = GardenChapter.ID
	_check(GardenChapter.resume() == OK, "fresh scoped Garden fixture")
	_run_now = GardenChapter.run
	_clear_all(_run_now, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	_check(_run_now.change_map(4), "existing map gate permits the terraces")
	_clear_all(_run_now, ["08a", "08b", "D1"])
	change_scene_to_file(GardenChapter.MAP_FOUR_SCENE)
	await _arrive()
	var checkpoint: String = _run_now.local_checkpoint()
	await _exchange("east", EAST)
	await _exchange("interior", INTERIOR)
	await _fallback()
	await _objective_cycle_and_retry()
	_check(_run_now.local_checkpoint() == checkpoint and not _run_now.cleared_groups.has("D2")
		and _run_now.group_state("D3") == "locked" and not _run_now.can_open_chest("T06"),
		"sampling D2 changes no checkpoint, exit or chest access")
	_veyr_untouched("the D2 fixture")
	CampaignBook.reset()
	_wipe()
	IsolatedUserConfig.end()
	_finish("GARDEN_PILOT_CHANNEL")

func _arrive() -> void:
	await scene_changed
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	input_target = _arena.get("player")
	_motor = input_target.motor
	await _frames(5)

func _first_wave(label: String) -> void:
	_go(Vector3(18, -1, -54))
	await _frames(132)
	_check(_run_now.active_group == "D2" and _run_now.active_wave() == 1 and _run_now._spawned.size() == 2,
		"%s: original first wave group=%s wave=%d spawns=%s at %s" % [label, _run_now.active_group,
			_run_now.active_wave(), _run_now._spawned.keys(), _motor.global_position])
	for foe: AshGrunt in _arena.get("grunts").duplicate():
		if not foe.is_dead():
			foe.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})

func _exchange(label: String, goal: Vector3) -> void:
	await _first_wave(label)
	var bot := Bot.new(_arena, _key)
	var guard: AshGrunt
	for tick in 85:
		_steer_to(bot, goal)
		await physics_frame
		guard = _find_guard()
		if guard != null:
			break
	_check(guard != null, label + ": second-wave guard appears")
	if guard == null:
		bot.release()
		await _reset_fight()
		return
	var zone: AshGardenStillZone = _route.field._zone
	var authored: Vector3 = _route.layout.point(GUARD_ID)
	_check(_same_wave(guard) and guard.get_meta(&"garden_spawn") == authored,
		label + ": the original second-wave identity uses its authored point with no fallback")
	var floor := _ray(authored + Vector3.UP * 0.35, authored - Vector3.UP * 0.35, 1)
	var rail := _ray(authored + Vector3.UP * 0.5, authored + Vector3.UP * 0.5 + Vector3.RIGHT * 0.55,
		1 | Layout.PLAYER_FENCE_LAYER)
	_check(not floor.is_empty() and absf(guard.global_position.y - authored.y) < 0.05 and rail.is_empty(),
		label + ": the live spawn is grounded with rail clearance")
	_check(is_instance_valid(zone) and not zone.contains(authored) and authored.x > zone.global_position.x,
		label + ": the authored guard starts east beyond the still field")
	if not is_instance_valid(zone):
		bot.release()
		await _reset_fight()
		return
	var contacts: Array[Dictionary] = []
	var on_hit := func(foe: AshGrunt, event: Dictionary) -> void:
		if float(event.get("damage", 0)) > 0.0 and contacts.is_empty():
			contacts.append({"where": foe.global_position, "phase": zone.phase,
				"speed": foe.status.speed_scale(), "source": foe.status.external_slows.get(zone._source, 1.0)})
	guard.hit_taken.connect(on_hit)
	for tick in 155:
		if not contacts.is_empty():
			break
		if _flat(guard.global_position - _motor.global_position).length() < 2.05:
			bot.steer(_flat(guard.global_position - _motor.global_position))
			if tick % 9 == 0:
				_tap(KEY_J)
		else:
			_steer_to(bot, goal)
		await physics_frame
	guard.hit_taken.disconnect(on_hit)
	bot.release()
	_check(not contacts.is_empty(), label + ": stock Vesper makes first contact with the live guard")
	if not contacts.is_empty():
		var contact: Dictionary = contacts[0]
		var interior := label == "interior"
		var expected_speed: float = zone.def.enemy_speed_scale if interior else 1.0
		_check(contact.phase == AshGardenStillZone.Phase.ACTIVE and zone.contains(contact.where) == interior
			and is_equal_approx(contact.speed, expected_speed) and is_equal_approx(contact.source, expected_speed),
			"%s: correct active-rim position and live move scale at contact %s" % [label, contact])
		print("D2_CONTACT ", label, " ", contact)
	var source: StringName = zone._source
	zone.clear()
	_check(not guard.status.external_slows.has(source) and is_equal_approx(guard.status.speed_scale(), 1.0),
		label + ": clearing the real zone restores the same guard's normal speed")
	_check(_route._objective() == GUARD_OBJECTIVE, label + ": the finished zone returns the clear objective")
	await _reset_fight()

func _fallback() -> void:
	await _first_wave("near spawn")
	await _frames(4)
	var authored: Vector3 = _route.layout.point(GUARD_ID)
	_go(authored)
	var guard: AshGrunt
	for tick in 75:
		await physics_frame
		guard = _find_guard()
		if guard != null:
			break
	var furthest: Vector3 = _route.layout.point("Garden.D2.02")
	_check(guard != null and _same_wave(guard) and guard.get_meta(&"garden_spawn") == furthest
		and _flat(authored - _motor.global_position).length() < Field.TUNING.spawn_clearance_m,
		"standing at the authored point triggers the original far-point fallback for the same guard")
	await _reset_fight()

func _objective_cycle_and_retry() -> void:
	await _first_wave("objective cycle")
	var hint: Label = _arena.get_node("ChapterObjective").get_child(0)
	_check(hint.text == FUSE_OBJECTIVE, "wave one keeps the fuse objective while the field forms: " + hint.text)
	await _frames(4)  # Let the wave-one deaths reach the route and the HUD.
	await _expect_wave_two_objective(AshGardenStillZone.Phase.WARN, GUARD_OBJECTIVE, "forming")
	await _expect_wave_two_objective(AshGardenStillZone.Phase.ACTIVE, ACTIVE_OBJECTIVE, "active")
	await _expect_wave_two_objective(AshGardenStillZone.Phase.CRACK, GUARD_OBJECTIVE, "crack")
	await _expect_wave_two_objective(-1, GUARD_OBJECTIVE, "absent")
	await _expect_wave_two_objective(AshGardenStillZone.Phase.WARN, GUARD_OBJECTIVE, "forming again")
	await _expect_wave_two_objective(AshGardenStillZone.Phase.ACTIVE, ACTIVE_OBJECTIVE, "active again")
	_arena.restart()
	await _arrive()
	_check(_run_now.active_group.is_empty() and not is_instance_valid(_route.field._zone),
		"retry clears the active D2 fight and field")
	_go(Vector3(18, -1, -54))
	await _frames(4)
	hint = _arena.get_node("ChapterObjective").get_child(0)
	_check(_run_now.active_group == "D2" and _run_now.active_wave() == 1 and hint.text == FUSE_OBJECTIVE,
		"retry returns to wave one's fuse objective: " + hint.text)
	await _reset_fight()

func _expect_wave_two_objective(phase: int, expected: String, label: String) -> void:
	var hint: Label = _arena.get_node("ChapterObjective").get_child(0)
	for tick in 240:
		input_target.health = input_target.max_health
		await physics_frame
		var zone: Variant = _route.field._zone
		var current: int = zone.phase if is_instance_valid(zone) else -1
		if current == phase:
			_check(_run_now.active_group == "D2" and _run_now.active_wave() == 2 and hint.text == expected,
				"wave two %s objective: %s" % [label, hint.text])
			return
	_check(false, "wave two reaches the %s field state" % label)

func _same_wave(guard: AshGrunt) -> bool:
	return _run_now.active_wave() == 2 and guard.get_meta(&"garden_attempt") == _run_now.active_attempt \
		and guard.scene_file_path == Field.SCENES["G"] and _arena.get("grunts") == [guard]

func _find_guard() -> AshGrunt:
	for foe: AshGrunt in _arena.get("grunts"):
		if foe.get_meta(&"garden_actor", "") == GUARD_ID and not foe.is_dead():
			return foe
	return null

func _reset_fight() -> void:
	_route.field.retreat()
	_go(_route.layout.point("D2") + Vector3.BACK * 0.65)
	input_target.health = input_target.max_health
	await _frames(3)

func _go(at: Vector3) -> void:
	_motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	_motor.velocity = Vector3.ZERO
	_motor.reset_physics_interpolation()

func _steer_to(bot: Bot, goal: Vector3) -> void:
	var offset := _flat(goal - _motor.global_position)
	bot.steer(offset if offset.length() > 0.25 else Vector3.ZERO)

func _flat(vector: Vector3) -> Vector3:
	return vector * Vector3(1, 0, 1)

func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	return _motor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))
