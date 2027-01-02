extends SmokeBase
## A winch pulled from beyond an encounter threshold must still start that
## encounter. Real map, real interact(); the player stands past the line first.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
var j: Journey

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("veyr_gate_entry")
	VeyrChapter.save_path = "user://veyr_gate_entry_%d.cfg" % OS.get_process_id()
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run")
	await _arrive()
	await _look_through_closed_grille()
	await j.approach()
	await j.branch("A")
	await j.section(["04a", "04b"])
	await _court_winch_past_line()
	await _bridge_winch_past_line()
	await _shortcut_then_reverse("A", "B4")
	await _shortcut_then_reverse("B", "A4")
	await _look_past_the_court_then_pull()
	await _forward_memory_then_reverse()
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	IsolatedUserConfig.end()
	_finish("VEYR_GATE_ENTRY_SMOKE")

## Fixed V3 viewpoint, just north of the locked bridge. Keep the invisible
## blocking box out of the optical query, not out of the physics world.
func _look_through_closed_grille() -> void:
	await j.at("bridge_gate", Vector3.FORWARD * 0.5)
	var rig: AshCombatCamera = j.arena.camera_rig
	var snap: Dictionary = rig.get_camera_snapshot()
	var raw := PhysicsRayQueryParameters3D.create(snap.focus, snap.position, AshCombatCamera.WORLD_MASK)
	var hit: Dictionary = rig.get_world_3d().direct_space_state.intersect_ray(raw)
	var grille: StaticBody3D = j.route.passages.get_node("bridge_gate")
	_check(snap.pose_valid and is_equal_approx(snap.actual_boom, AshCombatCamera.NOMINAL_BOOM), "V3 camera retains the entire deck")
	_check(grille.visible and grille.collision_layer == 1 and hit.get("collider") == grille, "closed V3 grille remains physically blocking")
	print("V3 closed grille boom=", snap.actual_boom, " raw_ray_hits_grille=", hit.get("collider") == grille)
	await j.at("CP0")


func _arrive() -> void:
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	await _frames(5)
	j = Journey.new(self, current_scene, _check)

## The central shortcut crosses both lanes' z lines without entering either.
## Doing so must not spoil the later reverse entry of the unvisited lane.
func _shortcut_then_reverse(first: String, target: String) -> void:
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run for " + target)
	await _arrive()
	await j.approach()
	await j.branch(first)
	await j.court()
	if first == "A":
		await j.use("bridge_winch")
	await j.use("shortcut_winch")
	var layout = j.route.layout
	var junction := Vector3(0, 5, -104)
	var shortcut: Array[Vector3] = [junction, layout.point("shortcut_gate_court"),
		layout.point("shortcut_gate"), layout.point("CPR")]
	await _walk(shortcut)
	shortcut.reverse()
	await _walk(shortcut)
	_check(j.route.run.active_group.is_empty(), "Shortcut round trip starts nothing")
	var x := 16.0 if target == "B4" else -16.0
	var lane: Array[Vector3] = [junction, Vector3(x, 5, -104),
		layout.point("court_b" if target == "B4" else "court_a"),
		layout.point(target) + Vector3.BACK * 3.0]
	await _walk(lane)
	_check(j.route.run.active_group == target and j.route.field.is_reverse(),
		"%s starts in reverse after the shortcut, active=%s" % [target, j.route.run.active_group])

## Walking on past the far marker to the north arch must not lose the unlock.
func _look_past_the_court_then_pull() -> void:
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run for the arch walk")
	await _arrive()
	await j.approach()
	await j.branch("A")
	await j.section(["04a", "04b"])
	var arch: Array[Vector3] = [Vector3(0, 5, -126), Vector3(0, 5, -141), Vector3(5.8, 5, -129.2)]
	await _walk([arch[0], arch[1]])
	_check(j.route.run.active_group.is_empty(), "04c stays locked while looking at the arch")
	await _walk([arch[1], arch[2]])
	_check(j.route.interact("court_winch"), "Court winch pulled after the arch walk")
	await _frames(3)
	_check(j.route.run.active_group == "04c", "04c starts after the arch walk, active=" + j.route.run.active_group)

## B1-B3 cleared, bridge still up: peek into the weir lane from the court and
## walk back, which crosses B4's forward line while locked. Pulling the bridge
## winch from the court side must still lead to the reverse fight, not a forward
## one spawning beyond its own barrier.
func _forward_memory_then_reverse() -> void:
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run for the weir peek")
	await _arrive()
	await j.approach()
	await j.section(["B1", "B2", "B3"])
	await j.branch("A")
	await j.court()
	var layout = j.route.layout
	var winch_side: Vector3 = layout.point("B4") + Vector3.FORWARD * 9.0
	await _walk([Vector3(0, 5, -104), Vector3(16, 5, -104), layout.point("court_b"),
		layout.point("B4") + Vector3.BACK * 3.0, winch_side])
	_check(j.route.run.active_group.is_empty(), "B4 stays locked during the peek")
	_check(j.route.interact("bridge_winch"), "Bridge winch pulled after the peek")
	await _frames(3)
	_check(j.route.run.active_group.is_empty(), "No forward B4 behind the winch, active=" + j.route.run.active_group)
	await _walk([winch_side, layout.point("B4") + Vector3.BACK * 3.0])
	_check(j.route.run.active_group == "B4" and j.route.field.is_reverse(),
		"B4 starts in reverse after the peek, active=" + j.route.run.active_group)

## Steps under 1 m so every line is crossed where the player really is.
## Stops once a group starts, as its barrier would stop the player.
func _walk(waypoints: Array[Vector3]) -> void:
	var motor: CharacterBody3D = current_scene.player.motor
	for i in waypoints.size() - 1:
		var steps := ceili(waypoints[i].distance_to(waypoints[i + 1]) / 0.8)
		for k in steps + 1:
			motor.global_position = waypoints[i].lerp(waypoints[i + 1], float(k) / steps) + Vector3.UP * 0.91
			current_scene._last_safe = motor.global_position
			motor.velocity = Vector3.ZERO
			motor.reset_physics_interpolation()
			await _frames(2)
			if not j.route.run.active_group.is_empty():
				return

func _court_winch_past_line() -> void:
	# Position from the playtest log: at the winch, 0.2 m north of the 04c line.
	await j.at("court_winch", Vector3(-0.4, 0, -0.9))
	await j.at("court_winch", Vector3(-0.4, 0, -1.7))
	_check(j.route.run.active_group.is_empty(), "04c stays locked before the winch")
	_check(j.route.interact("court_winch"), "Court winch pulled from past the line")
	await _frames(3)
	_check(j.route.run.active_group == "04c", "04c starts on unlock, active=" + j.route.run.active_group)
	if j.route.run.active_group == "04c":
		await j.at("04c", Vector3.BACK * 8.0)
		await _frames(10)
		_check(j.route.run.active_group == "04c" and not current_scene.grunts.is_empty(), "Backtracking leaves 04c live")
		j.route.field.retreat()  # Intentional reset, unlike crossing the line.
		await j.at("04c", Vector3.BACK * 0.4)
		_check(j.route.run.active_group.is_empty(), "04c waits for a real crossing after retreat")
	await j.clear("04c")

func _bridge_winch_past_line() -> void:
	# Walk south from the court over the locked B4 reverse line, then pull.
	await j.at("bridge_winch")
	await j.at("bridge_winch", Vector3(-0.5, 0, 2.0))
	_check(j.route.run.active_group.is_empty(), "B4 stays locked before the bridge")
	_check(j.route.interact("bridge_winch"), "Bridge winch pulled from past the line")
	await _frames(3)
	_check(j.route.run.active_group == "B4" and j.route.field.is_reverse(),
		"B4 starts in reverse on unlock, active=" + j.route.run.active_group)
