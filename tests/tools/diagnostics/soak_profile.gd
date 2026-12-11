extends SceneTree

# Windowed soak profiler (not a smoke). Do NOT use --headless: rendering cost is the point.
#   godot --path . --resolution 1600x900 --script res://tests/tools/diagnostics/soak_profile.gd -- [character] [weapon_a] [weapon_b] [seconds] [mode] [flags: noswitch,noability,detail]
# character: ronin|kagari|nokori (default ronin); weapons default katana+gauntlets; seconds default 180;
# mode: play (waves, default) or training (one grunt at a time).
# Flags fxlow|fxnormal|fxhigh force the visual quality preset (AshEnvQuality); noaa disables MSAA/FXAA.
# A scripted bot walks to the nearest enemy, chains attacks, dodges, guards, switches weapon and
# fires the character ability. Every 5 s it prints fps/node/object/draw/process counts; every frame
# over 33 ms is logged with what changed that frame (spawn, kill, node delta).

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const REPORT_EVERY := 5.0
const SLOW_MS := 33.0

var arena: Node
var player: Node
var _held: Dictionary = {}
var _t := 0.0
var _next_report := REPORT_EVERY
var _last_nodes := 0
var _last_grunts := 0
var _last_kills := 0
var _last_ms := 16.0
var _frame_count := 0
var _slow_count := 0
var _worst := 0.0
var _fps_samples: Array = []
var _script_t := {"attack": 0.0, "heavy": 3.0, "dodge": 4.0, "guard": 6.0, "switch": 7.0, "ability": 10.0}
var _guard_until := 0.0
var _duration := 180.0
var _buckets: Dictionary = {} # "slotN/state-class" -> [frames, sum_frame_ms, sum_process_ms]
var _gpu_sum := 0.0
var _cpu_sum := 0.0
var _probe_flags := ""
var _detail := false
var _do_switch := true
var _do_ability := true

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

func _tap(code: int) -> void:
	_set_key(code, true)
	create_timer(0.06).timeout.connect(func() -> void: _set_key(code, false))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var character := String(args[0]) if args.size() > 0 else "ronin"
	var wa := String(args[1]) if args.size() > 1 else "katana"
	var wb := String(args[2]) if args.size() > 2 else "gauntlets"
	_duration = float(args[3]) if args.size() > 3 else 180.0
	var mode := String(args[4]) if args.size() > 4 else "play"
	# Optional 6th arg: flags like "noswitch", "noability" (isolate one weapon / character kit).
	var flags := String(args[5]) if args.size() > 5 else ""
	_do_switch = not flags.contains("noswitch")
	_do_ability = not flags.contains("noability")
	_detail = flags.contains("detail") # buckets per exact action id instead of state class
	_probe_flags = flags
	for lv in 3: # "fxlow" / "fxnormal" / "fxhigh": force the environment quality preset
		if flags.contains(["fxlow", "fxnormal", "fxhigh"][lv]):
			AshEnvQuality.forced_level = lv
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING if mode == "training" else PlaytestSession.Mode.PLAY
	IsolatedUserConfig.begin("soak_profile")
	CharacterRegistry.select(StringName(character))
	WeaponRegistry.save_loadout([wa, wb])
	var t0 := Time.get_ticks_usec()
	arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 5:
		await process_frame
	print("SOAK load_ms ", snappedf(float(Time.get_ticks_usec() - t0) / 1000.0, 0.1))
	player = arena.player
	print("SOAK start char=", character, " weapons=", wa, "+", wb, " mode=", mode, " duration=", _duration)
	for i in 90:
		await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	_apply_probe_flags()
	if flags.contains("noaa"):
		root.msaa_3d = Viewport.MSAA_DISABLED
		root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_last_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_t = 0.0
	while _t < _duration:
		var t := Time.get_ticks_usec()
		await process_frame
		var ms := float(Time.get_ticks_usec() - t) / 1000.0
		_on_frame(ms)
	for code in _held.keys():
		_set_key(code, false)
	print("SOAK done frames=", _frame_count, " slow_frames(>33ms)=", _slow_count, " worst_ms=", snappedf(_worst, 0.1), " kills=", arena.kills)
	_print_buckets()
	quit(0)

## GPU feature toggles to find what the GPU time goes to: nossao, noglow, noshadow, nofog, noparticles.
func _apply_probe_flags() -> void:
	for we in arena.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (we as WorldEnvironment).environment
		if env == null:
			continue
		if _probe_flags.contains("nossao"):
			env.ssao_enabled = false
		if _probe_flags.contains("noglow"):
			env.glow_enabled = false
		if _probe_flags.contains("nofog"):
			env.fog_enabled = false
	if _probe_flags.contains("noshadow"):
		for l in arena.find_children("*", "Light3D", true, false):
			(l as Light3D).shadow_enabled = false
	if _probe_flags.contains("noparticles"):
		for p in arena.find_children("*", "GPUParticles3D", true, false):
			(p as GPUParticles3D).emitting = false
			(p as GPUParticles3D).visible = false

func _nearest() -> Node3D:
	var best: Node3D = null
	var bd := INF
	var p: Vector3 = player.motor.global_position
	for g in arena.grunts:
		if is_instance_valid(g) and not (g.has_method("is_dead") and g.is_dead()):
			var d := p.distance_to((g as Node3D).global_position)
			if d < bd:
				bd = d
				best = g
	return best

func _on_frame(ms: float) -> void:
	var dt := minf(ms / 1000.0, 0.1)
	_t += dt
	_frame_count += 1
	_worst = maxf(_worst, ms)
	_fps_samples.append(ms)
	var vp := root.get_viewport_rid()
	_gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_cpu_sum += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	# Keep the bot alive and measuring.
	player.set("health", 100000.0)
	player.set("max_health", 100000.0)
	_drive()
	_bucket(ms)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var grunts: int = arena.grunts.size()
	if ms > SLOW_MS:
		_slow_count += 1
		var what: Array = []
		if grunts > _last_grunts:
			what.append("spawn+%d" % (grunts - _last_grunts))
		if arena.kills > _last_kills:
			what.append("kill+%d" % (arena.kills - _last_kills))
		if nodes != _last_nodes:
			what.append("nodes%+d" % (nodes - _last_nodes))
		if _last_ms > SLOW_MS:
			what.append("followup")
		what.append("ts=%.2f state=%s slot=%d" % [Engine.time_scale, player.get_state_label() if player.has_method("get_state_label") else "?", int(player.get_feedback_state().get("weapon_slot", -1)) if player.has_method("get_feedback_state") else -1])
		print("SLOW t=", snappedf(_t, 0.1), " ms=", snappedf(ms, 0.1), " grunts=", grunts, " nodes=", nodes, " ", " ".join(what))
	_last_ms = ms
	_last_nodes = nodes
	_last_grunts = grunts
	_last_kills = arena.kills
	if _t >= _next_report:
		_next_report += REPORT_EVERY
		_report(nodes, grunts)

## Same-run A/B: frame and script (TIME_PROCESS) cost per weapon slot and player-state class, so
## machine load (shared CPU/GPU) hits every bucket equally.
func _bucket(ms: float) -> void:
	var state: String = player.get_state_label() if player.has_method("get_state_label") else "?"
	var cls := state if _detail else state.split(":")[0]
	var slot := int(player.get_feedback_state().get("weapon_slot", -1)) if player.has_method("get_feedback_state") else -1
	var key := "slot%d/%s" % [slot, cls]
	var b: Array = _buckets.get(key, [0, 0.0, 0.0])
	b[0] += 1
	b[1] += ms
	b[2] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_buckets[key] = b

func _print_buckets() -> void:
	var keys := _buckets.keys()
	keys.sort()
	for k in keys:
		var b: Array = _buckets[k]
		if int(b[0]) >= (8 if _detail else 30):
			print("SOAK bucket %-22s frames=%5d avg_frame_ms=%.1f avg_process_ms=%.1f" % [k, b[0], b[1] / b[0], b[2] / b[0]])

func _report(nodes: int, grunts: int) -> void:
	var n := maxf(_fps_samples.size(), 1)
	var pf := ""
	for k in Engine.get_meta_list():
		if String(k).begins_with("pf_"):
			pf += " %s=%.2fms/f" % [k, float(Engine.get_meta(k)) / 1000.0 / n]
			Engine.set_meta(k, 0.0)
	if pf != "":
		print("SOAK probes", pf)
	var sum := 0.0
	for s in _fps_samples:
		sum += s
	var avg := sum / n
	var gpu := _gpu_sum / n
	var rcpu := _cpu_sum / n
	_fps_samples.clear()
	_gpu_sum = 0.0
	_cpu_sum = 0.0
	print("SOAK t=%d fps=%d avg_ms=%.1f gpu_ms=%.1f rcpu_ms=%.1f nodes=%d objs=%d res=%d rend_objs=%d draws=%d proc_ms=%.2f phys_ms=%.2f grunts=%d kills=%d mem_mb=%d" % [
		int(_t), int(Engine.get_frames_per_second()), avg, gpu, rcpu, nodes,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		grunts, arena.kills, int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)])

func _drive() -> void:
	var target := _nearest()
	var pos: Vector3 = player.motor.global_position
	var dist := 99.0
	var dir := Vector3.ZERO
	if target != null:
		var to := target.global_position - pos
		dist = to.length()
		dir = to.normalized()
	var want_move := target != null and dist > 1.7
	_set_key(_key_for(&"move_up"), want_move and dir.z < -0.35)
	_set_key(_key_for(&"move_down"), want_move and dir.z > 0.35)
	_set_key(_key_for(&"move_left"), want_move and dir.x < -0.35)
	_set_key(_key_for(&"move_right"), want_move and dir.x > 0.35)
	if _t > _guard_until:
		_set_key(_key_for(&"guard"), false)
	if target == null:
		return
	if dist < 2.4:
		if _t >= _script_t["attack"]:
			_tap(_key_for(&"attack"))
			_script_t["attack"] = _t + 0.28
		if _t >= _script_t["heavy"]:
			_tap(_key_for(&"heavy_attack"))
			_script_t["heavy"] = _t + 2.7
	if _t >= _script_t["dodge"]:
		_tap(_key_for(&"dodge"))
		_script_t["dodge"] = _t + 4.0
	if _t >= _script_t["guard"]:
		_set_key(_key_for(&"guard"), true)
		_guard_until = _t + 0.6
		_script_t["guard"] = _t + 6.0
	if _do_switch and _t >= _script_t["switch"]:
		_tap(_key_for(&"weapon_switch"))
		_script_t["switch"] = _t + 7.0
	if _do_ability and _t >= _script_t["ability"]:
		_tap(_key_for(&"character_ability"))
		_script_t["ability"] = _t + 10.0
