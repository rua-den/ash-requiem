extends SmokeBase
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
## Continuous production motor traversal in the actual arena. Bypass attack
## timing only: kill each registered actor through its receiver. No warps.
## Run both variants with --fixed-fps 60 --script tests/tools/veyr_walk.gd -- A (or B)
var arena: Node
var route
var motor: AshPlayerMotor
var tick := 1000
var travel_frames := 0
var combat_frames := 0
var peak_frame_us := 0
var _off_screen := 0
var _last_frame: int

func _run() -> void:
	var branch := "B" if "B" in OS.get_cmdline_user_args() else "A"
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 27
	VeyrChapter.save_path = ""
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	arena = current_scene
	route = arena._campaign_route
	arena.player.set_physics_process(false)
	motor = arena.player.motor
	_last_frame = Time.get_ticks_usec()
	for segment in ["approach", branch, "shortcut"]:
		for point: Vector3 in route.layout.path(segment):
			if segment == branch:
				if point == route.layout.point("B4"):
					if not await _lever("bridge_winch_forward"):
						return
					if not await _walk(route.layout.point("B3")):
						return
				if point == route.layout.point("04c"):
					if not await _lever("court_winch"):
						return
			if segment == "shortcut" and point == route.layout.point("shortcut_gate_court"):
				if not await _lever("shortcut_winch"):
					return
				if not await _walk(Vector3(0, 5, -104)):
					return
			if not await _walk(point):
				return
		print("WALK ", segment, " pos=", motor.global_position, " completed=", route.run.cleared_groups.keys())
	_check(route.run.court_shortcut_open and route.run.cleared_groups.has("04c"), "Court unlocks shortcut")
	_check(arena.kills == 21 and arena.player_falls == 0, "No respawn or recovery on the return")
	_check(_off_screen == 0, "Camera keeps Kane in frame")
	print("WALK_METRICS branch=", branch, " travel_s=", travel_frames / 60.0, " fixture_combat_s=", combat_frames / 60.0,
		" max_headless_frame_ms=", peak_frame_us / 1000.0, " offscreen_frames=", _off_screen)
	await Journey.cleanup(self)
	_finish("VEYR_WALK")

func _lever(id: String) -> bool:
	if not await _walk(route.layout.point(id)):
		return false
	if not route.interact(id):
		_check(false, "Cannot operate " + id + " from " + str(motor.global_position))
		_finish("VEYR_WALK")
		return false
	return true

func _walk(target: Vector3) -> bool:
	for frame in 1450:
		await physics_frame
		var now := Time.get_ticks_usec()
		peak_frame_us = maxi(peak_frame_us, now - _last_frame)
		_last_frame = now
		var direction := Vector2(target.x - motor.position.x, target.z - motor.position.z)
		if not route.run.active_group.is_empty():
			combat_frames += 1
			direction = Vector2.ZERO
			for enemy in arena.grunts.duplicate():
				var receiver := enemy.get_node("HitReceiver") as HitReceiver
				if receiver.health > 0:
					receiver.apply_damage({"damage": 9999.0, "style_event": "issen_true"})
		elif direction.length() < 0.24 and motor.is_on_floor() and absf(target.y + 0.9 - motor.position.y) < 0.38:
			return true
		else:
			travel_frames += 1
		tick += 1
		motor.step_motor(1.0 / 60, tick, (direction * 3.0).limit_length(), Vector3.RIGHT, Vector3.BACK)
		if not arena.camera_rig.is_in_logical_viewport(motor.global_position):
			_off_screen += 1
	_check(false, "Blocked at %s heading to %s, active %s, cleared %s" % [
		motor.position, target, route.run.active_group, route.run.cleared_groups.keys()])
	_finish("VEYR_WALK")
	return false
