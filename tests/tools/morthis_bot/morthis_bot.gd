extends "res://tests/tools/garden_bot/journey_bot.gd"
## Chapter III as shipped, from the title menu: a Garden save holding Kagari's rebirth, Campaign -> Morthis, the
## whole map with the real foes, companion and boss, Seal III, the ending, Results and the chooser. The bot walks the
## layout's paths and presses the player's own keys. BOT NUMBERS, NOT HUMAN PLAY. No teleports, no injected damage.
## Run it through run_morthis_bot.py. Extra arguments:
##   pattern=JJK|JJJ     the combo it repeats
##   priority=nearest|holder
##   commands=1|0        Kagari's STILL then PULL, or never
##   well=1|0            cut the two at the well, or walk past

const MorthisRun := preload("res://game/campaign/morthis/logic/run.gd")

const ZONE_RANGE_M := 9.0
const PULL_AFTER_TICKS := 40
const PERF_WARMUP_TICKS: int = 30
const QUICK_COMBAT_TICKS: int = 120
const PERF_CSV_HEADER: String = "relative_s,physics_tick,group,attempt,frame_ms,viewport_gpu_ms,viewport_render_cpu_ms,render_scale,last_physics_peak_ms,last_process_peak_incl_draw_ms,draws,player_x,player_y,player_z,camera_x,camera_y,camera_z,camera_size,pipelines_total,render_primitives,physics_ticks_since_previous_draw"

var _combo := "JJK"
var _priority := "nearest"
var _commands := true
var _well := true
var _morthis_sha := ""
var _press_tick := -1000
var _stills := 0
var _pulls := 0
var _outcomes: Dictionary = {}
## Puppet swings that began while Morthis's warning was up, and swings in the boss room at all.
var _swings_over_tell := 0
var _boss_swings := 0
var _boss_tells := 0
var _was_tell := false
## Ticks he waited for his turn, swings puppets began during that wait, ticks a puppet swung while his warning was up.
var _turn_wait_ticks := 0
var _swings_in_wait := 0
var _overlap_ticks := 0
var _was_winding: Dictionary = {}
## One row per attempt at 10z: ticks, and the tick each turn of the fight came.
var _boss_fights: Array[Dictionary] = []
var _boss_body: Node
var _ending_seen := false
var _ending_beats := 0
var _group_log: Array[Dictionary] = []
## Kagari beside Kane, and every body on its floor. Metres.
var _her := {"max_distance": 0.0, "far_ticks": 0, "jumps": 0, "max_floor_error": 0.0, "off_floor_ticks": 0, "worst_at": ""}
var _her_last := Vector3.INF
var _sunk: Dictionary = {}
var _zone_held := 0
var _pulls_done := 0
var _pull_was := false
var _perf_csv: String = ""
var _perf_window: Vector2i = Vector2i.ZERO
var _perf_scale: float = 1.0
var _perf_vsync: bool = true
var _perf_cap: int = 120
var _perf_effects: int = AshEnvQuality.HIGH
var _perf_quick: bool = false
var _perf_quick_done: bool = false
var _perf_warm_until: int = 0
var _perf_warmup: AshVfxWarmup
var _perf_lines: PackedStringArray = []
var _perf_previous_usec: int = 0
var _perf_previous_physics_frame: int = 0
var _perf_previous_group: String = ""
var _perf_previous_attempt: int = -1
var _perf_origin_usec: int = 0
var _perf_origin_unix_s: float = 0.0
var _perf_initial_delta: float = -1.0
var _perf_varying_delta: bool = false
var _perf_resized: bool = false
var _perf_metadata: Dictionary = {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"pattern": _combo = pair[1]
			"priority": _priority = pair[1]
			"commands": _commands = pair[1] != "0"
			"well": _well = pair[1] != "0"
			"perf_csv": _perf_csv = pair[1]
			"perf_window":
				var dimensions: PackedStringArray = pair[1].split("x")
				if dimensions.size() == 2:
					_perf_window = Vector2i(int(dimensions[0]), int(dimensions[1]))
			"perf_scale": _perf_scale = float(pair[1])
			"perf_vsync": _perf_vsync = pair[1] == "1"
			"perf_cap": _perf_cap = int(pair[1])
			"perf_effects": _perf_effects = int(pair[1])
			"perf_quick": _perf_quick = pair[1] == "1"
	super()


func _isolate() -> void:
	super()
	MorthisChapter.save_path = _scratch.path_join("morthis.cfg")
	CampaignBook.test_morthis_open = true


# ---------------------------------------------------------------- the way in

func _enter_chapter() -> bool:
	if not _perf_csv.is_empty() and not _prepare_perf():
		quit(2)
		return false
	_write_veyr()
	_write_garden()
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _chooser()
	if menu == null:
		return await _abort()
	var button: Button = menu.get("morthis_continue_button")
	if button == null or button.disabled:
		button = menu.get("morthis_replay_button")
	if not _check(button != null and button.is_visible_in_tree() and not button.disabled,
			"menu: Campaign offers chapter III"):
		return await _abort()
	_morthis_sha = FileAccess.get_sha256(GardenChapter.save_path)
	await _accept(button)
	await _enter_map()
	if not _check(_problem.is_empty() and int(_arena.get("campaign_stage")) == 5, "the button lands in Morthis"):
		return await _abort()
	if not _perf_csv.is_empty():
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
		RenderingServer.frame_post_draw.connect(_perf_frame)
	return true


func _enter_map() -> void:
	await super()
	if _perf_csv.is_empty() or not is_instance_valid(_arena):
		return
	_perf_warm_until = _tick + PERF_WARMUP_TICKS
	_perf_warmup = null
	for child: Node in _arena.get_children():
		if child is AshVfxWarmup:
			_perf_warmup = child


func _prepare_perf() -> bool:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_driver_name() == "dummy":
		printerr("MORTHIS_PERF requires a native rendered display")
		return false
	if _perf_window.x <= 0 or _perf_window.y <= 0:
		printerr("MORTHIS_PERF needs perf_window=WIDTHxHEIGHT")
		return false
	GameSettings.set_effects_level(_perf_effects)
	GameSettings.preview_display({"resolution": "%dx%d" % [_perf_window.x, _perf_window.y],
		"window_mode": GameSettings.MODE_WINDOWED, "render_scale": _perf_scale,
		"vsync": _perf_vsync, "max_fps": _perf_cap})
	DisplayServer.window_set_size(_perf_window)
	return true


func _perf_frame() -> void:
	var now: int = Time.get_ticks_usec()
	if not is_instance_valid(_arena) or current_scene != _arena or paused or _tick < _perf_warm_until \
			or is_instance_valid(_perf_warmup) or bool(_arena.get("finished")) \
			or bool(_route.run.ending_pending):
		_perf_previous_usec = 0
		return
	var physics_frame_index: int = Engine.get_physics_frames()
	var group: String = _route.run.active_group
	var attempt: int = _route.run.active_attempt if not group.is_empty() else 0
	if group.is_empty():
		group = "travel"
	if _perf_origin_usec == 0:
		_perf_origin_usec = now
		_perf_origin_unix_s = Time.get_unix_time_from_system()
		_perf_initial_delta = root.get_process_delta_time() / maxf(Engine.time_scale, 0.001)
		_perf_metadata = _perf_display()
		root.size_changed.connect(func() -> void: _perf_resized = true)
	# Godot consumes --fixed-fps before exposing the remaining arguments to scripts.
	var delta: float = root.get_process_delta_time() / maxf(Engine.time_scale, 0.001)
	_perf_varying_delta = _perf_varying_delta or not is_equal_approx(delta, _perf_initial_delta)
	if _perf_previous_usec > 0 and group == _perf_previous_group and attempt == _perf_previous_attempt \
			and now > _perf_previous_usec:
		var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		var gpu_cell: String = "%.3f" % gpu if is_finite(gpu) and gpu > 0.0 else ""
		var cpu := RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		var cpu_cell := "%.3f" % cpu if is_finite(cpu) and cpu > 0.0 else ""
		var pos: Vector3 = _player.motor.global_position
		# Godot publishes periodic peaks. These can repeat across draws and are not frame CPU timings.
		var phys_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var proc_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		# The integer renderer counter includes all reported render passes.
		var primitives: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var ticks: int = physics_frame_index - _perf_previous_physics_frame
		var camera := root.get_camera_3d()
		var camera_fields := ",,,"
		if camera != null:
			var eye := camera.global_position
			camera_fields = "%.3f,%.3f,%.3f,%.3f" % [eye.x, eye.y, eye.z, camera.size]
		var pipelines := 0
		for monitor: int in PlaytestLogger.PIPELINE_MONITORS.values():
			pipelines += int(Performance.get_monitor(monitor))
		_perf_lines.append("%.6f,%d,%s,%d,%.3f,%s,%s,%.3f,%.3f,%.3f,%d,%.3f,%.3f,%.3f,%s,%d,%d,%d" % [
			(now - _perf_origin_usec) / 1000000.0, _tick, group, attempt, (now - _perf_previous_usec) / 1000.0,
			gpu_cell, cpu_cell, root.scaling_3d_scale, phys_ms, proc_ms, draws, pos.x, pos.y, pos.z, camera_fields, pipelines, primitives, ticks])
	_perf_previous_usec = now
	_perf_previous_physics_frame = physics_frame_index
	_perf_previous_group = group
	_perf_previous_attempt = attempt


func _perf_display() -> Dictionary:
	var window: Vector2i = DisplayServer.window_get_size()
	var render_px: Vector2i = GameSettings.render_size(window, root.scaling_3d_scale)
	return {"engine": Engine.get_version_info()["string"], "os": OS.get_name(), "display_server": DisplayServer.get_name(),
		"renderer_method": RenderingServer.get_current_rendering_method(),
		"renderer_driver": RenderingServer.get_current_rendering_driver_name(),
		"adapter": RenderingServer.get_video_adapter_name(), "window_px": [window.x, window.y],
		"render_px": [render_px.x, render_px.y], "render_scale": snappedf(root.scaling_3d_scale, 0.001),
		"scale_mode_requested": root.scaling_3d_mode, "effects_level": GameSettings.effects_level(),
		"vsync_mode": DisplayServer.window_get_vsync_mode(), "fps_cap": Engine.max_fps,
		"msaa_3d": root.msaa_3d, "screen_space_aa": root.screen_space_aa}


func _save_perf(result: Dictionary) -> void:
	if RenderingServer.frame_post_draw.is_connected(_perf_frame):
		RenderingServer.frame_post_draw.disconnect(_perf_frame)
	var final_display: Dictionary = _perf_display()
	result["performance"] = {"first_display": _perf_metadata, "last_display": final_display,
		"first_frame_unix_s": _perf_origin_unix_s, "window_resized": _perf_resized,
		"variable_process_delta": _perf_varying_delta, "warmup_physics_ticks": PERF_WARMUP_TICKS,
		"physics_hz": Engine.physics_ticks_per_second, "sample_frames": _perf_lines.size()}
	var file: FileAccess = FileAccess.open(_perf_csv, FileAccess.WRITE)
	if file == null:
		_check(false, "frame CSV opens")
		return
	file.store_string(PERF_CSV_HEADER + "\n" + "\n".join(_perf_lines) + "\n")
	_check(file.get_error() == OK, "frame CSV writes")
	file.close()
	if _perf_quick_done:
		# Capture after the last measured draw so readback cannot affect frame timing.
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		_check(image != null and not image.is_empty() and image.save_png(_perf_csv.get_basename() + ".png") == OK,
			"quick profile captures active combat")


## A Garden save as chapter II leaves it: Kagari reborn.
func _write_garden() -> void:
	var run: Variant = GardenChapter.Run.new(GardenChapter.save_path)
	run.load_save()
	var clear := func(groups: Array) -> void:
		for group: String in groups:
			run.activate(group)
			for actor: Dictionary in run.actors(group):
				run.register_spawn(actor["id"], run.active_attempt)
				run.record_death(actor["id"], run.active_attempt)
	clear.call(["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	run.change_map(4)
	clear.call(["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	_check(run.finish_rebirth() and run.kagari_reborn, "fixture: the Garden save holds the rebirth")


# ---------------------------------------------------------------- the plan

func _plan(_stage: int) -> void:
	_tasks.clear()
	var layout: Variant = _route.layout
	for point: Vector3 in layout.path("road"):
		_walk_task(point)
		if _well and point == layout.point("M5_WELL"):
			var spur: PackedVector3Array = layout.path("well")
			for at: Vector3 in spur:
				_walk_task(at)
			_tasks.append({"use": "two_at_well"})
			spur.reverse()
			for at: Vector3 in spur:
				_walk_task(at)


## Only the two at the well are ever used. Once their fight is over the way goes on.
func _use(id: String) -> void:
	var off := _flat(_route.layout.point(id))
	if off.length() > 1.6:
		_walk_toward(off)
		return
	_steer(Vector3.ZERO)
	if _busy_until > _tick:
		return
	if _route.run.group_state("W") != "ready":
		_task += 1
		return
	print("USE %s at %.1f s" % [id, _tick / 60.0])
	_interact_key(true)
	_interact_key.call_deferred(false)
	_interactions.append(id)
	_busy_until = _tick + 20


# ---------------------------------------------------------------- the fight

## What a player would try to hit: not a man his strings protect, not a string nothing on the ground cuts.
func _hittable(enemy: Node3D) -> bool:
	if enemy.is_dead():
		return false
	if enemy is AshMorthis:
		return not (enemy as AshMorthis).is_immune() and (enemy as AshMorthis).state != AshMorthis.State.LAST_KNOT
	return not (enemy.get("uncuttable") == true)


func _target() -> Node3D:
	var best: Node3D = null
	var score := INF
	for enemy: Node3D in _arena.get("grunts"):
		if not _hittable(enemy):
			continue
		var value := _flat(enemy.global_position).length()
		if _priority == "holder" and enemy is AshPuppetHolder:
			value -= 1000.0
		if value < score:
			score = value
			best = enemy
	return best


func _think() -> void:
	_watch_floors()
	_kagari()
	super()


## STILL when she is ready and something stands near, PULL once while the zone holds. The last knot is marked with
## the same button whether or not commands are on.
func _kagari() -> void:
	var companion: Variant = _route.companion
	if _player.is_dead() or not is_instance_valid(companion) or _tick - _press_tick < 20:
		return
	if int(_route.get("_knot")) == 1:
		_press_tick = _tick
		_press(KEY_U)
		return
	if not _commands or _route.run.active_group.is_empty() or companion.hushed:
		return
	var zone: Variant = companion.get("_zone")
	if is_instance_valid(zone):
		if zone.phase == AshGardenStillZone.Phase.ACTIVE and not companion.get("_pull_used") and _tick - _press_tick >= PULL_AFTER_TICKS:
			_press_tick = _tick
			_press(KEY_U)
			_pulls += 1
		return
	if companion.recharge_ratio() < 1.0:
		return
	for enemy: Node3D in _arena.get("grunts"):
		if not enemy.is_dead() and not (enemy is AshMorthis) and _flat(enemy.global_position).length() <= ZONE_RANGE_M:
			_press_tick = _tick
			_press(KEY_U)
			_stills += 1
			return


func _fight() -> void:
	if _absorb():
		return
	var target := _target()
	if target == null:
		_steer(Vector3.ZERO)
		return
	var off := _flat(target.global_position)
	if off.length() > float(REACH["katana"]):
		_walk_toward(off)
		return
	_stuck_ticks = 0
	var facing: Vector3 = _player.motor.facing
	_steer(off if facing.dot(off.normalized()) < 0.6 else Vector3.ZERO)
	if _tick < _busy_until:
		return
	for i in _combo.length():
		_press(KEY_J if _combo[i] == "J" else KEY_K, i * 14)
	_busy_until = _tick + _combo.length() * 14 + (40 if _combo.ends_with("K") else 24)


func _threat_limit(enemy: Node3D, limit: float) -> float:
	if enemy is AshMorthis or (enemy.has_method("is_flung") and enemy.is_flung()):
		return 30.0  # get_threat only says so when Kane stands in the mark
	return limit


# ---------------------------------------------------------------- what is measured

## Height of the floor under `at`, or INF.
func _floor_below(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 4.0, 1)
	var hit: Dictionary = _player.motor.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit.position as Vector3).y if not hit.is_empty() else INF


func _watch_floors() -> void:
	var her: Variant = _route.companion
	if not is_instance_valid(her):
		return
	var at: Vector3 = her.global_position
	var away := _flat(at).length()
	_her.max_distance = maxf(_her.max_distance, away)
	_her.far_ticks += int(away > 6.0)
	_her.jumps += int(_her_last.is_finite() and at.distance_to(_her_last) > 1.5)
	_her_last = at
	var floor_y := _floor_below(at)
	var error := absf(at.y - floor_y) if is_finite(floor_y) else 9.0
	if error > _her.max_floor_error:
		_her.max_floor_error = error
		_her.worst_at = str(at)
	_her.off_floor_ticks += int(error > 0.35)
	for enemy: Node3D in _arena.get("grunts"):
		if enemy.is_dead() or (enemy.has_method("air_height") and enemy.call("air_height") > 0.01) \
				or String(enemy.call("get_state_label")) in ["airborne", "getup"]:
			continue
		var under := _floor_below(enemy.global_position)
		if is_finite(under) and absf(enemy.global_position.y - under) > 0.35:
			var key := "%s %s" % [_route.run.active_group, _kind(enemy)]
			_sunk[key] = int(_sunk.get(key, 0)) + 1
	_zone_held = maxi(_zone_held, (her.get("_held") as Dictionary).size())
	var used := bool(her.get("_pull_used"))
	_pulls_done += int(used and not _pull_was)
	_pull_was = used

func _watch_foes() -> void:
	var boss: Node = _route.field.boss
	var telling: bool = is_instance_valid(boss) and boss.state == AshMorthis.State.TELL
	if telling and not _was_tell:
		_boss_tells += 1
	_was_tell = telling
	var waiting: bool = is_instance_valid(boss) and boss.state == AshMorthis.State.IDLE and bool(boss.get("_reserved"))
	_turn_wait_ticks += int(waiting)
	_watch_boss(boss)
	for enemy: Node3D in _arena.get("grunts"):
		var key := "%d/%d" % [enemy.get_instance_id(), int(enemy.get("stable_id"))]
		var actor := String(enemy.get_meta(&"morthis_actor", ""))
		if not _foes.has(key):
			var kind := _kind(enemy) + ("_raised" if enemy.has_meta(&"morthis_summon") else "")
			_foes[key] = {"body": enemy, "id": int(enemy.get("stable_id")), "group": _route.run.active_group, "kind": kind,
				"actor": actor, "started": 0, "delivered": 0, "was_active": false, "dead": false, "died_silent": false,
				"stops": [], "deaths": [], "spawn_tick": _tick, "death": "", "lived_ticks": 0, "slack": 0, "was_slack": false}
			if enemy.has_signal(&"hit_taken") and not enemy.hit_taken.is_connected(_on_foe_hit):
				enemy.hit_taken.connect(_on_foe_hit)
	for row: Dictionary in _foes.values():
		if not is_instance_valid(row.body) or int(row.body.get("stable_id")) != row.id:
			continue
		var body: Node3D = row.body
		var state := String(body.call("get_state_label"))
		var winding := state.begins_with("windup") or state == "flung"
		if winding and not bool(_was_winding.get(row.id, false)):
			row.started += 1
			if row.group == "10z" and state != "flung":
				_boss_swings += 1
				if telling:
					_swings_over_tell += 1
				if waiting:
					_swings_in_wait += 1
		if telling and (state.begins_with("windup") or state.begins_with("active")):
			_overlap_ticks += 1
		_was_winding[row.id] = winding
		var active := state.begins_with("active")
		if active and not bool(row.was_active):
			row.delivered += 1
		row.was_active = active
		if state == "slack" and not bool(row.was_slack):
			row.slack += 1
		row.was_slack = state == "slack"
		if body.call("is_dead") and not row.dead:
			row.dead = true
			row.death = String(_last_hit.get(body.get_instance_id(), "none"))
			row.lived_ticks = _tick - int(row.spawn_tick)


func _watch_boss(boss: Node) -> void:
	if not is_instance_valid(boss) or _route.run.active_group != "10z":
		_boss_body = null
		return
	if boss != _boss_body:
		_boss_body = boss
		_boss_fights.append({"start": _tick, "phase_two": -1, "knot": -1, "closing": -1, "end": -1, "last": _tick,
			"kneels": 0, "was_kneel": false, "tells": {}, "was": ""})
	var row: Dictionary = _boss_fights.back()
	row.last = _tick
	var label: String = boss.get_state_label()
	if label == "kneel" and row.was != "kneel":
		row.kneels += 1
	if label.begins_with("tell") and not String(row.was).begins_with("tell"):
		row.tells[label] = int(row.tells.get(label, 0)) + 1
	row.was = label
	if boss.phase == 2 and row.phase_two < 0:
		row.phase_two = _tick
	if label == "last_knot" and row.knot < 0:
		row.knot = _tick
	if label == "closing" and row.closing < 0:
		row.closing = _tick
	if label == "subdued" and row.end < 0:
		row.end = _tick


func _on_damaged(result: Dictionary) -> void:
	var tag := "%s:%s" % [result.get("outcome", "?"), result.get("attack", "?")]
	_outcomes[tag] = int(_outcomes.get(tag, 0)) + 1
	super(result)


func _observe() -> void:
	var before := _group
	super()
	if _group != before and not _group.is_empty():
		_group_log.append({"group": _group, "at_s": snappedf(_tick / 60.0, 0.1), "kane": str(_player.motor.global_position)})
	if _perf_quick and not _perf_csv.is_empty() and _group == "10a" and _group_ticks >= QUICK_COMBAT_TICKS:
		_perf_quick_done = true
		_problem = "quick profile reached its active combat tick limit"


func _foe_rows(group: String) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in _foes.values():
		if row.group != group:
			continue
		if not out.has(row.kind):
			out[row.kind] = {"fielded": 0, "started": 0, "delivered": 0, "died": 0, "slack": 0, "deaths": []}
		var sum: Dictionary = out[row.kind]
		sum.fielded += 1
		sum.started += row.started
		sum.delivered += row.delivered
		sum.died += int(row.dead)
		sum.slack += row.slack
		if row.dead:
			sum.deaths.append("%s after %.1f s" % [row.death, row.lived_ticks / 60.0])
	return out


# ---------------------------------------------------------------- the ending

func _interlude() -> bool:
	var layer: Node = _arena.get_node_or_null("Ending")
	if layer == null or _ending_seen or layer.get_child_count() == 0:
		return false
	_release_all()
	var scene := layer.get_child(0)
	for i in 60 * 90:
		if not is_instance_valid(scene) or scene.is_queued_for_deletion() or bool(scene.get("done")):
			break
		_ending_beats = maxi(_ending_beats, int(scene.get("beat")) + 1)
		await process_frame
	_ending_seen = true
	for i in 1200:
		await process_frame
		if bool(_arena.get("finished")) and bool(_arena.get("results").get("visible")):
			break
	_check(bool(_arena.get("finished")) and bool(_arena.get("results").get("visible")), "Results shows after the ending")
	return true


func _finish_run() -> void:
	if not _perf_quick_done:
		await super()
		return
	_release_all()
	var result: Dictionary = {"source": "BOT (tests/tools/morthis_bot), not human play", "outcome": "PROFILED",
		"seed": _seed, "profile": _profile, "sim_s": snappedf(_tick / 60.0, 0.1), "deaths": _deaths,
		"damage_total": snappedf(_damage_total, 0.1), "isolation": {"user_data_dir": OS.get_user_data_dir(),
		"blocked_real_writes": UserConfig.blocked_count}}
	await _after_run(result)
	_write(result)
	print("GARDEN_BOT_DONE Morthis quick profile seed=%d" % _seed)
	quit(0 if _failures.is_empty() else 1)


func _after_run(result: Dictionary) -> void:
	if not _perf_csv.is_empty():
		await _save_perf(result)
	if _arena != null and is_instance_valid(_arena) and bool(_arena.get("finished")) and result.outcome == "VICTORY":
		var results: Node = _arena.get("results")
		await _results_ready(results)
		await _accept(results.get("menu_button"))
		var menu := await _chooser()
		var status: Label = menu.get("morthis_status") if menu != null else null
		_check(status != null and status.text == "Complete", "chooser shows Morthis Complete")
	var saved := MorthisChapter.peek()
	var fights: Array = []
	for row: Dictionary in _boss_fights:
		var end: int = row.end if row.end >= 0 else row.last
		var fight := {"won": row.end >= 0, "seconds": snappedf((end - row.start) / 60.0, 0.1), "kneels": row.kneels, "tells": row.tells}
		for mark: String in ["phase_two", "knot", "closing"]:
			fight[mark + "_at_s"] = snappedf((row[mark] - row.start) / 60.0, 0.1) if row[mark] >= 0 else -1.0
		fights.append(fight)
	if not fights.is_empty() and saved.chapter_complete:
		fights.back().won = true
	result.merge({"pattern": _combo, "priority": _priority, "commands": _commands, "well": _well, "stills": _stills,
		"pulls": _pulls, "pulls_done": _pulls_done, "most_held": _zone_held, "her": _her, "off_floor": _sunk,
		"outcomes": _outcomes, "boss_fights": fights, "boss_tells": _boss_tells,
		"boss_room_swings": _boss_swings, "swings_over_tell": _swings_over_tell, "turn_wait_s": snappedf(_turn_wait_ticks / 60.0, 0.1),
		"swings_in_wait": _swings_in_wait, "overlap_ticks": _overlap_ticks, "ending_seen": _ending_seen,
		"ending_beats": _ending_beats, "group_log": _group_log, "journey": _steps, "journey_failures": _failures,
		"seal_iii": saved.has_entitlement(MorthisRun.SEAL_III), "chapter_complete": saved.chapter_complete,
		"ending_pending": saved.ending_pending,
		"garden_same": FileAccess.get_sha256(GardenChapter.save_path) == _morthis_sha}, true)
