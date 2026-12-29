extends SmokeBase
## Chapter III with every real part in one arena: map, puppets, holder, companion, Morthis, ending. Where they meet:
## bodies stand on their floors, the holder has its strings, her zone looses them, his attack turn keeps puppets from
## starting a swing, nothing is said over a warning, and the way ends on Seal III, the ending and Results.
## Kane is teleported and enemies are damaged directly; tests/tools/morthis_bot plays it by input.

const Run := preload("res://game/campaign/morthis/logic/run.gd")

var _arena: Node
var _route: Variant
var _player: Node3D

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 3
	IsolatedUserConfig.begin("morthis_real")
	PlaytestLogger.log_dir = "user://iso_morthis_real_logs"
	var save := "user://iso_morthis_real_%d.cfg" % OS.get_process_id()
	MorthisChapter.save_path = save
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	MorthisChapter.reset()
	CampaignBook.chapter = MorthisChapter.ID
	_check(MorthisChapter.replay() == OK, "a fresh Morthis run starts")
	change_scene_to_file(MorthisChapter.MAP_FIVE_SCENE)
	for i in 600:
		await process_frame
		if current_scene != null and current_scene.get("ready_ok") == true:
			break
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	_player = _arena.player
	_check(_route != null and _route.field.error.is_empty() and _route.companion is AshCompanionKagari, "the real parts load")
	for id: String in ["10a", "10b"]:
		await _enter(id)
		await _win(id)
	await _holder()
	for id: String in ["10d", "10e", "10f"]:
		await _enter(id)
		await _win(id)
	await _boss()
	CampaignBook.reset()
	MorthisChapter.save_path = Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	DirAccess.remove_absolute(save)
	IsolatedUserConfig.end()
	_finish("MORTHIS_REAL_SMOKE")

func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
		_player.health = _player.max_health

func _go(at: Vector3) -> void:
	var motor: CharacterBody3D = _player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _enter(id: String) -> void:
	_go(_route.layout.point(id) + Vector3(0.0, 0.0, -1.0))
	await _wait(20)
	_check(_route.run.active_group == id, id + " starts on entry")
	var floor_y: float = _route.layout.area(id).position.y
	_check(not _arena.grunts.is_empty() and _arena.grunts.all(func(e: Node3D) -> bool:
		return absf(e.global_position.y - floor_y) < 0.1 and e.has_meta(&"veyr_ground")), id + ": everyone stands on its floor")
	# Irregular combat bays have an inscribed AI core but doors span the full physical lip.
	var door: Node3D = _route.field.doors()[0]
	var shape: BoxShape3D = (door.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).shape as BoxShape3D
	var lip: Vector2 = _route.layout.gate_span(id, id != "10z")
	_check(is_equal_approx(door.position.x - shape.size.x * 0.5, lip.x)
		and is_equal_approx(door.position.x + shape.size.x * 0.5, lip.y), id + ": fight door closes both shoulders")

func _cut(body: Node) -> void:
	body.receiver.apply_damage({"damage": 9999.0, "style_event": "issen_true"})

func _win(id: String) -> void:
	for i in 60:
		if _route.run.active_group != id:
			break
		for enemy: Node in _arena.grunts.duplicate():
			if not enemy.is_dead():
				_cut(enemy)
		await _wait(8)
	_check(_route.run.cleared_groups.has(id), id + " is cleared")

## The real holder and her real zone.
func _holder() -> void:
	await _enter("10c")
	var puppets: Array = _arena.grunts.filter(func(e: Node) -> bool: return e is AshPuppetGrunt)
	var holders: Array = _arena.grunts.filter(func(e: Node) -> bool: return e is AshPuppetHolder)
	_check(puppets.size() == 2 and holders.size() == 1, "two strings and their holder")
	var puppet: Node3D = puppets[0]
	puppet.receiver.apply_damage({"damage": 9999.0, "style_event": "heavy_finish_hit"})
	await _wait(3)
	_check(puppet.is_slack() and not puppet.is_dead(), "a living holder keeps the string: a heavy only drops it")
	var other: Node3D = puppets[1]
	_go(Vector3(other.global_position.x, other.global_position.y, other.global_position.z + 2.0))
	_check(_route.companion.command() == "still", "she sets her zone")
	await _wait(5)
	_check(_route._badge.phase == "warn", "the opening zone is forming, not on cooldown")
	await _wait(35)
	_check(_route._badge.phase == "pull", "the second press is visible during Still")
	var zone: Vector3 = _route.companion._zone.global_position
	other.global_position = Vector3(zone.x, other.global_position.y, zone.z)
	await _wait(2)
	_check(bool(other.still_query.call(other.global_position)), "the puppet knows it stands in her zone")
	other.receiver.apply_damage({"damage": 20.0, "style_event": "heavy_neutral_hit"})
	await _wait(3)
	_check(other.is_dead(), "there a heavy ends it at any health")
	await _win("10c")

func _boss() -> void:
	_route.companion.clear()
	await _enter("10z")
	var boss: AshMorthis = _route.field.boss
	await _wait(10)
	_check(boss.strung_bodies().size() == 4 and boss.strung_bodies().all(func(b: Node) -> bool:
		return b.has_meta(&"morthis_summon") and b.still_query.is_valid()), "he raises four real strings")
	_go(_route.layout.point("10z_center") + Vector3(0.0, 0.0, 7.0))
	var waited := false
	for i in 900:
		await _wait(1)
		if boss.holds_turn() and boss.state == AshMorthis.State.IDLE:
			waited = true
			_check(_arena.director.reserved_threats == 1, "while he waits for his turn it is taken")
		if boss.state == AshMorthis.State.TELL:
			break
	await _wait(2)
	_check(boss.state == AshMorthis.State.TELL and _arena.director.reserved_threats == 1, "one turn on his warning, not two")
	_go(_route.layout.point("10z_center") + Vector3(8.0, 0.0, -7.0))
	await _wait(1)
	_check(boss.state == AshMorthis.State.TELL and not boss.get_threat().threatening and _route._boss_telling(),
		"no line starts on a warning Kane stands clear of")
	for phase: int in 2:
		for body: Node in boss.strung_bodies():
			if not body.uncuttable:
				_cut(body)
		await _wait(8)
		_check(boss.state == AshMorthis.State.KNEEL, "his strings cut, he kneels")
		boss.receiver.apply_damage({"damage": 9999.0, "style_event": "heavy_neutral_hit"})
		await _wait(8 if phase == 1 else int(boss.tuning.gate_ticks) + 30)
	_check(boss.state == AshMorthis.State.LAST_KNOT, "the last knot holds")
	# Nobody presses: she marks it herself, hesitates and shoots, before his own timeout could end it.
	var landed: Array[Vector3] = []
	_route.companion.arrow_landed.connect(func(at: Vector3) -> void: landed.append(at))
	for i in 1400:
		if boss.state != AshMorthis.State.LAST_KNOT:
			break
		await _wait(1)
	_check(boss.state == AshMorthis.State.CLOSING and landed.size() == 1, "her arrow cuts it")
	await _wait(20)
	boss.receiver.apply_damage({"damage": 1.0, "style_event": "light_opener_hit"})
	for i in 300:
		if _arena.has_node("Ending"):
			break
		await physics_frame
	var layer := _arena.get_node_or_null("Ending")
	_check(layer != null and _route.run.has_entitlement(Run.SEAL_III), "Seal III and the ending")
	if layer == null:
		return
	var scene: Node = layer.get_child(0)
	for i in 70:
		await process_frame
	scene.finish()
	for i in 20:
		await process_frame
	_check(_arena.finished and not _route.run.ending_pending, "Results follows")
