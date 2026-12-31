extends "res://tests/tools/garden_bot/garden_bot.gd"
## Isolated title → both opening beats → both Veyr maps → Varkhan → Seal I.
## Reuses only the Garden bot's key queue, navigation and combat. Never uses its start/run/save fixtures.
## See README.md for the private HOME guard, cold verification and preserving the resulting save for Garden.

const GROUPS := ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b", "04c", "05a", "05b", "05c", "05d", "05e", "06"]
const OPENING := "res://game/campaign/veyr_intro.tscn"
const TICK_LIMIT := 60 * 60 * 25
var mode := "fresh"
var strategy: String = "prep"
var approach: String = "A"
var out_path: String = ""
var initial_credits: Array = []
var initial_slot_sha: String = ""
var receipt_events: Array = []
var candidate_ids: Dictionary = {}
var last_credits: Array = []
var last_gate: bool = false
var last_chest: bool = false
var retreat_started: bool = false
var retreat_at: int = -1
var chest_pressed: int = -1
var chest_before: String = ""
var final_garden: bool = false
var saw_partial: bool = false
var last_foes: Array = []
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
		if p.size() == 2 and p[0] == "strategy": strategy = p[1]
		if p.size() == 2 and p[0] == "approach": approach = p[1]
		if p.size() == 2 and p[0] == "out": out_path = p[1]
	mode = "fresh" if strategy == "prep" else "resume"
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
	if not _is_journey_home() or strategy not in ["prep","direct","optional","partial","skip-after-partial","claim-stop","reopen"] or approach not in ["A","B"] or out_path.is_empty():
		printerr("Refusing this HOME or mode. Set the marked isolated HOME as described in README.md.")
		quit(2); return
	if mode == "fresh" and FileAccess.file_exists(VeyrChapter.save_path):
		_stop("fresh mode refuses even an existing TEST Veyr file"); return
	if mode != "fresh" and not FileAccess.file_exists(VeyrChapter.save_path):
		_stop("cold/resume needs the original retained test HOME"); return
	if mode=="resume":
		var before := VeyrChapter.Run.new(VeyrChapter.save_path)
		if before.load_save()!=OK or before.current_map!=2 or before.local_checkpoint()!="CPX" or not before.cleared_groups.has("05d") or before.cleared_groups.has("05e"):
			_stop("resume does not have earned CPX after 05d");return
		initial_credits=before.get("_soul_credits").keys()
		initial_credits.sort()
		initial_slot_sha=FileAccess.get_sha256(VeyrChapter.save_path)
		if strategy in ["skip-after-partial","claim-stop"] and _vault_paid_from(initial_credits).size()!=1:
			_stop("partial predecessor needs exactly one earned vault credit");return
		if strategy=="reopen" and (not before.opened_chests.has("T03") or not before.has_entitlement("Veyr.VaultSoul") or not before.cleared_groups.has("K")):
			_stop("reopen needs genuine earned chest predecessor");return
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
				var info: Dictionary = _state()
				var expected:int=34 if strategy=="direct" else 35 if strategy=="skip-after-partial" else 37
				if info.credit_ids.size()!=expected or (strategy in ["optional","reopen"] and (not info.vault_reward or not info.opened.has("T03") or not info.groups.has("K"))) or (strategy=="skip-after-partial" and (info.groups.has("K") or info.vault_reward)):
					_stop("final durable actor count/optional consequence mismatch");return
				if not await _garden_handoff(garden):
					_stop("actual Results to stage3 failed");return
				final_garden=true
				_finish_probe(info);return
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
		_observe_vault()
		if strategy=="prep" and _arena.campaign_stage==2 and _route.run.cleared_groups.has("05d") and _route.run.active_group.is_empty():
			if _route.run.local_checkpoint()!="CPX" or _route.run.vault_open or _route.run.cleared_groups.has("05e"):
				_stop("incorrect preparation checkpoint");return
			_finish_probe(_state());return
		if strategy=="partial" and _route.run.active_group=="K" and _vault_paid_from(_credits()).size()==1 and not retreat_started:
			retreat_started=true;retreat_at=_tick;saw_partial=true
			receipt_events.append({"kind":"retreat_begin","state":_state()})
			_release_all()
		if retreat_started:
			if _vault_paid_from(_credits()).size()!=1 or _route.run.cleared_groups.has("K"):
				_stop("extra paid guard during physical retreat");return
			if _route.run.active_group.is_empty() and _player.motor.global_position.x < 8.0:
				receipt_events.append({"kind":"retreat_success","state":_state()})
				_finish_probe(_state());return
			_walk_toward(_flat(Vector3(5.8,8,-42)))
			_run_queue()
			continue
		if strategy=="claim-stop" and _route.run.opened_chests.has("T03"):
			_finish_probe(_state());return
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
	if _arena.souls!=null:
		_arena.souls.soul_dropped.connect(_on_soul)
	_arena.enemy_killed.connect(_on_paid_kill)
	candidate_ids.clear()
	print("VEYR_MAP ",s.campaign_stage," cp=",_route.run.checkpoint," task=",_task," groups=",_route.run.cleared_groups.keys())

func _plan(stage: int) -> void:
	_tasks.clear()
	var layout: Variant = _route.layout
	var paths: Array = ["approach",approach] if stage == 1 else ["forge","boss"]
	for way in paths:
		for p: Vector3 in layout.path(way):
			if p == layout.point("B4") and approach=="B": _tasks.append({"use":"bridge_winch_forward"})
			if p == layout.point("05e") and strategy in ["optional","partial","claim-stop","reopen"]:
				_tasks.append({"walk":Vector3(4.4,8,-46)})
				_tasks.append({"use":"vault_winch"})
				for goal: Vector3 in [Vector3(6.1,8,-42),Vector3(9.5,8,-42),Vector3(14.0,8,-42),Vector3(23.0,8,-42)]:
					_tasks.append({"walk":goal})
				_tasks.append({"use":"T03"})
				for goal: Vector3 in [Vector3(19.0,8,-42),Vector3(11.0,8,-42),Vector3(6.2,8,-42),Vector3(0.0,8,-48)]:
					_tasks.append({"walk":goal})
			if p == layout.point("04c"): _tasks.append({"use":"court_winch"})
			if p == layout.point("05c"): _tasks.append({"use":"machine_stop"})
			if p == layout.point("red_door"): _tasks.append({"use":"red_door"}); continue
			for g in GROUPS + ["B1","B2","B3","B4"]:
				if p == layout.point(g): p.z -= 1.0; break
			_tasks.append({"walk":p})
	if stage == 1: _tasks.append({"use":"map_exit"})

func _use(id: String) -> void:
	var r: Variant = _route.run
	if (id == "bridge_winch_forward" and r.bridge_open) or (id=="vault_winch" and r.vault_open) or (id=="T03" and r.opened_chests.has("T03") and strategy!="reopen") or (id == "court_winch" and r.court_winch_operated) or (id == "machine_stop" and r.machine_stopped) or (id == "red_door" and r.red_door_open):
		_task += 1; return
	var off := _flat(_route.layout.point(id))
	if off.length() > 1.4:
		_walk_toward(off);return
	_steer(Vector3.ZERO)
	if id=="T03" and strategy=="reopen":
		if chest_pressed<0 and _tick>=_busy_until:
			chest_before=FileAccess.get_sha256(VeyrChapter.save_path)
			chest_pressed=_tick;_press(KEY_G);_busy_until=_tick+18
			receipt_events.append({"kind":"chest_repress","state":_state()})
		elif chest_pressed>=0 and _tick-chest_pressed>=30:
			if FileAccess.get_sha256(VeyrChapter.save_path)!=chest_before or not r.opened_chests.has("T03") or not r.has_entitlement("Veyr.VaultSoul"):
				_stop("cold chest press changed prior reward/slot");return
			receipt_events.append({"kind":"chest_repress_unchanged","state":_state()})
			_task+=1
		return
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
			candidate_ids[int(e.get("stable_id"))]=actor
			if e.has_signal("hit_taken") and not e.is_connected("hit_taken",_see_hit): e.connect("hit_taken",_see_hit)
	if _tick % 1800 == 0: print("VEYR_TRACE ",_tick," pos=",here," group=",id," task=",_task," hp=",_player.health," hits=",hits)

func _see_hit(body: Node, event: Dictionary) -> void:
	if float(event.get("damage",0.0)) > 0:
		hits+=1;last_progress=_tick;_progress_tick=_tick
		if body.get_meta(&"veyr_actor","") == VeyrChapter.Run.BOSS_ACTOR: boss_hits+=1
		var actor:String=str(body.get_meta(&"veyr_actor",""))
		if actor.begins_with("Veyr.K."):
			receipt_events.append({"kind":"K-hit","tick":_tick,"actor":actor,"damage":event.get("damage",0),"hp":body.receiver.health,
				"style":event.get("style_event",""),"serial":event.get("attack_instance",-1),"kane":str(_player.motor.global_position)})

func _credits()->Array:
	var ids:Array=_route.run.get("_soul_credits").keys()
	ids.sort()
	return ids
func _vault_paid_from(ids:Array)->Array:
	return ids.filter(func(id:Variant)->bool:return str(id).begins_with("Veyr.K."))
func _state()->Dictionary:
	var ids:Array=_credits()
	return {"tick":_tick,"map":_arena.campaign_stage,"checkpoint":_route.run.local_checkpoint(),
		"hp":_player.health,"pos":str(_player.motor.global_position),"active":_route.run.active_group,
		"attempt":_route.run.active_attempt,"groups":_route.run.cleared_groups.keys(),"vault_open":_route.run.vault_open,
		"opened":_route.run.opened_chests.keys(),"credit_ids":ids,"K_credits":_vault_paid_from(ids),
		"seal":_route.run.has_entitlement(VeyrChapter.Run.SEAL_I),
		"vault_reward":_route.run.has_entitlement("Veyr.VaultSoul"),"sha":FileAccess.get_sha256(VeyrChapter.save_path),
		"runtime_kills":_arena.kills,"outro":_route.run.outro_seen,"deaths":_deaths,"travel":dist_m,
		"task":_task,"actors_seen":observed_actors.keys(),"hits":hits,"boss_hits":boss_hits}
func _on_soul(soul_id:int,value:int,enemy_id:int,live:int)->void:
	if _arena.campaign_stage==2:
		receipt_events.append({"kind":"soul","tick":_tick,"soul":soul_id,"actor":candidate_ids.get(enemy_id,"?"),"enemy":enemy_id,"value":value,"live":live})
func _on_paid_kill(enemy_id:int)->void:
	if _arena.campaign_stage==2:
		receipt_events.append({"kind":"kill","tick":_tick,"actor":candidate_ids.get(enemy_id,"?"),"enemy":enemy_id,"credits":_credits()})
func _observe_vault()->void:
	if _arena.campaign_stage!=2:return
	var ids:Array=_credits()
	if ids!=last_credits:
		receipt_events.append({"kind":"credits","state":_state()});last_credits=ids
	if _route.run.vault_open!=last_gate:
		receipt_events.append({"kind":"gate","state":_state()});last_gate=_route.run.vault_open
	if _route.run.opened_chests.has("T03")!=last_chest:
		receipt_events.append({"kind":"chest","state":_state()});last_chest=_route.run.opened_chests.has("T03")
	var foes:Array=[]
	for b:Node3D in _arena.grunts:
		if b.has_meta(&"veyr_actor") and str(b.get_meta(&"veyr_actor")).begins_with("Veyr.K."):
			foes.append([str(b.get_meta(&"veyr_actor")),b.get_instance_id(),b.receiver.health,str(b.global_position)])
	if foes.size()!=last_foes.size():
		receipt_events.append({"kind":"K-roster","tick":_tick,"active":_route.run.active_group,"foes":foes})
		last_foes=foes
func _garden_handoff(button:Button)->bool:
	for i:int in 1800:
		if _arena.results.accepting_input():break
		await process_frame
	if not await _accept_button(button):return false
	for i:int in 1800:
		await process_frame
		var scene:=current_scene
		if is_instance_valid(scene) and scene!=_arena and scene.get("ready_ok")==true and scene.get("campaign_stage")==3:return true
	return false
func _finish_probe(state:Dictionary)->void:
	_release_all()
	var out:Dictionary={"strategy":strategy,"approach":approach,"seed":_seed,"initial_sha":initial_slot_sha,
		"initial_ids":initial_credits,"end":state,"maps":_maps,"films":films,"actual_garden":final_garden,
		"keys":keys_sent,"gate_repress_tick":chest_pressed,"events":receipt_events}
	var f:=FileAccess.open(out_path,FileAccess.WRITE)
	if f==null:_stop("report write failed");return
	f.store_string(JSON.stringify(out,"	"));f.close()
	print("BELL_DONE ",strategy," ",JSON.stringify(state)," actual_garden=",final_garden)
	quit(0)
