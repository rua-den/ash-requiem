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
	input_target = arena.player
	await _frames(60)
	_check(fork.choice == &"" and arena.grunts.is_empty(), "Idle at CP0 never chooses or spawns")
	if not await journey.approach():
		return
	await journey.at("CPR")
	_check(fork.choice == &"" and not route.run.court_open() and not arena.finished,
		"02b opens the fork without auto-selecting the weir")
	var west := fork.get_node("aqueduct_marker/Waystone") as Label3D
	var east := fork.get_node("weir_marker/Waystone") as Label3D
	_check(west.text == "AQUEDUCT" and east.text == "NORTH WEIR" and not west.no_depth_test
		and not east.no_depth_test, "Distinct waystones never draw through the world")
	if not direct:
		var is_west := expected == Fork.AQUEDUCT
		var cue := west if is_west else east
		var title := cue.text
		var echo := "Kane: Why are they targeting their own?" if is_west else "Tur: Do you want to live?"
		var tell := "Bell sweep: clear the ring." if is_west else "Bell rush: step aside."
		await journey.at("waystone_a" if is_west else "waystone_b", Vector3.BACK * 1.55)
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
		_check(cue.text == "%s / VEYR ECHO\n%s\n%s" % [title, echo, tell]
			and _waystone_in_frame(cue) and fork.choice == &"", "Optional echo fits stock camera and does not commit")
		await journey.at("CPR")
		await _frames(4)
		_check(cue.text == title and fork.choice == &"", "Walking away restores the title")
	else:
		_check(not route.interact("shortcut_winch"), "Shortcut rejects remote activation from CPR")
		if not await journey.clear("A1"):
			return
		await journey.enter("A2")
		await journey.at("route_a")
		_check(route.run.active_group.is_empty() and arena.grunts.is_empty()
			and route.run.cleared_groups.has("A1") and not route.run.cleared_groups.has("A2"),
			"Leaving A2 releases its enemies and keeps A1")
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
		if boss.state == AshGrunt.State.WINDUP and boss.last_kind == "lunge" and boss.telegraph.is_visible_in_tree() \
			and boss.attacks_landed == landed_before and _in_frame(camera, boss.telegraph.global_position):
			rush_frames += 1
			if rush_frames >= 6:
				break
	_check(rush_frames >= 6, "No-lore player gets the visible rush windup before contact")
	# Let the rush finish naturally so the boss leaves the north wall. Place
	# the fixture on its flank for the next attack; never set attack state.
	for i in 160:
		if boss.state == AshGrunt.State.RECOVERY and boss.last_kind == "lunge":
			break
		await physics_frame
	arena.player.motor.global_position = boss.global_position + Vector3(1.65, 0.91, 0)
	arena.player.motor.reset_physics_interpolation()
	var sweep_frames := 0
	var ring := boss.bell_ring.mesh as TorusMesh
	var sweep_windup_frames := 0
	for i in 560:
		await physics_frame
		if boss.state != AshGrunt.State.WINDUP or boss.last_kind != "sweep" \
			or not boss.bell_ring.is_visible_in_tree() or not boss.telegraph.is_visible_in_tree():
			continue
		sweep_windup_frames += 1
		var in_frame := true
		for k in 8:
			var rim := boss.bell_ring.global_position + Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * ring.outer_radius
			in_frame = in_frame and _in_frame(camera, rim)
		sweep_frames = sweep_frames + 1 if in_frame else 0
		if sweep_frames >= 6:
			break
	_check(sweep_frames >= 6 and is_equal_approx(ring.outer_radius, 4.05),
		"No-lore player gets the real, fully framed sweep boundary before contact")
	print("FORK_NO_LORE boss=Varkhan rush_windup_frames=", rush_frames,
		" sweep_windup_frames=", sweep_windup_frames, " fully_framed_sweep_windup_frames=", sweep_frames,
		" viewport=", root.get_visible_rect().size, " hero_hp=", arena.player.health, " boss_at=", boss.global_position)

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
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	await process_frame
	await process_frame
	# Detached hit effects remain in their process-wide pool once their scene frees.
	for free_list: Array in AshHitSpark._pool.values():
		for spark: Node in free_list:
			if is_instance_valid(spark) and not spark.is_inside_tree():
				spark.free()
	AshHitSpark._pool.clear()
	for burst: Node in AshBurst._pool:
		if is_instance_valid(burst) and not burst.is_inside_tree():
			burst.free()
	AshBurst._pool.clear()
	for steam: Node in AshStatusFx._steam_pool:
		if is_instance_valid(steam) and not steam.is_inside_tree():
			steam.free()
	AshStatusFx._steam_pool.clear()
	IsolatedUserConfig.end()
	_finish("CAUSEWAY_FORK_SMOKE")
