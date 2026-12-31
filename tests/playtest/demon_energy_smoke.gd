extends "res://tests/playtest/support/issen_arena_harness.gd"
## Demon Energy, the Ultimate and the evading dodge's refund, in the real Combat Lab arena.
##   godot --headless --path . --script res://tests/playtest/demon_energy_smoke.gd

const PlayerUltimate := preload("res://game/player/player_ultimate.gd")

var _denied := 0
var _starts := 0


func _run() -> void:
	IsolatedUserConfig.begin("demon_energy")
	_check_meter()
	await _open_arena(&"katana", 41)
	_player.ultimate_denied.connect(func() -> void: _denied += 1)
	_player.ultimate_started.connect(func() -> void: _starts += 1)
	_place_player(Vector3.ZERO)
	await _frames(10)
	await _check_arena_fill()
	await _check_ultimate()
	await _check_refused_and_projection()
	await _check_new_loadout()
	await _check_dodge_refund()
	await _close_arena()
	IsolatedUserConfig.end()
	_finish("DEMON_ENERGY_SMOKE")


## Feeds `count` hits 20 ticks apart, cycling `moves`, into a fresh Style meter and Demon Energy meter.
func _play(moves: Array, count: int) -> AshDemonEnergy:
	var style := StyleMeter.new()
	var energy := AshDemonEnergy.new()
	for i in count:
		style.advance(20)
		var move: StringName = moves[i % moves.size()]
		energy.on_style_row(style.record(&"hit", move, StringName("enemy%d" % (i % 4)), i + 1))
	return energy


func _check_meter() -> void:
	var tuning := AshDemonTuning.shared()
	_check(tuning != null and tuning.max_energy == 100.0, "tuning loads")
	var one := _play([&"light_neutral"], 60)
	var early := _play([&"light_neutral"], 6).value
	_check(one.value > 0.0 and one.value == early and one.value < 10.0, "one repeated move stops paying (%.1f after 6, %.1f after 60)" % [early, one.value])
	var varied := _play([&"light_neutral", &"light_2", &"heavy_neutral", &"launcher_hit", &"air_light", &"dash_attack", &"slam_hit"], 60)
	_check(varied.is_full(), "varied offense fills the meter (%.1f)" % varied.value)
	var chain := _play([&"light_neutral", &"light_2", &"light_3"], 40)
	_check(chain.value < varied.value * 0.6, "a repeated three-hit chain fills far slower (%.1f)" % chain.value)
	var style := StyleMeter.new()
	var quiet := AshDemonEnergy.new()
	for event: StringName in [&"dodge", &"perfect_guard", &"damage_taken", &"kill"]:
		style.advance(20)
		quiet.on_style_row(style.record(event))
	style.advance(600)
	quiet.on_style_row(style.record(&"issen_true"))
	_check(quiet.value == 0.0, "dodges, guards and a waited-for Issen pay nothing (%.1f)" % quiet.value)
	style.record(&"hit", &"light_neutral", &"a", 1)
	quiet.on_style_row(style.record(&"issen_true"))
	_check(quiet.value > 10.0, "an Issen inside a fight pays (%.1f)" % quiet.value)
	var before := quiet.value
	quiet.on_style_row(style.record(&"hit", PlayerUltimate.STYLE_EVENT, &"a", 2))
	_check(quiet.value == before, "the Ultimate's own hits pay nothing")
	quiet.on_souls(2)
	_check(is_equal_approx(quiet.value, before + 2.0 * tuning.energy_per_soul), "absorbed souls pay")
	_check(not quiet.spend() and quiet.value > 0.0, "a part-filled meter cannot be spent")
	quiet.add(1000.0)
	_check(quiet.value == tuning.max_energy and quiet.spend() and quiet.value == 0.0, "the meter caps and spends whole")


func _spawn(kind: StringName, offset: Vector3) -> Node3D:
	var origin: Vector3 = _player.motor.global_position
	var enemy := _arena.call("spawn_enemy", kind, Vector3(origin.x + offset.x, 0.0, origin.z + offset.z)) as Node3D
	enemy.set_physics_process(false)
	return enemy


func _health(enemy: Node) -> float:
	return (enemy.get_node("HitReceiver") as HitReceiver).health


func _clear(enemies: Array) -> void:
	for enemy: Node in enemies:
		_arena.call("despawn_enemy", enemy)
	await _frames(3)


func _check_arena_fill() -> void:
	var energy: AshDemonEnergy = _player.demon_energy
	_player.reset_player()
	await _frames(60)
	_check(energy.value == 0.0, "waiting fills nothing")
	var grunt := _spawn(&"grunt", Vector3(0, 0, -1.8))
	grunt.set_physics_process(true) # its reaction is what reaches the Style wiring
	_player.motor.facing = Vector3.FORWARD
	await _frames(5)
	_tap(KEY_J)
	await _frames(30)
	_check(_health(grunt) < 60.0 and energy.value > 0.0, "a real hit fills the meter (%.1f)" % energy.value)
	var before := energy.value
	var souls: AshSoulDirector = _arena.get("souls")
	souls.absorbed.emit(3, 0.0)
	_check(is_equal_approx(energy.value, before + 3.0 * energy.tuning.energy_per_soul), "absorbed souls reach the meter")
	souls.offered.emit(3, 3)
	_check(is_equal_approx(energy.value, before + 3.0 * energy.tuning.energy_per_soul), "offered souls pay nothing")
	await _clear([grunt])


func _press_ultimate() -> void:
	_key(KEY_V, true)
	_key(KEY_V, false)


func _check_ultimate() -> void:
	var energy: AshDemonEnergy = _player.demon_energy
	_player.reset_player()
	_check(energy.value == 0.0, "reset empties the meter")
	_place_player(Vector3.ZERO)
	await _frames(10)
	_denied = 0
	_press_ultimate()
	await _frames(3)
	_check(_denied == 1 and _starts == 0 and _player.get_state_label() == "idle", "an empty meter refuses the press")

	var near := _spawn(&"elite", Vector3(0, 0, -2.0))
	var behind := _spawn(&"grunt", Vector3(0, 0, 3.0))
	var side := _spawn(&"elite", Vector3(3.2, 0, 0))
	var far := _spawn(&"grunt", Vector3(-7.0, 0, 0))
	await _frames(8)
	var hits := {}
	for enemy: Node in [near, behind, side, far]:
		var receiver := enemy.get_node("HitReceiver") as HitReceiver
		hits[enemy] = receiver.hit_count
	var instance: int = _player.action_runner.instance_id
	energy.add(1000.0)
	_press_ultimate()
	await _frames(3)
	_check(_starts == 1 and _player.get_state_label() == "attack:ultimate_heavy_spin" and energy.value == 0.0, "a full meter starts the Ultimate and is spent (%s)" % _player.get_state_label())
	_check(_player.action_runner.instance_id == instance + 1, "it is one new attack instance")
	var hp: float = _player.health
	_check(_player.receive_enemy_attack({"damage": 30.0, "attacker_position": _player.motor.global_position + Vector3.FORWARD, "unblockable": true}) == "invulnerable" and _player.health == hp, "nothing hurts the windup")
	var feet: Vector3 = _player.motor.global_position
	_key(KEY_F, true)
	_key(KEY_F, false)
	_key(KEY_W, true)
	await _frames(10)
	_key(KEY_W, false)
	_check(_player.get_state_label() == "attack:ultimate_heavy_spin" and _player.motor.global_position.distance_to(feet) < 0.3, "rooted and not dodge-cancelled")
	await _frames(40)
	for enemy: Node in [near, behind, side]:
		var receiver := enemy.get_node("HitReceiver") as HitReceiver
		_check(receiver.hit_count == int(hits[enemy]) + 1 and receiver.last_event.get("style_event") == PlayerUltimate.STYLE_EVENT \
			and int(receiver.last_event.get("attack_instance", -1)) == instance + 1, "one hit with the attack instance on %s (%d)" % [enemy.name, receiver.hit_count - int(hits[enemy])])
	_check((far.get_node("HitReceiver") as HitReceiver).hit_count == int(hits[far]), "out of reach is untouched")
	var scored: int = _arena.get("style_meter").combo
	for enemy: Node in [near, behind, side]:
		enemy.set_physics_process(true) # deliver the reactions to the Style wiring
	await _frames(4)
	_check(_arena.get("style_meter").combo > scored and energy.value == 0.0, "its own strike scores Style and refills nothing (%.1f)" % energy.value)
	await _frames(26)
	_check(_player.get_state_label() == "idle", "back to neutral: " + _player.get_state_label())
	await _clear([near, behind, side, far])


func _check_refused_and_projection() -> void:
	var energy: AshDemonEnergy = _player.demon_energy
	_player.reset_player()
	_place_player(Vector3.ZERO)
	await _frames(10)
	energy.add(1000.0)
	_tap(KEY_SPACE)
	await _frames(10)
	_press_ultimate()
	await _frames(3)
	_check(energy.is_full() and not _player.get_state_label().begins_with("attack:ultimate"), "not from the air, and the meter is kept")
	await _frames(90)
	_check(energy.is_full(), "the stale press did not fire on landing")

	_place_player(Vector3.ZERO)
	await _frames(10)
	var close := _spawn(&"elite", Vector3(0, 0, -2.0))
	var other := _spawn(&"elite", Vector3(0, 0, 3.0))
	var walled := _spawn(&"elite", Vector3(3.0, 0, 0))
	for enemy: Node in [close, other]:
		enemy.get_node("HitReceiver").add_to_group(PlayerUltimate.PROJECTION_GROUP)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 3.0, 2.0)
	shape.shape = box
	wall.add_child(shape)
	_arena.add_child(wall)
	wall.global_position = _player.motor.global_position + Vector3(1.6, 0, 0)
	await _frames(8)
	var counts := [close, other, walled].map(func(e: Node) -> int: return (e.get_node("HitReceiver") as HitReceiver).hit_count)
	_press_ultimate()
	await _frames(50)
	_check((close.get_node("HitReceiver") as HitReceiver).hit_count == int(counts[0]) + 1, "the nearest projection is tried")
	_check((other.get_node("HitReceiver") as HitReceiver).hit_count == int(counts[1]), "the other projection is not")
	_check((walled.get_node("HitReceiver") as HitReceiver).hit_count == int(counts[2]), "a wall blocks the strike")
	wall.queue_free()
	await _clear([close, other, walled])


## A rebuilt loadout numbers its attacks from 1 again: the Ultimate must still strike.
func _check_new_loadout() -> void:
	var energy: AshDemonEnergy = _player.demon_energy
	_player.reset_player()
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"bow"])), "equip the bow")
	await _frames(10)
	_place_player(Vector3.ZERO)
	await _frames(10)
	var elite := _spawn(&"elite", Vector3(0, 0, -2.0))
	await _frames(8)
	var receiver := elite.get_node("HitReceiver") as HitReceiver
	for round in 2:
		var count := receiver.hit_count
		energy.add(1000.0)
		_press_ultimate()
		await _frames(90)
		_check(receiver.hit_count == count + 1, "Ultimate %d with the bow strikes once (%d)" % [round + 1, receiver.hit_count - count])
		_player.set_loadout(WeaponRegistry.build_loadout([&"bow"]))
		await _frames(10)
	await _clear([elite])


func _strike_me() -> String:
	return _player.receive_enemy_attack({"damage": 1.0, "attacker_position": _player.motor.global_position + _player.motor.facing, "unblockable": true})


func _check_dodge_refund() -> void:
	_player.reset_player()
	await _frames(120)
	_player.reset_player()
	var limit: int = _player.dodge_max_in_window
	_tap(KEY_F)
	await _frames(3)
	_check(_player._dodge_charges() == limit - 1, "a dodge costs a charge")
	_check(_strike_me() == "dodge" and _player._dodge_charges() == limit, "evading a strike gives it back")
	_check(_strike_me() == "dodge" and _player._dodge_charges() == limit, "once only per dodge")
	# Mashing: a press every 9 ticks with a strike landing on every evading dodge.
	_player.reset_player()
	await _frames(120)
	_player.reset_player()
	var dodges := 0
	var evaded_ticks := 0
	var was := false
	for i in 540:
		if i % 9 == 0:
			_tap(KEY_F)
		await physics_frame
		var dodging: bool = _player.is_dodging()
		if dodging and not was:
			dodges += 1
		was = dodging
		if i % 3 == 0 and _strike_me() == "dodge":
			evaded_ticks += 1
	# 9 s of mashing: without the refund rule the window allows `limit` dodges per window plus the lockout.
	var ceiling := int(ceil(540.0 / float(_player.dodge_window_ticks))) * limit + limit
	_check(dodges <= ceiling and evaded_ticks * 3 < 540 * 0.55, "mashing stays bounded (%d dodges, %d/540 ticks evaded)" % [dodges, evaded_ticks * 3])
	_player.reset_player()
