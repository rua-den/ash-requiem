extends SmokeBase
## The well pair's garments follow only the first two extra strings in the real Bell Court.

const Run := preload("res://game/campaign/morthis/logic/run.gd")
const WELL := "two_at_well"
const INTERACT := AshCampaignInteract.ACTION

var _arena: Node
var _route: Variant
var _tags: Array[String] = []

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 3
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	IsolatedUserConfig.begin("morthis_pilot_pair")
	PlaytestLogger.log_dir = "user://iso_morthis_pilot_pair_logs"
	MorthisChapter.save_path = "user://iso_morthis_pilot_pair.cfg"
	MorthisChapter.reset()
	CampaignBook.chapter = MorthisChapter.ID
	_check(MorthisChapter.replay() == OK, "fresh chapter save")
	await _open_map()
	for id: String in ["10a", "10b", "10c"]:
		_go(id, -1.0)
		await _clear_group(id)

	var originals := _check_leaners("first visit")
	await _check_well_interaction(originals)
	for id: String in ["10d", "10e", "10f"]:
		_go(id, -1.0)
		await _clear_group(id)

	var before := FileAccess.get_sha256(MorthisChapter.save_path)
	var boss := await _enter_court()
	var first := _check_first_raise(boss, originals, "left at the well")
	_go("10f")
	_route.field.retreat()
	await _wait(5)
	_check(first.all(func(body: Node3D) -> bool: return not body.visible and _garment(body) == null),
		"retreat clears garments before pooled bodies can return")
	_check(FileAccess.get_sha256(MorthisChapter.save_path) == before, "the abandoned raise leaves the save unchanged")
	boss = await _enter_court()
	var retried := _check_first_raise(boss, originals, "same-map retry")
	_check(retried.any(func(body: Node3D) -> bool: return first.has(body)), "the retry exercised pooled bodies")
	await _check_later_raises(boss, retried.slice(2))
	_check(FileAccess.get_sha256(MorthisChapter.save_path) == before, "cut strings and later raises leave the save unchanged")

	# Re-create the route from disk while an unfinished boss is up.
	MorthisChapter.reset()
	_check(MorthisChapter.resume() == OK, "unfinished Bell Court reopens from disk")
	await _open_map()
	_check(_route.run.active_group.is_empty() and _route.run.local_checkpoint() == "M5_COURT", "cold retry resets at the court")
	boss = await _enter_court()
	_check_first_raise(boss, originals, "cold retry")
	_go("10f")
	_route.field.retreat()
	await _wait(5)
	_go(WELL)
	await _wait(4)
	Input.action_press(INTERACT)
	await _wait(5)
	Input.action_release(INTERACT)
	await _clear_group("W")
	_check(_leaners().is_empty(), "clearing W removes the passive pair")
	boss = await _enter_court()
	var ordinary := boss.strung_bodies()
	_check(ordinary.size() == 2 and _tags == ["", ""], "clearing W keeps the ordinary two first summons and their tags")
	_check(ordinary.all(_plain), "W clear leaves the first raise unadorned")

	CampaignBook.reset()
	MorthisChapter.save_path = Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("MORTHIS_PILOT_PAIR_SMOKE")

func _open_map() -> void:
	var old := current_scene
	change_scene_to_file(MorthisChapter.destination())
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and current_scene.get("ready_ok") == true:
			break
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	_route.field.summoned.connect(func(_body: Node, tag: String) -> void: _tags.append(tag))

func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
		_arena.player.health = _arena.player.max_health

func _go(id: String, dz := 0.0) -> void:
	var motor: CharacterBody3D = _arena.player.motor
	motor.global_position = _route.layout.point(id) + Vector3(0, AshPlayerAerial.STAND_HEIGHT + 0.01, dz)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _cut(body: Node) -> void:
	if not body.is_dead():
		body.receiver.apply_damage({"damage": 9999.0, "style_event": "issen_true"})

func _clear_group(id: String) -> void:
	for i in 80:
		if _route.run.cleared_groups.has(id):
			break
		for enemy: Node in _arena.grunts.duplicate():
			_check(_plain(enemy), id + ": field enemies do not wear the well garments")
			_cut(enemy)
		await _wait(8)
	_check(_route.run.cleared_groups.has(id), id + " cleared on the real route")

func _leaners() -> Array[Node]:
	return _route.layout.find_children("TwoAtWell*", "Node3D", false, false)

func _garment(body: Node) -> Node3D:
	return body.find_child("WellGarment", true, false) as Node3D

func _plain(body: Node) -> bool:
	return _garment(body) == null

func _shape(body: Node) -> Array[AABB]:
	var garment := _garment(body)
	var shapes: Array[AABB] = []
	if garment != null:
		for part: Node in garment.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			_check(mesh.mesh != null and mesh.is_visible_in_tree(), "garment mesh is visible on " + str(body.name))
			shapes.append(mesh.transform * mesh.get_aabb())
	return shapes

func _check_leaners(context: String) -> Array:
	var pair := _leaners()
	_check(pair.size() == 2, context + ": two passive bodies are present")
	var shapes := []
	for body: Node in pair:
		shapes.append(_shape(body))
		var hurtbox := body.get_node("Hurtbox") as Area3D
		_check(body.process_mode == Node.PROCESS_MODE_DISABLED and not _arena.grunts.has(body)
			and hurtbox.collision_layer == 0 and not hurtbox.monitorable, context + ": leaner remains passive")
	_check(shapes.size() == 2 and not shapes[0].is_empty() and not shapes[1].is_empty()
		and shapes[0] != shapes[1], context + ": two distinct garment shapes")
	return shapes

func _check_well_interaction(originals: Array) -> void:
	_go("10c")
	Input.action_press(INTERACT)
	await _wait(4)
	_go(WELL)
	await _wait(4)
	_check(_route.run.active_group.is_empty() and _leaners().size() == 2, "approach with Interact held leaves the two alone")
	Input.action_release(INTERACT)
	await _wait(3)
	Input.action_press(INTERACT)
	await _wait(6)
	_check(_route.run.active_group == "W" and _leaners().is_empty() and not _arena.grunts.is_empty()
		and _arena.grunts.all(_plain), "fresh Interact starts W with plain enemies and removes the leaners")
	var pair: Array = _arena.grunts.duplicate()
	var token: int = _route.run.active_attempt
	_go("10c")
	await _wait(7)
	_check(_route.run.active_group == "W" and _route.run.active_attempt == token and _arena.grunts == pair
		and _leaners().is_empty(), "walking out of the optional well keeps the live pair")
	_route.field.retreat()  # An explicit reset restores the two passive garments.
	_go(WELL)
	await _wait(4)
	_check(_route.run.active_group.is_empty() and _check_leaners("W retreat") == originals,
		"explicit reset restores both garments and held Interact cannot restart W")
	Input.action_release(INTERACT)

func _enter_court() -> AshMorthis:
	_tags.clear()
	_go("10z", -1.0)
	for i in 240:
		await _wait(1)
		if is_instance_valid(_route.field.boss) and not _route.field.boss.strung_bodies().is_empty():
			break
	return _route.field.boss as AshMorthis

func _check_first_raise(boss: AshMorthis, originals: Array, context: String) -> Array:
	var bodies := boss.strung_bodies()
	_check(boss.phase == 1 and bodies.size() == 4 and _tags == ["", "", "", ""], context + ": four phase-one summons keep their tags")
	_check(bodies.slice(0, 2).all(_plain), context + ": ordinary strings remain plain")
	var returned := [_shape(bodies[2]), _shape(bodies[3])] if bodies.size() == 4 else []
	_check(returned.size() == 2 and not returned[0].is_empty() and not returned[1].is_empty()
		and returned == originals, context + ": only the extra third and fourth bodies carry the two matching garments")
	return bodies

func _check_later_raises(boss: AshMorthis, extra: Array) -> void:
	for body: Node in boss.strung_bodies():
		_cut(body)
	await _wait(10)
	_check(extra.all(func(body: Node) -> bool: return body.is_dead() and _plain(body)), "death removes garments before recycling")
	_check(boss.get_state_label() == "kneel", "first strings cut, boss kneels")
	_tags.clear()
	for i in 300:
		await _wait(1)
		if not _tags.is_empty():
			break
	var second := boss.strung_bodies()
	_check(boss.phase == 1 and second.size() == 2 and _tags == ["", ""], "second phase-one raise has two regular tags")
	_check(second.all(_plain) and second.any(func(body: Node) -> bool: return extra.has(body)),
		"ordinary second raise reuses a formerly dressed body without either garment")
	for body: Node in second:
		_cut(body)
	await _wait(10)
	_tags.clear()
	boss.receiver.apply_damage({"damage": 9999.0, "style_event": "heavy_neutral_hit"})
	for i in 480:
		await _wait(1)
		if _tags.has(AshMorthis.FIXED_TAG):
			break
	var third := boss.strung_bodies()
	var fixed := third.filter(func(body: Node) -> bool: return body.uncuttable)
	_check(boss.phase == 2 and third.size() == 3 and _tags == ["", "", AshMorthis.FIXED_TAG]
		and fixed.size() == 1 and fixed[0] == third[2], "phase two keeps the separate fixed 0730 string")
	_check(third.all(_plain), "no identities leak into phase two or fixed 0730")
