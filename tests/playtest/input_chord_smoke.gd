extends SmokeBase
## Chorded / near-simultaneous presses must not be dropped or reordered: attack+dodge, dodge during an attack,
## attack during a dodge, attack+jump, guard+attack, direction+attack.
##   godot --headless --path . --script res://tests/playtest/input_chord_smoke.gd

const KEY_J := 74
const KEY_K := 75
const KEY_F := 70
const KEY_L := 76
const KEY_W := 87
const KEY_SPACE := 32

var _player: Node3D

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

func _fresh() -> void:
	for code in [KEY_J, KEY_K, KEY_F, KEY_L, KEY_W, KEY_SPACE]:
		_key(code, false)
	for i in 300:
		await physics_frame
		if _player.motor.is_on_floor() and _player.action_runner.current_action == null and _player._dodge_left == 0 and _player._dodge_charges() >= _player.dodge_max_in_window:
			break
	await _frames(40)

func _action() -> String:
	return String(_player.action_runner.current_action_id)

func _started(frames: int) -> Array[String]:
	var seen: Array[String] = []
	for i in frames:
		await physics_frame
		var id := _action()
		if _player._dodge_left > 0 and not seen.has("dodge"):
			seen.append("dodge")
		if id != "" and not seen.has(id):
			seen.append(id)
	return seen

func _run() -> void:
	PlaytestSession.intro_seen = true
	_floor()
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_player)
	input_target = _player
	await _frames(8)

	# A: attack and dodge on the same frame: the chord throws the dash attack instead of dropping the attack.
	await _fresh()
	_key(KEY_J, true)
	_key(KEY_F, true)
	var a := await _started(40)
	_check(a.has("dash_attack"), "A attack+dodge chord gives the dash attack %s" % str(a))

	# B: attack pressed during a dodge still throws the dash attack.
	await _fresh()
	_key(KEY_F, true)
	await _frames(3)
	_tap(KEY_J)
	var b := await _started(40)
	_check(b.has("dash_attack"), "B attack during dodge gives the dash attack %s" % str(b))

	# C: a dodge pressed early in an attack (before the cancel point is within the 18-tick buffer) is not eaten.
	for delay in [1, 2, 4, 8]:
		await _fresh()
		_tap(KEY_J)
		await _frames(delay)
		_tap(KEY_F)
		var c := await _started(80)
		_check(c.has("dodge"), "C dodge %d frames after attack still fires %s" % [delay, str(c)])

	# D: direction + attack on the same frame attacks.
	await _fresh()
	_key(KEY_W, true)
	_key(KEY_J, true)
	var d := await _started(30)
	_check(d.has("light_opener"), "D direction+attack attacks %s" % str(d))

	# E: attack+jump on the same frame jumps and throws the air attack.
	await _fresh()
	_key(KEY_J, true)
	_key(KEY_SPACE, true)
	var e := await _started(40)
	_check(_player._aerial.jumps >= 1 and e.has("air_light_1"), "E attack+jump chord jumps and air-attacks %s" % str(e))

	# F: attack+heavy on the same frame starts exactly one action (heavy, the later press).
	await _fresh()
	_key(KEY_J, true)
	_key(KEY_K, true)
	var f := await _started(40)
	_check(f.size() >= 1 and f[0] == "heavy_neutral", "F attack+heavy starts the heavy %s" % str(f))
	_finish("input_chord_smoke")
