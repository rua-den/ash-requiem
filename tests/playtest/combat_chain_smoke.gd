extends "res://tests/playtest/support/smoke_base.gd"
## Combat chaining and weight: no Heavy is a dead end, a press made during a move is held for its window,
## a looping string is bounded and judged as a loop, and hits carry the authored weight.

const PLAYER := preload("res://game/player/player_combat.tscn")
const AHEAD := Vector3(-0.70710678, 0.0, -0.70710678)
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]

var _player: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("combat_chain_smoke")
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
	for id in WEAPONS:
		await _graph_and_weight(id)
		await _heavy_exits(id)
	await _held_press()
	await _loop_bound()
	_style_loops()
	_player.queue_free()
	floor.queue_free()
	await _frames(3)
	IsolatedUserConfig.end()
	_finish("COMBAT_CHAIN_SMOKE")

func _equip(id: StringName) -> ActionRunner:
	_key(KEY_K, false)
	_key(InputSettings.current_key("guard"), false)
	_player.reset_player()
	_player.set_loadout(WeaponRegistry.build_loadout([id, &"gauntlets" if id == &"katana" else &"katana"]))
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.facing = AHEAD
	await _frames(8)
	return _player.action_runner

func _action(id: StringName) -> CombatAction:
	for action in (_player.action_runner as ActionRunner).actions:
		if action.action_id == id:
			return action
	return null

## Ground heavies a player can end up in (the charge hold and the air moves are not attacks of their own).
func _heavies() -> Array[CombatAction]:
	var out: Array[CombatAction] = []
	for action in (_player.action_runner as ActionRunner).actions:
		if (WeaponDef.swing_role(action) == &"heavy" or action.tags.has(&"grapple")) and not action.tags.has(&"aerial") and not action.tags.has(&"charge"):
			out.append(action)
	return out

func _ticks(seconds: float) -> int:
	return ceili(seconds * 60.0 - 0.001)

func _graph_and_weight(id: StringName) -> void:
	await _equip(id)
	var def := WeaponRegistry.get_def(id)
	var opener := def.opener_id
	var heavies := _heavies()
	_check(not heavies.is_empty(), "%s: has ground heavies" % id)
	for action in heavies:
		var active_end := action.startup_seconds + action.active_seconds
		_check(action.follow_up_ids.has(opener) and action.queue_windows.size() == 1 and action.queue_windows[0].x >= active_end - 0.001,
			"%s: %s opens into %s only from recovery" % [id, action.action_id, opener])
		var stop := _ticks(float(action.payload[&"hitstop_seconds"]))
		if not action.multi_hit and not action.tags.has(&"grapple") and not action.tags.has(&"projectile") and id != &"bow":
			_check(stop >= 8, "%s: %s freezes 8 ticks or more (%d)" % [id, action.action_id, stop])
	if def.light_chain.size() > 1:
		var finisher := _action(def.light_chain[def.light_chain.size() - 1])
		_check(finisher.follow_up_ids.has(opener), "%s: light finisher opens into %s" % [id, opener])
		var stop := _ticks(float(finisher.payload[&"hitstop_seconds"]))
		_check(stop >= 5 and stop <= 6, "%s: light finisher freezes 5-6 ticks (%d)" % [id, stop])
	var dash := _action(def.dash_action_id)
	var after_dash := def.light_chain[mini(1, def.light_chain.size() - 1)]
	_check(dash.follow_up_ids.has(after_dash), "%s: dash attack opens into %s" % [id, after_dash])
	for light in def.light_chain:
		_check(float(_action(light).payload[&"knockback_speed_mps"]) >= 2.0, "%s: %s pushes at 2 m/s or more" % [id, light])

## Real keys: after every heavy (hit or whiff) Light and Launcher both start before the move would have ended.
func _heavy_exits(id: StringName) -> void:
	await _equip(id)
	var heavy_ids: Array[StringName] = []
	for action in _heavies():
		heavy_ids.append(action.action_id)
	var opener := WeaponRegistry.get_def(id).opener_id
	for heavy_id in heavy_ids:
		for key in [KEY_J, InputSettings.current_key("launcher")]:
			var runner := await _equip(id)
			runner.force_start(heavy_id)
			var action := runner.current_action
			var length := _ticks(action.startup_seconds + action.active_seconds + action.recovery_seconds)
			# Pressed on the first tick: the press has to wait out the whole swing.
			await physics_frame
			_tap(key)
			var instance := runner.instance_id
			var at := 1
			while runner.instance_id == instance and runner.current_action != null and at < length + 4:
				await physics_frame
				at += 1
			var expected := opener if key == KEY_J else &"launcher"
			_check(runner.current_action_id == expected and at < length,
				"%s: %s -> %s from recovery (got %s at %d of %d)" % [id, heavy_id, expected, runner.current_action_id, at, length])

func _held_press() -> void:
	var runner := await _equip(&"katana")
	# Dodge, guard and damage each drop the held swing.
	for how in ["dodge", "guard", "damage"]:
		runner = await _equip(&"katana")
		runner.force_start(&"heavy_neutral")
		await _frames(2)
		_tap(KEY_J)
		await _frames(2)
		_check(runner.get_buffered_action() == &"attack", "%s: press is held during the swing" % how)
		if how == "dodge":
			_tap(InputSettings.current_key("dodge"))
		elif how == "guard":
			_key(InputSettings.current_key("guard"), true)
		else:
			_player.receive_enemy_attack({"damage": 5.0, "attacker_position": Vector3(2, 0, 2), "attacker_id": 9})
		await _frames(3)
		_check(runner.get_buffered_action() == &"", "%s: held press is dropped" % how)
		_key(InputSettings.current_key("guard"), false)
		await _frames(60)
		_check(runner.current_action == null or runner.current_action_id != &"light_opener", "%s: no late swing afterwards" % how)
	await _early_press_outlasts_long_moves()
	# A press older than the hold limit does not fire.
	runner = await _equip(&"gauntlets")
	runner.hold_ticks = 24
	runner.force_start(&"gauntlets_heavy_dive")
	await _frames(1)
	_tap(KEY_J)
	await _frames(30)
	_check(runner.get_buffered_action() == &"" and String(runner.last_decision.get("reason", "")) == "buffer_expired",
		"a press older than the hold limit expires (%s)" % runner.last_decision.get("reason", ""))

## A press on the first tick of any move outlasts the wait for its window, hitstop included.
func _early_press_outlasts_long_moves() -> void:
	for id in WEAPONS:
		var runner := await _equip(id)
		for action in runner.actions:
			if action.queue_windows.is_empty() or action.follow_up_ids.is_empty():
				continue
			var wait := _ticks(action.queue_windows[0].x) + action.hit_windows.size() * _ticks(float(action.payload.get(&"hitstop_seconds", 0.0)))
			_check(wait < runner.hold_ticks, "%s: %s opens %d ticks in, inside the %d-tick hold" % [id, action.action_id, wait, runner.hold_ticks])
	# The longest one for real: the twin blades orbit, freezing on each of its four hits.
	var orbit := await _equip(&"twin_blades")
	orbit.force_start(&"twin_blades_heavy_orbit")
	await _frames(1)
	_tap(KEY_J)
	var freezes := 0
	for i in 100:
		if orbit.current_action_id != &"twin_blades_heavy_orbit":
			break
		if freezes < 4 and orbit.elapsed_ticks >= 12 + freezes * 12:
			freezes += 1
			_player.melee_hitbox.local_hitstop.request(0.05, Engine.get_physics_frames())
		await physics_frame
	_check(freezes == 4 and orbit.current_action_id == &"twin_blades_light_1",
		"a Light pressed early in the frozen orbit still follows it (%s after %d freezes)" % [orbit.current_action_id, freezes])

## Mashing cannot loop for ever: at most `max_chain_restarts` follow-ups back into the opener before the runner
## has to finish a move and start again from neutral.
func _loop_bound() -> void:
	for id in WEAPONS:
		for pattern in ["J", "JJK", "K"]:
			var runner := await _equip(id)
			var opener := WeaponRegistry.get_def(id).opener_id
			var seen := runner.instance_id
			var restarts := 0
			var worst := 0
			var neutral := 0
			var presses := 0
			for tick in 900:
				if tick % 6 == 0:
					_tap(KEY_J if pattern[presses % pattern.length()] == "J" else KEY_K)
					presses += 1
				await physics_frame
				if runner.instance_id == seen:
					continue
				seen = runner.instance_id
				var reason := String(runner.last_decision.get("reason", ""))
				if reason in ["opener", "neutral_heavy"]:
					neutral += 1
					restarts = 0
				elif reason == "buffered_follow_up" and runner.current_action_id == opener:
					restarts += 1
					worst = maxi(worst, restarts)
			_check(worst <= runner.max_chain_restarts, "%s %s: %d restarts before neutral" % [id, pattern, worst])
			_check(neutral > 1 or pattern == "K", "%s %s: the string returns to neutral (%d)" % [id, pattern, neutral])

## The new loops earn as repetition, not as variety.
func _style_loops() -> void:
	for chain: Array in [[&"light_opener", &"light_follow", &"light_finish"], [&"heavy_neutral", &"light_opener"],
			[&"light_opener", &"katana_heavy_sweep_spin"]]:
		var meter := StyleMeter.new()
		var peak := 0
		for tick in 60 * 180:
			meter.advance(1)
			if tick % 30 == 0:
				meter.record(&"hit", chain[(tick / 30) % chain.size()], &"same")
			peak = maxi(peak, meter.rank_index)
		_check(peak < 4, "%s repeated never reaches S (peak %d)" % [chain, peak])
