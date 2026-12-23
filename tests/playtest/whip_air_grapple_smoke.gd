extends SceneTree

# A real chain-whip grapple on a launched enemy pulls it, then it falls, lands and gets up normally.
#   godot --headless --path . --script res://tests/playtest/whip_air_grapple_smoke.gd

const KEY_K := 75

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
		if _player != null and is_instance_valid(_player):
			_player.set("_invuln_left", 100000)
		await physics_frame

func _tap(code: int) -> void:
	for pressed: bool in [true, false]:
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
	for path: String in ["res://game/enemy/grunt.tscn", "res://game/enemy/caster/caster.tscn", "res://game/enemy/assassin/assassin.tscn"]:
		for delay: int in [18, 22]:
			await _case(path, delay)
		await _direct(path)
	print("WHIP_AIR_GRAPPLE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

## Launches the enemy, presses the whip heavy `delay` ticks later and follows it to the end of its get-up.
func _case(path: String, delay: int) -> void:
	var tag := "%s +%d" % [path.get_file().get_basename(), delay]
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
	var enemy: Node3D = (load(path) as PackedScene).instantiate()
	root.add_child(enemy)
	enemy.global_position = Vector3(0, 0, -3.5)
	enemy.setup(_player, director, 700, 40.0)
	enemy.receiver.max_health = 1000.0
	enemy.receiver.reset_health()
	_player.set_target_candidates([enemy])
	await _frames(2)
	enemy.receiver.apply_damage({"damage": 1.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 8, 0)})
	await _frames(delay)
	_tap(KEY_K)
	var height_at_hit := -1.0
	var gap_after := INF
	var hits_at_grapple := 0
	for i in 40:
		await _frames(1)
		if not _logs.is_empty() and height_at_hit < 0.0:
			height_at_hit = enemy.air.height
			hits_at_grapple = enemy.air.air_hits
			await _frames(14)
			gap_after = Vector2(enemy.global_position.x - _player.motor.global_position.x, enemy.global_position.z - _player.motor.global_position.z).length()
			break
	var grappled := not _logs.is_empty() and String(_logs[0].response) == "yank" and height_at_hit > 0.3
	_check(grappled, "%s: the whip yanks a launched enemy (height %.2f)" % [tag, height_at_hit])
	_check(gap_after < 1.8, "%s: pulled in while still in play (gap %.2f m)" % [tag, gap_after])
	_check(hits_at_grapple >= 1, "%s: the grapple counts as a juggle hit (%d)" % [tag, hits_at_grapple])
	_check(enemy.has_meta(&"chain_pulled") and not director.has_token(enemy), "%s: marked chain_pulled, no attack turn held" % tag)
	await _frames(240)
	var label: String = enemy.get_state_label()
	_check(not enemy.air.airborne and is_zero_approx(enemy.air.height) and absf(enemy.global_position.y) < 0.01 and label != "airborne" and label != "getup",
		"%s: lands and gets up (%s airborne=%s y=%.2f)" % [tag, label, enemy.air.airborne, enemy.global_position.y])
	enemy.queue_free()
	director.queue_free()
	_player.queue_free()
	await process_frame

## The response itself must not take an airborne body out of the air states, whoever calls it.
func _direct(path: String) -> void:
	var tag := path.get_file().get_basename()
	var puller := Node3D.new()
	root.add_child(puller)
	var enemy: Node3D = (load(path) as PackedScene).instantiate()
	root.add_child(enemy)
	enemy.global_position = Vector3(4, 0, 0)
	enemy.setup(puller, null, 701, 40.0)
	await physics_frame
	enemy.receiver.apply_damage({"damage": 1.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 8, 0)})
	for i in 10:
		await physics_frame
	enemy.grapple_response(puller, {})
	var kept: bool = enemy.air.airborne and enemy.get_state_label() == "airborne"
	for i in 240:
		await physics_frame
	_check(kept and not enemy.air.airborne and is_zero_approx(enemy.air.height) and absf(enemy.global_position.y) < 0.01, "%s direct: stays airborne, then lands (%s y=%.2f)" % [tag, enemy.get_state_label(), enemy.global_position.y])
	enemy.queue_free()
	puller.queue_free()
