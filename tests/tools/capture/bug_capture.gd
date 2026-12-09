extends SceneTree

# Windowed capture for visual bug hunting. Usage:
#   godot --path . --script res://tests/tools/capture/bug_capture.gd -- <out_dir>

var _out := ""
var _arena: Node
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, name])
	print("saved ", name)

func _press(action: StringName, pressed: bool) -> void:
	var key := KEY_J
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	for i in 30:
		await physics_frame
	_player = _arena.get("player")
	# Replace wave 1 with an elite wave, player in a corner away from the arena centre.
	for g in (_arena.get("grunts") as Array).duplicate():
		g.queue_free()
	(_arena.get("grunts") as Array).clear()
	_arena.set("wave", 2)
	_arena.call("_start_next_wave")
	_player.motor.global_position = Vector3(6.0, 0.9, 6.0)
	var grunts: Array = _arena.get("grunts")
	for i in grunts.size():
		grunts[i].global_position = Vector3(6.0 - 1.6 - i * 0.8, 0.0, 6.0 - 0.4 * i)
	for i in 20:
		await physics_frame
	await _shot("bug_00_before")
	for n in 3:
		var target: Node3D = grunts[0] if is_instance_valid(grunts[0]) else null
		if target != null:
			var to: Vector3 = target.global_position - _player.motor.global_position
			to.y = 0.0
			_player.motor.facing = to.normalized()
		_press(&"attack", true)
		_press(&"attack", false)
		for i in 7:
			await physics_frame
		await _shot("bug_%02d_hit" % (n + 1))
		for i in 8:
			await physics_frame
	# Walk to check locomotion animation.
	_press(&"move_left", true)
	for i in 12:
		await physics_frame
	await _shot("bug_10_walk_a")
	for i in 9:
		await physics_frame
	await _shot("bug_11_walk_b")
	_press(&"move_left", false)
	quit()
