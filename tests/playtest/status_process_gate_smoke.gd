extends SceneTree
## EnemyStatus and AshStatusFx only run a per-frame _process while a status is active: idle enemies pay nothing,
## and burn, chill, shatter and expiry still advance timers and visuals exactly as before.
##   godot --headless --path . --script res://tests/playtest/status_process_gate_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_payload: Dictionary) -> String:
		return "miss"
	func is_dead() -> bool:
		return false

var _failures: Array[String] = []
var _root3: Node3D
var _player: FakePlayer

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _spawn(pos: Vector3, id: int) -> AshGrunt:
	var g: AshGrunt = GRUNT.instantiate()
	_root3.add_child(g)
	g.global_position = pos
	g.setup(_player, null, id, 40.0)
	g.receiver.max_health = 200.0
	g.receiver.reset_health()
	return g

func _hit(g: AshGrunt, style: String) -> void:
	g.receiver.apply_damage({"damage": 1.0, "style_event": style, "hitstun_seconds": 0.0, "knockback_speed_mps": 0.0})
	await _step(2)

func _active(g: AshGrunt) -> bool:
	return g.status.is_processing() and g.status.fx.is_processing()

func _idle(g: AshGrunt) -> bool:
	return not g.status.is_processing() and not g.status.fx.is_processing()

func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_player = FakePlayer.new()
	_root3.add_child(_player)
	await _step(2)

	var g := _spawn(Vector3(0, 0, -20), 301)
	await _step(3)
	_check(_idle(g), "idle enemy: status and fx have no per-frame process")

	# burn: on while burning, visuals and clock advance, off after expiry
	await _hit(g, "twin_blades_light_1_hit")
	_check(g.status.is_burning() and _active(g) and g.status.fx.is_burning(), "burn turns the process on")
	var t0: float = g.status._time
	await _step(30)
	_check(g.status._time > t0 + 0.2, "status clock advances while burning")
	_check(g.status.fx._flames[0].visible and g.status.fx._flames[3].scale != Vector3.ONE, "flames animate while burning")
	await _step(200)
	_check(not g.status.is_burning() and not g.status.fx.is_burning() and _idle(g), "burn expiry turns the process off")
	_check(not g.status.fx._flames[0].visible, "flames hidden after expiry")

	# chill: on, shell animates, expires back to idle
	g.status.apply_chill(0.4, 1.0)
	_check(g.status.is_chilled() and g.status.is_processing(), "chill turns the status process on")
	await _step(10)
	_check(g.status.fx.is_chilled() and g.status.fx.is_processing() and g.status.fx._shell.visible, "chill fx process runs with the shell shown")
	_check(is_equal_approx(g.status.fx._shell.position.y, 0.9), "shell positioned by the process")
	await _step(80)
	_check(not g.status.is_chilled() and _idle(g), "chill expiry turns the process off")

	# both: the shorter one expiring must not stop the other
	g.status.apply_burn(5.0, 3.0)
	g.status.apply_chill(0.4, 1.0)
	await _step(80)
	_check(not g.status.is_chilled() and g.status.is_burning() and g.status.is_processing() and g.status.fx.is_processing(), "burn keeps the process on after chill expires")
	await _step(180)
	_check(_idle(g), "idle again once both expired")

	# shatter: fire then ice consumes both and idles at once
	await _hit(g, "twin_blades_light_1_hit")
	_check(_active(g), "fire hit active before shatter")
	await _hit(g, "twin_blades_light_2_hit")
	_check(g.status.shatter_count == 1 and not g.status.is_burning() and not g.status.is_chilled(), "shatter consumes both")
	await _step(2)
	_check(_idle(g), "shatter leaves the process off")

	# reset (recycled enemy) clears and idles
	g.status.apply_burn(5.0, 3.0)
	_check(g.status.is_processing(), "burn re-enables process")
	g.status.reset()
	_check(_idle(g), "reset idles the process")
	_root3.queue_free()
	await process_frame
	print("STATUS_PROCESS_GATE_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
