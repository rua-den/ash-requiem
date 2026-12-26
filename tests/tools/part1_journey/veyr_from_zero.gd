extends "res://tests/tools/garden_bot/garden_bot.gd"
## Isolated title → both opening beats → both Veyr maps → Varkhan → Seal I.
## Reuses only the Garden bot's key queue, navigation and combat. Never uses its start/run/save fixtures.
## See README.md for the private HOME guard, cold verification and preserving the resulting save for Garden.

const GROUPS := ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b", "04c", "05a", "05b", "05c", "05d", "05e", "06"]
const OPENING := "res://game/campaign/veyr_intro.tscn"
const TICK_LIMIT := 60 * 60 * 25
var mode := "fresh"
var dist_m := 0.0
var last_pos := Vector3.INF
var last_room := ""
var last_attempt := -1
var group_log: Array[String] = []
var films: Array[int] = []
var hits := 0
var boss_hits := 0
var observed_actors := {}
var keys_sent := {}
var last_progress := 0
var last_planned := -1

func _initialize() -> void:
	for piece in OS.get_cmdline_user_args():
		var p := piece.split("=", true, 1)
		if p.size() == 2 and p[0] == "seed": _seed = int(p[1])
		if p.size() == 2 and p[0] == "mode": mode = p[1]
	call_deferred("_run")

func _is_journey_home() -> bool:
	var home := OS.get_environment("ASH_PART1_TEST_HOME").simplify_path()
	return home.is_absolute_path() and home.length() > 10 and home == OS.get_environment("HOME").simplify_path() \
		and OS.get_environment("XDG_DATA_HOME").simplify_path() == home \
		and OS.get_user_data_dir().simplify_path().begins_with(home + "/") \
		and FileAccess.file_exists(home.path_join(".ash-part1-test"))

func _stop(reason: String) -> void:
	_release_all()
	printerr("VEYR_PHYSICAL_FAIL: %s; tick=%d; hits=%d boss_hits=%d; at=%s; group=%s" % [reason, _tick, hits, boss_hits, last_pos, last_room])
	quit(1)

func _send(code: int, pressed: bool) -> void:
	# OS-like physical edges through Godot's Input, not direct receiver/motor/route calls.
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.physical_keycode = code as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	if pressed: keys_sent[code] = int(keys_sent.get(code, 0)) + 1

func _release_all() -> void:
	# The former player can already be freed by a map change; global device keys must still come up.
	_queue.clear()
	for code: int in _held.keys(): _hold(code, false)
	_held.clear()

func _accept_button(b: Button) -> bool:
	if b == null or not b.is_visible_in_tree() or b.disabled:
		return false
	b.grab_focus()
	await process_frame
	if b.get_viewport().gui_get_focus_owner() != b: return false
	print("VEYR_UI ", b.text)
	_send(KEY_ENTER, true)
	await process_frame
	_send(KEY_ENTER, false)
	await process_frame
	return true

func _run() -> void:
	if not _is_journey_home() or mode not in ["fresh", "cold", "resume"]:
		printerr("Refusing this HOME or mode. Set the marked isolated HOME as described in README.md.")
		quit(2); return
	if mode == "fresh" and FileAccess.file_exists(VeyrChapter.save_path):
		_stop("fresh mode refuses even an existing TEST Veyr file"); return
	if mode != "fresh" and not FileAccess.file_exists(VeyrChapter.save_path):
		_stop("cold/resume needs the original retained test HOME"); return
	PlaytestSession.fixed_seed = _seed
	seed(_seed)
	_attack_rng.seed = hash("veyr physical attack %s" % _seed)
	_defence_rng.seed = hash("veyr physical defence %s" % _seed)
	var entry := str(ProjectSettings.get_setting("application/run/main_scene"))
	if change_scene_to_file(entry) != OK:
		_stop("invalid project entry"); return
	await scene_changed
	for _i in 8: await process_frame
	var menu := current_scene
	if menu == null or menu.scene_file_path != PlaytestSession.MENU_SCENE or not await _accept_button(menu.get("campaign_button")):
		_stop("F5 title → Campaign not reachable"); return
	for _i in 10: await process_frame
	if mode == "cold":
		var cold := VeyrChapter.Run.new(VeyrChapter.save_path)
		var ok := cold.load_save() == OK and cold.has_entitlement(VeyrChapter.Run.SEAL_I) and cold.chapter_complete
		var garden: Button = menu.get("garden_continue_button") if current_scene == menu else null
		if not ok or garden == null or not garden.is_visible_in_tree() or garden.disabled:
			_stop("cold title lacks earned I or Garden"); return
		print("VEYR_COLD_PASS seal_id=", VeyrChapter.Run.SEAL_I, " groups=", cold.cleared_groups.size(), " garden_button=", garden.text, " outro_seen=", cold.outro_seen)
		quit(0); return
	if is_instance_valid(menu) and current_scene == menu:
		if not await _accept_button(menu.get("veyr_continue_button")):
			_stop("Veyr Continue not reachable"); return
	for i in 3600:
		var s := current_scene
		if s != null and s.scene_file_path == OPENING:
			var beat := int(s.get("beat"))
			if not films.has(beat): films.append(beat)
			if i % 20 == 5: await _accept_button(s.get("skip_button"))
		if is_instance_valid(s) and s.get("ready_ok") == true: break
		await process_frame
	if current_scene == null or current_scene.get("ready_ok") != true:
		_stop("intro did not lead to an arena"); return
	if mode == "fresh" and (films != [0, 1] or int(current_scene.get("campaign_stage")) != 1 or not current_scene._campaign_route.run.cleared_groups.is_empty() or current_scene._campaign_route.run.has_entitlement(VeyrChapter.Run.SEAL_I)):
		_stop("fresh start skipped opening or first map"); return
	while _tick < TICK_LIMIT:
		await physics_frame
		_tick += 1
		var s := current_scene
		if s == null or s.get("ready_ok") != true: continue
		if not is_instance_valid(_arena) or _arena != s:
			_attach_map(s)
		if _route.run.chapter_complete:
			_release_all()
			if not _route.run.has_entitlement(VeyrChapter.Run.SEAL_I) or _route.run.save_error != OK:
				_stop("boss complete without durable I"); return
			if mode == "fresh" and (boss_hits < 1 or _maps != [1, 2] or _route.run.cleared_groups.size() != GROUPS.size() or not GROUPS.all(func(id): return _route.run.cleared_groups.has(id))):
				_stop("win without both maps, a genuine boss hit and all mandatory rooms"); return
			if _arena.finished and _arena.results.visible:
				var garden: Button = _arena.results.get("garden_button")
				if not _route.run.outro_seen or garden == null or not garden.is_visible_in_tree() or garden.disabled:
					_stop("earned seal but Results lacks the actual Garden action"); return
				print("VEYR_FRESH_PASS mode=", mode, " seed=", _seed," maps=", _maps," films=", films," fights=", group_log," actors_seen=", observed_actors.size()," hit_receipts=", hits," boss_hits=", boss_hits," travel_m=", snappedf(dist_m,0.1)," deaths=",_deaths," ticks=",_tick," input=",keys_sent," Garden=",garden.text)
				quit(0); return
			continue
		if _arena.finished:
			if _arena._last_summary.get("outcome", "") != "DEFEAT":
				_stop("unexpected result");return
			_deaths += 1
			print("VEYR_DEFEAT group=", last_room, " cp=",_route.run.checkpoint, " deaths=",_deaths)
			_release_all()
			if _deaths > MAX_DEATHS:
				_stop("death cap reached");return
			for _i in 120000:
				if _arena.results.accepting_input(): break
				await process_frame
			if not await _accept_button(_arena.results.get("retry_button")):
				_stop("Results Retry inaccessible");return
			for _i in 1500:
				await process_frame
				if current_scene != _arena: break
			continue
		_note_run()
		if _tick - last_progress > 3600:
			_stop("no contact or route progress for 60 simulated seconds; task %d/%d %s" % [_task,_tasks.size(),_alive_report()]);return
		_think()
	_stop("simulation cap reached")

func _attach_map(s: Node) -> void:
	_release_all()
	_arena=s; _player=s.player; _route=s._campaign_route
	last_pos=Vector3.INF; last_room=""; last_attempt=-1; last_progress=_tick; last_planned=-1
	_busy_until=_tick; _guard_until=-1; _absorb_until=-1; _detour_until=-1; _threats.clear()
	if not _maps.has(s.campaign_stage): _maps.append(s.campaign_stage)
	_plan(s.campaign_stage)
	_task = _nearest_task()
	print("VEYR_MAP ",s.campaign_stage," cp=",_route.run.checkpoint," task=",_task," groups=",_route.run.cleared_groups.keys())

func _plan(stage: int) -> void:
	_tasks.clear()
	var layout: Variant = _route.layout
	var paths: Array = ["approach","A"] if stage == 1 else ["forge","boss"]
	for way in paths:
		for p: Vector3 in layout.path(way):
			if p == layout.point("04c"): _tasks.append({"use":"court_winch"})
			if p == layout.point("05c"): _tasks.append({"use":"machine_stop"})
			if p == layout.point("red_door"): _tasks.append({"use":"red_door"}); continue
			for g in GROUPS:
				if p == layout.point(g): p.z -= 1.0; break
			_tasks.append({"walk":p})
	if stage == 1: _tasks.append({"use":"map_exit"})

func _use(id: String) -> void:
	var r: Variant = _route.run
	if (id == "court_winch" and r.court_winch_operated) or (id == "machine_stop" and r.machine_stopped) or (id == "red_door" and r.red_door_open):
		_task += 1; return
	var off := _flat(_route.layout.point(id))
	if off.length() > 1.4:
		_walk_toward(off);return
	_steer(Vector3.ZERO)
	if _tick >= _busy_until:
		_press(KEY_G);_busy_until=_tick+18
		print("VEYR_USE ",id," ",_player.motor.global_position)

func _note_run() -> void:
	var here: Vector3 = _player.motor.global_position
	if last_pos.is_finite(): dist_m += Vector2(here.x-last_pos.x,here.z-last_pos.z).length()
	last_pos=here
	var id := str(_route.run.active_group)
	if id != last_room or (not id.is_empty() and _route.run.active_attempt != last_attempt):
		last_progress=_tick;last_room=id;last_attempt=_route.run.active_attempt
		if not id.is_empty():
			group_log.append(id);print("VEYR_FIGHT ",id," t=",_tick," hp=",_player.health," at=",here)
	if _task != last_planned:
		last_planned=_task;last_progress=_tick
	for e: Node3D in _arena.grunts:
		if not e.is_dead() and e.has_meta(&"veyr_actor"):
			var actor := str(e.get_meta(&"veyr_actor"))
			observed_actors[actor]=true
			if e.has_signal("hit_taken") and not e.is_connected("hit_taken",_see_hit): e.connect("hit_taken",_see_hit)
	if _tick % 1800 == 0: print("VEYR_TRACE ",_tick," pos=",here," group=",id," task=",_task," hp=",_player.health," hits=",hits)

func _see_hit(body: Node, event: Dictionary) -> void:
	if float(event.get("damage",0.0)) > 0:
		hits+=1;last_progress=_tick;_progress_tick=_tick
		if body.get_meta(&"veyr_actor","") == VeyrChapter.Run.BOSS_ACTOR: boss_hits+=1
