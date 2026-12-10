extends SceneTree

# Headless smoke for the dedicated jump: buffer, coyote, variable height, no double jump, air chain, guard/absorb gates.
#   godot --headless --path . --script res://tests/playtest/jump_smoke.gd

const KEY_J := 74
const KEY_I := 73
const KEY_L := 76
const KEY_SPACE := 32

var _fail := 0
var _player: Node3D
var _aerial: AshPlayerAerial
var _landed := 0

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

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _y() -> float:
	return _player.motor.global_position.y

func _grounded() -> bool:
	return _player.motor.is_on_floor()

func _vy() -> float:
	return _player.motor.velocity.y

## Releases every key, waits for the floor and for any action to finish.
func _settle() -> void:
	for code in [KEY_J, KEY_I, KEY_L, KEY_SPACE]:
		_key(code, false)
	_player.absorbing = false
	for i in 400:
		if _grounded() and _player.action_runner.current_action == null:
			break
		await physics_frame
	await _step(6)

## Holds (or taps) jump and returns the apex height above standing height.
func _apex(hold: bool) -> float:
	await _settle()
	var base := _y()
	if hold:
		_key(KEY_SPACE, true)
	else:
		_tap(KEY_SPACE)
	var apex := 0.0
	for i in 200:
		await physics_frame
		apex = maxf(apex, _y() - base)
		if i > 5 and _grounded():
			break
	_key(KEY_SPACE, false)
	return apex

func _run() -> void:
	_floor()
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_player)
	_player.landed.connect(func(_speed: float) -> void: _landed += 1)
	await _step(8)
	_aerial = _player._aerial
	var tuning := AshJumpTuning.shared()
	_check(tuning.buffer_ticks == 6 and tuning.coyote_ticks == 5 and tuning.release_cut_velocity_mps < tuning.jump_velocity_mps, "jump tuning loads")
	_check(InputMap.has_action("jump") and InputSettings.tracked_actions().has("jump"), "jump action exists and is rebindable")
	_check(InputSettings.default_key("jump") == KEY_SPACE, "jump defaults to Space")
	_check(_grounded() and not _player.is_jumping(), "starts grounded, not jumping")

	# ground jump rises and lands
	_key(KEY_SPACE, true)
	var rose := false
	var saw_jumping := false
	for i in 40:
		await physics_frame
		rose = rose or _y() > 1.6
		saw_jumping = saw_jumping or _player.is_jumping()
	_key(KEY_SPACE, false)
	_check(rose and saw_jumping and _aerial.jumps == 1, "ground jump rises (apex check, jumps=%d)" % _aerial.jumps)
	await _settle()
	_check(_grounded() and not _player.is_jumping() and _landed >= 1 and absf(_y() - 0.9) < 0.1, "jump lands, is_jumping clears, landed signal fired (%d)" % _landed)

	# variable height
	var full := await _apex(true)
	var tapped := await _apex(false)
	_check(full > 1.0 and tapped < full * 0.6 and tapped > 0.05, "release early gives a lower apex (full %.2f, tap %.2f)" % [full, tapped])

	# buffered press just before landing
	await _settle()
	var before := _aerial.jumps
	_key(KEY_SPACE, true)
	await _step(2)
	_key(KEY_SPACE, false)
	for i in 120:
		await physics_frame
		if _vy() < 0.0 and _y() - 0.9 < 0.12:
			break
	_tap(KEY_SPACE)
	var rebounded := false
	for i in 30:
		await physics_frame
		rebounded = rebounded or (_aerial.jumps == before + 2 and _vy() > 1.0)
	_check(rebounded, "press just before landing is buffered and jumps on touchdown (jumps %d -> %d)" % [before, _aerial.jumps])

	# no double jump: a mid-air press does not add height
	await _settle()
	_key(KEY_SPACE, true)
	await _step(14)
	var jumps_now := _aerial.jumps
	var vy_before := _vy()
	_tap(KEY_SPACE)
	await _step(3)
	_check(_aerial.jumps == jumps_now and _vy() < vy_before, "no double jump in the air")
	_key(KEY_SPACE, false)

	# coyote: just left the ground (3 ticks) still jumps; 15 ticks later does not
	await _settle()
	var count := _aerial.jumps
	_player.motor.global_position.y += 1.5
	_player.motor.velocity = Vector3.ZERO
	await _step(3)
	_tap(KEY_SPACE)
	await _step(2)
	_check(_aerial.jumps == count + 1 and _vy() > 0.5, "coyote jump works just after leaving the ground (vy %.2f)" % _vy())
	await _settle()
	count = _aerial.jumps
	_player.motor.global_position.y += 1.5
	_player.motor.velocity = Vector3.ZERO
	await _step(14)
	_tap(KEY_SPACE)
	await _step(2)
	_check(_aerial.jumps == count and _vy() < 0.0, "no coyote jump long after leaving the ground")

	# air light chain after a jump, no launcher
	await _settle()
	_key(KEY_SPACE, true)
	await _step(12)
	var budget_before := int(_aerial.snapshot()["air_budget"])
	_check(_player.get_state_label() in ["air", "idle", "move"] and budget_before == AshAerialTuning.shared().player_max_air_actions, "jump opens the air action budget (%d)" % budget_before)
	_tap(KEY_J)
	var chain := false
	for i in 12:
		await physics_frame
		chain = chain or String(_player.action_runner.current_action_id) == "air_light_1"
	_check(chain and int(_aerial.snapshot()["air_budget"]) < budget_before, "air light starts after a plain jump and spends budget")
	_key(KEY_SPACE, false)
	# slam from a jump
	await _settle()
	_key(KEY_SPACE, true)
	await _step(12)
	_key(KEY_SPACE, false)
	_tap(KEY_I)
	var slammed := false
	for i in 60:
		await physics_frame
		slammed = slammed or _aerial.slam_active
		if _grounded():
			break
	_check(slammed or _aerial.slams > 0, "air slam works after a plain jump")
	await _settle()

	# budget still forces landing: spam air chain, the budget runs dry and the player lands
	_key(KEY_SPACE, true)
	var spent := false
	var frames := 0
	for i in 600:
		if i % 5 == 0:
			_tap(KEY_J)
		await physics_frame
		frames += 1
		spent = spent or int(_aerial.snapshot()["air_budget"]) == 0
		if i > 10 and _grounded():
			break
	_key(KEY_SPACE, false)
	_check(_grounded() and frames < 400, "air spam ends in a landing (%d frames, budget spent %s)" % [frames, str(spent)])
	await _settle()

	# not during guard
	count = _aerial.jumps
	_key(KEY_L, true)
	await _step(8)
	_tap(KEY_SPACE)
	await _step(10)
	_check(_aerial.jumps == count and _grounded(), "no jump while guarding")
	_key(KEY_L, false)
	await _settle()

	# not during absorb
	_player.absorbing = true
	await _step(2)
	_tap(KEY_SPACE)
	await _step(10)
	_check(_aerial.jumps == count and _grounded(), "no jump while absorbing")
	_player.absorbing = false
	await _step(12)
	_check(_aerial.jumps == count, "a press made during absorb does not fire afterwards")

	# not during attack startup / active frames
	_tap(KEY_J)
	await _step(2)
	_tap(KEY_SPACE)
	await _step(2)
	_check(_aerial.jumps == count and _grounded(), "no jump during attack startup/active frames")
	await _settle()
	# but jump out of idle after the attack works
	_tap(KEY_SPACE)
	await _step(4)
	_check(_aerial.jumps == count + 1, "jump works again from idle after the attack")

	print("jump smoke: %d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
