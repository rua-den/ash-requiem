extends SceneTree

# The chain-whip grapple's step-in never carries the wielder inside the whip's blind inner reach (its arc start), and
# still extends the far reach: 6.5 m connects only thanks to the step. Holding the stick toward the target does not
# carry the wielder in either, so a really approaching grunt that starts outside the arc's contact edge (about 0.8 m
# with its hurtbox) is hit.
#   godot --headless --path . --script res://tests/playtest/whip_grapple_step_smoke.gd

const KEY_K := 75
const KEY_S := 83
const KEY_W := 87

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _logs: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _run() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	# [starting gap, step the player should take]; 0.87 m is the unclamped heavy step.
	await _case(1.25, 0.0)
	await _case(2.5, 0.7)
	await _case(6.5, 0.87)
	# A walking grunt, stick held toward it: [starting gap].
	for gap: float in [0.9, 1.0, 1.2, 1.8, 2.6]:
		await _approach_case(gap)
	# The stick still backs away during the startup.
	await _retreat_case(1.5)
	print("WHIP_GRAPPLE_STEP_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _case(gap: float, step: float) -> void:
	var enemy := await _spawn(gap)
	var from: Vector3 = _player.motor.global_position
	_tap(KEY_K)
	await _frames(30)
	var moved := Vector2(_player.motor.global_position.x - from.x, _player.motor.global_position.z - from.z).length()
	_check(not _logs.is_empty(), "%.2f m: the grapple hits" % gap)
	_check(absf(moved - step) < 0.05, "%.2f m: steps %.2f m (moved %.2f m)" % [gap, step, moved])
	await _despawn(enemy)

func _approach_case(gap: float) -> void:
	var enemy := await _spawn(gap)
	enemy.set_physics_process(true)
	_key(KEY_W, true)
	_tap(KEY_K)
	await _frames(30)
	_key(KEY_W, false)
	_check(not _logs.is_empty(), "%.2f m walking grunt, stick forward: the grapple hits" % gap)
	await _despawn(enemy)

func _retreat_case(gap: float) -> void:
	var enemy := await _spawn(gap)
	var from: Vector3 = _player.motor.global_position
	_key(KEY_S, true)
	_tap(KEY_K)
	await _frames(10)
	var back: float = _player.motor.global_position.z - from.z
	_key(KEY_S, false)
	_check(back > 0.1, "%.2f m: stick back still retreats (moved %.2f m)" % [gap, back])
	await _despawn(enemy)

func _spawn(gap: float) -> Node3D:
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout([&"chain_whip"]))
	_logs.clear()
	_player.weapon_log.connect(func(kind: String, data: Dictionary) -> void:
		if kind == "grapple":
			_logs.append(data))
	await _frames(8)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	var director := AshGruntDirector.new()
	root.add_child(director)
	var enemy: Node3D = (load("res://game/enemy/grunt.tscn") as PackedScene).instantiate()
	root.add_child(enemy)
	enemy.global_position = Vector3(0, 0, -gap)
	enemy.setup(_player, director, 700, 40.0)
	enemy.set_physics_process(false)  # holds the gap: only the player's own movement can change it
	_player.set_target_candidates([enemy])
	await _frames(2)
	enemy.set_meta(&"director", director)
	return enemy

func _despawn(enemy: Node3D) -> void:
	(enemy.get_meta(&"director") as Node).queue_free()
	enemy.queue_free()
	_player.queue_free()
	await process_frame
