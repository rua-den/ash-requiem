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

func _walk_fork(key: Key, fork: Fork, arena: Node) -> void:
	_key(key, true)
	for i in 150:
		await physics_frame
		if fork.choice != &"":
			break
	_key(key, false)
	print("FORK_INPUT key=", OS.get_keycode_string(key), " foot=", arena.player.motor.global_position, " choice=", fork.choice)

func _physical_key(code: Key, pressing: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressing
	Input.parse_input_event(event)

func _at_passage(arena: Node, radius: float) -> bool:
	var foot: Vector3 = arena.player.motor.global_position
	return Vector2(foot.x - Fork.GATE.x, foot.z - Fork.GATE.z).length() < radius

func _verify_closed_passage_hint(arena: Node, fork: Fork, prompt: Label3D) -> void:
	_check(prompt != null and not prompt.is_visible_in_tree(), "The passage note is not a global HUD prompt")
	# A fresh player can follow the gate first without visiting either lore area.
	_physical_key(KEY_W, true)
	_physical_key(KEY_D, true)
	for i in 175:
		await physics_frame
		if _at_passage(arena, 0.65):
			break
	_physical_key(KEY_W, false)
	_physical_key(KEY_D, false)
	await _frames(6)
	_check(_at_passage(arena, 0.75) and arena.kills == 0 and fork.choice == &""
		and arena.hud.center_label.text.is_empty() and not arena.finished,
		"Real W+D reaches the still-closed exit after the initial HUD line without choosing a route")
	_check(prompt != null and prompt.is_visible_in_tree() and not prompt.no_depth_test
		and prompt.text.contains("Defeat 3 remaining guards") and _waystone_in_frame(prompt),
		"The closed passage explains all three guards locally within the stock 1280×720 projection")
	_physical_key(KEY_S, true)
	_physical_key(KEY_A, true)
	for i in 110:
		await physics_frame
		if not _at_passage(arena, 2.9):
			break
	_physical_key(KEY_S, false)
	_physical_key(KEY_A, false)
	await _frames(5)
	_check(not _at_passage(arena, 2.9) and prompt != null and not prompt.is_visible_in_tree()
		and fork.choice == &"", "Walking away hides the passage note without committing a route")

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
	_check(west.is_visible_in_tree() and east.is_visible_in_tree()
		and west.text == "AQUEDUCT" and east.text == "NORTH WEIR"
		and not west.no_depth_test and not east.no_depth_test,
		"Each initial waystone has a distinct title and does not draw through geometry")
	# The ordinary HUD must give the objective without the player reading lore.
	await _frames(45)
	_check(arena.hud.center_label.text.contains("FOLLOW A WAYSTONE OR FIGHT STRAIGHT AHEAD"),
		"Map I HUD names the approach or direct fight before lore")
	# Idle after the sentry spawns. No deadline selects a route or starts its patrol.
	await _frames(70)
	_check(fork.choice == &"" and arena.grunts.size() == 1 and arena.kills == 0,
		"Uncommitted player retains both routes while the lone sentry is alive")
	if not direct:
		var is_west := expected == Fork.AQUEDUCT
		var title := "AQUEDUCT" if is_west else "NORTH WEIR"
		# The shipped English captions in veyr_intro.gd: I05 (trap), I09 (offer of life).
		var note := "Kane: Why are they targeting their own?" if is_west else "Tur: Do you want to live?"
		var advice := "Bell sweep: clear the ring." if is_west else "Bell rush: step aside."
		var cue := west if is_west else east
		var other := east if is_west else west
		await _walk_fork(KEY_A if is_west else KEY_D, fork, arena)
		var expected_text := "%s / VEYR ECHO\n%s\n%s" % [title, note, advice]
		_check(fork.choice == expected and cue.is_visible_in_tree() and not other.visible
			and cue.text == expected_text,
			"The route shows its exact approved Veyr echo and distinct boss clue")
		_check(_waystone_in_frame(cue), "Optional echo and cue fit the default 1280×720 camera frame")
		await _frames(24)
		_check(cue.text == expected_text and cue.is_visible_in_tree(),
			"The echo stays while the player stops within the waystone")
		var back: Key = KEY_D if is_west else KEY_A
		_key(back, true)
		for i in 90:
			await physics_frame
			if cue.text == title:
				break
		_key(back, false)
		_check(cue.text == title and fork.choice == expected,
			"Walking away restores the short title without changing the chosen route")
	var passage_note := fork.get_node_or_null("NorthPassageObjective") as Label3D
	# The third fixture first reaches the gate by keyboard without optional lore,
	# then keeps the existing reserve slot test at the usual weir position.
	if direct:
		await _verify_closed_passage_hint(arena, fork, passage_note)
		arena.player.motor.global_position = Vector3(-4.9, 0.05, -8.4)
		arena.player.motor.reset_physics_interpolation()
	if arena.grunts.size() != 1:
		_check(false, "No extra patrol before sentry defeat")
		return
	var sentry: Node = arena.grunts.front()
	(sentry.get_node("HitReceiver") as HitReceiver).apply_damage({"damage":9999.0,"style_event":"light_1"})
	var seen: Dictionary[int, Vector3] = {}
	var reached_with_no_echo := true
	var note_after_kills: Dictionary[int, String] = {}
	for i in 550:
		await physics_frame
		if not is_instance_valid(arena):
			break
		if direct and passage_note != null:
			note_after_kills[int(arena.kills)] = passage_note.text
		if arena.kills >= 3:
			break
		if direct:
			reached_with_no_echo = reached_with_no_echo and west.text == "AQUEDUCT" and east.text == "NORTH WEIR"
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
	if direct:
		_check(reached_with_no_echo, "Direct fight never shows either optional Veyr echo")
		_check(str(note_after_kills.get(1, "")).contains("Defeat 2 remaining guards")
			and str(note_after_kills.get(2, "")).contains("Defeat 1 remaining guard"),
			"Passage copy counts real death events from three guards down to one")
		_check(passage_note != null and not passage_note.is_visible_in_tree() and passage_note.text.is_empty(),
			"Opening the passage leaves no stale closed-gate text")
	var next := await _wait_map(SECOND)
	_check(next != null and next.campaign_stage == 2 and next.kills == 0 and next.get_node_or_null("CampaignMapOne") == null
		and next.find_child("NorthPassageObjective", true, false) == null,
		"Route reaches the same fresh Bellfoundry scene without the Map I note")

	if direct and next != null:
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
	_check(boss != null and arena.kills == 3, "Skipping lore does not block the real Bellfoundry boss")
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
