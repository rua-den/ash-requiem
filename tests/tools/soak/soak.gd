extends SceneTree
## P7-F05 soak driver. Takes minutes, so it is not a smoke: run it through scripts/run_soak.py.
## Self-contained on purpose (no preload of res://tests), so it also runs against the exported pack:
##   godot --headless --fixed-fps 60 --main-pack <AshRequiem.exe> --script <this file> -- mode=lab seconds=480
## mode=lab: full three-wave clears through real hits, weapon rotating, then mid-fight restarts and, every
## other cycle, a trip through the main menu. mode=endless: one unbroken Endless session, real hits.
## mode=endless_fast: waves are force-killed to reach a high wave count. Prints "SOAK {json}" samples.

const ARENA := "res://game/playtest/playtest_arena.tscn"
const MENU := "res://game/ui/main_menu.tscn"
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const RUN_LIMIT_TICKS := 60 * 60 * 10

var _mode := "lab"
var _seconds := 480.0
var _first_weapon := 0
var _start_ms := 0
var _ticks := 0
var _runs := 0
var _restarts := 0
var _menu_trips := 0
var _arena: Node
var _player: Node3D
var _problems: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"mode": _mode = pair[1]
			"seconds": _seconds = float(pair[1])
			"weapon": _first_weapon = int(pair[1])
	call_deferred("_run")


func _run() -> void:
	_start_ms = Time.get_ticks_msec()
	seed(4242)
	if _mode == "lab":
		await _lab()
	else:
		await _endless()
	Node.print_orphan_nodes()
	print("SOAK_DONE mode=%s wall=%.0f sim=%.0f runs=%d restarts=%d menu_trips=%d problems=%s" % [_mode, _wall(),
		_ticks / 60.0, _runs, _restarts, _menu_trips, str(_problems)])
	quit(1 if not _problems.is_empty() else 0)


func _wall() -> float:
	return (Time.get_ticks_msec() - _start_ms) / 1000.0


func _tick() -> void:
	await physics_frame
	_ticks += 1


func _wait(count: int) -> void:
	for i in count:
		await _tick()


func _sample(tag: String, extra: Dictionary = {}) -> void:
	var row := {"tag": tag, "wall": snappedf(_wall(), 0.1), "sim": _ticks / 60, "runs": _runs, "restarts": _restarts,
		"mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))}
	row.merge(extra)
	print("SOAK " + JSON.stringify(row))


func _session(endless: bool) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = endless
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 4242
	paused = false


func _adopt(arena: Node) -> void:
	_arena = arena
	_player = arena.get("player") as Node3D
	_player.set("max_health", 999999.0)
	_player.set("health", 999999.0)


## Waits for a ready arena other than `old` to become the current scene.
func _wait_arena(old: Node) -> bool:
	for i in 600:
		await _tick()
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			_adopt(current_scene)
			return true
	_problems.append("no fresh arena after restart %d" % _restarts)
	return false


func _open(endless: bool) -> bool:
	_session(endless)
	var old := current_scene
	change_scene_to_file(ARENA)
	return await _wait_arena(old)


func _equip(weapon: StringName) -> void:
	if not bool(_player.call("set_loadout", WeaponRegistry.build_loadout([weapon]))):
		_problems.append("cannot equip %s" % weapon)


func _key(code: int) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code as Key
		event.keycode = code as Key
		event.pressed = pressed
		_player.collector.accept_input_event(event)


## Same script bot as the encounter_clear smokes: step to the nearest enemy and attack.
func _bot(weapon: StringName, tick: int) -> void:
	var nearest: Node3D = null
	var best := INF
	for enemy: Node3D in _arena.get("grunts"):
		var distance: float = enemy.global_position.distance_to(_player.motor.global_position)
		if distance < best:
			best = distance
			nearest = enemy
	if nearest == null:
		return
	var off: Vector3 = nearest.global_position - _player.motor.global_position
	off.y = 0.0
	var reach := 7.0 if weapon == &"bow" else 2.0
	var dir := off.normalized() if off.length() > 0.01 else Vector3.FORWARD
	if _player.action_runner.current_action == null and _player.motor.is_on_floor():
		if off.length() > reach or off.length() < 0.7:
			var at: Vector3 = nearest.global_position - dir * (reach * 0.65)
			_player.motor.global_position = Vector3(clampf(at.x, -10.0, 10.0), _player.motor.global_position.y, clampf(at.z, -10.0, 10.0))
			_player.motor.velocity = Vector3.ZERO
			_player.motor.reset_physics_interpolation()
		_player.motor.facing = dir
	if tick % 90 == 45:
		_key(KEY_K)
	elif tick % 9 == 0:
		_key(KEY_J)


func _lab() -> void:
	if not await _open(false):
		return
	var cycle := 0
	while _wall() < _seconds:
		var weapon: StringName = WEAPONS[(_first_weapon + cycle) % WEAPONS.size()]
		await _wait(120)
		_sample("fresh", {"weapon": weapon})
		_equip(weapon)
		var tick := 0
		while tick < RUN_LIMIT_TICKS and not bool(_arena.get("finished")) and _wall() < _seconds:
			_bot(weapon, tick)
			await _tick()
			tick += 1
			if tick % 1800 == 0:
				_sample("fight", {"wave": _arena.get("wave")})
		if not bool(_arena.get("finished")):
			if tick >= RUN_LIMIT_TICKS:
				_problems.append("%s run did not finish in 10 simulated minutes" % weapon)
			break
		_runs += 1
		await _wait(120)
		_sample("results", {"weapon": weapon, "clear_s": tick / 60, "kills": _arena.get("kills")})
		# Replay from Results, then two restarts in the middle of a fight.
		var old := _arena
		(_arena.get("results") as AshResultsScreen).restart_requested.emit()
		_restarts += 1
		if not await _wait_arena(old):
			return
		for i in 2:
			_equip(weapon)
			for t in 600:
				_bot(weapon, t)
				await _tick()
			old = _arena
			_arena.call("restart")
			_restarts += 1
			if not await _wait_arena(old):
				return
		if cycle % 2 == 1:
			change_scene_to_file(MENU)
			await _wait(120)
			_menu_trips += 1
			if not await _open(false):
				return
		cycle += 1


func _endless() -> void:
	if not await _open(true):
		return
	var fast := _mode == "endless_fast"
	var weapon: StringName = WEAPONS[_first_weapon % WEAPONS.size()]
	_equip(weapon)
	var seen_wave := 0
	var wave_tick := 0
	var tick := 0
	var last_sample_wall := 0.0
	while _wall() < _seconds:
		var wave := int(_arena.get("wave"))
		if wave != seen_wave:
			seen_wave = wave
			wave_tick = tick
		if tick - wave_tick == 60 and wave > 0:
			# Endless waves grow, so object counts are read together with the number of live enemies.
			_sample("wave", {"wave": wave, "alive": (_arena.get("grunts") as Array).size(),
				"pooled": (_arena.get("_pool") as AshEnemyPool)._all.size(), "kills": _arena.get("kills")})
			last_sample_wall = _wall()
		elif _wall() - last_sample_wall > 30.0:
			_sample("periodic", {"wave": wave, "alive": (_arena.get("grunts") as Array).size()})
			last_sample_wall = _wall()
		if bool(_arena.get("finished")):
			_problems.append("Endless finished at wave %d" % wave)
			return
		if fast:
			if tick - wave_tick == 90:
				for enemy: Node in (_arena.get("grunts") as Array).duplicate():
					(enemy.get_node("HitReceiver") as HitReceiver).apply_damage({"damage": 100000.0, "style_event": "probe"})
		else:
			_bot(weapon, tick)
		if tick - wave_tick > RUN_LIMIT_TICKS:
			_problems.append("Endless wave %d not cleared in 10 simulated minutes" % wave)
			return
		await _tick()
		tick += 1
