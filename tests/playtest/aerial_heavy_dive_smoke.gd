extends SceneTree

# Headless smoke for the aerial Heavy dive: swords cleave straight down, gauntlets kick down a 45 degree line.
#   godot --headless --path . --script res://tests/playtest/aerial_heavy_dive_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const KEY_K := 75
const START_Y := 4.9

var _fail := 0
var _player: Node3D

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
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

func _tap(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code as Key
		event.keycode = code as Key
		event.pressed = pressed
		_player.collector.accept_input_event(event)

func _enemy(pos: Vector3, id: int) -> Node3D:
	var enemy := GRUNT.instantiate() as Node3D
	root.add_child(enemy)
	enemy.global_position = pos
	enemy.setup(null, null, id, 30.0)
	var receiver := enemy.get_node("HitReceiver") as HitReceiver
	receiver.max_health = 100000.0
	receiver.reset_health()
	return enemy

func _run() -> void:
	_floor()
	await _dive_case(&"katana", 90.0)
	await _dive_case(&"gauntlets", 45.0)
	print("aerial_heavy_dive_smoke done, failures=%d" % _fail)
	quit(1 if _fail > 0 else 0)

func _dive_case(weapon_id: StringName, pitch: float) -> void:
	var tag := String(weapon_id)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_player)
	await _step(4)
	var loadout := WeaponLoadout.new()
	loadout.slots = [WeaponRegistry.get_def(weapon_id)]
	_player.set_loadout(loadout)
	await _step(4)
	var aerial: AshPlayerAerial = _player._aerial
	_check(_player.action_runner.has_action(&"air_finisher"), "%s has the air Heavy action" % tag)
	_check(_player.action_runner.validation_errors.is_empty(), "%s action set validates: %s" % [tag, str(_player.action_runner.validation_errors)])
	# Place the player high in the air facing -Z, with a victim exactly where the dive lands.
	var height := START_Y - AshPlayerAerial.STAND_HEIGHT
	var landing_z := -height / tan(deg_to_rad(pitch)) if pitch < 89.5 else -0.2
	var victim := _enemy(Vector3(0, 0, landing_z), 501)
	var receiver := victim.get_node("HitReceiver") as HitReceiver
	_player.motor.global_position = Vector3(0, START_Y, 0)
	_player.motor.velocity = Vector3.ZERO
	await _step(3)
	_check(aerial.airborne, "%s: player is airborne before the Heavy" % tag)
	var hp := receiver.health
	var start: Vector3 = _player.motor.global_position
	_tap(KEY_K)
	var started := false
	var min_ratio := INF
	var max_ratio := 0.0
	for i in 90:
		await physics_frame
		started = started or aerial.slam_active
		if aerial.slam_active and aerial.dive_pitch_degrees > 0.0:
			var v: Vector3 = _player.motor.velocity
			var planar := Vector2(v.x, v.z).length()
			if v.y < -1.0:
				var ratio := planar / absf(v.y)
				min_ratio = minf(min_ratio, ratio)
				max_ratio = maxf(max_ratio, ratio)
		if _player.motor.is_on_floor():
			break
	_check(started and aerial.dives == 1, "%s: Heavy in the air starts a committed dive" % tag)
	_check(is_equal_approx(aerial.dive_pitch_degrees, pitch), "%s: dive pitch is %.0f degrees (got %.1f)" % [tag, pitch, aerial.dive_pitch_degrees])
	if pitch < 89.5:
		_check(min_ratio > 0.97 and max_ratio < 1.03, "%s: dive line is 45 degrees (horizontal/vertical speed %.2f..%.2f)" % [tag, min_ratio, max_ratio])
	else:
		_check(max_ratio < 0.02, "%s: dive is straight down (horizontal/vertical speed max %.3f)" % [tag, max_ratio])
	_check(_player.motor.is_on_floor(), "%s: dive ends on the floor" % tag)
	var land: Vector3 = _player.motor.global_position
	var moved := Vector3(land.x - start.x, 0.0, land.z - start.z)
	var expected := Vector3(0.0, 0.0, landing_z if pitch < 89.5 else 0.0)
	_check(moved.distance_to(expected) < 0.6, "%s: lands %.2fm from the planned spot (moved %s, expected %s)" % [tag, moved.distance_to(expected), str(moved), str(expected)])
	if pitch < 89.5:
		_check(moved.z < -height * 0.5 and absf(moved.x) < 0.1, "%s: kick drives forward (facing -Z) into the ground" % tag)
	await _step(2)
	_check(receiver.health < hp, "%s: the dive or its impact hits the enemy at the landing spot (hp %.0f -> %.0f)" % [tag, hp, receiver.health])
	var snap: Dictionary = _player.action_runner.snapshot()
	_check(String(snap.get("phase", "")) == "recovery" or _player.action_runner.current_action == null, "%s: landing recovery follows the impact (%s)" % [tag, str(snap.get("phase", ""))])
	await _step(60)
	_check(_player.action_runner.current_action == null and not aerial.slam_active and not aerial.airborne, "%s: state returns to ground after recovery" % tag)
	victim.queue_free()
	_player.queue_free()
	await _step(2)
