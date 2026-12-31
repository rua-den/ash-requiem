extends "res://tests/playtest/support/smoke_base.gd"

# R-1-04: test real input, real authored Katana moves on the stock flat Combat Lab floor.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
var _arena: Node3D
var _player: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("ground_combo_recovery_smoke")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false) # No wave enemies/hitstop in this timing fixture.
	_player = _arena.player
	await _frames(10)
	_check(_player.active_weapon() != null and _player.active_weapon().id == &"katana", "stock arena equips Katana for the authored sweep")
	await _case("Light alone", 27, [KEY_J], false, &"light_follow", "buffered_follow_up")
	await _case("move plus Light", 27, [KEY_J], true, &"light_follow", "buffered_follow_up")
	await _case("Heavy alone", 27, [KEY_K], false, &"katana_heavy_sweep_spin", "buffered_cancel")
	await _case("move plus Heavy", 27, [KEY_K], true, &"katana_heavy_sweep_spin", "buffered_cancel")
	await _case("move only", 27, [], true, &"", "move_cancel")
	# Runner advances before accepting attacks: Light ends before elapsed 29, Heavy before elapsed 30.
	# Combined rule: expired stationary J waits for a new neutral opener; no late Light2.
	await _case("late Light alone control", 28, [KEY_J], false, &"light_opener", "opener")
	await _case("late moving Light discarded", 28, [KEY_J], true, &"", "move_cancel")
	await _case("last legal moving Heavy", 28, [KEY_K], true, &"katana_heavy_sweep_spin", "buffered_cancel", false)
	await _case("terminal Heavy alone control", 29, [KEY_K], false, &"heavy_neutral", "neutral_heavy")
	await _case("terminal moving Heavy discarded", 29, [KEY_K], true, &"", "move_cancel")
	await _case("early moving Light buffered", 4, [KEY_J], true, &"light_follow", "buffered_follow_up")
	await _case("latest legal moving Heavy wins", 27, [KEY_J, KEY_K], true, &"katana_heavy_sweep_spin", "buffered_cancel")
	await _case("latest legal moving Light wins", 27, [KEY_K, KEY_J], true, &"light_follow", "buffered_follow_up")
	await _case("late latest Light is not replaced by previous Heavy", 28, [KEY_K, KEY_J], true, &"", "move_cancel")
	await _case("moving Heavy recovery takes its authored Light branch", 30, [KEY_J], true, &"light_opener", "buffered_follow_up", true, KEY_K, &"heavy_neutral")
	_arena.queue_free()
	await _frames(6)
	IsolatedUserConfig.end()
	_finish("GROUND_COMBO_RECOVERY_SMOKE")

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code as Key
	event.physical_keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _case(label: String, elapsed: int, attack_keys: Array, moving: bool, expected: StringName, reason: String, move_first := true, opener_key := KEY_J, opener_id := &"light_opener") -> void:
	_key(KEY_W, false)
	_player.reset_player()
	var motor: CharacterBody3D = _player.motor
	motor.global_position = Vector3.ZERO
	motor.reset_physics_interpolation()
	await _frames(4)
	_tap(opener_key)
	var runner: ActionRunner = _player.action_runner
	for i in 60:
		await physics_frame
		if runner.current_action_id == opener_id and runner.elapsed_ticks == elapsed:
			break
	var setup := runner.current_action_id == opener_id and runner.elapsed_ticks == elapsed and motor.is_on_floor()
	_check(setup, "%s: grounded opener and exact decision tick %d" % [label, elapsed])
	if not setup:
		return
	var instance := runner.instance_id
	if moving and move_first:
		_key(KEY_W, true)
	for code: int in attack_keys:
		_tap(code)
	if moving and not move_first:
		_key(KEY_W, true)
	for i in 50:
		await physics_frame
		if runner.current_action_id != opener_id or runner.instance_id != instance:
			break
	var pressed_result := runner.current_action_id
	var pressed_reason := String(runner.last_decision.get("reason", ""))
	var after_press := runner.instance_id
	var next_delta := after_press - instance
	print("COMBO_RECOVERY %s elapsed=%d action=%s decision=%s instances=%d" % [
		label, elapsed, "neutral" if pressed_result == &"" else pressed_result, pressed_reason, next_delta
	])
	_check(pressed_result == expected and pressed_reason == reason and next_delta == int(expected != &""),
		"%s: wanted %s/%s, got %s/%s (%d new instances)" % [label, expected, reason, pressed_result, pressed_reason, next_delta])
	_key(KEY_W, false)
	await _frames(65)
	_check(runner.instance_id == after_press and runner.current_action_id == &"" and runner.get_buffered_action() == &"",
		"%s: no latent or duplicate attack after releasing movement" % label)
