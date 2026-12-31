extends "res://.agent-work/independent/bragor_journey.gd"
const Floor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
var trace: Array = []
var seen: Dictionary = {}
var labels: Dictionary = {}
var wind_seen: Dictionary = {}
var keys: Dictionary = {}
var first_root: Dictionary = {}
var first_running: Dictionary = {}
var miss_before: Dictionary = {}
var start_t: int = -1
var pre: Dictionary = {}
var rest: Dictionary = {}
var mode: String = ""
var last_snapshot: Dictionary = {}
var room2_at: int = -1
var previous_hp: float = 120
var recorded: bool = false
var after_at: int = -1
var paid_at_road: int = -1
var phase_at: int = -1
var desired: int = 0
func shot() -> Dictionary:
	var bodies: Dictionary={}
	for b: Node3D in rr._guards:
		if is_instance_valid(b): bodies[str(rr._guards[b])]=[b.get_instance_id(),b.receiver.health,b.get_state_label(),str(b.global_position)]
	return {"tick":t,"rooms":rr.run.rooms,"cp":rr.run.local_checkpoint(),"bits":rr.run.guard_bits,"credits":rr.unique_kills(),"attempt":rr.attempt,"age":rr.cart_age,"escape":rr._escape,"misses":rr.misses,"cart":str(rr.layout.cart.position),"root":str(rr.layout.roots[&"first"].global_position),"root_serial":rr.layout.roots[&"first"].get_node("HitReceiver").serial,"hp":fig.health,"pos":str(fig.motor.global_position),"guards":bodies,"cuts":rr.cuts.keys(),"save":rr.run.save_error}
func input_edge(code:int,yes:bool)->void:
	if start_t>=0 and yes and not held.get(code,false): keys[OS.get_keycode_string(code as Key)]=int(keys.get(OS.get_keycode_string(code as Key),0))+1
	super(code,yes)
func guard_hit(body:Node,event:Dictionary)->void:
	trace.append({"kind":"guard_hit","tick":t,"id":labels.get(body.get_instance_id(),-1),"serial":event.get("attack_instance",fig.action_runner.instance_id),"hp":body.receiver.health,"style":event.get("style_event",""),"age":rr.cart_age,"bits":rr.run.guard_bits})
func player_hit(event:Dictionary)->void:
	trace.append({"kind":"player_damage","tick":t,"attack":event.get("attack",""),"outcome":event.get("outcome",""),"damage":event.get("damage",0),"hp":fig.health,"age":rr.cart_age,"bits":rr.run.guard_bits})
func root_struck(id:StringName)->void:
	if id!=&"first" or not first_root.is_empty():return
	first_root=shot()
	trace.append({"kind":"root_hit","tick":t,"serial":fig.action_runner.instance_id,"state":first_root})
	print("ROOT ",mode," ",JSON.stringify(first_root))
func strike_at(point:Vector3) -> void:
	var off:Vector3=point-fig.motor.global_position;off.y=0
	steer(off if off.length()>1.05 or fig.motor.facing.dot(off.normalized())<0.70 else Vector3.ZERO)
	if off.length()<2.0 and t-last_attack>=12:
		tap(KEY_J);last_attack=t
func duel(foe:Node3D)->void:
	input_edge(KEY_L,foe.state==AshGrunt.State.WINDUP)
	strike_at(foe.global_position)
func reached_road()->bool:
	return true
func persist()->void:
	release_input()
	var s:Dictionary=shot()
	var predecessor_unchanged:bool=true
	for file in pre: predecessor_unchanged=predecessor_unchanged and FileAccess.get_sha256("user://"+file)==pre[file]
	var result:Dictionary={"mode":mode,"seed":args.get("seed","3"),"entry":rest,"start":first_running,"cut":first_root,"road":s,"room2_tick":room2_at,"trace":trace,"inputs":keys,"i_v_hashes":pre,"i_v_unchanged":predecessor_unchanged,"errors":errors}
	var f:=FileAccess.open(str(args["out"]),FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"\t")); f.close()
	print("CART_DONE ",mode," ",JSON.stringify(s)," prior_same=",predecessor_unchanged)
	quit(int(errors>0 or not predecessor_unchanged))
func _run() -> void:
	mode=str(args.get("mode","A"))
	desired=1 if mode in ["B","Prep1","Bflank","PrepFlank","PrepEast"] else 2 if mode=="C" else 0
	PlaytestLogger.log_dir="user://qa_playtests"
	PlaytestSession.fixed_seed=int(args.get("seed","3"))
	for f in ["veyr_r03.cfg","garden_r01.cfg","morthis_r01.cfg","bragor_r01.cfg","nerissa_r01.cfg"]:
		pre[f]=FileAccess.get_sha256("user://"+f)
		chk(str(pre[f]).length()==64,"carried "+f)
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")));await settle(15)
	var title:=current_scene
	await accept(title.get("campaign_button"));await settle(15)
	var rows:Dictionary=title.get("_late_rows")
	var row:Dictionary=rows.get(&"gharoth_01",{})
	await accept(row.get("resume"))
	for i in 1400:
		await process_frame
		if current_scene!=title and current_scene.get("ready_ok")==true:break
	ar=current_scene;chk(ar!=title and ar.get("campaign_stage")==8,"real VI route")
	if errors:quit(1);return
	fig=ar.player;rr=ar._campaign_route
	fig.damaged.connect(player_hit)
	rr.layout.struck.connect(root_struck)
	rest=shot();print("ENTRY ",mode," ",JSON.stringify(rest))
	for frame in 5000:
		t=frame
		for k in release_due.keys():
			if t>=release_due[k]:input_edge(k,false);release_due.erase(k)
		var state:=shot()
		if rr.run.rooms==2 and room2_at<0:
			room2_at=t;trace.append({"kind":"road","state":state})
		if rr.run.rooms==2 and args.has("after") and (mode!="PrepEast" or rr.run.guard_bits!=0):
			# Same-scene warm control / repair-only setup. No remaining guard hits are sent.
			if after_at<0:
				after_at=t;paid_at_road=rr.run.guard_bits
				release_input()
				trace.append({"kind":"warm_road_start","state":state})
			var next: String=str(args.after)
			if rr.run.guard_bits!=paid_at_road:
				chk(false,"guard credits changed by warm travel");persist();return
			if ar.finished:
				chk(false,"unexpected warm control defeat");persist();return
			if rr.cart_running:
				chk(next in ["east","west"] and rr.run.road==(next=="west") and rr.run.guard_bits==paid_at_road and is_instance_valid(rr.boss) and not rr.boss.exposed,"warm direct actual meadow with zero further kills")
				persist();return
			if next in ["west","repair"] and not rr.run.road:
				moving_to(Floor.REPAIR,0.3)
				if rr._repair_in_reach(fig.motor.global_position) and t-last_attack>=12:
					tap(KEY_G);last_attack=t
			elif next=="repair":
				chk(rr.run.road and rr.run.local_checkpoint()=="M8_STATION" and rr.run.guard_bits==paid_at_road,"fresh repair earned actual station with partial guards")
				persist();return
			elif next=="west":
				var at: Vector3=fig.motor.global_position
				moving_to(Vector3(-6.15,0,-28.8 if at.x>-5.7 else -33),0.28)
			elif next=="east":
				var at: Vector3=fig.motor.global_position
				moving_to(Vector3(3.8,0,-28.8 if at.x<3.2 else -33),0.28)
			else:chk(false,"unknown after mode");persist();return
			await physics_frame
			continue
		if rr.run.rooms>=2 and mode.begins_with("cold"):
			# Wait after cold Continue and walk up to the old sentry route; don't cross into meadow.
			moving_to(Vector3(0,0,-17.0),0.3)
			if t>=240:persist();return
			await physics_frame
			continue
		elif rr.run.rooms==2 and ((mode.begins_with("Prep") and mode!="PrepEast") or (mode=="PrepEast" and rr.run.guard_bits!=0) or rr.run.guard_bits==3):
			if reached_road():persist();return
		if ar.finished:
			chk(false,"unexpected defeat")
			persist();return
		if rr.cart_running and rr.run.rooms==1 and start_t<0:
			start_t=t;first_running=state
		if start_t>=0 and state.attempt>int(first_running.attempt) and miss_before.size()>0:
			if not recorded:
				recorded=true
				trace.append({"kind":"timeout","before":miss_before,"after":state})
				print("TIMEOUT ",JSON.stringify(state))
		if rr.run.rooms==1 and rr.cart_running and mode=="D" and rr.misses==0:
			miss_before=state
		for g in rr._guards:
			if not is_instance_valid(g):continue
			var oid:int=g.get_instance_id()
			if not seen.has(oid):
				seen[oid]=true;labels[oid]=rr._guards[g];g.hit_taken.connect(guard_hit)
				trace.append({"kind":"spawn","id":rr._guards[g],"tick":t,"guard":str(g.global_position),"hp":g.receiver.health})
			if g.state==AshGrunt.State.WINDUP and not wind_seen.has(oid):
				wind_seen[oid]=true;trace.append({"kind":"first_threat","id":rr._guards[g],"tick":t,"age":rr.cart_age,"pos":str(g.global_position),"kane":str(fig.motor.global_position),"bits":rr.run.guard_bits})
		if state.bits!=last_snapshot.get("bits",-1):
			trace.append({"kind":"bits","state":state})
		last_snapshot=state
		if rr.run.rooms==0:
			var id:StringName=&"demo_b" if rr._demo_hit.has(&"demo_a") else &"demo_a"
			if rr._lit()==id:strike_at(Floor.DEMOS[id])
			else:moving_to(Floor.DEMOS[id],1.0)
		elif rr.run.rooms==1 and not rr.cart_running:
			if mode=="PrepEast" and fig.motor.global_position.x<5.1:moving_to(Vector3(5.5,0,-13.0),0.25)
			elif mode=="PrepEast":moving_to(Vector3(5.5,0,-16),0.25)
			elif mode in ["Bflank","PrepFlank"] and fig.motor.global_position.x>-5.1:moving_to(Vector3(-5.5,0,-13.0),0.25)
			elif mode in ["Bflank","PrepFlank"]:moving_to(Vector3(-5.5,0,-16),0.25)
			else:moving_to(Vector3(0,0,-16),0.4)
		elif rr.run.rooms==1 and not rr.cuts.has(&"first") and mode=="D" and rr.misses==0:
			# Wait by the entry; guard only, never counter or strike during the intentional timeout.
			steer(Vector3.ZERO);input_edge(KEY_L,true)
		else:
			var target:Node3D=null
			for g in rr._guards:
				if is_instance_valid(g) and not g.is_dead() and (target==null or target.global_position.distance_to(fig.motor.global_position)>g.global_position.distance_to(fig.motor.global_position)):
					target=g
			var kills:int=rr.unique_kills()
			if rr.run.rooms==1 and not rr.cuts.has(&"first") and kills>=desired:
				input_edge(KEY_L,false);strike_at(rr.layout.roots[&"first"].global_position)
			elif is_instance_valid(target):
				if mode=="PrepEast" and (rr.cuts.has(&"first") or rr.run.rooms==2):
					for g in rr._guards:
						if rr._guards[g]==1:target=g
					if target.receiver.health<=14:
						var off:Vector3=target.global_position-fig.motor.global_position;off.y=0
						steer(off if off.length()>1.05 or fig.motor.facing.dot(off.normalized())<0.70 else Vector3.ZERO)
						input_edge(KEY_L,false)
						if fig.action_runner.current_action==null and off.length()<1.8 and t-last_attack>=42:tap(KEY_J);last_attack=t
					else:duel(target)
				elif mode.begins_with("Prep") and rr.cuts.has(&"first"):steer(Vector3.ZERO)
				elif rr.run.rooms==1 and not rr.cuts.has(&"first") and kills<desired:
					if mode in ["Bflank","PrepFlank","PrepEast"]:
						for g in rr._guards:
							if rr._guards[g]==(1 if mode=="PrepEast" else 0):target=g
						duel(target)
						await physics_frame
						continue
					if mode in ["B","Prep1"]:
						# Stay west and use a neutral heavy instead of repeated broad light combo.
						var west:Node3D
						for g in rr._guards:
							if rr._guards[g]==0:west=g
						if is_instance_valid(west):target=west
						var off:Vector3=target.global_position-fig.motor.global_position;off.y=0
						if target.global_position.z < -16.2:
							moving_to(Vector3(-3.4,0,-14.8),0.2)
							input_edge(KEY_L,true)
						else:
							input_edge(KEY_L,target.state==AshGrunt.State.WINDUP)
							steer(off if off.length()>1.25 or fig.motor.facing.dot(off.normalized())<0.72 else Vector3.ZERO)
							if off.length()<1.8 and t-last_attack>=51:
								tap(KEY_K);last_attack=t
						await physics_frame
						continue
					# Draw the guards toward the entry first: do not inadvertently include the wheel in the attack arc.
					if target.global_position.z < -16.3:
						moving_to(Vector3(0.0,0,-14.2),0.2)
						input_edge(KEY_L,true)
					else:
						input_edge(KEY_L,target.state==AshGrunt.State.WINDUP)
						strike_at(target.global_position)
				else:duel(target)
			else:steer(Vector3.ZERO)
		await physics_frame
	chk(false,"timeout");persist()
