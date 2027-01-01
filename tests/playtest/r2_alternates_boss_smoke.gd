extends "res://tests/playtest/support/r2_training_harness.gd"
## Scope: five alternate actual-key representative boss contacts; frozen gate fixtures distinct from live openings.
const SEED := 61
const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
const VARKHAN := preload("res://game/campaign/maps/map_two_boss.tscn")
const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const BRAGOR := preload("res://game/campaign/bragor/boss/bragor.tscn")
const GHAROTH := preload("res://game/campaign/gharoth/boss/gharoth.tscn")
const MALACHAR := preload("res://game/campaign/throne/boss/malachar.tscn")
const CrownReceiver := preload("res://game/campaign/throne/boss/crown_receiver.gd")
const BossLimits := preload("res://game/weapons/framework/boss_limits.gd")
const ROWS: Array[Dictionary] = [
	{"id":&"katana","skill":&"katana_epitaph_cut","slot":1,"distance":1.3},
	{"id":&"gauntlets","skill":&"gauntlets_anvil_gate","slot":1,"distance":1.7},
	{"id":&"twin_blades","skill":&"twin_blades_cross_weave","slot":0,"distance":1.2},
	{"id":&"chain_whip","skill":&"chain_whip_reave_line","slot":1,"distance":2.4},
	{"id":&"bow","skill":&"bow_twin_rail","slot":0,"distance":4.0}
]
var _max := false
var _row: Dictionary = {}
var _boss: Node3D
var _receiver: HitReceiver
var _casts := 0
var _events: Array[Dictionary] = []
var _held: Dictionary = {}
var _souls := 0
var _cast_cd := 0

func _run() -> void:
	IsolatedUserConfig.begin("r2_alternates_boss")
	InputSettings.reset_to_defaults()
	_check(CharacterRegistry.select(&"ronin"),"isolated Kane")
	for stress:bool in [false,true]:
		_max=stress
		for row:Dictionary in ROWS:
			_row=row
			await _varkhan_contact()
		_row=ROWS[1]
		await _shield_bragor()
		_row=ROWS[2]
		await _kagari_gate()
		_row=ROWS[3]
		await _gharoth_shell()
		_row=ROWS[4]
		await _malachar_window()
	_max=false
	for entry:Array in [[VARKHAN,ROWS[0]],[KAGARI,ROWS[2]],[BRAGOR,ROWS[1]]]:
		_row=entry[1]
		await _live_opening(entry[0])
	IsolatedUserConfig.end()
	_finish("R2_ALTERNATES_BOSS_SMOKE")

func _open_mode(geometry:bool=true) -> void:
	var ids: Array[StringName] = [_row.id]
	await _open_prototype(ids,{_row.id:_row.skill},SEED,geometry)
	_place_player(Vector3.ZERO,Vector3.FORWARD)
	if _max:
		_player.skills.power_source=func(id:StringName)->Dictionary:
			# Explicit TEST-ONLY damage stress, never grant production alternate plus/extra projectiles.
			return {"skill_b":true,"a_plus":false,"b_plus":false,"damage_mult":1.375,"cooldown_mult":0.85 if id==&"twin_blades" else 0.68}
		_player.skills.refresh_power()
	_casts=0
	_souls=0
	_cast_cd=0
	_arena.souls.soul_dropped.connect(func(_a:int,_b:int,_c:int,_d:int)->void: _souls+=1)
	_events.clear()
	_held.clear()
	_player.skill_used.connect(func(index:int,skill:AshSkillDef)->void:
		_check(index==int(_row.slot) and skill.id==_row.skill,"actual intended selected alternate")
		_casts+=1
		_cast_cd=int(_player.skills.cooldown_left_ticks(index))
		var scale:float=1.0 if not _max else (0.85 if _row.id==&"twin_blades" else 0.68)
		_check(_cast_cd==roundi(skill.cooldown_ticks*scale),"actual chosen cooldown at native cast"))
	_check(not _player.skills.is_plus(int(_row.slot)) and not _arena._settlement.banks_progress,"explicit fixture power, never persisted")
	_check(is_equal_approx(float(_player.skills.weapon_damage_mult()),1.375 if _max else 1.0),"exact test-only damage multiplier; base no power")

func _spawn(scene:PackedScene,distance:float,live:=false)->void:
	if scene==KAGARI:
		var kagari:=KAGARI.instantiate() as AshGardenKagari
		kagari.setup(_player,_arena.director,940,11.0,Vector3.ZERO)
		kagari.position=Vector3(0,0,-distance)
		_arena.add_child(kagari)
		_arena.bind_campaign_hit_source(kagari)
		_player.set_target_candidates([kagari])
		if live:
			kagari.begin()
		else:
			kagari.auto_attack=false
		_boss=kagari
	else:
		_boss=_arena._spawn_grunt(scene,Vector3(0,0,-distance))
		_boss.rotation.y=PI
	_boss.set_physics_process(live)
	_receiver=_boss.get_node("HitReceiver") as HitReceiver
	_boss.connect("hit_taken",func(_who:Node,event:Dictionary)->void:_events.append(event))
	await _frames(4)

## Event health loss is separate from whole-fight HP delta (a dodge/Issen can hit too).
func _event_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for event: Dictionary in _events:
		rows.append({"cast":event.get("skill_cast",""),"style":event.get("style_event",""),
			"instance":event.get("attack_instance",0),"receiver":event.get("receiver_id",0),
			"window":event.get("window_index",-1),"loss":float(event.get("health_before",0.0))-float(event.get("health_after",0.0)),
			"dent":event.get("dent",0)})
	return rows

func _fixture_cast(reaction:StringName=&"_on_hit", hold:=Callable())->void:
	_player.reset_player()
	_place_player(Vector3.ZERO,Vector3.FORWARD)
	# reset_player must bind the explicit session again; never use manual hooks.
	if _max:
		_player.skills.power_source=func(id:StringName)->Dictionary:
			return {"skill_b":true,"a_plus":false,"b_plus":false,"damage_mult":1.375,"cooldown_mult":0.85 if id==&"twin_blades" else 0.68}
		_player.skills.refresh_power()
	_events.clear()
	var starts:=_casts
	var kills:int=_arena.kills
	var souls:=_souls
	var position_before:=_boss.global_position
	var health_before:=_receiver.health
	var hits_before:=_receiver.hit_count
	await _frames(4)
	_tap(KEYS[_row.slot])
	for frame:int in 150:
		if hold.is_valid(): hold.call()
		await physics_frame
		if _receiver.has_pending_reactions(): _receiver.drain_reactions(Callable(_boss,reaction))
		_arena.style_meter.advance(1)
		if frame>60 and _player.is_neutral() and not _player.skills.running() and not get_nodes_in_group(BowArrow.GROUP).any(func(n:Node)->bool:return (n as BowArrow).state==BowArrow.State.FLYING):
			break
	if hold.is_valid(): hold.call()
	if _receiver.has_pending_reactions(): _receiver.drain_reactions(Callable(_boss,reaction))
	_check(_casts==starts+1,"one actual native cast")
	_check(int(_arena.kills)==kills and _souls==souls, "no kill or soul credit from nonlethal fixture")
	_check(_boss.global_position.is_equal_approx(position_before), "frozen boss not forcibly displaced by skill")
	if _boss is AshGrunt:
		_check(_boss.state not in [AshGrunt.State.AIRBORNE,AshGrunt.State.GETUP], "no forced boss launch")
	if _row.id==&"bow":
		_check(_receiver.hit_count-hits_before<=1,"one receiver credit per rail volley")
	print("R2_ALT_BOSS_FIXTURE ",JSON.stringify({"scene":_boss.scene_file_path,"skill":_row.skill,
		"max_fixture":_max,"live":false,"input":KEYS[_row.slot],"casts":_casts-starts,"cd":_cast_cd,
		"accepted":_receiver.hit_count-hits_before,"events":_event_rows(),"health_before":health_before,
		"health_after":_receiver.health,"phase":_boss.get_state_label(),"kills":int(_arena.kills)-kills,"souls":_souls-souls}))
	_check(not _events.any(func(e:Dictionary)->bool:return e.has("r2_reave_goal") or e.has("r2_epitaph_consume")),"boss does not get forced move or seam bonus")

func _varkhan_contact()->void:
	await _open_mode()
	await _spawn(VARKHAN,float(_row.distance))
	var before:=_receiver.health
	await _fixture_cast()
	var lost:=before-_receiver.health
	_check(lost>0.0 and lost<before and not _boss.is_dead(),"actual single cast damages but cannot skip full boss")
	_check(BossLimits.boss_of(_receiver)==_boss and _receiver.has_meta(BossLimits.SPENT_META),"native boss cast-cap ledger")
	_check(lost<=before*0.6+0.001,"actual boss per-cast health cap")
	if _row.id==&"katana":
		_check((_player.skills.call("r2_seam_snapshot") as Dictionary).is_empty(),"Epitaph does not mark boss")
	print("R2_ALT_BOSS ",_row.skill," Varkhan fixture max=",_max," HP lost=",lost)
	await _close_arena()

func _shield_bragor()->void:
	await _open_mode()
	await _spawn(SHIELD,1.7)
	var before:=_receiver.health
	var posture:float=_boss.posture
	await _fixture_cast()
	_check(_receiver.hit_count>0 and _receiver.health==before and _boss.posture==posture,"raised front shield real contact zero HP/posture")
	await _close_arena()
	await _open_mode()
	await _spawn(BRAGOR,1.7)
	before=_receiver.health
	await _fixture_cast()
	_check(_receiver.hit_count>0 and _receiver.health==before and _boss.plates_left==3,"closed Bragor plates contacted: no HP or forced drop")
	_boss.posture=0.0
	var open:=func()->void:
		_boss.state=AshGrunt.State.RECOVERY
		_boss.set("_timer",0.0)
	var contacts:=_receiver.hit_count
	var old_dents:int=_boss.dents
	await _fixture_cast(&"_on_hit",open)
	_check(_receiver.hit_count>contacts and _receiver.health==before and _boss.plates_left>=2,"fixture exposed seam actual contact loses at most one plate")
	_check(_boss.plates_left<3 or _boss.dents>old_dents,"exposed seam actually receives a dent or sheds one plate")
	print("R2_ALT_BOSS_PLATES ",JSON.stringify({"max_fixture":_max,"plates":_boss.plates_left,"dents":_boss.dents,"hp":_receiver.health}))
	await _close_arena()

func _kagari_gate()->void:
	await _open_mode()
	await _spawn(KAGARI,1.3)
	var gates:=_receiver as AshGardenKagariReceiver
	var full:=_receiver.health
	await _fixture_cast()
	_check(_receiver.health<full and _receiver.health>gates.floor_health and _boss.phase==1,"full Kagari phase takes actual hit without skipping")
	for phase: int in [1,2]:
		var floor_hp:=gates.floor_health
		_receiver.health=floor_hp+5.0
		await _fixture_cast()
		_check(_receiver.health==floor_hp and gates.immune and _boss.phase==phase+1,"actual crossed windows obey Kagari one phase gate")
		var hits:=_receiver.hit_count
		await _fixture_cast()
		_check(_receiver.health==floor_hp and _receiver.hit_count==hits,"immune phase gate refuses later cast")
		# Fixture advances gate clock exactly as the existing all-boss smoke.
		gates.floor_health=float(_boss.call("_floor_of",_boss.phase))
		gates.immune=false
	await _close_arena()

func _gharoth_shell()->void:
	await _open_mode()
	await _spawn(GHAROTH,2.2)
	var before:=_receiver.health
	var feeds:Array[StringName]=[&"wheel"]
	_boss.shell(false,feeds)
	await _fixture_cast()
	_check(_receiver.health==before and _receiver.hit_count==0,"closed Gharoth shell refuses actual Reave")
	feeds.clear()
	_boss.shell(true,feeds)
	_boss.set_physics_process(false)
	await _frames(3)
	await _fixture_cast()
	_check(_receiver.health<before and not _boss.is_dead(),"open shell actual hit, no forced movement")
	await _close_arena()

func _malachar_window()->void:
	await _open_mode()
	await _spawn(MALACHAR,4.0)
	# Real bow contact uses one of its side rails. Stage the narrow ward at x=.8.
	_boss.global_position.x=0.8
	_player.set_target_candidates([])
	var stone:=CrownReceiver.stone_health()
	_receiver.health=stone
	_boss.set_wings()
	_boss.set_physics_process(false)
	await _frames(3)
	var hits:=_receiver.hit_count
	await _fixture_cast(&"_wing_contact")
	_check(_receiver.health==stone and _receiver.hit_count==hits,"closed ward no rail contact")
	_boss.set_window(true)
	await _fixture_cast(&"_wing_contact")
	_boss.set_window(false)
	_check(_receiver.hit_count>hits and _receiver.health<stone,"actual rail hits the open ward")
	_check(_receiver.health>=stone*(1.0-0.6)-0.001 and not _boss.submitted,"one rail volley cannot skip stone pool")
	await _close_arena()

func _steer(world:Vector3)->void:
	var dir:=world.normalized()
	var x:=dir.dot(_player.camera_right)
	var y:=dir.dot(_player.camera_back)
	for pair:Array in [[KEY_D,x>0.38],[KEY_A,x< -0.38],[KEY_S,y>0.38],[KEY_W,y< -0.38]]:
		if _held.get(pair[0],false)!=pair[1]:
			_held[pair[0]]=pair[1]
			_key(pair[0],pair[1])

func _live_opening(scene:PackedScene)->void:
	await _open_mode(false)
	await _spawn(scene,2.2,true)
	var before:=_receiver.health
	var tried:=false
	var threat_seen:=false
	var cast_phase: String=""
	var player_hp:float=_player.health
	var plates_before:int=int(_boss.plates_left) if scene==BRAGOR else -1
	_check(_boss.is_physics_processing(),"boss native AI live")
	var dodge_tick:=-100
	for frame:int in 600:
		if _player.is_dead() or _boss.is_dead(): break
		var off:=_offset(_boss)
		var threat:Dictionary=_boss.get_threat()
		var threatening:=bool(threat.get("threatening",false))
		threat_seen=threat_seen or threatening
		var sec:=float(threat.get("seconds_to_strike",-1.0))
		var recovering:bool=_boss.seam_open() if scene==BRAGOR else _boss.get_state_label()=="recovery"
		if not tried and _player.is_neutral() and recovering and off.length()<=float(_row.distance)+0.2:
			_steer(Vector3.ZERO)
			cast_phase=_boss.get_state_label()
			_tap(KEYS[_row.slot])
			tried=true
		elif threatening and sec>=0.0 and sec<(0.35 if scene==BRAGOR else 0.12) and frame-dodge_tick>30 and not _player.skills.running():
			_steer(-off)
			_tap(KEY_F)
			dodge_tick=frame
		elif not _player.skills.running():
			_steer(off if off.length()>float(_row.distance)-0.15 else Vector3.ZERO)
		else:
			_steer(Vector3.ZERO)
		await physics_frame
		_arena.style_meter.advance(1)
		if tried and _casts>0 and _player.is_neutral() and not _player.skills.running(): break
	_steer(Vector3.ZERO)
	_check(threat_seen,"actual live boss attack observed")
	_check(tried and _casts==1,"actual live recovery accepted selected skill")
	var action: AshSkillDef=_player.skills.skill(int(_row.slot))
	var chosen_events:Array[Dictionary]=_event_rows().filter(func(e:Dictionary)->bool:return String(e.cast)==String(action.action.action_id))
	_check(not chosen_events.is_empty(),"live boss received actual chosen alternate contact")
	var chosen_loss:=0.0
	for event:Dictionary in chosen_events:
		chosen_loss+=float(event.loss)
	var plates_after:int=int(_boss.plates_left) if scene==BRAGOR else -1
	if scene==BRAGOR:
		_check(plates_after>=plates_before-1 and _receiver.health==before,"one live seam opening: no phase skip or HP bypass")
	else:
		_check(chosen_loss>0.0,"actual alternate health loss separate from defensive return")
	_check(_souls==0 and int(_arena.kills)==0,"bounded live opening pays no kill or soul")
	print("R2_ALT_BOSS_LIVE ",JSON.stringify({"skill":_row.skill,"scene":scene.resource_path,"seed":SEED,
		"live":true,"attempted":tried,"casts":_casts,"phase_at_press":cast_phase,"hits":_receiver.hit_count,
		"boss_hp_loss":before-_receiver.health,"chosen_accepted_hp_loss":chosen_loss,"events":_event_rows(),
		"plates_before":plates_before,"plates_after":plates_after,"dents":int(_boss.dents) if scene==BRAGOR else -1,
		"player_hp_loss":player_hp-float(_player.health),
		"outcome":"player_death" if _player.is_dead() else ("boss_death" if _boss.is_dead() else "bounded"),
		"telegraph_observed":threat_seen,"limit_ticks":600,"note":"no forced phase, brain freeze or health refill"}))
	await _close_arena()
