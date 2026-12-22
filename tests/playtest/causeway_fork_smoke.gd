extends SmokeBase
## Real keyboard movement and player-only Area contact choose the two routes.
## Decisive receiver hits isolate routing/encounter behavior from play skill.

const Fork := preload("res://game/campaign/maps/causeway_fork.gd")
const SECOND := "res://game/campaign/maps/map_two.tscn"

func _wait_map(path: String) -> Node:
	for i in 420:
		await physics_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path and current_scene.ready_ok:
			return current_scene
	return null

func _walk_fork(key: Key, fork: Fork, arena: Node) -> void:
	_key(key, true)
	for i in 150:
		await physics_frame
		if fork.choice != &"":
			break
	_key(key, false)
	print("FORK_INPUT key=", OS.get_keycode_string(key), " foot=", arena.player.motor.global_position, " choice=", fork.choice)

func _test_route(expected: StringName, direct: bool = false) -> void:
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	var arena := await _wait_map(VeyrChapter.MAP_ONE_SCENE)
	_check(arena != null, "Fresh causeway loads")
	if arena == null:
		return
	var fork := arena.get_node_or_null("CampaignMapOne/CausewayFork") as Fork
	_check(fork != null and fork.choice == &"", "Per-map choice starts empty")
	if fork == null:
		return
	input_target = arena.player
	var west := fork.get_node("aqueduct_marker/Waystone") as Label3D
	var east := fork.get_node("weir_marker/Waystone") as Label3D
	_check(west.is_visible_in_tree() and east.is_visible_in_tree() and west.text != east.text,
		"Both approaches are identified before selection")
	# Idle after the sentry spawns. No deadline selects a route or starts its patrol.
	await _frames(115)
	_check(fork.choice == &"" and arena.grunts.size() == 1 and arena.kills == 0,
		"Uncommitted player retains both routes while the lone sentry is alive")
	if not direct:
		await _walk_fork(KEY_A if expected == Fork.AQUEDUCT else KEY_D, fork, arena)
		var cue := west if expected == Fork.AQUEDUCT else east
		var other := east if expected == Fork.AQUEDUCT else west
		_check(fork.choice == expected and cue.visible and not other.visible and cue.text.count("\n") == 2
			and (cue.text.contains("ring") if expected == Fork.AQUEDUCT else cue.text.contains("aside")),
			"Walked route exposes its own optional lore and boss tell")
	# This third fixture also tests guard clearance when camping the usual weir position.
	if direct:
		arena.player.motor.global_position = Vector3(-4.9, 0.05, -8.4)
		arena.player.motor.reset_physics_interpolation()
	if arena.grunts.size() != 1:
		_check(false, "No extra patrol before sentry defeat")
		return
	var sentry: Node = arena.grunts.front()
	(sentry.get_node("HitReceiver") as HitReceiver).apply_damage({"damage":9999.0,"style_event":"light_1"})
	var seen: Dictionary[int, Vector3] = {}
	for i in 550:
		await physics_frame
		if not is_instance_valid(arena) or arena.kills >= 3:
			break
		for enemy: Node3D in arena.grunts.duplicate():
			var hp := enemy.get_node("HitReceiver") as HitReceiver
			if hp.health <= 0.0:
				continue
			var stable_id := int(enemy.get("stable_id"))
			if not seen.has(stable_id):
				seen[stable_id] = enemy.global_position
				hp.apply_damage({"damage":9999.0,"style_event":"light_1"})
	_check(fork.choice == expected, "Fighting directly selects the weir; an already chosen approach is kept")
	_check(seen.size() == 2 and arena.kills == 3 and not arena.results.visible,
		"Only the sentry and two patrol guards count toward the shared exit")
	var points: Array = seen.values()
	if points.size() == 2:
		var first: Vector3 = points[0]
		var last: Vector3 = points[1]
		print("FORK_PATROL route=", expected, " direct=", direct, " spawn1=", first, " spawn2=", last)
		if expected == Fork.AQUEDUCT:
			_check(first.distance_to(Vector3(-8.7, 0, 1.5)) < 0.65 and last.distance_to(Vector3(-8.2, 0, -4.5)) < 0.65,
				"Aqueduct's two guards arrive along the west bank")
		else:
			var first_slot := Vector3(-9.1, 0, -1.8) if direct else Vector3(-4.9, 0, -8.4)
			_check(first.distance_to(first_slot) < 0.65 and last.distance_to(Vector3(5.5, 0, -8.3)) < 0.65,
				"Weir uses opposite piers and selects the reserve slot when the player camps a pier")
	var next := await _wait_map(SECOND)
	_check(next != null and next.campaign_stage == 2 and next.kills == 0 and next.get_node_or_null("CampaignMapOne") == null,
		"Route converges at the same fresh Bellfoundry scene")

func _run() -> void:
	IsolatedUserConfig.begin("causeway_fork")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 27
	await _test_route(Fork.AQUEDUCT)
	await _test_route(Fork.WEIR)
	await _test_route(Fork.WEIR, true)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("CAUSEWAY_FORK_SMOKE")
