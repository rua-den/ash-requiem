extends SceneTree

# Headless smoke for the dedicated jump: buffer, coyote, variable height, no double jump, air chain, guard/absorb gates.
#   godot --headless --path . --script res://tests/playtest/jump_smoke.gd

const KEY_J := 74
const KEY_I := 73
const KEY_L := 76
const KEY_SPACE := 32
const KEY_W := 87
const KEY_D := 68
const KEY_TAB := 4194306

var _fail := 0
var _player: Node3D
var _aerial: AshPlayerAerial
var _landed := 0
var _last_landing_speed: float = 0.0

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
	for code in [KEY_J, KEY_I, KEY_L, KEY_SPACE, KEY_W, KEY_TAB]:
		_key(code, false)
	_player.absorbing = false
	for i in 400:
		if _grounded() and _player.action_runner.current_action == null:
			break
		await physics_frame
	await _step(6)

## Measure real motor takeoff, apex and landing with a held or immediately released Space.
func _jump_arc(hold: bool, running: bool = false) -> Dictionary:
	await _settle()
	if running:
		_key(KEY_W, true)
		await _step(20)
	var origin: Vector3 = _player.motor.global_position
	if hold:
		_key(KEY_SPACE, true)
	else:
		_tap(KEY_SPACE)
	var takeoff_tick: int = -1
	var apex_tick: int = -1
	var flight_ticks: int = -1
	var apex: float = 0.0
	var run_distance: float = 0.0
	var min_fall_gravity: float = 1.0
	for i in 200:
		await physics_frame
		var tick: int = _player.physics_tick
		if not _grounded():
			if takeoff_tick < 0:
				takeoff_tick = tick
			if _vy() < 0.0:
				min_fall_gravity = minf(min_fall_gravity, _player.motor.gravity_scale)
			var rise: float = _y() - origin.y
			if rise > apex:
				apex = rise
				apex_tick = tick - takeoff_tick
		elif takeoff_tick >= 0:
			flight_ticks = tick - takeoff_tick
			var offset: Vector3 = _player.motor.global_position - origin
			run_distance = Vector2(offset.x, offset.z).length()
			break
	_key(KEY_SPACE, false)
	_key(KEY_W, false)
	return {"height_m": apex, "apex_tick": apex_tick, "flight_ticks": flight_ticks, "planar_m": run_distance,
		"fall_gravity": min_fall_gravity, "landing_speed_mps": _last_landing_speed,
		"ground_gravity": _player.motor.gravity_scale}

## A late airborne whiff spends Slot 1's budget. Slot 2 still has its own fresh budget;
## swapping to it must not restart the uncommitted-jump descent.
func _check_swap_descent() -> void:
	await _settle()
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"bow"])),
		"air-swap regression equips two real weapons")
	_key(KEY_SPACE, true)
	await _step(17)
	_tap(KEY_J)
	var spent: bool = false
	for i in 25:
		await physics_frame
		if _grounded():
			break
		spent = spent or _player.action_runner.air_action_budget < _aerial.tuning.player_max_air_actions
		if spent and _vy() < 0.0 and _player._weapons.switch_legal():
			break
	_check(spent and not _grounded() and _vy() < 0.0 and _player._weapons.switch_legal(),
		"air whiff reaches a legal swap window while descending")
	_tap(KEY_TAB)
	await _step(3)
	_check(not _grounded() and _player.active_weapon().id == &"bow"
		and _player.action_runner.air_action_budget == _aerial.tuning.player_max_air_actions,
		"late Tab actually activates Slot 2's unspent aerial runner")
	_check(is_equal_approx(_player.motor.gravity_scale, 1.0),
		"fresh slot cannot re-enable neutral descent after an air whiff (gravity %.2f)" % _player.motor.gravity_scale)
	await _settle()
	_player.set_loadout(WeaponRegistry.build_loadout([&"katana"]))

func _run() -> void:
	_floor()
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_player)
	_player.landed.connect(func(speed: float) -> void:
		_landed += 1
		_last_landing_speed = speed)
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
	var full: Dictionary = await _jump_arc(true)
	var tapped: Dictionary = await _jump_arc(false)
	var run_tap: Dictionary = await _jump_arc(false, true)
	var held_height: float = full["height_m"]
	var tap_height: float = tapped["height_m"]
	_check(held_height >= 1.5 and held_height <= 1.65 and int(full["apex_tick"]) in range(20, 23)
		and int(full["flight_ticks"]) in range(45, 49) and float(full["landing_speed_mps"]) < 7.6,
		"held jump preserves its ascent with a gentler neutral descent (%s)" % str(full))
	_check(tap_height >= 0.65 and tap_height < held_height * 0.6 and int(tapped["flight_ticks"]) in range(29, 34)
		and float(tapped["landing_speed_mps"]) < 5.1,
		"quick tap gives a deliberate short hop with a gentler neutral descent (%s)" % str(tapped))
	_check(is_equal_approx(float(full["fall_gravity"]), tuning.neutral_descent_gravity_scale)
		and is_equal_approx(float(tapped["fall_gravity"]), tuning.neutral_descent_gravity_scale)
		and is_equal_approx(float(full["ground_gravity"]), 1.0) and is_equal_approx(float(tapped["ground_gravity"]), 1.0),
		"neutral descents use the tuned gravity and landing restores the motor")
	_check(absf(float(run_tap["height_m"]) - tap_height) < 0.01
		and absi(int(run_tap["flight_ticks"]) - int(tapped["flight_ticks"])) <= 1 and float(run_tap["planar_m"]) >= 1.0,
		"running tap keeps the same vertical arc while carrying planar movement (%s)" % str(run_tap))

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
	_check(not _grounded() and _vy() < 0.0 and is_equal_approx(_player.motor.gravity_scale, 1.0),
		"walk-off fall does not receive neutral jump gravity")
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
	var spent_fall_samples: int = 0
	var combat_gravity: bool = true
	for i in 60:
		await physics_frame
		if _grounded():
			break
		if _vy() < 0.0:
			spent_fall_samples += 1
			combat_gravity = combat_gravity and is_equal_approx(_player.motor.gravity_scale, 1.0)
	_check(spent_fall_samples > 0 and combat_gravity, "an air attack restores normal falling gravity, including whiff recovery")
	_key(KEY_SPACE, false)
	await _check_swap_descent()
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

	_key(KEY_SPACE, true)
	await _step(30)
	var old_slams: int = _aerial.slams
	_check(_vy() < 0.0 and _player.motor.gravity_scale < 1.0, "late Slam starts during the gentler neutral descent")
	_tap(KEY_I)
	var saw_dive: bool = false
	for i in 30:
		await physics_frame
		saw_dive = saw_dive or (is_equal_approx(_vy(), -_aerial.tuning.slam_speed_mps)
			and is_equal_approx(_player.motor.gravity_scale, 1.0))
		if _grounded():
			break
	_check(saw_dive and _grounded() and _aerial.slams == old_slams + 1,
		"late Slam immediately owns its fast dive and terminates on the floor")
	await _settle()
	_key(KEY_SPACE, true)
	await _step(30)
	_player.reset_player()
	_check(not _player.is_jumping() and is_equal_approx(_player.motor.gravity_scale, 1.0),
		"reset removes the neutral descent override")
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

	# airborne steering: a direction pressed mid-jump turns the facing (it used to stay latched at takeoff)
	await _settle()
	_key(KEY_W, true)
	await _step(15)
	_key(KEY_SPACE, true)
	await _step(6)
	var takeoff_facing: Vector3 = _player.motor.facing
	_key(KEY_W, false)
	_key(KEY_D, true)
	await _step(25)
	_check(not _grounded() and _player.motor.facing.dot(takeoff_facing) < 0.5,
		"pressing another direction mid-air turns the player (dot %.2f)" % _player.motor.facing.dot(takeoff_facing))
	_key(KEY_D, false)
	await _settle()

	print("jump smoke: %d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
