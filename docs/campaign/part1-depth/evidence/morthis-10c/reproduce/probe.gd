extends "res://tests/tools/part1_journey/morthis_after_garden.gd"
var start: int = -1
var finished_probe: bool = false
var events: Array = []
var states: Dictionary = {}
var keys: Dictionary = {}
var positions: Array = []
var before: Dictionary = {}
var mode: String = OS.get_environment("TACTIC")
var pictures: String = OS.get_environment("PROBE_FRAMES")
var snapnext: String = ""
var spawned: int = 0
var wait_first: bool = false
func _target() -> Node3D:
	if _route.run.active_group != "10c": return super()
	var best: Node3D
	var score: float = INF
	for body: Node3D in _arena.grunts:
		if not _hittable(body): continue
		var v: float = _flat(body.global_position).length()
		if (mode == "holder" and body is AshPuppetHolder) or (mode in ["puppets","cut"] and not body is AshPuppetHolder): v -= 1000.0
		if mode == "cut" and not body is AshPuppetHolder and body.stable_id==_arena.selector.get_locked_id(): v -= 500.0
		if v < score: best = body; score = v
	return best
func _send(code: int, pressed: bool) -> void:
	if start < 0 or finished_probe:
		super(code, pressed); return
	var edge:=InputEventKey.new()
	edge.physical_keycode=code as Key
	edge.keycode=code as Key
	edge.pressed=pressed
	Input.parse_input_event(edge)
	Input.flush_buffered_events()
	if pressed:
		var k:=OS.get_keycode_string(code as Key)
		keys[k]=int(keys.get(k,0))+1
func _on_foe_hit(body: Node, event: Dictionary) -> void:
	super(body,event)
	if _route.run.active_group != "10c" and not str(body.get_meta(&"morthis_actor","")).contains("10c"): return
	var kind: String = body.get_meta(&"morthis_kind","?")
	var actor: String = body.get_meta(&"morthis_actor","?")
	var health: float = float(body.receiver.health)
	events.append({"dt":_tick-start,"event":"hit","actor":actor,"kind":kind,"hp":health,"action":event.get("style_event","?"),"kane":str(_player.motor.global_position)})
	if not wait_first:
		wait_first = true
		snapnext = "first-contact"
func _observe() -> void:
	super()
	if _route.run.active_group=="10c" and start < 0:
		start=_tick
		before={"hp":_player.health,"pos":str(_player.motor.global_position),"cp":_route.run.local_checkpoint(),"prior":_route.run.cleared_groups.keys(),"i":_veyr_sha,"ii":_morthis_sha,"damage":_damage_total}
	if start < 0 or finished_probe: return
	var bodies: Array=[]
	for b: Node3D in _arena.grunts:
		var id: String = str(b.get_meta(&"morthis_actor",""))
		if not id.contains("10c"): continue
		var hp: float = float(b.receiver.health)
		var st: String = b.get_state_label()
		bodies.append([id,str(b.global_position),hp,st])
		var now: Array=[hp,st=="dead",st=="slack"]
		if states.get(id,[]) != now:
			events.append({"dt":_tick-start,"event":"state","actor":id,"hp":hp,"state":st,"held":b.has_meta(&"morthis_holder"),"pos":str(b.global_position)})
			states[id]=now
	if spawned < 3 and bodies.size()==3:
		spawned=3
		snapnext="all-spawned"
	if (_tick-start)%30 == 0: positions.append({"dt":_tick-start,"kane":str(_player.motor.global_position),"hp":_player.health,"bodies":bodies})
	if _route.run.cleared_groups.has("10c"):
		finished_probe=true
		var credits: Array=[]
		for id in _route.run.get("_soul_credits"):
			if str(id).contains("10c"): credits.append(id)
		var released: Array=[]
		for b: Node in _route.field.get("_lying"):
			if is_instance_valid(b): released.append(str(b.get_meta(&"morthis_actor","?")))
		var out: Dictionary={"mode":mode,"entry":before,"end":{"ticks":_tick-start,"hp":_player.health,"damage":_damage_total-before.damage,"credits":credits,"lying":released,"cp":_route.run.local_checkpoint(),"grunts":bodies.size(),"stills":_stills,"pulls":_pulls,"retries":_deaths,"i_unchanged":_veyr_sha==FileAccess.get_sha256(VeyrChapter.save_path),"ii_unchanged":_morthis_sha==FileAccess.get_sha256(GardenChapter.save_path)},"keys":keys,"events":events,"path":positions}
		var f:=FileAccess.open(_scratch.path_join("10c.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(out,"\t")); f.close()
		print("10C_VERIFIED ",mode," ",JSON.stringify(out.end)," keys=",keys)
		snapnext="clear"
func _picture_moments() -> void:
	if not pictures.is_empty() and not snapnext.is_empty():
		var label:=snapnext
		snapnext=""
		RenderingServer.force_draw()
		var im:=root.get_texture().get_image()
		if im != null and not im.is_empty():
			print("10C_FRAME ",label," ",im.get_size()," ",im.save_png(pictures.path_join(label+".png")))
	if finished_probe:
		_release_all()
		quit(0)

func _defend() -> bool:
	if mode=="cut" and _route.run.active_group=="10c": return false
	return super()
func _fight() -> void:
	if mode!="cut" or _route.run.active_group!="10c":
		super(); return
	var b:=_target()
	if not is_instance_valid(b): return
	var off:=_flat(b.global_position)
	if off.length()>1.9:
		_walk_toward(off); return
	_stuck_ticks=0
	_steer(off if _player.motor.facing.dot(off.normalized()) < 0.6 else Vector3.ZERO)
	var held: int=_arena.selector.get_locked_id()
	if held <= 0:
		_hold(KEY_Q,true)
	elif held != b.stable_id and _tick%9==0:
		_press(KEY_E)
	if held==b.stable_id and _tick>=_busy_until:
		_press(KEY_K)
		_busy_until=_tick+24
