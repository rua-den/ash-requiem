extends "res://tests/playtest/support/smoke_base.gd"
## Deterministic combat-feel measurements with real key input on a flat floor (no enemy AI).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/tools/diagnostics/combat_feel_probe.gd [-- ttk|press|push|all [weapon]]
## ttk:   ticks to kill an idle grunt / elite with a scripted J/K rhythm (the bot walks back into range).
## press: a single J/K pressed at every tick of a source move; how many presses start something.
## push:  distance one opener moves the grunt, and how many swings of a J mash connect.

const PLAYER := preload("res://game/player/player_combat.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const TARGETING := preload("res://game/player/player_targeting.gd")
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const PATTERNS := {"light": "J", "mixed": "JJK", "heavy": "K"}
const PRESS_EVERY := 12
const TTK_CAP := 1800
const AHEAD := Vector3(-0.70710678, 0.0, -0.70710678)

var _player: Node3D
var _enemy: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("combat_feel_probe")
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	floor.position.y = -0.5
	floor.add_child(shape)
	root.add_child(floor)
	_player = PLAYER.instantiate() as Node3D
	root.add_child(_player)
	input_target = _player
	await _frames(10)
	var mode := "all"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	for id in WEAPONS:
		if args.size() > 1 and String(id) != args[1]:
			continue
		if mode in ["all", "ttk"]:
			for enemy in ["grunt", "elite"]:
				for pattern in PATTERNS:
					await _ttk(id, enemy, pattern)
		if mode in ["all", "press"]:
			await _press(id)
		if mode in ["all", "push"]:
			await _push(id)
	IsolatedUserConfig.end()
	quit(0)

## Holds the WASD keys that walk along `direction` (camera basis of player.gd); zero releases them.
func _steer(direction: Vector3) -> void:
	var x := direction.dot(Vector3(0.70710678, 0.0, -0.70710678))
	var y := direction.dot(Vector3(0.70710678, 0.0, 0.70710678))
	_key(KEY_D, x > 0.35)
	_key(KEY_A, x < -0.35)
	_key(KEY_S, y > 0.35)
	_key(KEY_W, y < -0.35)

func _range(id: StringName) -> float:
	return 5.0 if id == &"bow" else 2.6 if id == &"chain_whip" else 1.4

func _reset(id: StringName, scene: PackedScene, distance: float) -> void:
	_steer(Vector3.ZERO)
	_key(KEY_K, false)
	if _enemy != null:
		_enemy.queue_free()
		_enemy = null
	_player.reset_player()
	_player.set_loadout(WeaponRegistry.build_loadout([id, &"gauntlets" if id == &"katana" else &"katana"]))
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.facing = AHEAD
	await _frames(20)
	if scene != null:
		_enemy = scene.instantiate() as Node3D
		root.add_child(_enemy)
		_enemy.global_position = AHEAD * distance
		_enemy.call("setup", null, null, 501, 90.0)
		await _frames(4)

func _enemy_offset() -> Vector3:
	var offset: Vector3 = _enemy.global_position - (_player.motor.global_position as Vector3)
	offset.y = 0.0
	return offset

func _ttk(id: StringName, kind: String, pattern: String) -> void:
	await _reset(id, GRUNT if kind == "grunt" else ELITE, _range(id))
	var keys: String = PATTERNS[pattern]
	var receiver: HitReceiver = _enemy.get_node("HitReceiver")
	var runner: ActionRunner = _player.action_runner
	var presses := 0
	var starts := 0
	var seen_instance := runner.instance_id
	var ticks := 0
	while ticks < TTK_CAP and receiver.health > 0.0:
		var offset := _enemy_offset()
		var idle := runner.current_action == null
		# Out of reach: stop pressing, let the swing end and walk back in.
		var far := offset.length() > _range(id) + 0.3
		_steer(offset.normalized() if idle and far else Vector3.ZERO)
		# No soft targeting on this floor: keep the bot aimed at the body (a swing latches facing when it starts).
		if offset.length() > 0.1:
			_player.motor.facing = offset.normalized()
		if ticks % PRESS_EVERY == 0 and not far:
			var code := KEY_J if keys[presses % keys.length()] == "J" else KEY_K
			_tap(code)
			presses += 1
		# The arena's targeting stops a lunge next to a body; this floor has no selector, so do the same here.
		if offset.length() < TARGETING.LUNGE_BLOCK_RANGE:
			_player._lunge_speed = 0.0
		await physics_frame
		ticks += 1
		if OS.has_environment("PROBE_TRACE") and ticks % 200 == 0:
			print("trace t=%d me=%s them=%s act=%s dir=%s hp=%.0f dead=%s" % [ticks, _player.motor.global_position, _enemy.global_position, runner.current_action_id, _player.collector.get_direction(), receiver.health, _player._dead])
		runner = _player.action_runner
		if runner.instance_id != seen_instance:
			seen_instance = runner.instance_id
			if runner.current_action != null:
				starts += 1
	print("TTK %s %s %s ticks=%d hits=%d left=%.0f presses=%d starts=%d" % [id, kind, pattern, ticks, receiver.hit_count, receiver.health, presses, starts])

## Presses `key` once when `source` has run `tick` ticks. Returns what it started ("" = the press was lost).
func _outcome(id: StringName, source: StringName, tick: int, key: int) -> String:
	await _reset(id, null, 0.0)
	var runner: ActionRunner = _player.action_runner
	runner.force_start(source)
	var instance := runner.instance_id
	while runner.current_action != null and runner.elapsed_ticks < tick:
		await physics_frame
		if runner.instance_id != instance:
			return ""
	_tap(key)
	for i in 120:
		await physics_frame
		if runner.instance_id != instance and runner.current_action != null:
			return "%s+%d" % [runner.current_action_id, i]
	return ""

func _press(id: StringName) -> void:
	await _reset(id, null, 0.0)
	var def := WeaponRegistry.get_def(id)
	var sources: Array[StringName] = [def.opener_id]
	if def.light_chain.size() > 1:
		sources.append(def.light_chain[def.light_chain.size() - 1])
	var runner: ActionRunner = _player.action_runner
	for action in runner.actions:
		if WeaponDef.swing_role(action) == &"heavy" and not action.tags.has(&"aerial") and not action.tags.has(&"charge"):
			sources.append(action.action_id)
	sources.append(def.dash_action_id)
	var totals := {KEY_J: [0, 0], KEY_K: [0, 0]}
	for source in sources:
		runner = _player.action_runner
		var action: CombatAction = null
		for candidate in runner.actions:
			if candidate.action_id == source:
				action = candidate
		var length := ceili((action.startup_seconds + action.active_seconds + action.recovery_seconds) * 60.0 - 0.001)
		var row := ""
		for key in [KEY_J, KEY_K]:
			var lost := 0
			var count := 0
			for tick in range(1, length, 3):
				var got := await _outcome(id, source, tick, key)
				count += 1
				if got == "":
					lost += 1
			totals[key][0] += lost
			totals[key][1] += count
			var follow := await _outcome(id, source, mini(ceili((action.startup_seconds + action.active_seconds) * 60.0) + 8, length - 2), key)
			row += " %s lost=%d/%d recovery->%s" % ["J" if key == KEY_J else "K", lost, count, follow if follow != "" else "NOTHING"]
		print("PRESS %s from %s len=%d%s" % [id, source, length, row])
	print("PRESS_TOTAL %s J lost=%d/%d K lost=%d/%d" % [id, totals[KEY_J][0], totals[KEY_J][1], totals[KEY_K][0], totals[KEY_K][1]])

func _push(id: StringName) -> void:
	await _reset(id, GRUNT, _range(id))
	var before := _enemy.global_position
	_tap(KEY_J)
	await _frames(60)
	var pushed := _enemy.global_position.distance_to(before)
	await _reset(id, ELITE, _range(id))
	var receiver: HitReceiver = _enemy.get_node("HitReceiver")
	var runner: ActionRunner = _player.action_runner
	var swings := 0
	var seen := runner.instance_id
	var first_range := _enemy_offset().length()
	for tick in 600:
		if tick % PRESS_EVERY == 0:
			_tap(KEY_J)
		await physics_frame
		if runner.instance_id != seen:
			seen = runner.instance_id
			swings += 1
	await _frames(40)
	print("PUSH %s grunt_one_light_m=%.3f elite_mash swings=%d hits=%d start_m=%.2f end_m=%.2f" % [id, pushed, swings, receiver.hit_count, first_range, _enemy_offset().length()])
