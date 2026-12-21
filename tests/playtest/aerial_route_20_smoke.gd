extends SmokeBase

## P4-F06: 20 consecutive stock Katana routes in Training, all on the same player.
## run_smokes.py uses headless fixed stepping at 60; this is not a native render-rate or play-feel test.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const ROUTES := 20

var _arena: Node3D
var _player: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("aerial_route_20")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	PlaytestSession.fixed_seed = 16904
	CharacterRegistry.select(&"ronin")
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	# Disable only the arena's automatic Training spawns; camera, input, motor and live enemies still tick.
	_arena.set_physics_process(false)
	_player = _arena.player
	await _frames(24)
	var loaded: bool = _player.set_loadout(WeaponRegistry.build_loadout([&"katana"]))
	_check(loaded and _player.active_weapon().id == &"katana", "stock Katana equipped")
	await _frames(3)
	var successes := 0
	if _failures.is_empty():
		for n in ROUTES:
			if not await _route(n + 1):
				break
			successes += 1
	_check(successes == ROUTES, "%d/%d consecutive grounded J → tap O → Space → air J×2 → I → recovery" % [successes, ROUTES])
	_arena.queue_free()
	await _frames(8)
	IsolatedUserConfig.end()
	print("aerial route reliability: %d/%d consecutive successes" % [successes, ROUTES])
	_finish("aerial_route_20")

func _device_tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func _wait_until(condition: Callable, max_ticks: int) -> int:
	for tick in max_ticks:
		if condition.call():
			return tick
		await physics_frame
	return max_ticks if condition.call() else -1

func _route(number: int) -> bool:
	var tag := "route %d" % number
	var before_failures := _failures.size()
	var motor: AshPlayerMotor = _player.motor
	var runner: ActionRunner = _player.action_runner
	var aerial: AshPlayerAerial = _player._aerial
	var pos := motor.global_position
	var forward := motor.facing
	forward.y = 0.0
	var target := _arena.spawn_enemy(&"grunt", Vector3(pos.x, 0.0, pos.z) + forward.normalized() * 1.3) as AshGrunt
	var receiver := target.get_node("HitReceiver") as HitReceiver
	# Keep one target alive for all five authentic contacts; no fake hits or timing changes.
	receiver.max_health = 100000.0
	receiver.reset_health()
	await _frames(5)
	var before_launches := aerial.launchers
	var before_follows := aerial.follow_jumps
	var before_jumps := aerial.jumps
	var before_slams := aerial.slams
	var before_dives := aerial.dives

	_check(motor.is_on_floor() and runner.current_action == null and receiver.hit_count == 0, tag + ": starts fresh and grounded")
	_device_tap(KEY_J)
	var ground_hit := await _wait_until(func() -> bool: return receiver.hit_count > 0, 45)
	_check(ground_hit >= 0 and motor.is_on_floor() and not target.is_airborne() and receiver.hit_count == 1
		and runner.current_action_id == &"light_opener"
		and int(receiver.last_event.get("attack_instance", -1)) == runner.instance_id, tag + ": grounded J connects before launcher")
	var neutral := await _wait_until(func() -> bool: return runner.current_action == null, 80)
	_check(neutral >= 0, tag + ": grounded opener recovers")

	_device_tap(KEY_O)
	await _frames(2)
	_check(runner.current_action_id == &"launcher" and aerial.launchers == before_launches + 1
		and not _player.collector.get_held(&"launcher") and motor.is_on_floor() and not target.is_airborne()
		and aerial.follow_jumps == before_follows, tag + ": tap O released before the hit and before Space")
	_device_tap(KEY_SPACE)
	var lifted := await _wait_until(func() -> bool: return target.is_airborne(), 38)
	_check(lifted >= 0 and receiver.hit_count == 2, tag + ": one launcher hit lifts the living target")
	var followed := await _wait_until(func() -> bool: return aerial.follow_jumps > before_follows, 38)
	_check(followed >= 0 and aerial.follow_jumps == before_follows + 1 and aerial.jumps == before_jumps
		and aerial.airborne and target.is_airborne(), tag + ": buffered Space follows the lift once, not a neutral jump")

	var pre_air_hits := receiver.hit_count
	_device_tap(KEY_J)
	await _frames(10)
	_device_tap(KEY_J)
	await _frames(12)
	_check(receiver.hit_count == pre_air_hits + 2 and aerial.airborne and target.is_airborne(),
		tag + ": both air lights hit while both bodies are airborne")

	var pre_slam_hits := receiver.hit_count
	_device_tap(KEY_I)
	var slam := await _wait_until(func() -> bool: return runner.current_action_id == &"slam" and aerial.slam_active, 30)
	var landed := await _wait_until(func() -> bool: return aerial.slams > before_slams, 100)
	_check(slam >= 0 and landed >= 0 and motor.is_on_floor()
		and aerial.slams == before_slams + 1 and aerial.dives == before_dives,
		tag + ": I starts a slam and lands once, not a heavy dive")
	_check(receiver.hit_count == pre_slam_hits + 1 and aerial.last_slam_events.size() == 1
		and int(aerial.last_slam_events[0].get("receiver_id", -1)) == receiver.receiver_id,
		tag + ": landing shockwave hits this target exactly once")

	var recovered := await _wait_until(func() -> bool:
		return (motor.is_on_floor() and runner.current_action == null and not aerial.slam_active
			and not aerial.airborne and not target.is_airborne()), 100)
	_check(recovered >= 0 and aerial.follow_jumps == before_follows + 1 and aerial.jumps == before_jumps,
		tag + ": clean grounded recovery and no second takeoff")
	_arena.despawn_enemy(target)
	await _frames(6)
	return _failures.size() == before_failures
