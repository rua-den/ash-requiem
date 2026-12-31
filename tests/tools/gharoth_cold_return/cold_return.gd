extends "res://.agent-work/independent/bragor_journey.gd"
## Actual title path and input edges; fixtures permitted only in separately labelled calls to the wrapper.
const Floor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Homes := [Vector3(-3,0,-21.4), Vector3(2,0,-23.4)]
var data_slot: String = "user://gharoth_r01.cfg"
const Names := ["veyr_r03.cfg","garden_r01.cfg","morthis_r01.cfg","bragor_r01.cfg","nerissa_r01.cfg"]
var expect_bits: int = -1
var expect_repaired: bool = false
var action: String = ""
var initial: Dictionary = {}
var prior_sha: Dictionary = {}
var initial_sha: String = ""
var timeline: Array = []
var last: Dictionary = {}
var seen_guards: Dictionary = {}
var guard_labels: Dictionary = {}
var deaths_seen: Array = []
var fault_paths: Array[String] = []
var fault_before: Dictionary = {}
var fault_seen: int = -1
var fault_restored: bool = false
var repaired_at: int = -1
var ration_at: int = -1
var read_press: int = 0
var retry_observed: bool = false
var trace_setup: String = ""
var snapshot_names: Array[String] = []
var capture_size: Vector2i = Vector2i.ZERO
var resize_size: Vector2i = Vector2i.ZERO
var resize_verified: bool = false
var subtitle_sample: Dictionary = {}
var visible_entry: Dictionary = {}
var ready_cover_present: bool = false
var ready_process_frame: int = -1
var ready_physics_frame: int = -1
func count_bits(b:int)->int:
	return int(bool(b&1))+int(bool(b&2))
func snapshot()->Dictionary:
	var guards: Dictionary={}
	for actor: Node3D in rr._guards:
		if is_instance_valid(actor):
			var index: int=rr._guards[actor]
			guards[str(index)]={"id":actor.get_instance_id(),"hp":actor.receiver.health,"max_hp":actor.receiver.max_health,"state":actor.get_state_label(),"pos":str(actor.global_position),"dead":actor.is_dead(),"registered":ar.grunts.has(actor)}
	var ids: Array=[]
	for key in guards:ids.append(int(key))
	ids.sort()
	return {"t":t,"pos":str(fig.motor.global_position),"hp":fig.health,"rooms":rr.run.rooms,"cp":rr.run.local_checkpoint(),"bits":rr.run.guard_bits,"road":rr.run.road,"seal":rr.run.seal,"credits":rr.unique_kills(),"runtime_kills":ar.kills,"guards":guards,"ids":ids,"pending":rr._pending_guards.size(),"age":rr.cart_age,"cart_running":rr.cart_running,"attempt":rr.attempt,"misses":rr.misses,"flights":rr.flights,"landings":rr.landings,"cuts":rr.cuts.keys(),"save_error":rr.run.save_error,"ration_offer":rr._ration_offered(fig.motor.global_position),"ration_read":rr._said.has(&"ration_station"),"slot_sha":FileAccess.get_sha256(data_slot)}
func is_expected_guard_set(s:Dictionary,b:int)->bool:
	var expected:Array=[]
	for i in 2:
		if (b & (1 << i)) == 0: expected.append(i)
	return s.ids==expected
func safe_profile()->bool:
	var home: String=OS.get_environment("HOME")
	return not home.is_empty() and home==OS.get_environment("ASH_PART1_TEST_HOME") and OS.get_user_data_dir().begins_with(home+"/") and FileAccess.file_exists(home+"/.ash-part1-test")
func open_title()->bool:
	chk(change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))==OK,"actual project scene")
	await settle(15)
	var menu:=current_scene
	await accept(menu.get("campaign_button"));await settle(15)
	var rows:Dictionary=menu.get("_late_rows")
	await accept(rows.get(&"gharoth_01",{}).get("resume"))
	for i in 1400:
		await process_frame
		if current_scene!=menu and current_scene.get("ready_ok")==true:break
	ar=current_scene
	chk(ar!=menu and ar.get("campaign_stage")==8,"normal title Continue VI")
	if errors:return false
	attach_observer()
	return true
func loading_cover_visible()->bool:
	if not is_instance_valid(ar):return true
	for child:Node in ar.get_children():
		# Match the actual arena cover class/layer. A queued-for-deletion but still
		# visible screen is deliberately counted until it really leaves the tree.
		if child is CanvasLayer and child.layer==AshLoadingScreen.LAYER and child.visible:
			for screen:Node in child.get_children():
				if screen is AshLoadingScreen and screen.is_inside_tree() and screen.is_visible_in_tree():
					return true
	return false
func observe_visible_entry()->void:
	if not args.has("pics") or not visible_entry.is_empty() or loading_cover_visible():return
	if current_scene!=ar or not ar.get("ready_ok"):return
	visible_entry={"state":snapshot(),"physics_since_ready":Engine.get_physics_frames()-ready_physics_frame,
		"process_since_ready":Engine.get_process_frames()-ready_process_frame,
		"cover_visible":false,"idle_focus":action=="focus-visible","held_keys":held.duplicate()}
	print("VI_VISIBLE_ENTRY ",JSON.stringify(visible_entry))
	shot("01-first-visible")
func wait_visible_focus()->void:
	# Only this dedicated visual control waits for the cover, without issuing
	# movement or combat input. Existing route and RED/focus timing are untouched.
	for i:int in range(240):
		observe_visible_entry()
		if not visible_entry.is_empty():break
		await process_frame
	chk(snapshot_names.has("01-first-visible"),"actual hidden loading cover and native first visible entry")
	if not visible_entry.is_empty():
		var s:Dictionary=visible_entry.state
		chk(s.ids==initial.ids and s.bits==initial.bits and s.credits==initial.credits
			and s.runtime_kills==0 and s.hp==initial.hp and s.slot_sha==initial_sha,
			"no-input visible entry preserves original guard roster, credit, HP and save")
		chk(held.values().all(func(value:Variant)->bool:return not bool(value)),
			"no movement/combat input during first visible entry control")
func attach_observer()->void:
	fig=ar.player;rr=ar._campaign_route
	fig.damaged.connect(func(event:Dictionary)->void:
		timeline.append({"kind":"damage","t":t,"damage":event.get("damage",0),"hp":fig.health,"outcome":event.get("outcome","")}))
	ar.enemy_killed.connect(func(id:int)->void:
		timeline.append({"kind":"paid","t":t,"id":id,"bits":rr.run.guard_bits,"kills":ar.kills})
		deaths_seen.append(id))
func observe()->void:
	for b:Node3D in rr._guards:
		if not is_instance_valid(b):continue
		var oid:int=b.get_instance_id()
		if not seen_guards.has(oid):
			seen_guards[oid]=true
			guard_labels[oid]=rr._guards[b]
			timeline.append({"kind":"guard","index":rr._guards[b],"t":t,"pos":str(b.global_position),"hp":b.receiver.health})
			b.hit_taken.connect(func(actor:Node,event:Dictionary)->void:
				timeline.append({"kind":"contact","t":t,"serial":event.get("attack_instance"),"index":guard_labels.get(actor.get_instance_id(),-1),"hp":actor.receiver.health,"style":event.get("style_event")}))
	var s:=snapshot()
	if s.bits!=last.get("bits",-1) or s.road!=last.get("road",null) or s.pending!=last.get("pending",-1) or s.rooms!=last.get("rooms",-1) or s.ration_read!=last.get("ration_read",null):
		timeline.append({"kind":"state","value":s})
	if t%60==0:timeline.append({"kind":"sample","value":s})
	if args.has("pics"):
		if action in ["return", "fault", "die", "partial_return"] and fig.motor.global_position.z > -26.0:
			shot("05-return-gate")
		for guard: Node3D in rr._guards:
			if is_instance_valid(guard) and guard.state == AshGrunt.State.WINDUP:
				shot("06-guard-tell")
		if s.bits != expect_bits:
			shot("07-first-paid")
	last=s
func shot(name:String, expected:Vector2i=Vector2i.ZERO)->void:
	if not args.has("pics") or name in snapshot_names:return
	var target:Vector2i=capture_size if expected==Vector2i.ZERO else expected
	RenderingServer.force_draw()
	var im:Image=root.get_texture().get_image()
	var valid:bool=im!=null and not im.is_empty()
	print("VI_FRAME_DIMENSIONS ",name," expected=",target," root=",root.size,
		" window=",DisplayServer.window_get_size()," image=",im.get_size() if valid else Vector2i.ZERO)
	chk(valid and root.size==target and DisplayServer.window_get_size()==target and im.get_size()==target,
		"native frame dimensions "+name)
	if not valid or root.size!=target or DisplayServer.window_get_size()!=target or im.get_size()!=target:return
	var path:String=str(args.pics).path_join(name+".png")
	var saved:bool=im.save_png(path)==OK
	chk(saved,"native frame "+name)
	if saved:
		snapshot_names.append(name)
		print("VI_FRAME ",name," ",im.get_size()," root=",root.size," window=",DisplayServer.window_get_size()," t=",t,
			" paused=",paused," pos=",fig.motor.global_position," age=",rr.cart_age,
			" HP=",fig.health," bits=",rr.run.guard_bits," scale=",root.scaling_3d_scale)
func resize_and_settle(size:Vector2i)->bool:
	print("VI_RESIZE_REQUEST target=",size," previous_root=",root.size,
		" previous_window=",DisplayServer.window_get_size())
	# The native root Window setter is also used by the established capture harnesses.
	# A real native size and framebuffer must still agree; a viewport-only resize cannot pass.
	root.size=size
	for i in 120:
		await process_frame
		if root.size==size and DisplayServer.window_get_size()==size:
			# Let the window/layout consume its resize notification while gameplay remains paused.
			await process_frame
			await process_frame
			if root.size==size and DisplayServer.window_get_size()==size:
				print("VI_RESIZE_SETTLED target=",size," root=",root.size,
					" window=",DisplayServer.window_get_size()," wait=",i+1)
				return true
	RenderingServer.force_draw()
	var im:Image=root.get_texture().get_image()
	print("VI_RESIZE_TIMEOUT target=",size," root=",root.size,
		" window=",DisplayServer.window_get_size()," image=",im.get_size() if im!=null else Vector2i.ZERO)
	return false
func paused_resize()->void:
	# This post-success observer changes only the real window size, not camera zoom or gameplay.
	# No physics tick is allowed to mutate the just-completed route.
	var old_pause:bool=paused
	var before:Dictionary=snapshot()
	var before_subtitle:String=rr.subs.line()
	var before_pending:int=rr.subs.pending()
	paused=true
	var alternate_ok:bool=await resize_and_settle(resize_size)
	chk(alternate_ok,"paused native window changes to alternate supported dimensions")
	if alternate_ok:shot("30-resize-alternate",resize_size)
	var same_alternate:bool=snapshot()==before and rr.subs.line()==before_subtitle and rr.subs.pending()==before_pending
	chk(same_alternate,"paused resize keeps gameplay state, save, HP, cart timer, credits, position and subtitle")
	var restore_ok:bool=await resize_and_settle(capture_size)
	chk(restore_ok,"paused native window restores capture dimensions")
	if restore_ok:shot("31-resize-restored",capture_size)
	var same_restore:bool=snapshot()==before and rr.subs.line()==before_subtitle and rr.subs.pending()==before_pending
	chk(same_restore,"paused restore keeps identical route state and save")
	resize_verified=(alternate_ok and restore_ok and same_alternate and same_restore
		and snapshot_names.has("30-resize-alternate") and snapshot_names.has("31-resize-restored"))
	timeline.append({"kind":"paused_resize","before":before,"after":snapshot(),"restored":resize_verified})
	print("VI_RESIZE ",capture_size," -> ",resize_size," -> ",capture_size," verified=",resize_verified)
	paused=old_pause
func install_fault()->void:
	fault_before=snapshot()
	var home:=OS.get_environment("HOME")
	for v:String in [rr.run._store._staging_path,rr.run._store._spare_path]:
		var p:=ProjectSettings.globalize_path(v)
		if not p.begins_with(home+"/"):
			chk(false,"refuse fault outside isolated HOME")
			return
		chk(DirAccess.make_dir_absolute(p)==OK,"private receipt staging blocked")
		fault_paths.append(p)
func release_fault()->void:
	for p in fault_paths:chk(DirAccess.remove_absolute(p)==OK,"private staging block removed")
	fault_paths.clear()
func duel(body:Node3D)->void:
	var off:Vector3=body.global_position-fig.motor.global_position;off.y=0
	input_edge(KEY_L,body.state==AshGrunt.State.WINDUP)
	steer(off if off.length()>1.0 or fig.motor.facing.dot(off.normalized())<0.72 else Vector3.ZERO)
	if off.length()<2.0 and t-last_attack>=12:
		tap(KEY_J);last_attack=t
func repair_step()->void:
	moving_to(Floor.REPAIR,0.35)
	if rr._repair_in_reach(fig.motor.global_position) and t-last_attack>=12:
		tap(KEY_G);last_attack=t
func end_probe()->void:
	release_input()
	if process_frame.is_connected(observe_visible_entry):
		process_frame.disconnect(observe_visible_entry)
	if args.has("pics") and visible_entry.is_empty():
		print("VI_VISIBLE_ENTRY NOT_REACHED before this route stop; use no-input focus-visible for entry proof")
	if not fault_paths.is_empty():release_fault()
	# A repaired direct run can stop at t0 under the loading screen. The
	# dedicated no-input visible case may resize only after the natural cover clears.
	var visible_repaired:bool=action=="focus-visible" and expect_repaired and rr.cart_running \
		and snapshot_names.has("01-first-visible") and not loading_cover_visible()
	if args.has("pics") and errors==0 and ((action in ["return","fault"] and ration_at>=0) or (action in ["east","west","repaired_direct"] and rr.cart_running) or visible_repaired):
		if ration_at>=0:
			var line:String=rr.subs.line()
			if not line.is_empty():
				subtitle_sample={"speaker":rr.subs.speaker(),"line":line,"t":t}
				print("VI_SUBTITLE ",JSON.stringify(subtitle_sample))
				shot("13-shelf-subtitle")
			else:print("VI_SUBTITLE no active line at completed read; no extra ticks requested")
		await paused_resize()
	for n:String in prior_sha:
		chk(prior_sha[n]==FileAccess.get_sha256("user://"+n),"earlier bytes unchanged "+n)
	var result:Dictionary={"setup":trace_setup,"action":action,"seed":args.get("seed","3"),"initial":initial,"end":snapshot(),"timeline":timeline,"new_paid_ids":deaths_seen,"initial_sha":initial_sha,"prior_sha":prior_sha,"fault_restored":fault_restored,"retry_observed":retry_observed,"ration_at":ration_at,"errors":errors}
	if args.has("pics"):
		result["capture"]={"size":str(capture_size),"alternate_size":str(resize_size),"frames":snapshot_names,"resize_verified":resize_verified,"subtitle_sample":subtitle_sample,
			"ready_cover_present":ready_cover_present,"visible_entry":visible_entry}
	var f:=FileAccess.open(str(args.out),FileAccess.WRITE)
	if f==null:printerr("REPORT_WRITE_FAILED");quit(1);return
	f.store_string(JSON.stringify(result,"\t"));f.close()
	print("COLD_RETURN_DONE action=",action," errors=",errors," ",JSON.stringify(result.end))
	quit(int(errors>0))
func _run()->void:
	if not safe_profile() or not args.has("out"):
		printerr("REFUSED outside isolated HOME or missing out");quit(2);return
	action=str(args.get("action","focus"))
	expect_bits=int(args.get("bits","-1"))
	expect_repaired=args.get("road","0")=="1"
	trace_setup=str(args.get("setup","authentic"))
	if expect_bits not in [0,1,2,3]:quit(2);return
	if args.has("pics"):
		var dimensions:PackedStringArray=str(args.get("capture_size","")).split("x")
		if dimensions.size()!=2:printerr("Missing capture_size");quit(2);return
		capture_size=Vector2i(int(dimensions[0]),int(dimensions[1]))
		resize_size=Vector2i(int(args.get("resize_width","0")),int(args.get("resize_height","0")))
		if capture_size not in [Vector2i(1280,720),Vector2i(1920,1080)] or resize_size not in [Vector2i(1280,720),Vector2i(1920,1080)] or resize_size==capture_size:
			printerr("Unsupported capture/resize dimensions");quit(2);return
	PlaytestLogger.log_dir="user://qa_playtests"
	PlaytestSession.fixed_seed=int(args.get("seed","3"))
	for f in Names:prior_sha[f]=FileAccess.get_sha256("user://"+f)
	initial_sha=FileAccess.get_sha256(data_slot)
	if not await open_title():quit(1);return
	initial=snapshot()
	print("COLD_ENTRY ",JSON.stringify(initial))
	chk(rr.run.rooms==2 and rr.run.guard_bits==expect_bits and rr.run.road==expect_repaired and not rr.run.seal,"earned room2 guard/road entry matches fixture scope")
	chk(initial.slot_sha==initial_sha and initial.credits==count_bits(expect_bits),"load does not mint credits or write save")
	if not expect_repaired:chk(not initial.cart_running and initial.attempt==0,"unrepaired cold does not restart cart")
	chk(initial.hp==fig.max_health,"no pre-entry damage")
	if args.has("pics"):
		chk(root.scaling_3d_scale==1.0 and GameSettings.render_scale()==1.0 and GameSettings.effects_level()==1
			and GameSettings.shake_percent()==0 and GameSettings.window_mode()==0 and not GameSettings.vsync_enabled()
			and is_equal_approx(GameSettings.camera_zoom(),16.5),"capture ordinary settings fixed in isolated HOME")
	if args.has("pics"):
		ready_process_frame=Engine.get_process_frames()
		ready_physics_frame=Engine.get_physics_frames()
		ready_cover_present=loading_cover_visible()
		print("VI_READY_OVERLAY visible=",ready_cover_present," process=",ready_process_frame,
			" physics=",ready_physics_frame," registered_original_ids=",initial.ids)
	shot("00-entry")
	# Focused RED: only this assertion should be red on 0/1/2 unrepaired baseline;
	# nice explicit RED tag for reviewer. Existing repaired cold and all3 are green.
	var restoration_ok: bool = initial.ids.is_empty() if expect_repaired else is_expected_guard_set(initial,expect_bits)
	chk(restoration_ok,"RESTORE_UNPAID_ORIGINAL_IDS")
	if action=="focus":await end_probe();return
	if action=="focus-visible":
		chk(args.has("pics"),"focus-visible requires actual native capture")
		if args.has("pics"):await wait_visible_focus()
		await end_probe();return
	# Ordinary route visual observer never waits or rewrites input timing.
	if args.has("pics"):
		observe_visible_entry()
		if visible_entry.is_empty():process_frame.connect(observe_visible_entry)
	if not restoration_ok and not args.has("observe_red"):
		await end_probe();return
	if action=="fault":install_fault()
	for frame in 4500:
		t=frame
		for code in release_due.keys():
			if t>=release_due[code]:input_edge(code,false);release_due.erase(code)
		observe()
		if action=="idle":
			steer(Vector3.ZERO)
			if t>=240:
				chk(last.hp==initial.hp and last.slot_sha==initial_sha and last.bits==expect_bits and last.runtime_kills==0 and last.ids.is_empty(),"repaired cold idle HP/credits unchanged")
				await end_probe();return
		elif action in ["east","west","repaired_direct"]:
			var at:Vector3=fig.motor.global_position
			if rr.cart_running:
				chk(rr.run.rooms==2 and rr.run.guard_bits==expect_bits and ar.kills==0 and is_instance_valid(rr.boss) and not rr.boss.exposed,"direct no forced kill or seal; meadow activates")
				chk(rr.run.road==(action!="east"),"road choice preserved")
				chk(fig.health>0,"direct route survives")
				shot("20-meadow");await end_probe();return
			if action=="west" and not rr.run.road:repair_step()
			elif action=="east":
				moving_to(Vector3(3.8,0,-28.8 if at.x<3.2 else -33),0.28)
			elif action=="west":
				# West gap: first move entirely clear of trunk, then continue south.
				moving_to(Vector3(-6.15,0,-28.8 if at.x>-5.7 else -33),0.28)
			else:moving_to(Vector3(-3.9,0,-34.5),0.3)
		elif action in ["return","fault","die","partial_return"]:
			if ar.finished:
				if action=="die" and not retry_observed:
					chk(ar._last_summary.get("outcome")=="DEFEAT" and rr.run.rooms==2 and rr.run.guard_bits==expect_bits,"real death at returned guard without payout")
					release_input()
					for f in 6000:
						if ar.results.accepting_input():break
						await process_frame
					var button:Button=ar.results.get("retry_button")
					await accept(button)
					var old:=ar
					for f in 1200:
						await process_frame
						if current_scene!=old and current_scene.get("ready_ok")==true:break
					ar=current_scene;attach_observer()
					chk(is_expected_guard_set(snapshot(),expect_bits) and rr.run.guard_bits==expect_bits,"real Results Retry restores only unpaid original IDs")
					retry_observed=true
					shot("retry");await end_probe();return
				chk(false,"unexpected death");await end_probe();return
			if action=="fault" and rr.run.save_error!=OK:
				if fault_seen<0:
					fault_seen=t
					chk(rr.run.guard_bits==expect_bits and ar.kills==0 and rr._pending_guards.size()>=1 and FileAccess.get_sha256(data_slot)==initial_sha,"failed guard transaction holds credit and save")
				if t-fault_seen>=30 and not fault_restored:
					release_fault()
					fault_restored=true
				steer(Vector3.ZERO)
			elif action=="partial_return" and rr.run.guard_bits!=expect_bits:
				chk(ar.kills==1,"only one newly paid guard");await end_probe();return
			elif rr.run.guard_bits!=3:
				if not fault_paths.is_empty() and fault_restored:release_fault()
				var body:Node3D=null
				for g in rr._guards:
					if is_instance_valid(g) and not g.is_dead() and (body==null or fig.motor.global_position.distance_to(g.global_position)<fig.motor.global_position.distance_to(body.global_position)):body=g
				if body==null:
					moving_to(Vector3(0,0,-17),0.35)
				elif action=="die":
					moving_to(body.global_position,1.4)
				elif fig.motor.global_position.z < -25.8:
					moving_to(Vector3(0,0,-23),0.35)
				else:
					if action=="partial_return" and rr.run.guard_bits!=expect_bits:
						chk(ar.kills==1,"only one newly paid guard");await end_probe();return
					duel(body)
			elif not rr.run.road:
				chk(ar.kills==2-count_bits(expect_bits),"one payment per missing ID")
				if action=="fault":chk(fault_restored,"blocked save actually recovered")
				if repaired_at<0:shot("10-cleared");repaired_at=t
				repair_step()
			else:
				moving_to(Vector3(-6.15,0,-29),0.2)
				if rr._ration_offered(fig.motor.global_position) and ration_at<0 and t-last_attack>=12:
					shot("11-shelf");tap(KEY_G);read_press=t;last_attack=t
				if rr._said.has(&"ration_station") and ration_at<0:
					ration_at=t
					chk(rr.run.guard_bits==3 and rr.run.rooms==2 and not rr.cart_running and not is_instance_valid(rr.boss),"quiet shelf read after repair and both earned credits")
					shot("12-read")
				if ration_at>=0:
					steer(Vector3.ZERO)
					if t-ration_at==15:tap(KEY_G)
					if t-ration_at>=60:
						chk(not rr._ration_offered(fig.motor.global_position) and rr._said.has(&"ration_station"),"shelf read not repeated")
						chk(ar.kills==2-count_bits(expect_bits),"shelf grants no extra kill")
						await end_probe();return
		else:chk(false,"unknown action");await end_probe();return
		if ar.finished and action!="die":chk(false,"unexpected direct defeat");await end_probe();return
		await physics_frame
	chk(false,"bounded test timeout");await end_probe()
