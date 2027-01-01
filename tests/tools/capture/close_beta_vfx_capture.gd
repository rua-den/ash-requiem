extends SceneTree
## Close-beta visual QA through the real arena and the real game camera. Needs a window.
##   godot --path . --script res://tests/tools/capture/close_beta_vfx_capture.gd -- mode=<fx|bot|boss|perf|trail> out=<dir>
##   [effects=0..2] [res=<WxH>] [scale=<render scale, 0 = Auto>] [only=<name,...>] [hold=<ticks added to a boss wind-up>] [fps=<cap, 0 = uncapped>]
## Run it with APPDATA pointed at a temporary directory. fx and boss are staged (Kane placed and held alive), so they
## are pictures, not measurements; bot fights with real inputs; perf and trail print numbers.

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const BOSSES := {
	"varkhan": ["res://game/campaign/veyr/logic/boss.tscn", ["veyr_slam", "sweep", "combo", "lunge"]],
	"bragor": ["res://game/campaign/bragor/boss/bragor.tscn", ["sweep", "combo", "lunge"]],
	"gharoth": ["res://game/campaign/gharoth/boss/gharoth.tscn", ["sweep", "combo", "lunge"]],
	"nerissa": ["res://game/campaign/nerissa/boss/nerissa.tscn", ["sweep", "combo", "lunge"]],
	"malachar": ["res://game/campaign/throne/boss/malachar.tscn", ["sweep", "combo", "lunge"]],
}
const SIZE := Vector2i(1280, 720)
const CELL := Vector2i(360, 360)

class AfterFrame extends Node:
	signal done(delta: float)
	func _process(delta: float) -> void:
		done.emit(delta)

var _opts: Dictionary = {}
var _out := ""
var _only: PackedStringArray = []
var _arena: Node
var _player: Node
var _fx: AshCombatFx
var _after: AfterFrame
var _keep_alive := true
var _held: Dictionary = {}


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.split("=", true, 1)
		if pair.size() == 2:
			_opts[pair[0]] = pair[1]
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("close_beta_vfx_capture needs a window.")
		quit(1)
		return
	_out = String(_opts.get("out", ProjectSettings.globalize_path("res://.agent-work/previews/close-beta-vfx")))
	_only = String(_opts.get("only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(_out)
	IsolatedUserConfig.begin("close_beta_vfx")
	InputSettings.reset_to_defaults()
	PlaytestLogger.log_dir = "user://close_beta_vfx_logs"
	var mode := String(_opts.get("mode", "fx"))
	GameSettings.set_effects_level(int(_opts.get("effects", "1")))
	GameSettings.set_camera_zoom(AshCombatCamera.ZOOM_DEFAULT)
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": String(_opts.get("res", "%dx%d" % [SIZE.x, SIZE.y])),
		"render_scale": float(_opts.get("scale", "1.0")), "vsync": false, "max_fps": int(_opts.get("fps", "60"))})
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.fixed_seed = 7
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	CharacterRegistry.select(&"ronin")
	WeaponRegistry.save_loadout([StringName(_opts.get("weapon", "bow" if mode == "trail" else "katana"))])
	_after = AfterFrame.new()
	_after.process_priority = 100000
	root.add_child(_after)
	_arena = ARENA.instantiate()
	root.add_child(_arena)
	current_scene = _arena
	for i: int in 1200:
		await process_frame
		if _arena.ready_ok:
			break
	_player = _arena.player
	for child: Node in _arena.get_children():
		if child is AshCombatFx:
			_fx = child
	await _ticks(90)
	_clear_enemies()
	print("ADAPTER ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_current_rendering_method(),
		" window=", root.size, " effects=", GameSettings.effects_level(), " max_fps=", Engine.max_fps)
	match mode:
		"fx": await _mode_fx()
		"bot": await _mode_bot()
		"boss": await _mode_boss()
		"perf": await _mode_perf()
		"trail": await _mode_trail()
	IsolatedUserConfig.end()
	quit(0)


# ---- helpers ---------------------------------------------------------------

func _ticks(n: int) -> void:
	for i: int in n:
		await physics_frame
		if _keep_alive and is_instance_valid(_player):
			_player.health = _player.max_health


func _wanted(id: String) -> bool:
	return _only.is_empty() or _only.has(id)


func _clear_enemies() -> void:
	_arena.set("_wave_timer", 1.0e9) # the practice waves would walk into the picture
	for enemy: Node in _arena.grunts.duplicate():
		_arena.despawn_enemy(enemy)


## Puts Kane at `at` (floor) facing `facing`.
func _place(at: Vector3, facing: Vector3) -> void:
	var motor: CharacterBody3D = _player.motor
	motor.global_position = Vector3(at.x, motor.global_position.y, at.z)
	motor.velocity = Vector3.ZERO
	motor.facing = facing.normalized()
	motor.reset_physics_interpolation()
	_arena.camera_rig.reset_pose()


func _right() -> Vector3:
	return _player.camera_right


func _dummy(kind: StringName, at: Vector3) -> Node3D:
	var enemy: Node3D = _arena.spawn_enemy(kind, at)
	enemy.set("practice_dummy", true)
	enemy.rotation.y = atan2(at.x, at.z)
	enemy.reset_physics_interpolation()
	return enemy


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## `images` laid left to right, top to bottom, each scaled to `cell`.
func _sheet(id: String, images: Array, columns: int, cell: Vector2i) -> void:
	if images.is_empty():
		return
	var rows := ceili(float(images.size()) / float(columns))
	var sheet := Image.create(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGB8)
	sheet.fill(Color.MAGENTA)
	for i: int in images.size():
		var image: Image = images[i]
		image.convert(Image.FORMAT_RGB8)
		if image.get_size() != cell:
			image.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
	var path := _out.path_join(id + ".png")
	print("SHEET ", path, " err=", sheet.save_png(path))


## A square of the frame centred on a world point.
func _crop(image: Image, at: Vector3, side: int) -> Image:
	var centre := Vector2i(root.get_camera_3d().unproject_position(at))
	var corner := (centre - Vector2i(side, side) / 2).clamp(Vector2i.ZERO, image.get_size() - Vector2i(side, side))
	return image.get_region(Rect2i(corner, Vector2i(side, side)))


# ---- staged effects --------------------------------------------------------

func _mode_fx() -> void:
	var right := _right()
	var shots: Array = [
		["issen_true", func(at: Vector3) -> void: _fx.issen(at, right, true)],
		["issen", func(at: Vector3) -> void: _fx.issen(at, right, false)],
		["light_hit", func(at: Vector3) -> void: _fx.light_hit(at, right)],
		["heavy_hit", func(at: Vector3) -> void: _fx.heavy_hit(at, right, false)],
		["finisher", func(at: Vector3) -> void: _fx.heavy_hit(at, right, true)],
		["death", func(at: Vector3) -> void: _fx.death(at, right)],
		["launch", func(at: Vector3) -> void: _fx.launch(at)],
		["rank_s", func(_at: Vector3) -> void: _fx.rank_up(4)],
		["rank_ss", func(_at: Vector3) -> void: _fx.rank_up(5)],
		["string_snap", func(at: Vector3) -> void: _fx.string_snap(at + Vector3(0, 2.2, 0), at + Vector3(0, 6, 0))],
		["puppet_rise", func(at: Vector3) -> void: _fx.puppet_rise(at)],
		["toll", func(at: Vector3) -> void: _fx.toll(at, 5.0, at + Vector3(0, 2.5, 0))],
		["subdual", func(at: Vector3) -> void: _fx.subdual(at)],
		["time_stops", func(at: Vector3) -> void: _fx.time_stops(at, 4.0)],
		["time_shatters", func(at: Vector3) -> void: _fx.time_shatters(at, 4.0)],
		["pull", func(at: Vector3) -> void: _fx.pull(at + right * 3.0, at - right * 2.0)],
		["arrow_lands", func(at: Vector3) -> void: _fx.arrow_lands(at + Vector3(0, 1.0, 0), at - right * 6.0 + Vector3(0, 3, 0))],
		["cleave", func(at: Vector3) -> void: AshBossFx.cleave(_fx.pool, at, right, true)],
		["charge", func(at: Vector3) -> void: AshBossFx.charge(_fx.pool, at, right)],
		["bell", func(at: Vector3) -> void: AshBossFx.bell(_fx.pool, at, 4.05)],
		["slam", func(at: Vector3) -> void: AshBossFx.slam(_fx.pool, at - right * 3.0, right, 6.0)],
		["forge_channel", func(at: Vector3) -> void: AshBossFx.forge_channel(_fx.pool, at, right, 7.0)],
		["lash", func(at: Vector3) -> void: AshBossFx.lash(_fx.pool, at, -right, 1.2, 4.0, 150.0, false)],
		["point_blank", func(at: Vector3) -> void: AshBossFx.point_blank(_fx.pool, at, 3.0)],
		["loose", func(at: Vector3) -> void: AshBossFx.loose(_fx.pool, at + Vector3(0, 1.4, 0), -right)],
		["spark", func(at: Vector3) -> void:AshHitSpark.spawn(_arena, at + Vector3(0, 1.1, 0), right, Color(1.0, 0.9, 0.4), 34, 6.0)],
		["spark_heavy", func(at: Vector3) -> void: AshHitSpark.spawn(_arena, at + Vector3(0, 1.1, 0), right, Color(1.0, 0.9, 0.4), 70, 8.0)],
	]
	_place(-right * 1.2, right)
	var at := right * 1.4
	_dummy(&"grunt", at)
	_dummy(&"grunt", at + right * 2.6 + Vector3(0, 0, -1.6))
	await _ticks(40)
	for shot: Array in shots:
		if not _wanted(shot[0]):
			continue
		await _ticks(100)
		var frames: Array = []
		var effect: Callable = shot[1]
		effect.call(at)
		var waited := 0
		for at_tick: int in [2, 7, 14, 24]:
			await _ticks(at_tick - waited)
			waited = at_tick
			frames.append(await _grab())
		_sheet("fx_" + String(shot[0]), frames, 2, Vector2i(640, 360))
	if _wanted("dodge"):
		await _ticks(100)
		_clear_enemies()
		# Away from the world origin: a trail that joins up with where it stood last is only visible from elsewhere.
		_place(Vector3(3.0, 0, 3.0), right)
		await _ticks(30)
		var frames: Array = []
		_key("dodge", true)
		for i: int in 4:
			await _ticks(4)
			if i == 0:
				_key("dodge", false)
			frames.append(await _grab())
		_sheet("fx_dodge", frames, 2, Vector2i(640, 360))


# ---- a bot fights with real inputs -----------------------------------------

func _key(action: String, pressed: bool) -> void:
	if bool(_held.get(action, false)) == pressed:
		return
	_held[action] = pressed
	var code: Key = InputSettings.current_key(StringName(action))
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _steer(direction: Vector3) -> void:
	var off := direction * Vector3(1, 0, 1)
	off = off.normalized()
	var r := off.dot(_player.camera_right)
	var b := off.dot(_player.camera_back)
	_key("move_right", r > 0.38)
	_key("move_left", r < -0.38)
	_key("move_down", b > 0.38)
	_key("move_up", b < -0.38)


## Walks at the nearest foe, attacks in reach, guards or dodges a blow that is about to land.
func _bot_tick(i: int) -> void:
	var motor: Node3D = _player.motor
	var best: Node3D = null
	var best_d := INF
	var threat := INF
	for enemy: Node3D in _arena.grunts:
		if not is_instance_valid(enemy) or enemy.is_dead():
			continue
		var d := motor.global_position.distance_to(enemy.global_position)
		if d < best_d:
			best_d = d
			best = enemy
		var info: Dictionary = enemy.get_threat()
		if info.get("threatening", false) and d < 3.4:
			threat = minf(threat, float(info.get("seconds_to_strike", INF)))
	var offset := (best.global_position - motor.global_position) if best != null else Vector3.ZERO
	var reacting := threat < 0.12
	_key("guard", reacting and int(i / 240) % 2 == 0)
	_key("dodge", reacting and int(i / 240) % 2 == 1)
	_steer(offset if best_d > 1.7 else (offset if i % 24 == 0 else Vector3.ZERO))
	var beat := i % 200
	_key("attack", best_d < 2.6 and beat % 16 < 3 and beat < 150 and not reacting)
	_key("heavy_attack", best_d < 2.6 and beat >= 160 and beat < 163)
	_key("jump", beat == 185 or beat == 186)


func _mode_bot() -> void:
	var seconds := int(_opts.get("seconds", "40"))
	var frames: Array = []
	var sheet := 0
	var spawned := 0
	for i: int in seconds * 60:
		if _arena.grunts.size() < 4:
			var angle := TAU * spawned / 7.0
			_arena.spawn_enemy(&"elite" if spawned % 6 == 5 else &"grunt", Vector3(cos(angle), 0, sin(angle)) * 5.5)
			spawned += 1
		_bot_tick(i)
		await _ticks(1)
		if i % 30 == 0:
			frames.append(await _grab())
			if frames.size() == 8:
				_sheet("bot_%02d" % sheet, frames, 2, Vector2i(640, 360))
				sheet += 1
				frames = []
	_sheet("bot_%02d" % sheet, frames, 2, Vector2i(640, 360))


# ---- boss wind-ups ---------------------------------------------------------

func _mode_boss() -> void:
	var extra := int(_opts.get("hold", "36"))
	var right := _right()
	var away: Vector3 = right if String(_opts.get("view", "side")) == "side" else -_player.camera_back
	for id: String in BOSSES:
		if not _wanted(id):
			continue
		var spec: Array = BOSSES[id]
		for kind: String in spec[1]:
			_clear_enemies()
			await _ticks(30)
			var gap := 5.6 if kind == "lunge" else 2.3
			_place(-away * gap * 0.5, away)
			var at: Vector3 = away * gap * 0.5
			var boss: Node3D = _arena._spawn_grunt(load(spec[0]), at)
			boss.set_meta(&"veyr_ground", 0.0)
			boss.set("practice_dummy", true)
			boss.rotation.y = atan2(away.x, away.z)
			boss.reset_physics_interpolation()
			await _ticks(45)
			if boss.get("tempo") != null:
				boss.tempo = boss.tempo.duplicate()
				boss.tempo.hold_chance = 0.0
				boss.tempo.follow_chance = 0.0
			boss.call("_begin_windup", kind)
			# The same extra hang every boss adds: longer on the clock, through each boss's own field.
			boss.set("_windup_len", float(boss.get("_windup_len")) + extra / 60.0)
			if id == "malachar":
				boss.set("_held", extra / 60.0)
			var length := float(boss.get("_windup_len"))
			var total := roundi(length * 60.0)
			print("WINDUP ", id, " ", kind, " ticks=", total, " hold=", extra)
			var frames: Array = []
			var at_progress := 0.0
			var log := ""
			# Ten pictures through the windup by its own clock, then four after it has struck.
			while frames.size() < 10 and int(boss.get("state")) == AshGrunt.State.WINDUP:
				var progress := float(boss.get("_timer")) / float(boss.get("_windup_len"))
				if progress >= at_progress:
					log += " %.2f" % progress
					frames.append(_boss_picture(await _grab(), at))
					at_progress += 0.1
				else:
					await _ticks(1)
			for i: int in 600:
				if int(boss.get("state")) != AshGrunt.State.WINDUP:
					break
				await _ticks(1)
			while frames.size() < 10:
				frames.append(frames[-1].duplicate())
			for wait: int in [1, 5, 8, 12]:
				await _ticks(wait)
				frames.append(_boss_picture(await _grab(), at))
			print("PROGRESS ", log)
			_sheet("boss_%s_%s_h%d_%s" % [id, kind, extra, String(_opts.get("view", "side"))], frames, 7, CELL)


func _boss_picture(image: Image, boss_at: Vector3) -> Image:
	return _crop(image, boss_at.lerp(-boss_at, 0.3) + Vector3.UP * 1.3, 420)


# ---- numbers ---------------------------------------------------------------

## Frame times in ms over `n` rendered frames; `each` runs before every frame with its index.
func _measure(n: int, each := Callable()) -> Array[float]:
	var times: Array[float] = []
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await RenderingServer.frame_post_draw
	var last := Time.get_ticks_usec()
	for i: int in n:
		if each.is_valid():
			each.call(i)
		if is_instance_valid(_player):
			_player.health = _player.max_health
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		# A stall is printed with what the engine says it spent the time on, so a stall of the window or the machine
		# is not read as the cost of an effect.
		if times[-1] > 50.0:
			print("STALL frame=%d at=%.1fs %.0f ms (process %.1f, physics %.1f, render cpu %.1f, gpu %.1f) focused=%s" % [i,
				now / 1.0e6, times[-1], Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(viewport),
				RenderingServer.viewport_get_measured_render_time_gpu(viewport), DisplayServer.window_is_focused()])
		last = now
	return times


func _report(label: String, times: Array[float]) -> void:
	# Which frames ran long (but did not stall): an effect that costs a frame shows up at the same index every time.
	var slow: PackedStringArray = []
	for i: int in times.size():
		if times[i] > 25.0 and times[i] <= 200.0:
			slow.append("%d:%.0f" % [i, times[i]])
	if not slow.is_empty():
		print("SLOW %s (%d) %s" % [label, slow.size(), ", ".join(slow.slice(0, 24))])
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	var steady := 0.0
	var stalls := 0
	for t: float in sorted:
		total += t
		if t > 200.0:
			stalls += 1
		else:
			steady += t
	var mean := total / sorted.size()
	# "steady" leaves out the frames over 200 ms: the development machine stalls like that in an empty project too.
	print("PERF %-18s n=%d steady_fps=%.0f p50=%.2f p95=%.2f p99=%.2f max=%.2f ms stalls=%d fps_with_stalls=%.0f draws=%d scale3d=%.2f" % [label,
		sorted.size(), 1000.0 * (sorted.size() - stalls) / maxf(steady, 0.001), sorted[sorted.size() / 2],
		sorted[int(sorted.size() * 0.95)], sorted[int(sorted.size() * 0.99)], sorted[-1], stalls, 1000.0 / mean,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), root.scaling_3d_scale])


func _mode_perf() -> void:
	var right := _right()
	_place(Vector3.ZERO, right)
	var foes: Array[Node3D] = []
	for i: int in 10:
		var angle := TAU * i / 10.0
		foes.append(_dummy(&"grunt", Vector3(cos(angle), 0, sin(angle)) * (2.6 + (i % 2) * 1.6)))
	await _ticks(180)
	# First use of each effect in this process, one frame at a time: shows a compile hitch if there is one.
	var firsts: Array = [
		["issen", func() -> void: _fx.issen(foes[0].global_position, right, true)],
		["heavy", func() -> void: _fx.heavy_hit(foes[1].global_position, right, true)],
		["death", func() -> void: _fx.death(foes[2].global_position, right)],
		["zone", func() -> void: _fx.time_shatters(Vector3.ZERO, 4.0)],
		["bell", func() -> void: AshBossFx.bell(_fx.pool, Vector3.ZERO, 4.0)],
		["point_blank", func() -> void: AshBossFx.point_blank(_fx.pool, Vector3.ZERO, 3.5)],
	]
	for first: Array in firsts:
		var effect: Callable = first[1]
		_report("first_" + String(first[0]), await _measure(12, func(i: int) -> void:
			if i == 1:
				effect.call()))
		await _ticks(100)
	# What calling an effect costs the script thread, apart from drawing it.
	var spawns: Array = firsts.duplicate()
	spawns.append(["spark_34", func() -> void:
		AshHitSpark.spawn(_arena, foes[0].global_position + Vector3(0, 1.1, 0), right, Color(1.0, 0.9, 0.4), 34, 6.0)])
	spawns.append(["slam", func() -> void: AshBossFx.slam(_fx.pool, Vector3.ZERO, right, 6.0)])
	for spawn: Array in spawns:
		var effect: Callable = spawn[1]
		var total := 0
		var worst := 0
		for i: int in 12:
			await _ticks(5)
			var from := Time.get_ticks_usec()
			effect.call()
			var took := Time.get_ticks_usec() - from
			total += took
			worst = maxi(worst, took)
		print("SPAWN %-12s mean=%.2f ms max=%.2f ms" % [spawn[0], total / 12.0 / 1000.0, worst / 1000.0])
	await _ticks(120)
	_report("idle_10_foes", await _measure(600))
	# The busiest second a real fight can throw: a true Issen, several heavy hits and deaths, a rank up.
	var storm := func(i: int) -> void:
		var foe := foes[i % foes.size()].global_position
		if i % 30 == 0:
			_fx.issen(foe, right, true)
			_fx.rank_up(5)
		if i % 6 == 0:
			_fx.heavy_hit(foe, right, i % 12 == 0)
			AshHitSpark.spawn(_arena, foe + Vector3(0, 1.1, 0), right, Color(1.0, 0.9, 0.4), 34, 6.0)
		if i % 10 == 5:
			_fx.death(foes[(i + 3) % foes.size()].global_position, right)
	_report("storm", await _measure(600, storm))
	await _ticks(180)
	_report("idle_after", await _measure(600))
	_report("boss_blows", await _measure(600, func(i: int) -> void:
		if i % 40 == 0:
			AshBossFx.slam(_fx.pool, Vector3.ZERO, right, 6.0)
		if i % 40 == 20:
			AshBossFx.point_blank(_fx.pool, Vector3.ZERO, 3.5)
			AshBossFx.bell(_fx.pool, Vector3.ZERO, 4.0)))


## Where the arrow wake's head sits against the arrow as it is drawn, frame by frame.
func _mode_trail() -> void:
	var right := _right()
	_place(-right * 6.0, right)
	await _ticks(30)
	var offsets: Array[float] = []
	var finishes: Array[float] = []
	var shot := 0
	var frames: Array = []
	var press := 0.0
	var clock := 0.0
	while shot < int(_opts.get("shots", "12")):
		clock += await _after.done
		_player.health = _player.max_health
		if clock - press > 0.9:
			press = clock
			shot += 1
		_key("attack", clock - press < 0.08 and shot > 0)
		for arrow: BowArrow in get_nodes_in_group(BowArrow.GROUP):
			var wake := arrow.get_node_or_null("Trail/Wake") as AshTrailRibbon
			if wake == null or arrow.state != BowArrow.State.FLYING or wake.count < 3 or arrow.age_ticks < 3:
				continue
			var head: Vector4 = wake._points[wake._head]
			var drawn: Vector3 = arrow.get_global_transform_interpolated().origin
			offsets.append((Vector3(head.x, head.y, head.z) - drawn).dot(-arrow.global_basis.z))
			finishes.append(float(wake.material.get_shader_parameter("finish")))
			if shot == 3 and frames.size() < 8:
				var image: Image = await _grab()
				frames.append(_crop(image, drawn, 240))
	_sheet("trail_frames_fps%s" % _opts.get("fps", "60"), frames, 4, Vector2i(480, 480))
	var lo := INF
	var hi := -INF
	var jump := 0.0
	var nose := 0.0
	for i: int in offsets.size():
		lo = minf(lo, offsets[i])
		hi = maxf(hi, offsets[i])
		nose = maxf(nose, finishes[i])
		if i > 0:
			jump += absf(offsets[i] - offsets[i - 1])
	print("TRAIL fps_cap=%s samples=%d head-minus-arrow min=%.3f max=%.3f m, mean change per frame=%.3f m, max finish=%.2f" % [
		_opts.get("fps", "60"), offsets.size(), lo, hi, jump / maxi(offsets.size() - 1, 1), nose])
