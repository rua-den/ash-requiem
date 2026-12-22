extends SmokeBase
## Exercise the actual defeat panel, scene reload and map-local checkpoint.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
var j: Journey

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("veyr_retry")
	VeyrChapter.save_path = "user://veyr_retry_%d.cfg" % OS.get_process_id()
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await _arrive()
	await _die("CP0")
	await j.approach()
	await j.clear("A1")
	await _die("CPR")
	await j.use("T01")
	await _die("CPR")
	_check(j.route.run.opened_chests.has("T01") and not j.route.run.can_open_chest("T01"), "No repeat shard")
	await j.enter("A2")
	var victim: Node = current_scene.grunts.front()
	var actor: String = victim.get_meta(&"veyr_actor")
	victim.get_node("HitReceiver").apply_damage({"damage": 9999.0})
	await _frames(3)
	await _die("CPR")
	_check(j.route.run.has_soul_credit(actor) and not j.route.run.cleared_groups.has("A2"), "Keep individual credit only")
	await j.branch("A")
	await j.court()
	await j.use("shortcut_winch")
	await _die("CP1")
	await j.use("map_exit")
	await _arrive()
	await j.section(["05a", "05b"])
	await j.use("machine_stop")
	await _die("CPX")
	await j.section(["05c", "05d", "05e"])
	await j.use("red_door")
	await j.enter("06")
	await _die("CP2")
	_check(not j.route.run.chapter_complete and j.route.run.red_door_open, "Retry Varkhan without an award")
	await j.use("map_return")
	await _arrive()
	await _die("CP1")
	_check(j.route.run.checkpoint == "CP2" and j.route.run.court_shortcut_open, "Map I keeps farthest progress")
	await j.use("map_exit")
	await _arrive()
	await _die("CP2")
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	IsolatedUserConfig.end()
	_finish("VEYR_RETRY_SMOKE")

func _arrive() -> void:
	await scene_changed
	await _frames(5)
	j = Journey.new(self, current_scene, _check)

func _die(id: String) -> void:
	var cleared: Dictionary = j.route.run.cleared_groups.duplicate()
	current_scene.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
	await _frames(5)
	_check(current_scene.results.visible and current_scene._last_summary.get("checkpoint") == id, "Defeat offers " + id)
	var start := Time.get_ticks_usec()
	current_scene.restart()
	await _arrive()
	print("RETRY ", id, " map=", current_scene.campaign_stage, " ms=", (Time.get_ticks_usec() - start) / 1000.0)
	var player: Node = current_scene.player
	var expected: Vector3 = j.route.layout.point(id) + Vector3.UP * 0.9
	_check(player.motor.global_position.distance_to(expected) < 0.3 and player.health == player.max_health, "Healthy at " + id)
	_check(cleared == j.route.run.cleared_groups and current_scene.grunts.is_empty()
		and j.route.run.active_group.is_empty(), "Clean scene after " + id)
