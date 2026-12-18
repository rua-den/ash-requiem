extends SceneTree

# Headless P4-F06 reliability run: ground opener -> launcher -> air continuation -> slam, 20 consecutive times
# with one player and a fresh grunt each time. Fixed 60 FPS runner only (no render-rate matrix).
#   godot --headless --path . --script res://tests/playtest/aerial_route_20_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const KEY_J := 74
const KEY_O := 79
const KEY_I := 73
const ROUTES := 20

var _fail := 0
var _player: Node3D

func _check(ok: bool, msg: String) -> void:
	if not ok:
		print("FAIL " + msg)
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	root.add_child(body)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _wait_until(cond: Callable, max_frames: int) -> int:
	for i in max_frames:
		if cond.call():
			return i
		await physics_frame
	return -1

func _run() -> void:
	_floor()
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_player)
	await _step(8)
	var successes := 0
	for n in ROUTES:
		var ok := await _route(n)
		if ok:
			successes += 1
		else:
			break
	print("aerial route reliability: %d/%d consecutive successes, %d failure(s)" % [successes, ROUTES, _fail])
	_check(successes == ROUTES, "all %d consecutive routes succeed" % ROUTES)
	quit(1 if _fail > 0 else 0)

func _route(n: int) -> bool:
	var tag := "route %d" % (n + 1)
	var at: Vector3 = _player.motor.global_position
	var grunt := GRUNT.instantiate() as AshGrunt
	root.add_child(grunt)
	grunt.global_position = at + Vector3(0, 0, -1.3)
	grunt.setup(null, null, 900 + n, 30.0)
	var rec := grunt.get_node("HitReceiver") as HitReceiver
	rec.max_health = 100000.0
	rec.reset_health()
	await _step(4)
	var before_fail := _fail
	_key(KEY_O, true)
	var lifted := await _wait_until(func() -> bool: return grunt.is_airborne(), 40)
	_check(lifted >= 0, "%s: launcher lifts the grunt" % tag)
	var jumped := await _wait_until(func() -> bool: return _player.motor.global_position.y > 1.3, 30)
	_check(jumped >= 0, "%s: player follows into the air" % tag)
	_key(KEY_O, false)
	var hp: float = rec.health
	_tap(KEY_J)
	await _step(10)
	_tap(KEY_J)
	await _step(12)
	_check(rec.health < hp, "%s: air chain damages the grunt" % tag)
	_check(grunt.is_airborne(), "%s: grunt still suspended after the air chain" % tag)
	_tap(KEY_I)
	var started := await _wait_until(func() -> bool: return _player.get_state_label() == "slam", 24)
	_check(started >= 0, "%s: slam starts" % tag)
	var landed := await _wait_until(func() -> bool: return _player.motor.is_on_floor(), 90)
	_check(landed >= 0, "%s: slam lands" % tag)
	await _step(45)
	_check(_player.action_runner.current_action == null and not _player._aerial.slam_active and not _player._aerial.airborne, "%s: clean ground state after recovery" % tag)
	grunt.queue_free()
	await _step(2)
	# let relaunch immunity and the previous victim's get-up pass for the next fresh grunt
	return _fail == before_fail
