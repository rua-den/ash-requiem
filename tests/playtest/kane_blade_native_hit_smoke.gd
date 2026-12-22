extends SmokeBase
## Crossed blades are two visual arcs, not two damage windows. One stationary
## real Hurtbox enters reach before J5 startup ends and stays through recovery.
const PLAYER := preload("res://game/player/player_combat.tscn")
const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
func _run() -> void:
	IsolatedUserConfig.begin("kane_blade_native_j5_hit")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(80,1,80)
	collider.shape = shape
	floor_body.add_child(collider)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	var fighter := CharacterRegistry.get_def(&"ronin")
	_check(SkinRegistry.select(fighter, &"kane_r4_graphite"), "JawPinned model")
	var player := PLAYER.instantiate() as Node3D
	root.add_child(player)
	input_target = player
	CharacterRegistry.apply_to(player, fighter.id)
	var twin_def := WeaponRegistry.get_def(&"twin_blades")
	_check(player.set_loadout(WeaponRegistry.build_loadout([twin_def.id])), "live paired loadout")
	player.reset_player()
	var victim := STUB.new() as Node3D
	victim.stable_id = 501
	root.add_child(victim)
	victim.global_position = Vector3(0, 0, -30)
	var receiver := victim.get_node("HitReceiver") as HitReceiver
	receiver.max_health = 200.0
	receiver.reset_health()
	player.set_target_candidates([victim])
	await _frames(20)
	var runner: ActionRunner = player.action_runner
	var started := 0
	var queued := -1
	var targeted := false
	var event_tick := -1
	var event_instance := -1
	var events: Array[Dictionary] = []
	var ticks := PackedStringArray()
	for i in 190:
		var a := runner.current_action
		if i == 10:
			_tap(KEY_J)
			started = 1
		elif started < 5 and a != null and queued != runner.instance_id and runner.elapsed_ticks / 60.0 >= a.startup_seconds + 0.85 * a.active_seconds:
			queued = runner.instance_id
			_tap(KEY_J)
			started += 1
		if runner.current_action_id == twin_def.light_chain[4] and not targeted:
			targeted = true
			var motor: Node3D = player.get_node("Motor")
			victim.global_position = Vector3(motor.global_position.x, 0.0, motor.global_position.z) + player.motor.facing * 1.55
		var prior := receiver.hit_count
		await physics_frame
		await create_timer(0.0).timeout
		var snap := runner.snapshot()
		ticks.append("%s:%s:%d:%d" % [snap["action_id"], snap["phase"], runner.elapsed_ticks, receiver.hit_count])
		if receiver.hit_count > prior:
			events.append(receiver.last_event)
			event_tick = runner.elapsed_ticks
			event_instance = runner.instance_id
	_check(targeted and receiver.hit_count == 1 and events.size() == 1, "same eligible hurtbox receives exactly one real J5 hit")
	if not events.is_empty():
		var event := events[0]
		_check(is_equal_approx(float(event["damage"]), 11.0 * float(player.damage_mult)), "one accepted J5 damage payload")
		_check(event.get("style_event") == &"twin_blades_light_finish_hit", "received hit really belongs to J5")
		_check(event_tick == 9 and event.get("window_index") == 0 and event.get("receiver_id") == 501,
			"same receiver, first live hit tick and single authored window")
		_check(is_equal_approx(receiver.health, 200.0 - float(event["damage"])), "no second hit during crossing/recovery")
		print("J5_ACTUAL_HIT tick=%d instance=%d count=%d damage=%s light_chain_sha=%s receiver_event=%s" % [event_tick, event_instance, receiver.hit_count, event["damage"], "\n".join(ticks).sha256_text(), str(event)])
	player.queue_free()
	victim.queue_free()
	floor_body.queue_free()
	await process_frame
	IsolatedUserConfig.end()
	_finish("KANE_J5_HIT_SMOKE")
