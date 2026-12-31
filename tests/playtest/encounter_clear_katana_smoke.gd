extends "res://tests/playtest/support/issen_arena_harness.gd"

## P7-F02/F03: the authored three-wave Combat Lab is cleared through real hits with every weapon (no forced
## deaths), ending in a Victory whose numbers match what happened. The bot cannot die, steps straight to the
## nearest enemy and presses attack, so the clear times printed are a floor for a script, not a human time.
## A burster the bot leaves to burst by itself pays no kill, so the kill count is the 40 spawns less those.

const LIMIT_TICKS := 60 * 60 * 10


## The weapon this file covers. Each other weapon has its own encounter_clear_*_smoke that overrides this, so no
## single smoke gets near the runner's per-smoke timeout.
func _weapons() -> Array[StringName]:
	return [&"katana"]


func _run() -> void:
	IsolatedUserConfig.begin("encounter_clear_weapons_%s" % _weapons()[0])
	for weapon in _weapons():
		await _clear(weapon)
	IsolatedUserConfig.end()
	_finish("ENCOUNTER_CLEAR_WEAPONS")


func _clear(weapon: StringName) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 4242
	seed(4242)
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_player = _arena.get("player") as Node3D
	input_target = _player
	_player.set("max_health", 999999.0)
	_player.set("health", 999999.0)
	_check(bool(_player.call("set_loadout", WeaponRegistry.build_loadout([weapon]))), "%s: equipped" % weapon)
	var hits := {}
	var ticks := 0
	var spawned := {}
	var waves: Array[int] = []
	var burned := [0]
	while ticks < LIMIT_TICKS and not bool(_arena.get("finished")):
		var nearest: Node3D = null
		for enemy: Node3D in _arena.get("grunts"):
			var id := enemy.get_instance_id()
			if not spawned.has(id):
				spawned[id] = true
				enemy.connect("hit_taken", func(_e: Node, event: Dictionary) -> void:
					var move := String(event.get("style_event", ""))
					hits[move] = int(hits.get(move, 0)) + 1)
				enemy.connect("died", func(dead: Node) -> void:
					if dead.has_meta(AshBurster.SELF_BURST):
						burned[0] += 1)
			if nearest == null or _offset(enemy).length() < _offset(nearest).length():
				nearest = enemy
		var wave := int(_arena.get("wave"))
		if wave > 0 and (waves.is_empty() or waves[-1] != wave):
			waves.append(wave)
		if nearest != null:
			_approach(weapon, nearest, ticks)
		await physics_frame
		ticks += 1
	var summary: Dictionary = _arena.get("_last_summary")
	var built: int = (_arena.get("_pool") as AshEnemyPool)._all.size()
	var encounter: AshEncounterDef = _arena.get("encounter")
	var pairs := 0
	for kind: StringName in encounter.scenes:
		pairs += encounter.pool_size(kind)
	_check(built == _arena.GRUNT_POOL + _arena.ELITE_POOL + _arena.CASTER_POOL + pairs, "%s: the prewarmed pool covers every spawn (%d built)" % [weapon, built])
	var paid: int = 40 - int(burned[0])
	print("clear %-12s %6.1f s, waves %s, kills %d, rank %s, combo %d, moves %s" % [weapon, ticks / 60.0, str(waves),
		int(_arena.get("kills")), str(summary.get("rank", "-")), int(summary.get("max_combo", 0)), str(hits)])
	_check(bool(_arena.get("finished")) and summary.get("outcome") == "VICTORY", "%s: the encounter completes (%.0f s)" % [weapon, ticks / 60.0])
	_check(waves == [1, 2, 3], "%s: waves in order %s" % [weapon, str(waves)])
	_check(summary.get("kills") == paid and int(burned[0]) <= 1 and (_arena.get("grunts") as Array).is_empty(), "%s: %d kills (%d self-burst) and nobody left" % [weapon, paid, burned[0]])
	_check(absf(float(summary.get("time", 0.0)) - ticks / 60.0) < 1.0, "%s: the reported clear time is the simulated time (%.1f / %.1f)" % [weapon, float(summary.get("time", 0.0)), ticks / 60.0])
	for i in 6:
		await process_frame
	var results: AshResultsScreen = _arena.get("results")
	_check(results.visible and String(results.rows["kills"].text) == str(paid), "%s: Results shows the run" % weapon)
	var strays := _arena.get_children().filter(func(child: Node) -> bool: return child is AshCasterBolt or child is BowArrow)
	await _frames(180)
	strays = _arena.get_children().filter(func(child: Node) -> bool: return child is AshCasterBolt or child is BowArrow)
	_check(strays.is_empty(), "%s: no bolt or arrow keeps flying behind Results (%d)" % [weapon, strays.size()])
	await _close_arena()


## Steps to the target when out of reach (the bow keeps its distance) and attacks.
func _approach(weapon: StringName, target: Node3D, tick: int) -> void:
	var off := _offset(target)
	var reach := 7.0 if weapon == &"bow" else 2.0
	var dir := off.normalized() if off.length() > 0.01 else Vector3.FORWARD
	if _player.action_runner.current_action == null and _player.motor.is_on_floor():
		if off.length() > reach or off.length() < 0.7:
			var at: Vector3 = target.global_position - dir * (reach * 0.65)
			_place_player(Vector3(clampf(at.x, -10.0, 10.0), 0.0, clampf(at.z, -10.0, 10.0)), dir)
		else:
			_player.motor.facing = dir
	if tick % 90 == 45:
		_tap(KEY_K)
	elif tick % 9 == 0:
		_tap(KEY_J)
