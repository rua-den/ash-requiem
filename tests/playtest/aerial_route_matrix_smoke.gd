extends "res://tests/playtest/support/issen_arena_harness.gd"

## P4-F03/F06: the aerial route with every weapon, three slam timings each, at 30, 60 and 144 rendered frames per
## second. The runner gives this process 60; it starts one child per other rate, one at a time, and compares the
## physics-tick milestones. Also the slam edge cases: interrupted, target dead or gone, from a plain jump.
## Headless fixed stepping: simulation evidence, not a native-window FPS or play-feel verdict.

const SELF_SCRIPT := "res://tests/playtest/aerial_route_matrix_smoke.gd"
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const AIR_LIGHTS: Array[int] = [0, 2, 3]
const OTHER_RATES: Array[int] = [30, 144]
const HEALTH := 100000.0

var _motor: AshPlayerMotor
var _aerial: AshPlayerAerial


func _run() -> void:
	IsolatedUserConfig.begin("aerial_route_matrix")
	var child := OS.get_cmdline_user_args().has("child")
	var traces := {}
	for weapon in WEAPONS:
		await _open(weapon)
		# The other-rate children fly the longest route only, which keeps the file near a minute under load.
		for lights: int in ([3] if child else AIR_LIGHTS):
			traces["%s/%d" % [weapon, lights]] = await _route(weapon, lights)
		if not child:
			await _edge_cases(weapon)
		await _close_arena()
	# Physics ticks per rendered frame proves which rate this process really ran at.
	var ticks_per_frame := float(Engine.get_physics_frames()) / float(Engine.get_process_frames())
	if child:
		print("RATE ", ticks_per_frame)
		print("TRACE ", JSON.stringify(traces))
	else:
		for key: String in traces:
			print("route %-14s %s" % [key, str(traces[key])])
		for rate in OTHER_RATES:
			_compare(rate, JSON.parse_string(JSON.stringify(traces)) as Dictionary)
	IsolatedUserConfig.end()
	_finish("AERIAL_ROUTE_MATRIX")


func _compare(rate: int, base: Dictionary) -> void:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", str(rate), "--path",
		ProjectSettings.globalize_path("res://"), "--script", SELF_SCRIPT, "--", "child"], output, true)
	var other := {}
	var ticks_per_frame := 0.0
	for line: String in String(output[0] if not output.is_empty() else "").split("\n"):
		if line.begins_with("TRACE "):
			other = JSON.parse_string(line.substr(6)) as Dictionary
		elif line.begins_with("RATE "):
			ticks_per_frame = float(line.substr(5))
		elif line.begins_with("FAIL "):
			print("  [%d fps] %s" % [rate, line])
	print("%d fps: %.3f physics ticks per rendered frame" % [rate, ticks_per_frame])
	_check(absf(ticks_per_frame - 60.0 / float(rate)) < 0.05, "%d fps: the child rendered at that rate" % rate)
	_check(code == 0, "%d fps: every route assertion holds (exit %d)" % [rate, code])
	var differing: Array[String] = []
	for key: String in base:
		if key.ends_with("/3") and other.get(key) != base[key]:
			differing.append("%s 60=%s %d=%s" % [key, str(base[key]), rate, str(other.get(key))])
	_check(not other.is_empty() and differing.is_empty(), "%d fps: physics milestones and damage match 60 fps %s" % [rate, str(differing)])


func _open(weapon: StringName) -> void:
	await _open_arena(weapon, 16904)
	_motor = _player.motor
	_aerial = _player._aerial
	await _frames(12)


func _wait(condition: Callable, max_ticks: int) -> int:
	for tick in max_ticks:
		if condition.call():
			return tick
		await physics_frame
	return -1


## A fresh grunt that cannot die or strike back, in front of the player, both back at the same spot.
func _target() -> AshGrunt:
	_place_player(Vector3.ZERO)
	var grunt := _arena.call("spawn_enemy", &"grunt", Vector3(0.0, 0.0, -1.3)) as AshGrunt
	grunt.practice_dummy = true
	var receiver := grunt.get_node("HitReceiver") as HitReceiver
	receiver.max_health = HEALTH
	receiver.reset_health()
	await _frames(5)
	return grunt


func _settled(grunt: Variant) -> bool:
	return _motor.is_on_floor() and _player.action_runner.current_action == null and not _aerial.airborne \
		and not _aerial.slam_active and (not is_instance_valid(grunt) or not grunt.is_airborne())


func _discard(grunt: Node) -> void:
	_arena.call("despawn_enemy", grunt)
	await _frames(20)


func _launch_and_follow(grunt: AshGrunt, tag: String) -> int:
	_tap(KEY_O)
	await _frames(2)
	_tap(KEY_SPACE)
	var lifted := await _wait(func() -> bool: return grunt.is_airborne(), 60)
	var followed := await _wait(func() -> bool: return _aerial.airborne, 60)
	_check(lifted >= 0 and followed >= 0, "%s: launcher lifts and Space follows" % tag)
	return lifted + followed


func _route(weapon: StringName, lights: int) -> Dictionary:
	var tag := "%s, %d air lights" % [weapon, lights]
	var grunt := await _target()
	var receiver := grunt.get_node("HitReceiver") as HitReceiver
	var trace := {}
	var slams := _aerial.slams
	_tap(KEY_J)
	trace["ground_hit"] = await _wait(func() -> bool: return receiver.health < HEALTH, 60)
	_check(trace["ground_hit"] >= 0, tag + ": grounded Light connects")
	await _wait(func() -> bool: return _player.action_runner.current_action == null, 120)
	trace["launch_follow"] = await _launch_and_follow(grunt, tag)
	var before := receiver.health
	for n in lights:
		_tap(KEY_J)
		await _frames(12)
	trace["air_damage"] = snappedf(before - receiver.health, 0.001)
	_check(lights == 0 or before > receiver.health, tag + ": air Lights damage the target")
	_tap(KEY_I)
	trace["slam_start"] = await _wait(func() -> bool: return _aerial.slam_active, 40)
	trace["land"] = await _wait(func() -> bool: return _aerial.slams > slams, 90)
	_check(trace["slam_start"] >= 0 and trace["land"] >= 0 and _aerial.slams == slams + 1, tag + ": Slam starts from the air and lands once")
	trace["slam_hits"] = _aerial.last_slam_events.size()
	_check(trace["slam_hits"] == 1, "%s: shockwave hits the target once (%d)" % [tag, trace["slam_hits"]])
	trace["recover"] = await _wait(_settled.bind(grunt), 240)
	_check(trace["recover"] >= 0, tag + ": both bodies back on the ground, neutral")
	trace["damage"] = snappedf(HEALTH - receiver.health, 0.001)
	await _discard(grunt)
	return trace


func _slam_from_follow(tag: String) -> AshGrunt:
	var grunt := await _target()
	await _launch_and_follow(grunt, tag)
	await _frames(6)
	_tap(KEY_I)
	_check(await _wait(func() -> bool: return _aerial.slam_active, 40) >= 0, tag + ": Slam starts")
	return grunt


func _edge_cases(weapon: StringName) -> void:
	# Interrupted: a hit during the dive drops the Slam and no shockwave fires later.
	var tag := "%s interrupted Slam" % weapon
	var grunt := await _slam_from_follow(tag)
	var slams := _aerial.slams
	var health: float = _player.health
	var result: String = _player.receive_enemy_attack({"damage": 5.0, "position": grunt.global_position, "stable_id": grunt.stable_id, "attack": "probe"})
	await _frames(2)
	_check(result == "hit" and _player.health < health and not _aerial.slam_active, "%s: the hit lands and cancels the dive (%s)" % [tag, result])
	_check(await _wait(_settled.bind(grunt), 240) >= 0 and _aerial.slams == slams, tag + ": falls, recovers, no late shockwave")
	_player.health = _player.max_health
	await _discard(grunt)

	# The target dies, or leaves, while the dive is under way.
	for case: String in ["dead", "gone"]:
		tag = "%s Slam, target %s" % [weapon, case]
		grunt = await _slam_from_follow(tag)
		slams = _aerial.slams
		if case == "dead":
			(grunt.get_node("HitReceiver") as HitReceiver).apply_damage({"damage": HEALTH * 2.0, "style_event": "probe"})
		else:
			_arena.call("despawn_enemy", grunt)
		_check(await _wait(func() -> bool: return _aerial.slams > slams, 120) >= 0, tag + ": the Slam still lands")
		_check(_aerial.last_slam_events.is_empty(), "%s: nothing is hit (%d)" % [tag, _aerial.last_slam_events.size()])
		_check(await _wait(_settled.bind(null), 240) >= 0, tag + ": clean ground state")
		if case == "dead":
			await _discard(grunt)
		else:
			await _frames(20)

	# A plain jump with nothing around: the Slam is still a clean ground-pound.
	tag = "%s jump Slam, no target" % weapon
	var before_slams := _aerial.slams
	_place_player(Vector3.ZERO)
	_tap(KEY_SPACE)
	await _frames(12)
	_tap(KEY_I)
	_check(await _wait(func() -> bool: return _aerial.slams > before_slams, 120) >= 0 and _aerial.last_slam_events.is_empty()
		and await _wait(_settled.bind(null), 240) >= 0, tag + ": lands and recovers")
