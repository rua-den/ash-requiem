extends SceneTree

# Headless physics-tick cost benchmark (not a smoke).
#   godot --headless --fixed-fps 60 --path . --script res://tests/tools/diagnostics/physics_tick_bench.gd -- [ticks] [attribute|-] [weapon_a,weapon_b] [grunts]
# `grunts` keeps that many live enemies around the player (default: the mode's own spawns), like a late wave.
# Drives the playtest arena (1 grunt) with a scripted bot and reports the wall time of the physics step (physics_frame to process_frame)
# (median / mean / p90 / max, ms). With "attribute" it re-runs with each physics-processing script class switched
# off in turn and prints the per-class cost (baseline minus variant), to find the biggest per-tick offenders.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"

var arena: Node
var player: Node
var _held: Dictionary = {}
var _by_state: Dictionary = {}
var _keep_grunts := 0
var _state_worst: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _key_for(action: StringName) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return (e as InputEventKey).physical_keycode
	return KEY_NONE

func _set_key(code: int, down: bool) -> void:
	if code == KEY_NONE or bool(_held.get(code, false)) == down:
		return
	_held[code] = down
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = down
	Input.parse_input_event(ev)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var ticks := int(args[0]) if args.size() > 0 else 900
	var attribute := args.size() > 1 and String(args[1]) == "attribute"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING # one grunt at a time, like the logged session
	PlaytestSession.intro_seen = true
	IsolatedUserConfig.begin("physics_tick_bench")
	var weapons := String(args[2]).split(",") if args.size() > 2 else PackedStringArray(["twin_blades", "katana"])
	WeaponRegistry.save_loadout(Array(weapons))
	_keep_grunts = int(args[3]) if args.size() > 3 else 0
	arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 120:
		await physics_frame
	player = arena.player
	var misses_before := AshHitSpark.pool_misses
	var base := await _measure(ticks)
	print("BENCH spark_pool_misses_during_run ", AshHitSpark.pool_misses - misses_before)
	print("BENCH baseline ", _fmt(base))
	for k in _by_state:
		print("BENCH state %-10s ticks=%4d mean_phys_ms=%.2f worst_ms=%.2f" % [k, _by_state[k][0], _by_state[k][1] / _by_state[k][0], float(_state_worst.get(k, 0.0))])
	_by_state.clear()
	if attribute:
		var by_script: Dictionary = {}
		for n in arena.find_children("*", "Node", true, false):
			if n.is_physics_processing() and n.get_script() != null:
				var p: String = (n.get_script() as Script).resource_path
				if not by_script.has(p):
					by_script[p] = []
				by_script[p].append(n)
		var rows: Array = []
		for p in by_script:
			for n in by_script[p]:
				n.set_physics_process(false)
			var r := await _measure(ticks / 2)
			for n in by_script[p]:
				if is_instance_valid(n):
					n.set_physics_process(true)
			rows.append([float(base.phys.mean) - float(r.phys.mean), p, by_script[p].size()])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for r in rows:
			print("ATTR %+.3f ms  x%d  %s" % [r[0], r[2], r[1]])
	for code in _held.keys():
		_set_key(code, false)
	quit(0)

func _fmt(d: Dictionary) -> String:
	return "PHYS " + _fmt1(d.phys) + " | PROC " + _fmt1(d.proc)

func _fmt1(s: Dictionary) -> String:
	return "median=%.2f mean=%.2f p90=%.2f max=%.2f ticks=%d" % [s.median, s.mean, s.p90, s.max, s.n]

func _top_up_grunts() -> void:
	while arena.grunts.size() < _keep_grunts:
		var angle := randf() * TAU
		arena.spawn_enemy(&"grunt", player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 4.0)

func _drive(i: int) -> void:
	if _keep_grunts > 0 and i % 30 == 0:
		_top_up_grunts()
	player.set("health", 100000.0)
	player.set("max_health", 100000.0)
	var up := _key_for(&"move_up")
	var atk := _key_for(&"attack")
	var heavy := _key_for(&"heavy_attack")
	var dodge := _key_for(&"dodge")
	var left := _key_for(&"move_left")
	var jump := _key_for(&"jump")
	_set_key(up, (i / 120) % 2 == 0)
	if i % 20 == 0:
		_set_key(atk, true)
	elif i % 20 == 3:
		_set_key(atk, false)
	_set_key(left, (i / 90) % 3 == 1)
	_set_key(heavy, i % 97 > 90)
	_set_key(dodge, i % 131 > 127)
	if i % 150 == 40:
		_set_key(jump, true)
	elif i % 150 == 44:
		_set_key(jump, false)

func _measure(ticks: int) -> Dictionary:
	var phys: Array = []
	var proc: Array = []
	await physics_frame
	for i in ticks:
		_drive(i)
		var t0 := Time.get_ticks_usec()
		await process_frame # physics_frame fires before the step's node callbacks, process_frame right after them
		var t1 := Time.get_ticks_usec()
		await physics_frame # the process phase ends before the next frame's physics step
		var t2 := Time.get_ticks_usec()
		phys.append(float(t1 - t0) / 1000.0)
		var state: String = player.get_state_label() if player.has_method("get_state_label") else "?"
		var bucket: Array = _by_state.get(state.split(":")[0], [0, 0.0])
		bucket[0] += 1
		bucket[1] += float(t1 - t0) / 1000.0
		_by_state[state.split(":")[0]] = bucket
		_state_worst[state.split(":")[0]] = maxf(float(_state_worst.get(state.split(":")[0], 0.0)), float(t1 - t0) / 1000.0)
		proc.append(float(t2 - t1) / 1000.0)
	return {"phys": _stats(phys), "proc": _stats(proc)}

func _stats(samples: Array) -> Dictionary:
	samples.sort()
	var sum := 0.0
	for s in samples:
		sum += float(s)
	return {"median": samples[samples.size() / 2], "mean": sum / samples.size(), "p90": samples[int(samples.size() * 0.9)], "max": samples[-1], "n": samples.size()}
