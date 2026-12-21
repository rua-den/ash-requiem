extends "res://tests/playtest/support/smoke_base.gd"

# R-1-05: player input on shipped Gauntlets and Bow, with 60 Hz simulation.
const PLAYER := preload("res://game/player/player_combat.tscn")
const GAUNTLET_2 := &"gauntlets_light_2"
const GAUNTLET_3 := &"gauntlets_light_3"
const BOW_LIGHT := &"bow_light"
const BOW_HEAVY := &"bow_heavy_draw"
var _player: Node3D
var _light_key := KEY_J

func _run() -> void:
	IsolatedUserConfig.begin("ground_buffer_window_smoke")
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor.position.y = -0.5
	floor.add_child(shape)
	root.add_child(floor)
	_player = PLAYER.instantiate() as Node3D
	root.add_child(_player)
	input_target = _player
	await _frames(10)
	await _trial("Light early buffer", &"gauntlets", KEY_J, 2, "early")
	await _trial("Light final legal tick", &"gauntlets", KEY_J, 16, "valid")
	await _trial("Light first excluded tick", &"gauntlets", KEY_J, 17, "late")
	await _trial("Light beyond end by full tick (18)", &"gauntlets", KEY_J, 18, "late")
	await _trial("Light beyond end by full tick (19)", &"gauntlets", KEY_J, 19, "late")
	await _trial("Light fresh neutral at source end", &"gauntlets", KEY_J, 20, "neutral")
	await _trial("Heavy early buffer", &"bow", KEY_K, 2, "early")
	await _trial("Heavy final legal tick", &"bow", KEY_K, 17, "valid")
	await _trial("Heavy exactly at authored upper bound", &"bow", KEY_K, 18, "late")
	await _trial("Heavy beyond upper bound", &"bow", KEY_K, 20, "late")
	await _trial("Heavy fresh neutral at source end", &"bow", KEY_K, 23, "neutral")
	_check(InputSettings.set_binding("attack", KEY_H).is_empty() and InputSettings.set_binding("heavy_attack", KEY_Y).is_empty(),
		"real input settings remap both keys")
	_light_key = KEY_H
	await _trial("latest remapped Heavy inside", &"bow", KEY_Y, 17, "valid", _light_key)
	await _trial("latest remapped Heavy outside", &"bow", KEY_Y, 18, "late", _light_key)
	InputSettings.reset_to_defaults()
	_player.queue_free()
	floor.queue_free()
	await _frames(3)
	IsolatedUserConfig.end()
	_finish("GROUND_BUFFER_WINDOW_SMOKE")

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code as Key
	event.physical_keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _wait_action(action: StringName, elapsed: int) -> bool:
	for i in 80:
		await physics_frame
		var runner: ActionRunner = _player.action_runner
		if runner.current_action_id == action and runner.elapsed_ticks == elapsed:
			return true
	return false

func _trial(label: String, weapon: StringName, key: int, fire_tick: int, classification: String, preceding_key := KEY_NONE) -> void:
	_player.reset_player()
	_player.set_loadout(WeaponRegistry.build_loadout([weapon, &"katana"]))
	await _frames(5)
	_tap(_light_key)
	var source := GAUNTLET_2 if weapon == &"gauntlets" else BOW_LIGHT
	if weapon == &"gauntlets":
		_check(await _wait_action(&"gauntlets_light_1", 9), "%s: reached first stock punch" % label)
		_tap(_light_key)
	var ready := await _wait_action(source, fire_tick - 1)
	var runner: ActionRunner = _player.action_runner
	_check(ready and _player.motor.is_on_floor() and runner.buffer_ticks == 18, "%s: source exact tick/stock buffer" % label)
	if not ready:
		return
	var current := runner.current_action
	var authored: Vector2 = current.queue_windows[0] if key == _light_key else current.cancels[0][&"window"]
	var total := current.startup_seconds + current.active_seconds + current.recovery_seconds
	var source_end := ceili(total * ActionRunner.TICKS_PER_SECOND - ActionRunner.TIME_EPSILON)
	var sec := float(fire_tick) / ActionRunner.TICKS_PER_SECOND
	var same_precision := Vector2(sec, 0.0).x
	_check((classification != "late" or (same_precision >= authored.y and sec < total))
		and (classification != "valid" or (same_precision < authored.y and same_precision >= authored.x)),
		"%s: fixture satisfies authored boundary" % label)
	var transition := GAUNTLET_3 if key == _light_key else BOW_HEAVY
	var neutral := &"gauntlets_light_1" if key == _light_key else BOW_HEAVY
	var transition_reason := "buffered_follow_up" if key == _light_key else "buffered_cancel"
	var neutral_reason := "opener" if key == _light_key else "neutral_heavy"
	var instance := runner.instance_id
	if preceding_key != KEY_NONE:
		_tap(preceding_key)
	_tap(key)
	await physics_frame
	var initial := runner.current_action_id
	var initial_reason := String(runner.last_decision.get("reason", ""))
	var accepted_at := fire_tick
	var buffered := runner.get_buffered_action()
	if classification in ["early", "late"]:
		_check(initial == source and buffered != &"", "%s: not started outside its authored window" % label)
	for i in 24:
		if runner.instance_id != instance:
			break
		await physics_frame
		accepted_at += 1
	var result := runner.current_action_id
	var reason := String(runner.last_decision.get("reason", ""))
	print("BUFFER_WINDOW %s source=%s tick=%d time=%.12f t32=%.12f end32=%.12f total=%.12f initial=%s/%s buffer=%s resulting=%s/%s at=%d" % [
		label, source, fire_tick, sec, same_precision, authored.y, total, initial, initial_reason, buffered, result, reason, accepted_at
	])
	if classification in ["late", "neutral"]:
		_check(result == neutral and reason == neutral_reason and accepted_at == maxi(fire_tick, source_end),
			"%s: neutral fallback not authored transition" % label)
	else:
		_check(result == transition and reason == transition_reason and accepted_at < source_end,
			"%s: authored transition still opens on time" % label)
