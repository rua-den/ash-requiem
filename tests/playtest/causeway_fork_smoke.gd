extends SmokeBase
## Real keyboard movement and player-only Area contact choose the two routes.
## Decisive receiver hits isolate routing/encounter behavior from play skill.

const Fork := preload("res://game/campaign/maps/causeway_fork.gd")
const Varkhan := preload("res://game/campaign/maps/varkhan.gd")
const SECOND := "res://game/campaign/maps/map_two.tscn"

func _wait_map(path: String) -> Node:
	for i in 420:
		await physics_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path and current_scene.ready_ok:
			return current_scene
	return null

const Journey := preload("res://tests/playtest/support/veyr_journey.gd")

func _test_route(expected: StringName, direct: bool = false) -> void:
	VeyrChapter.reset_opening()
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	var arena := await _wait_map(VeyrChapter.MAP_ONE_SCENE)
	_check(arena != null, "Fresh causeway loads")
	if arena == null:
		return
	var journey := Journey.new(self, arena, _check)
	var route = arena._campaign_route
	var fork := arena.get_node("CampaignMapOne/CausewayFork") as Fork
	var west := fork.get_node("aqueduct_marker/Waystone") as Label3D
	var east := fork.get_node("weir_marker/Waystone") as Label3D
	input_target = arena.player
	await _frames(60)
	_check(fork.choice == &"" and arena.grunts.is_empty(), "Idle at CP0 never chooses or spawns")
	_check(not west.visible and not east.visible, "Waystone words stay hidden at spawn")
	if not await journey.approach():
		return
	await journey.at("CPR")
	_check(fork.choice == &"" and not route.run.court_open() and not arena.finished,
		"02b opens the fork without auto-selecting the weir")
	_check(not west.visible and not east.visible and west.text == "AQUEDUCT"
		and east.text == "NORTH WEIR" and not west.no_depth_test
		and not east.no_depth_test, "Distinct waystones never draw through the world")
	if not direct:
		var is_west := expected == Fork.AQUEDUCT
		var cue := west if is_west else east
		var other := east if is_west else west
		var title := cue.text
		var echo := "Kane: Why are they targeting their own?" if is_west else "Tur: Do you want to live?"
		var tell := "Bell sweep: back out of reach." if is_west else "Bell rush: step aside."
		var marker := "waystone_a" if is_west else "waystone_b"
		await journey.at(marker, Vector3.BACK * 2.5)
		_check(cue.visible and not other.visible and cue.text == title, "Approach shows one title before the echo area")
		await journey.at(marker, Vector3.BACK * 1.55)
		_key(KEY_W, true)
		_key(KEY_D, true)
		for frame in 60:
			await physics_frame
			if cue.text != title:
				break
		_key(KEY_W, false)
		_key(KEY_D, false)
		await _frames(32)
		print("ECHO ", cue.text, " position=", arena.player.motor.global_position, " camera=", _waystone_in_frame(cue))
		_check(cue.visible and cue.text == "%s / VEYR ECHO\n%s\n%s" % [title, echo, tell]
			and _waystone_in_frame(cue) and fork.choice == &"", "Optional echo fits stock camera and does not commit")
		await journey.at("CPR")
		await _frames(4)
		_check(not cue.visible and cue.text == title and fork.choice == &"", "Leaving the waystone hides its restored title")
	else:
		_check(not route.interact("shortcut_winch"), "Shortcut rejects remote activation from CPR")
		if not await journey.clear("A1"):
			return
		await journey.enter("A2")
		var attempt: int = route.run.active_attempt
		var roster: Array[Node] = []
		for tick: int in 60:
			if arena.grunts.size() == route.run.actors("A2").size():
				break
			await physics_frame
		roster.assign(arena.grunts)
		_check(roster.size() == route.run.actors("A2").size(), "A2 roster fully activated before withdrawal")
		if roster.is_empty():
			return
		var wounded := roster.front().get_node("HitReceiver") as HitReceiver
		wounded.apply_damage({"damage": 5.0, "style_event": "light_1"})
		_check(wounded.health > 0.0 and wounded.health < wounded.max_health, "A2 actor wounded without a kill")
		var identities: Dictionary = {}
		for body: Node in roster:
			var hp := body.get_node("HitReceiver") as HitReceiver
			identities[body.get_instance_id()] = [body.get_meta(&"veyr_actor"), body.get_meta(&"veyr_attempt"), int(body.get("stable_id")), hp.health]
		var saved: Dictionary = route.run._snapshot()
		var limit: StaticBody3D = route.field._limit
		await journey.at("route_a")
		var retained: Dictionary = {}
		for body: Node in arena.grunts:
			var hp := body.get_node("HitReceiver") as HitReceiver
			retained[body.get_instance_id()] = [body.get_meta(&"veyr_actor"), body.get_meta(&"veyr_attempt"), int(body.get("stable_id")), hp.health]
		_check(route.run.active_group == "A2" and route.run.active_attempt == attempt
			and retained == identities and arena.grunts == roster,
			"Walking out of A2 preserves the wounded roster and attempt")
		_check(route.run._snapshot() == saved and route.run.cleared_groups.has("A1")
			and route.run.has_soul_credit("Veyr.A1.01") and not route.run.cleared_groups.has("A2")
			and not route.run.court_open() and route.run.group_state("B1") == "locked"
			and is_instance_valid(limit) and route.field._limit == limit and limit.collision_layer != 0,
			"Walking away keeps A1 credit, save and A2 gate; no alternate group can overlap the active fight")
		# Retry is the explicit checkpoint reset, not a physical retreat. Keep the
		# original alternate Weir path with A2 unfinished, A1 credited, and no lore.
		arena.player.receive_enemy_attack({"damage": 9999.0, "attack": "fixture", "unblockable": true})
		await _frames(5)
		_check(arena.results.visible and arena._last_summary.get("checkpoint") == "CPR", "Defeat offers the original fork checkpoint")
		var old_arena := arena
		arena.restart()
		await scene_changed
		arena = await _wait_map(VeyrChapter.MAP_ONE_SCENE)
		_check(arena != null and arena != old_arena, "Explicit Retry reloads the real causeway")
		if arena == null:
			return
		journey = Journey.new(self, arena, _check)
		route = arena._campaign_route
		fork = arena.get_node("CampaignMapOne/CausewayFork") as Fork
		west = fork.get_node("aqueduct_marker/Waystone") as Label3D
		east = fork.get_node("weir_marker/Waystone") as Label3D
		input_target = arena.player
		await _frames(5)
		var checkpoint_at: Vector3 = route.layout.point("CPR") + Vector3.UP * 0.9
		_check(arena.player.motor.global_position.distance_to(checkpoint_at) < 0.3
			and arena.player.health == arena.player.max_health and arena.grunts.is_empty()
			and route.run.active_group.is_empty() and route.run._snapshot() == saved
			and route.run.group_state("B1") == "ready" and not route.run.court_open(),
			"Retry preserves A1 and original gate state, resets only A2 attempt, and allows the independent Weir path")
	if not await journey.branch("A" if expected == Fork.AQUEDUCT else "B"):
		return
	_check(fork.choice == expected and route.run.court_open(), "Cleared four groups after 02b opens court")
	_check(not route.passages.get_node("court_a").visible and not route.passages.get_node("court_b").visible,
		"No stale closed gate after either route")
	if not await journey.court():
		return
	await journey.at("shortcut_gate")
	_check(not route.interact("shortcut_winch"), "Even after 04c shortcut cannot be opened from the fork")
	if not await journey.use("shortcut_winch"):
		return
	_check(not route.passages.get_node("shortcut_gate").visible and route.run.court_shortcut_open,
		"Shortcut unlatched from the court")
	await journey.at("CPR")
	await journey.at("A1" if expected == Fork.AQUEDUCT else "B1", Vector3.FORWARD)
	_check(arena.grunts.is_empty(), "Cleared groups do not respawn")
	if not direct:
		return
	_check(west.text == "AQUEDUCT" and east.text == "NORTH WEIR", "No mandatory Echo")
	if not await journey.use("map_exit"):
		return
	var next := await _wait_map(SECOND)
	_check(next != null and next.kills == 0 and not next.has_node("CampaignMapOne"), "Fresh Bellfoundry scene")
	if next != null:
		journey = Journey.new(self, next, _check)
		if await journey.forge(false):
			await _verify_unprompted_boss(next)

func _in_frame(camera: Camera3D, point: Vector3) -> bool:
	return not camera.is_position_behind(point) and root.get_visible_rect().has_point(camera.unproject_position(point))

## Geometry only: the stock font's estimated billboarding bounds in the
## real fixed camera. This does not substitute for a human/rendered read.
func _waystone_in_frame(label: Label3D) -> bool:
	var camera := root.get_camera_3d()
	var font: Font = label.font if label.font != null else ThemeDB.fallback_font
	var size := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size)
	if camera == null or size.x <= 0.0 or size.y <= 0.0:
		return false
	var half_box := (size * 0.5 + Vector2.ONE * label.outline_size) * label.pixel_size
	for side: int in [-1, 1]:
		for height: int in [-1, 1]:
			var corner := label.global_position + camera.global_basis.x * (side * half_box.x) \
				+ camera.global_basis.y * (height * half_box.y)
			if not _in_frame(camera, corner):
				return false
	return true

func _verify_unprompted_boss(arena: Node) -> void:
	# Continue the no-marker route into the real Map II encounter. Do not set
	# boss state, trigger telegraphs manually, or give the player route data.
	var boss: Varkhan = null
	for i in 600:
		await physics_frame
		for enemy: Node3D in arena.grunts.duplicate():
			if enemy is Varkhan:
				boss = enemy as Varkhan
				break
			var hp := enemy.get_node("HitReceiver") as HitReceiver
			if hp.health > 0.0:
				hp.apply_damage({"damage": 9999.0, "style_event": "light_1"})
		if boss != null:
			break
	_check(boss != null and arena.kills == 12, "Skipping lore does not block the real Bellfoundry boss")
	if boss == null:
		return
	var camera := root.get_camera_3d()
	var rush_frames := 0
	var landed_before: int = boss.attacks_landed
	for i in 235:
		await physics_frame
		if boss.state == AshGrunt.State.WINDUP and boss.last_kind == "lunge" \
			and boss.attacks_landed == landed_before and _in_frame(camera, boss.global_position + Vector3.UP * 2.0):
			rush_frames += 1
			if rush_frames >= 6:
				break
	_check(rush_frames >= 6, "No-lore player gets the framed rush windup before contact")
	# Let the rush finish naturally so the boss leaves the north wall. Place
	# the fixture on its flank for the next attack; never set attack state.
	for i in 160:
		if boss.state == AshGrunt.State.RECOVERY and boss.last_kind == "lunge":
			break
		await physics_frame
	arena.player.motor.global_position = boss.global_position + Vector3(1.65, 0.91, 0)
	arena.player.motor.reset_physics_interpolation()
	var sweep_frames := 0
	for i in 560:
		await physics_frame
		if boss.state != AshGrunt.State.WINDUP or boss.last_kind != "sweep":
			continue
		if _in_frame(camera, boss.global_position + Vector3.UP * 2.0):
			sweep_frames += 1
		if sweep_frames >= 6:
			break
	_check(sweep_frames >= 6 and boss.get_node_or_null("BellSweepBoundary") == null,
		"No-lore player sees Varkhan wind up his sweep without a floor warning")
	print("FORK_NO_LORE boss=Varkhan rush_windup_frames=", rush_frames,
		" framed_sweep_windup_frames=", sweep_frames, " viewport=", root.get_visible_rect().size,
		" hero_hp=", arena.player.health, " boss_at=", boss.global_position)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	IsolatedUserConfig.begin("causeway_fork")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 27
	await _test_route(Fork.AQUEDUCT)
	await _test_route(Fork.WEIR)
	await _test_route(Fork.WEIR, true)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	await Journey.cleanup(self)
	IsolatedUserConfig.end()
	_finish("CAUSEWAY_FORK_SMOKE")
