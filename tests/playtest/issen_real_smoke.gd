extends SceneTree

# Real arena: True Issen against a real grunt, and the elite wave.
#   godot --headless --path . --script res://tests/playtest/issen_real_smoke.gd

var _failures: Array[String] = []
var _checks := 0
var _arena: Node
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _press(action: StringName) -> void:
	var key := KEY_F
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = pressed
		_player.collector.accept_input_event(ev)

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true  # the premise card gates the encounter
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	for i in 60:
		await physics_frame
	_player = _arena.get("player")
	var grunt: Node3D = (_arena.get("grunts") as Array)[0]
	var hp_before: float = grunt.get_node("HitReceiver").health
	var issen_log: Array = []
	_player.issen_performed.connect(func(k, _t): issen_log.append(k))
	var pressed := false
	for i in 900:
		await physics_frame
		if not is_instance_valid(grunt):
			break
		var threat: Dictionary = grunt.get_threat()
		if not pressed and bool(threat.get("in_cue", false)):
			_press(&"dodge")
			pressed = true
		if pressed and not issen_log.is_empty():
			for j in 30:
				await physics_frame
			break
	_check(pressed, "grunt reached its cue window")
	_check(issen_log == ["true"], "dodge in cue performed True Issen on a real grunt")
	_check(not is_instance_valid(grunt) or grunt.is_dead() or grunt.get_node("HitReceiver").health < hp_before, "issen damaged/killed the grunt")
	# Stock Wave 1: no preceding attacks. The synchronous death must not enable its own full Issen bonus.
	var meter: StyleMeter = _arena.get("style_meter")
	var kills := 0
	var passive_strikes := 0
	for row: Dictionary in meter.breakdown():
		if row["event"] == &"kill":
			kills += 1
		elif row["event"] == &"issen_true" and is_equal_approx(row["issen"], meter.config.issen_passive_scale):
			passive_strikes += 1
	_check(kills == 1 and passive_strikes == 1, "a real passive lethal Issen scores one kill and one discounted counter")
	# The ronin passive "Stilled Breath" holds Issen slow-mo for 0.75 s real time.
	var t0 := Time.get_ticks_msec()
	while not is_equal_approx(Engine.time_scale, 1.0) and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "slow-mo restored (%.2f)" % Engine.time_scale)

	# Elite wave: clear and force wave 3.
	for g in (_arena.get("grunts") as Array).duplicate():
		if is_instance_valid(g):
			g.queue_free()
	(_arena.get("grunts") as Array).clear()
	_arena.set("wave", 2)
	_arena.call("_start_next_wave")
	await physics_frame
	var elites := 0
	for g in _arena.get("grunts"):
		if g is AshElite:
			elites += 1
	_check(elites == 1, "wave 3 spawns one elite (got %d of %d enemies)" % [elites, (_arena.get("grunts") as Array).size()])

	print("ISSEN_REAL_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
