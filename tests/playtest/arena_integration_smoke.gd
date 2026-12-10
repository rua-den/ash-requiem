extends SceneTree

# End-to-end smoke: real arena + real player + real grunts.
#   godot --headless --path . --script res://tests/playtest/arena_integration_smoke.gd

const KEY_J := 74

var _failures: Array[String] = []
var _checks := 0
var _arena: Node
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _live_grunts() -> Array:
	var out: Array = []
	for g in _arena.get("grunts"):
		if is_instance_valid(g) and not g.is_dead():
			out.append(g)
	return out

func _attack() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_J as Key
		event.keycode = KEY_J as Key
		event.pressed = pressed
		_player.collector.accept_input_event(event)

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true  # wave-count assertions below describe the endless mode
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(90)
	_check(bool(_arena.get("ready_ok")), "arena composed with player and director")
	_player = _arena.get("player")
	_check(_player != null and _player.motor.is_on_floor(), "player grounded in arena")
	_check(_live_grunts().size() == 1, "wave 1 spawned 1 grunt (got %d)" % _live_grunts().size())

	# Let the grunt walk in and attack an idle player.
	var hp0: float = _player.health
	var hurt := false
	for i in 600:
		await physics_frame
		if _player.health < hp0:
			hurt = true
			break
	_check(hurt, "grunt reaches and damages the player (hp %.0f)" % _player.health)

	# Face the grunt and swing until it dies.
	var killed := false
	for i in 900:
		var live := _live_grunts()
		if live.is_empty():
			killed = true
			break
		var target: Node3D = live[0]
		var to: Vector3 = target.global_position - _player.motor.global_position
		to.y = 0.0
		if to.length() > 0.05:
			_player.motor.facing = to.normalized()
		if i % 20 == 0:
			_attack()
		if _player.is_dead():
			_player.reset_player()
		await physics_frame
	_check(killed, "player melee kills the grunt via real hitbox")
	_check(int(_arena.get("kills")) >= 1, "kill counted (%d)" % int(_arena.get("kills")))

	# Wave 2 should follow after the delay.
	await _frames(240)
	_check(int(_arena.get("wave")) == 2 and _live_grunts().size() == 2, "wave 2 spawned 2 grunts (wave %d, live %d)" % [int(_arena.get("wave")), _live_grunts().size()])

	print("ARENA_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
