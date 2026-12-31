extends SceneTree
## A bow shot must not drag the player toward the enemy (lunge_scale 0), a katana swing still lunges, and the Twin Blades
## heavy orbit lets the held stick move the player slowly during its active phase (active_move_factor).
##   godot --headless --path . --script res://tests/playtest/weapon_motion_smoke.gd

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
var _failures: Array[String] = []
var _arena: Node
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _frames(n: int) -> void:
	for i in n:
		if _player != null:
			_player.set("_invuln_left", 100000)
		await physics_frame

func _grunts_away() -> void:
	for g in _arena.get("grunts"):
		(g as Node3D).global_position = _player.motor.global_position + Vector3(40, 0, 40)

func _equip(first: StringName) -> void:
	_player.set_loadout(WeaponRegistry.build_loadout([first, &"katana" if first != &"katana" else &"bow"]))

func _reset_player() -> void:
	_key(KEY_A, false)
	_key(KEY_D, false)
	await _frames(40)
	_player.motor.global_position = Vector3(0, _player.motor.global_position.y, 0)
	_player.motor.velocity = Vector3.ZERO
	await _frames(5)

## Forward displacement (m) of a single light attack with a live enemy 2.5 m ahead.
func _light_lunge(weapon: StringName) -> float:
	_equip(weapon)
	await _reset_player()
	var grunts: Array = _arena.get("grunts")
	var facing: Vector3 = _player.motor.facing
	facing.y = 0.0
	facing = facing.normalized()
	if not grunts.is_empty():
		(grunts[0] as Node3D).global_position = _player.motor.global_position + facing * 2.5
	var start: Vector3 = _player.motor.global_position
	_key(KEY_J, true)
	_key(KEY_J, false)
	await _frames(14)
	var moved: Vector3 = _player.motor.global_position - start
	moved.y = 0.0
	return moved.dot(facing)

## Forward metres of a whole tapped heavy with the grunts out of the way (the charge and its release).
func _tap_heavy_step(weapon: StringName) -> float:
	_equip(weapon)
	await _reset_player()
	_grunts_away()
	var facing: Vector3 = (_player.motor.facing * Vector3(1, 0, 1)).normalized()
	var start: Vector3 = _player.motor.global_position
	_key(KEY_K, true)
	_key(KEY_K, false)
	await _frames(45)
	return (_player.motor.global_position - start).dot(facing)

## Horizontal distance (m) covered in the active phase of a Twin Blades heavy with the stick held.
func _orbit_drift() -> float:
	_equip(&"twin_blades")
	await _reset_player()
	_grunts_away()
	_key(KEY_K, true)
	await _frames(4)
	_key(KEY_K, false)
	await _frames(12)
	var runner: Variant = _player.get("action_runner")
	print("orbit action at 14 frames: ", runner.current_action.action_id if runner != null and runner.current_action != null else "none", " phase ", runner.snapshot().get("phase") if runner != null else "-")
	_key(KEY_A, true)
	var start: Vector3 = _player.motor.global_position
	await _frames(24)
	var moved: Vector3 = _player.motor.global_position - start
	moved.y = 0.0
	return moved.length()

func _run() -> void:
	IsolatedUserConfig.begin("weapon_motion")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(30)
	_player = _arena.get("player")
	var bow := await _light_lunge(&"bow")
	var katana := await _light_lunge(&"katana")
	print("bow forward m=%.3f katana forward m=%.3f" % [bow, katana])
	_check(bow < 0.1, "a bow shot does not move the player toward the enemy")
	_check(katana > 0.25, "a katana swing still lunges (control)")
	var step := await _tap_heavy_step(&"gauntlets")
	print("gauntlet tap heavy forward m=%.3f" % step)
	_check(step > 0.5 and step < 0.9, "a gauntlet tap heavy lunges once, not on the windup and again on the release")
	var drift := await _orbit_drift()
	print("orbit drift m=%.3f" % drift)
	_check(drift > 0.3, "the held stick moves the player during the Twin Blades heavy orbit")
	var action := load("res://game/weapons/twin_blades/actions/twin_blades_heavy_orbit.tres") as CombatAction
	_check(action != null and action.active_move_factor > 0.0 and action.active_move_factor < 1.0, "orbit keeps a partial move factor")
	_check(WeaponRegistry.get_def(&"bow").lunge_scale == 0.0, "bow weapon def has lunge_scale 0")
	print("FAILED: %d" % _failures.size() if not _failures.is_empty() else "ALL PASS")
	quit(1 if not _failures.is_empty() else 0)
