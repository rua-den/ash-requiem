extends SceneTree

# Input stress fuzz: random key / pad event sequences (move keys, lock, switch target, attacks, guard, dodge, jump,
# weapon swap, pause resync, focus loss) in the PLAY arena with live enemies next to the player. After every sequence
# all inputs are released and the harness asserts the player is NOT stuck:
#   1. the collector holds no source,  2. the player returns to neutral,  3. holding W / S / A / D / the left stick
#   for 40 ticks moves the motor more than 1 m with enemies parked far away.
# Events go through Input.parse_input_event, so they take the real window `_input` path of the collector.
#   godot --headless --path . --script res://tests/tools/diagnostics/input_stress_fuzz.gd -- [seed=1] [count=40] [ops=60] [enemies=2] [lock=0.25] [invuln=1]
# Prints FUZZ FAIL with the full event trace of the first failing sequence; exit code 1 on failure.

const KEYS := {"W": 87, "A": 65, "S": 83, "D": 68, "Q": 81, "E": 69, "J": 74, "K": 75, "F": 70, "L": 76, "SPACE": 32, "TAB": 4194306, "O": 79, "I": 73, "U": 85, "C": 67}
const MOVE_KEYS := ["W", "A", "S", "D"]
const PAD_BUTTONS := [0, 1, 2, 3, 7, 8, 9, 10, 11, 14]
const PAD_TRIGGERS := [4, 5]
const MIN_MOVE_M := 1.0
const HOLD_TICKS := 40

var _rng := RandomNumberGenerator.new()
var _arena: Node
var _player: Node3D
var _invuln := true
var _trace: Array[String] = []
var _key_down: Dictionary = {}
var _pad_down: Dictionary = {}
var _axis: Dictionary = {}
var _failures := 0
var _lock_bias := 0.25
## A physical pad always reports one device id (0 for the first pad); -1 only exists in InputMap resources.
var _pad_device := 0

func _initialize() -> void:
	call_deferred("_run")

func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.trim_prefix(name + "=")
	return fallback

func _frames(n: int) -> void:
	for i in n:
		if _player != null and is_instance_valid(_player):
			if _invuln:
				_player.set("_invuln_left", 100000)
			elif float(_player.get("health")) < 50.0:
				_player.set("health", float(_player.get("max_health")))
		await physics_frame

func _send_key(name: String, pressed: bool, echo: bool = false, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = int(KEYS[name]) as Key
	ev.keycode = int(KEYS[name]) as Key
	ev.pressed = pressed
	ev.echo = echo
	ev.shift_pressed = shift
	Input.parse_input_event(ev)
	if not echo:
		_key_down[name] = pressed
	_trace.append("key %s %s%s%s" % [name, "down" if pressed else "up", " echo" if echo else "", " shift" if shift else ""])

func _send_button(index: int, pressed: bool, device: int) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = index as JoyButton
	ev.pressed = pressed
	Input.parse_input_event(ev)
	_pad_down[index] = pressed
	_trace.append("pad btn %d %s dev %d" % [index, "down" if pressed else "up", device])

func _send_axis(axis: int, value: float, device: int) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis as JoyAxis
	ev.axis_value = value
	Input.parse_input_event(ev)
	_axis[axis] = value
	_trace.append("pad axis %d %.2f dev %d" % [axis, value, device])

func _release_all() -> void:
	for name in _key_down.keys():
		if _key_down[name]:
			_send_key(name, false)
	for index in _pad_down.keys():
		if _pad_down[index]:
			_send_button(index, false, _pad_device)
	for axis in _axis.keys():
		if absf(float(_axis[axis])) > 0.0:
			_send_axis(axis, 0.0, _pad_device)

## Mimics Input.release_pressed_events (not exposed to scripts): raw release of every known control.
func _os_release_all() -> void:
	for name in KEYS:
		var ev := InputEventKey.new()
		ev.physical_keycode = int(KEYS[name]) as Key
		ev.keycode = int(KEYS[name]) as Key
		ev.pressed = false
		Input.parse_input_event(ev)
	for index in PAD_BUTTONS:
		for device in [0, 1, -1]:
			var b := InputEventJoypadButton.new()
			b.device = device
			b.button_index = index as JoyButton
			b.pressed = false
			Input.parse_input_event(b)

func _random_op() -> void:
	var roll := _rng.randf()
	if roll < 0.40:
		var pool: Array = MOVE_KEYS if _rng.randf() < 0.6 else KEYS.keys()
		var name: String = pool[_rng.randi() % pool.size()]
		if _rng.randf() < _lock_bias:
			name = "Q" if _rng.randf() < 0.7 else "E"
		var down: bool = bool(_key_down.get(name, false))
		var shift := _rng.randf() < 0.05
		if down and _rng.randf() < 0.1:
			_send_key(name, true, true)
		else:
			_send_key(name, not down, false, shift)
	elif roll < 0.60:
		var device := _pad_device
		var index: int = 8 if _rng.randf() < _lock_bias else PAD_BUTTONS[_rng.randi() % PAD_BUTTONS.size()]
		_send_button(index, not bool(_pad_down.get(index, false)), device)
	elif roll < 0.78:
		var axis := _rng.randi() % 2
		var value := [0.0, 1.0, -1.0, 0.5, -0.5, 0.15][_rng.randi() % 6] as float
		_send_axis(axis, value, _pad_device)
	elif roll < 0.84:
		var trigger: int = PAD_TRIGGERS[_rng.randi() % 2]
		_send_axis(trigger, [0.0, 1.0, 0.3][_rng.randi() % 3] as float, _pad_device)
	elif roll < 0.88:
		_trace.append("focus_lost")
		_player.collector.handle_focus_lost()
		_os_release_all()  # the OS layer releases every held key and button on focus loss
		_key_down.clear()
		_pad_down.clear()
		_axis.clear()
	elif roll < 0.92:
		# what the pause menu does on resume (the held state is rebuilt from the devices)
		_trace.append("resync")
		_player.collector.resync_from_devices()
	elif roll < 0.96:
		_trace.append("spawn_adjacent")
		var mp: Vector3 = _player.motor.global_position
		_arena.call("_spawn_grunt", null, mp + Vector3(_rng.randf_range(-1.5, 1.5), 0.0, _rng.randf_range(-1.5, 1.5)))
	else:
		_trace.append("teleport_near_enemy")
		var grunts: Array = _arena.get("grunts")
		if not grunts.is_empty():
			var g: Node3D = grunts[_rng.randi() % grunts.size()]
			if is_instance_valid(g):
				_player.motor.global_position = g.global_position + Vector3(0.9, 0.0, 0.0)

func _state_dump() -> String:
	var collector: Node = _player.collector
	var snap: Dictionary = _player.get("_target_snapshot")
	var runner = _player.action_runner
	return "tick=%d pos=%s vel=%s locked=%s held=%s dir=%s neutral=%s dead=%s hitstun=%s dodge=%s guarding=%s issen=%s zip=%s absorbing=%s charge_frozen=%s action=%s feedback_held=%s gated=%s" % [
		_player.physics_tick, str(_player.motor.global_position), str(_player.motor.velocity), str(snap.get("locked_id", 0)),
		str(collector.get("_held_sources")), str(collector.get_direction()), str(_player.is_neutral()), str(_player.get("_dead")),
		str(_player.get("_hitstun_left")), str(_player.get("_dodge_left")), str(_player.get("_guarding")), str(_player.get("_issen_left")),
		str(_player.get("_zip_left")), str(_player.get("absorbing")), str(_player.get("_charge_frozen")),
		str(runner.current_action_id if runner != null else ""), str(_player.melee_hitbox != null and _player.melee_hitbox.is_feedback_held()),
		str(collector.get("input_gated"))]

func _park_enemies() -> void:
	for g in _arena.get("grunts"):
		if is_instance_valid(g):
			(g as Node3D).global_position = Vector3(40.0, 0.0, 40.0)
			g.set_physics_process(false)

## Holds one control for HOLD_TICKS and returns the planar distance the motor covered.
func _hold_and_measure(label: String) -> float:
	_player.motor.global_position = Vector3(0.0, 0.9, 0.0)
	_player.motor.velocity = Vector3.ZERO
	await _frames(2)
	var start: Vector3 = _player.motor.global_position
	match label:
		"W": _send_key("W", true)
		"S": _send_key("S", true)
		"A": _send_key("A", true)
		"D": _send_key("D", true)
		"stick_up": _send_axis(1, -1.0, _pad_device)
		"stick_right": _send_axis(0, 1.0, _pad_device)
	await _frames(HOLD_TICKS)
	var end: Vector3 = _player.motor.global_position
	match label:
		"W", "S", "A", "D": _send_key(label, false)
		"stick_up": _send_axis(1, 0.0, _pad_device)
		"stick_right": _send_axis(0, 0.0, _pad_device)
	await _frames(20)
	return Vector2(end.x - start.x, end.z - start.z).length()

func _fresh_arena() -> void:
	if _arena != null and is_instance_valid(_arena):
		_arena.queue_free()
		await process_frame
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(40)
	_player = _arena.get("player")
	_os_release_all()
	_key_down.clear()
	_pad_down.clear()
	_axis.clear()

func _run_sequence(index: int, ops: int, enemies: int) -> bool:
	_trace.clear()
	_pad_device = 0 if _rng.randf() < 0.85 else 1
	await _fresh_arena()
	_player.motor.global_position = Vector3(0.0, 0.9, 0.0)
	for i in enemies:
		_arena.call("_spawn_grunt", null, Vector3(_rng.randf_range(-2.0, 2.0), 0.0, _rng.randf_range(-3.0, -1.0)))
	await _frames(4)
	for i in ops:
		_random_op()
		await _frames(1 + _rng.randi() % 24)
	_release_all()
	_trace.append("-- release all")
	await _frames(150)
	var problems: Array[String] = []
	var held: Dictionary = _player.collector.get("_held_sources")
	if not held.is_empty():
		problems.append("collector still holds %s after releasing every input" % str(held))
	var waited := 0
	while not _player.is_neutral() and waited < 300:
		await _frames(1)
		waited += 1
	if not _player.is_neutral():
		problems.append("player never returned to neutral within 450 ticks")
	_park_enemies()
	for label in ["W", "S", "A", "D", "stick_up", "stick_right"]:
		var moved := await _hold_and_measure(label)
		if moved < MIN_MOVE_M:
			problems.append("hold %s moved only %.2f m in %d ticks" % [label, moved, HOLD_TICKS])
	if problems.is_empty():
		return true
	print("FUZZ FAIL sequence %d: %s" % [index, "; ".join(problems)])
	print("  state: ", _state_dump())
	print("  trace (%d): %s" % [_trace.size(), " | ".join(_trace)])
	return false

func _run() -> void:
	IsolatedUserConfig.begin("input_stress_fuzz")
	PlaytestLogger.log_dir = "user://input_stress_logs"  # never fill the real playtest_logs folder
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	Engine.time_scale = float(_arg("speed", "5"))
	_invuln = _arg("invuln", "1") == "1"
	_lock_bias = float(_arg("lock", "0.25"))
	var first_seed := int(_arg("seed", "1"))
	var count := int(_arg("count", "40"))
	var ops := int(_arg("ops", "60"))
	var enemies := int(_arg("enemies", "2"))
	for s in count:
		_rng.seed = first_seed + s
		var ok := await _run_sequence(first_seed + s, ops, enemies)
		if not ok:
			_failures += 1
		elif (s + 1) % 10 == 0:
			print("fuzz progress %d/%d ok" % [s + 1, count])
	if _arena != null and is_instance_valid(_arena):
		_arena.queue_free()
		await process_frame
	for file in DirAccess.get_files_at(PlaytestLogger.log_dir):
		DirAccess.remove_absolute("%s/%s" % [PlaytestLogger.log_dir, file])
	DirAccess.remove_absolute(PlaytestLogger.log_dir)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	IsolatedUserConfig.end()
	print("FUZZ %s sequences=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", count, _failures])
	quit(1 if _failures > 0 else 0)
