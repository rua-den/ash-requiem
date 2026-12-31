extends SceneTree

# Headless smoke for player_combat.tscn. Run:
#   godot --headless --path . --script res://tests/playtest/player_mechanics_smoke.gd

const KEY_J := 74
const KEY_K := 75
const KEY_F := 70
const KEY_L := 76
const KEY_W := 87

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _died_count := 0
var _damaged: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _pos() -> Vector3:
	return _player.motor.global_position

func _wait_dodge(max_frames: int) -> int:
	var last := -1
	for i in max_frames:
		await physics_frame
		if _player.is_dodging():
			return last
		last = _player.action_runner.elapsed_ticks if _player.action_runner.current_action != null else -1
	return -2

func _run() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.damaged.connect(func(result: Dictionary) -> void: _damaged.append(result))
	_player.died.connect(func() -> void: _died_count += 1)
	await _frames(8)
	_check(_player.motor.is_on_floor(), "grounded")
	_check(_player.health == 100.0 and not _player.is_dead(), "initial health")
	_check(_player.action_runner != null and _player.action_runner.validation_errors.is_empty(), "moveset validates: %s" % str(_player.action_runner.validation_errors))
	_check(_player.get_state_label() == "idle", "idle label: " + _player.get_state_label())
	var tuned := {}
	for action in _player.action_set:
		tuned[action.action_id] = action
	_check(float(tuned[&"light_opener"].payload[&"knockback_speed_mps"]) == 0.6 and float(tuned[&"light_opener"].payload[&"hitstun_seconds"]) == 0.35, "opener knockback 0.6 / hitstun 0.35")
	_check(float(tuned[&"light_finish"].payload[&"knockback_speed_mps"]) == 3.5 and float(tuned[&"light_finish"].payload[&"hitstun_seconds"]) == 0.5, "finish knockback 3.5 / hitstun 0.5")
	_check(float(tuned[&"heavy_neutral"].payload[&"knockback_speed_mps"]) == 5.0 and float(tuned[&"dash_attack"].payload[&"knockback_speed_mps"]) == 4.0, "heavy 5 / dash 4 knockback")
	_check(tuned[&"light_opener"].arc_angle_samples > 1 and tuned[&"heavy_finish"].arc_half_angle_degrees == 135.0, "arc reach profiles applied")

	# Light chain J J J (queue window is 0.10..0.40s of each 0.4s action; presses are buffered)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(2)
	_check(_player.get_state_label() == "attack:light_opener", "light opener: " + _player.get_state_label())
	await _frames(15)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(10)
	_check(_player.get_state_label() == "attack:light_follow", "light follow: " + _player.get_state_label())
	await _frames(13)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(14)
	_check(_player.get_state_label() == "attack:light_finish", "light finish: " + _player.get_state_label())
	await _frames(60)
	_check(_player.get_state_label() == "idle", "back to idle: " + _player.get_state_label())

	# Heavy branch from light_follow (J then J then K in the cancel window)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(17)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(10)
	_check(_player.get_state_label() == "attack:light_follow", "follow before heavy: " + _player.get_state_label())
	await _frames(13)
	_key(KEY_K, true); _key(KEY_K, false)
	await _frames(3)
	_check(_player.get_state_label() == "attack:heavy_finish", "heavy branch: " + _player.get_state_label())
	await _frames(60)

	# Heavy from neutral
	_key(KEY_K, true); _key(KEY_K, false)
	await _frames(3)
	_check(_player.get_state_label() == "attack:heavy_neutral", "heavy neutral: " + _player.get_state_label())
	await _frames(60)

	# Buffering: J mashed early (during startup) continues the chain.
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(2)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(1)
	_check(_player.get_feedback_state().buffered_input == "attack", "buffered_input reported: " + str(_player.get_feedback_state()))
	await _frames(14)
	_check(_player.get_state_label() == "attack:light_follow", "early J mash continues chain: " + _player.get_state_label())
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(15)
	_check(_player.get_state_label() == "attack:light_finish", "mash reaches finish: " + _player.get_state_label())
	await _frames(60)
	# K from opener works (cancels once the active phase ended).
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(4)
	_key(KEY_K, true); _key(KEY_K, false)
	await _frames(14)
	_check(_player.get_state_label() == "attack:heavy_finish", "K from opener: " + _player.get_state_label())
	await _frames(70)
	# J right after an action ends starts a new opener immediately; K after heavy_neutral then J chains on.
	_key(KEY_K, true); _key(KEY_K, false)
	# heavy_neutral is now 0.8s (48 ticks); J at tick 35 keeps the 18-tick buffer alive until it ends.
	await _frames(35)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(20)
	_check(_player.get_state_label() == "attack:light_opener", "J buffered through heavy_neutral starts opener: " + _player.get_state_label())
	await _frames(60)
	# Steering during startup only (30% speed), rooted while active.
	var steer_from := _pos()
	_key(KEY_W, true)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(5)
	_check(_player.get_state_label() == "attack:light_opener" and steer_from.distance_to(_pos()) > 0.02, "startup steering %.3f" % steer_from.distance_to(_pos()))
	_key(KEY_W, false)
	await _frames(70)

	# Dodge
	var before := _pos()
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(4)
	_check(_player.is_dodging() and _player.get_state_label() == "dodge", "dodge state")
	await _frames(4)
	_check(before.distance_to(_pos()) > 0.5, "dodge moved %.2f" % before.distance_to(_pos()))
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": _pos() + Vector3(0, 0, -2), "attacker_id": 1}) == "dodge", "dodge iframes")
	_check(_player.health == 100.0, "dodge no damage")
	await _frames(30)
	_check(not _player.is_dodging(), "dodge ended")

	# Dash attack during dodge
	await _frames(20)
	before = _pos()
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(5)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(3)
	_check(_player.get_state_label() == "attack:dash_attack", "dash attack from dodge: " + _player.get_state_label())
	await _frames(30)
	var dash_travel := before.distance_to(_pos())
	_check(dash_travel > 3.0, "dash travel %.2f" % dash_travel)
	await _frames(60)

	# Dash attack just after dodge
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(22)
	_check(not _player.is_dodging(), "dodge ended for post-dodge dash")
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(3)
	_check(_player.get_state_label() == "attack:dash_attack", "post-dodge dash: " + _player.get_state_label())
	await _frames(70)

	# Commit / cancel model
	_player.reset_player()
	await _frames(3)
	# dodge during light startup + active is refused (committed)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(2)
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(3)
	_check(not _player.is_dodging() and _player.get_feedback_state().committed, "no dodge in light startup")
	await _frames(3)
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(1)
	_check(not _player.is_dodging() and _player.get_state_label().begins_with("attack:"), "no dodge in light active")
	# whiff: buffered dodge waits until 70% of recovery (opener active_end 0.22s + 0.7*0.28s recovery = 0.416s = ~25 ticks)
	var seen := await _wait_dodge(40)
	_check(seen >= 24 and seen <= 27, "whiff dodge cancels at ~70%% recovery (elapsed %d)" % seen)
	await _frames(30)
	_player.reset_player()
	await _frames(3)
	# hit: dodge cancels at active_end + 0.05s (12 + 3 = 15 ticks)
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(2)
	_player._hit_instance_id = _player.action_runner.instance_id
	_key(KEY_F, true); _key(KEY_F, false)
	seen = await _wait_dodge(40)
	_check(seen >= 14 and seen <= 17, "hit dodge cancels at active_end+0.05 (elapsed %d)" % seen)
	await _frames(30)
	_player.reset_player()
	await _frames(3)
	# heavy whiff cannot be dodge-cancelled; buffered press fires once it ends
	_key(KEY_K, true); _key(KEY_K, false)
	# heavy_neutral recovery spans 0.33-0.71s; press F at ~37 ticks so the buffer outlives the 43-tick heavy.
	await _frames(36)
	_check(_player.get_state_label() == "attack:heavy_neutral", "in heavy recovery: " + _player.get_state_label())
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(4)
	_check(not _player.is_dodging() and not _player.get_feedback_state().cancel_ready, "heavy whiff not dodge-cancelable")
	seen = await _wait_dodge(30)
	_check(seen >= 0 and _player.action_runner.current_action == null or _player.is_dodging(), "buffered dodge fires after heavy ends")
	await _frames(30)
	_player.reset_player()
	await _frames(3)
	# economy: fourth dodge within 1.2s refused, with a dodge_denied signal
	_check(_player.get_feedback_state().dodge_charges == 3, "three charges")
	var denied: Array = []
	_player.dodge_denied.connect(func(r: String) -> void: denied.append(r))
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(22)
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(22)
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(22)
	_key(KEY_F, true); _key(KEY_F, false)
	await _frames(4)
	_check(not _player.is_dodging() and _player.get_feedback_state().dodge_charges == 0, "fourth dodge refused: " + str(_player.get_feedback_state()))
	await _frames(25)
	_check(not _player.is_dodging(), "buffered fourth dodge dropped/locked out")
	_check(denied.size() >= 1 and denied[0] == "no_charge", "dodge_denied emitted: " + str(denied))
	await _frames(100)
	_check(_player.get_feedback_state().dodge_charges == 3, "charges restored")
	_player.reset_player()
	await _frames(3)

	# Guard
	_key(KEY_L, true)
	await _frames(20)
	_check(_player.is_guarding() and _player.get_state_label() == "guard", "guarding")
	var facing: Vector3 = _player.motor.facing
	var front := {"damage": 10.0, "attacker_position": _pos() + facing * 2.0, "attacker_id": 2}
	var back := {"damage": 10.0, "attacker_position": _pos() - facing * 2.0, "attacker_id": 2}
	_check(_player.receive_enemy_attack(front) == "guard", "guard outcome")
	_check(_player.health == 100.0, "guard zero damage")
	_key(KEY_L, false)
	await _frames(4)
	_check(not _player.is_guarding(), "guard released")
	# Perfect guard includes the last tick of the window.
	_key(KEY_L, true)
	await _frames(3)
	var last_perfect_tick := int(_player.get("_guard_start_tick")) + int(_player.call("_perfect_guard_ticks"))
	await _frames(maxi(0, last_perfect_tick - int(_player.get("physics_tick"))))
	_check(int(_player.get("physics_tick")) == last_perfect_tick, "strike sampled at final perfect-guard tick")
	_check(_player.receive_enemy_attack(front) == "perfect_guard", "perfect guard on final tick")
	_check(_player.health == 100.0, "perfect guard zero damage")
	await _frames(1)
	_check(_player.receive_enemy_attack(front) == "guard", "normal guard starts on the next tick")
	# Back hit hurts
	_check(_player.receive_enemy_attack(back) == "hit", "back hit")
	_check(_player.health == 90.0, "hit reduces health: %s" % _player.health)
	_check(_player.get_state_label() == "hitstun", "hitstun label")
	_key(KEY_L, false)
	await _frames(30)
	_check(_player.get_state_label() == "idle", "recovered from hitstun: " + _player.get_state_label())

	# Guard faces the enemy while moving away, slow walk allowed.
	_player.reset_player()
	await _frames(3)
	var foe := AshTargetCandidate.new()
	foe.stable_id = 77
	root.add_child(foe)
	foe.global_position = _pos() + Vector3(0, 0, 6)
	_player.set_target_candidates([foe])
	var guard_from := _pos()
	_key(KEY_L, true)
	_key(KEY_W, true)
	await _frames(40)
	var to_foe: Vector3 = (foe.global_position - _pos()); to_foe.y = 0.0
	to_foe = to_foe.normalized()
	_check(_player.is_guarding(), "guarding while moving")
	_check(_player.motor.facing.dot(to_foe) > 0.95, "guard faces enemy: %s vs %s" % [_player.motor.facing, to_foe])
	var walked := guard_from.distance_to(_pos())
	_check(walked > 0.5 and walked < 1.6, "guard slow walk %.2f" % walked)
	_check(_player.get_feedback_state().guard_facing.dot(to_foe) > 0.95, "feedback guard_facing")
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": foe.global_position, "attacker_id": 77}) == "guard", "guard holds while walking away")
	_key(KEY_W, false)
	_key(KEY_L, false)
	foe.queue_free()
	_player.set_target_candidates([])
	await _frames(4)

	# Post-hit invulnerability
	_player.reset_player()
	await _frames(3)
	var hit_pos := _pos() + Vector3(0, 0, -2)
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": hit_pos, "attacker_id": 5}) == "hit", "iframe setup hit")
	await _frames(17)
	_check(_player.get_state_label() != "hitstun" and _player.get_feedback_state().invulnerable, "invulnerable after hitstun ends")
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": hit_pos, "attacker_id": 5}) == "invulnerable", "i-frame blocks hit")
	_check(_player.health == 90.0, "i-frame no damage %s" % _player.health)
	await _frames(30)
	_check(not _player.get_feedback_state().invulnerable, "i-frames expire")
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": hit_pos, "attacker_id": 5}) == "hit", "hit lands after i-frames")
	await _frames(45)
	_player.reset_player()

	# reset restores health
	_player.reset_player()
	_check(_player.health == 100.0, "reset health")

	# Death
	_check(_player.receive_enemy_attack({"damage": 60.0, "attacker_position": _pos() + Vector3(0, 0, -2), "attacker_id": 3}) == "hit", "lethal 1")
	await _frames(45)
	_check(_died_count == 0, "not dead yet")
	_check(_player.receive_enemy_attack({"damage": 60.0, "attacker_position": _pos() + Vector3(0, 0, -2), "attacker_id": 3}) == "hit", "lethal 2")
	_check(_died_count == 1 and _player.is_dead() and _player.get_state_label() == "dead", "died signal")
	_check(_player.receive_enemy_attack({"damage": 1.0, "attacker_position": _pos(), "attacker_id": 3}) == "ignored", "ignored when dead")
	_key(KEY_J, true); _key(KEY_J, false)
	await _frames(5)
	_check(_player.get_state_label() == "dead", "no input when dead")
	_player.reset_player()
	_check(not _player.is_dead() and _player.health == 100.0, "reset revives")

	_check(_damaged.size() >= 5, "damaged emitted %d" % _damaged.size())
	print("PLAYER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
