extends "res://tests/playtest/support/issen_arena_harness.gd"

## P7-F01/F03: restart from the awkward moments, many times over, and a long Endless session. Each fresh arena
## must play (move, attack, normal clock) and the engine's object, node and orphan counts must not creep.

const CYCLES := 18
const CASES: Array[String] = ["mid_slam", "held_keys", "slow_motion", "bolts_in_flight", "defeat_retry", "victory_replay"]
const ENDLESS_WAVES := 30

var _counts: Dictionary = {}


func _run() -> void:
	IsolatedUserConfig.begin("arena_restart_soak")
	await _restart_cycles()
	await _endless_session()
	IsolatedUserConfig.end()
	_finish("ARENA_RESTART_SOAK")


func _boot(endless: bool) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = endless
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 4242
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_adopt(_arena)


func _adopt(arena: Node3D) -> void:
	_arena = arena
	_player = arena.get("player") as Node3D
	input_target = _player
	_player.set("max_health", 999999.0)
	_player.set("health", 999999.0)


func _wait_fresh(old: Node) -> bool:
	for i in 60:
		await physics_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			_adopt(current_scene as Node3D)
			return true
	return false


func _until(condition: Callable, ticks: int) -> bool:
	for i in ticks:
		if condition.call():
			return true
		await physics_frame
	return condition.call()


## Puts the run into the named awkward state; true when it really got there.
func _dirty(case: String) -> bool:
	if not await _until(func() -> bool: return not (_arena.get("grunts") as Array).is_empty(), 300):
		return false
	var target := (_arena.get("grunts") as Array)[0] as Node3D
	_place_player(target.global_position + Vector3(0.0, 0.0, 1.4))
	_tap(KEY_J)
	await _frames(20)
	match case:
		"mid_slam":
			_tap(KEY_SPACE)
			await _frames(12)
			_tap(KEY_I)
			return await _until(func() -> bool: return _player._aerial.slam_active, 30)
		"held_keys":
			for code: int in [KEY_W, KEY_J, KEY_L]:
				_key(code, true)
			await _frames(10)
			return true
		"slow_motion":
			var made := _arena.call("spawn_enemy", &"grunt", _player.motor.global_position + Vector3(0.0, 0.0, -1.4)) as Node3D
			if not await _until(func() -> bool: return bool(made.call("get_threat").get("in_cue", false)), 900):
				return false
			_place_player(made.global_position + Vector3(0.0, 0.0, 1.4))
			_tap(KEY_F)  # True Issen is the Dodge press inside the cue
			return await _until(func() -> bool: return Engine.time_scale < 1.0, 20)
		"bolts_in_flight":
			_arena.call("spawn_enemy", &"caster", Vector3(0.0, 0.0, -7.0))
			return await _until(func() -> bool: return _arena.get_children().any(func(c: Node) -> bool: return c is AshCasterBolt), 600)
		"defeat_retry":
			_player.died.emit()
			return await _until(func() -> bool: return (_arena.get("results") as AshResultsScreen).visible, 30)
		"victory_replay":
			_arena.call("_on_encounter_completed")
			return await _until(func() -> bool: return (_arena.get("results") as AshResultsScreen).visible, 30)
	return false


func _sample() -> Dictionary:
	return {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))}


func _restart_cycles() -> void:
	_boot(false)
	await _until(func() -> bool: return bool(_arena.get("ready_ok")), 240)
	var samples: Array[Dictionary] = []
	for cycle in CYCLES:
		var case: String = CASES[cycle % CASES.size()]
		var tag := "cycle %d (%s)" % [cycle + 1, case]
		# A fresh run plays: the clock is normal, the fighter walks and attacks.
		await _frames(30)
		var from: Vector3 = _player.motor.global_position
		_key(KEY_W, true)
		await _frames(12)
		_key(KEY_W, false)
		_check(not paused and Engine.time_scale == 1.0 and _player.motor.global_position.distance_to(from) > 0.3, "%s: the fresh run is not paused or slowed and moves (%.2f m)" % [tag, _player.motor.global_position.distance_to(from)])
		await _frames(20)
		_tap(KEY_J)
		_check(await _until(func() -> bool: return _player.action_runner.current_action != null, 10), tag + ": attack input is live")
		_check(int(_arena.get("kills")) == 0 and not bool(_arena.get("finished")) and not (_arena.get("results") as AshResultsScreen).visible
			and (_arena.get("style_meter") as StyleMeter).points <= 30.0, tag + ": no leftover kills, Results or style")
		# Settle, then count the same moment of every run.
		await _frames(90)
		samples.append(_sample())
		_check(await _dirty(case), tag + ": reached the state to restart from")
		var old := _arena
		if case == "defeat_retry":
			(_arena.get("results") as AshResultsScreen).retry_requested.emit()
		elif case == "victory_replay":
			(_arena.get("results") as AshResultsScreen).restart_requested.emit()
		else:
			_arena.call("restart")
		_check(await _wait_fresh(old), tag + ": a fresh arena comes up")
		for code: int in [KEY_W, KEY_J, KEY_L]:
			_key(code, false)
	# The first pass through the cases warms caches; after that the counts must hold.
	var base: Dictionary = samples[CASES.size()]
	var last: Dictionary = samples[CYCLES - 1 - CYCLES % CASES.size()] if CYCLES % CASES.size() != 0 else samples[CYCLES - CASES.size()]
	print("restart soak: after warm-up %s, %d cycles later %s" % [str(base), CYCLES - CASES.size() * 2, str(last)])
	_check(last.orphans <= base.orphans, "restarts leave no orphan nodes (%d -> %d)" % [base.orphans, last.orphans])
	_check(absi(last.nodes - base.nodes) <= 20, "node count holds across restarts (%d -> %d)" % [base.nodes, last.nodes])
	_check(last.objects - base.objects <= 100, "object count holds across restarts (%d -> %d)" % [base.objects, last.objects])
	_check(last.resources - base.resources <= 20, "resource count holds across restarts (%d -> %d)" % [base.resources, last.resources])
	await _close_arena()


func _endless_session() -> void:
	_boot(true)
	await _until(func() -> bool: return bool(_arena.get("ready_ok")), 240)
	var pool: AshEnemyPool = _arena.get("_pool")
	var rows: Array[Dictionary] = []
	for n in ENDLESS_WAVES:
		var wave := n + 1
		if not await _until(func() -> bool: return int(_arena.get("wave")) == wave and not (_arena.get("grunts") as Array).is_empty(), 600):
			break
		await _frames(20)
		for enemy: Node in (_arena.get("grunts") as Array).duplicate():
			(enemy.get_node("HitReceiver") as HitReceiver).apply_damage({"damage": 100000.0, "style_event": "probe"})
		await _frames(100)  # dissolve finished, the next wave not yet due
		var row := _sample()
		row["pooled"] = pool._all.size()
		rows.append(row)
	_check(rows.size() == ENDLESS_WAVES, "%d Endless waves spawn and clear (%d)" % [ENDLESS_WAVES, rows.size()])
	if rows.size() == ENDLESS_WAVES:
		var mid: Dictionary = rows[ENDLESS_WAVES / 2]
		var end: Dictionary = rows.back()
		print("endless: wave %d %s, wave %d %s" % [ENDLESS_WAVES / 2 + 1, str(mid), ENDLESS_WAVES, str(end)])
		# Endless also prewarms every kind of endless_variety.tres: nothing is built beyond the prewarm.
		var variety := load("res://game/playtest/endless_variety.tres") as EndlessVariety
		var prewarmed: int = _arena.GRUNT_POOL + _arena.ELITE_POOL
		for kind: StringName in [&"lancer", &"burster", &"caster", &"assassin"]:
			prewarmed += variety.pool_size(kind)
		_check(end.pooled == mid.pooled and end.pooled <= prewarmed, "the enemy pool stops growing (%d -> %d)" % [mid.pooled, end.pooled])
		_check(absi(end.nodes - mid.nodes) <= 30, "node count holds over a long session (%d -> %d)" % [mid.nodes, end.nodes])
		_check(end.objects - mid.objects <= 150, "object count holds over a long session (%d -> %d)" % [mid.objects, end.objects])
		# Short-lived effects make single samples wobble by a few, so compare the two halves' peaks.
		var peak := func(part: Array) -> int:
			return part.reduce(func(high: int, row: Dictionary) -> int: return maxi(high, row.orphans), 0)
		var first: int = peak.call(rows.slice(0, ENDLESS_WAVES / 2))
		var second: int = peak.call(rows.slice(ENDLESS_WAVES / 2))
		_check(second <= first, "no orphan nodes pile up (peak %d in the first half, %d in the second)" % [first, second])
	await _close_arena()
