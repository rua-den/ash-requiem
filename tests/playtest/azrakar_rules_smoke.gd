extends SmokeBase
## Fresh isolated region with the real motor, contacts, ordinary guard and a separate
## unarmed soldier. This does not replace independent menu, cold-process or visual QA.
const Run:=preload("res://game/campaign/azrakar/logic/run.gd")
const Route:=preload("res://game/campaign/azrakar/route/abyss_route.gd")
const S:=preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Ending:=preload("res://game/campaign/azrakar/ending/ending.gd")
const Bot:=preload("res://tests/playtest/support/morthis_bot.gd")
const Leg:=preload("res://game/campaign/legs/required_leg.gd")
const Hands:=preload("res://game/campaign/azrakar/boss/pairs.gd")
## A still hero for the palms' dice alone.
class StillHero extends Node:
	var motor:=Node3D.new()
	func _init()->void: add_child(motor)
	func receive_enemy_attack(_attack:Dictionary)->void: pass
var arena:Node3D
var route:Route
var bot:Bot
var tick:=0
func first_escape()->bool: return true
func seed_value()->int: return 21
func report_name()->String: return "azrakar_rules_smoke"
## Each blow of the fight as [tick it landed, windup ticks, pair, cycle, footprint x].
func _blows(value:int)->Array:
	PlaytestSession.fixed_seed=value
	var hero:=StillHero.new()
	root.add_child(hero)
	var field:=Hands.new()
	root.add_child(field)
	field.build(hero,21)
	field.zone(Hands.Kind.FIGHT,S.YIELDING_BOSS)
	var blows:Array=[]
	var span:=0
	var struck:=0
	for at in 6000:
		field.advance(1.0/60.0)
		if field.strikes>struck:
			struck=field.strikes
			blows.append([at,span,field.pair,field.cycle,snappedf(field.hands[field.pair*2].heel.x,0.01)])
			span=0
		elif field.warning and not field._did_hit: span+=1
	field.free()
	hero.free()
	return blows

func _rhythm()->void:
	var blows:=_blows(21)
	_check(blows.size()>20 and blows==_blows(21),"one seed rolls one palm fight (%d blows)" % blows.size())
	_check(blows!=_blows(22),"another seed rolls another fight")
	var hung:=0
	var followed:=0
	var shortest:=999
	var pairs:={}
	for i in blows.size():
		shortest=mini(shortest,blows[i][1])
		pairs[blows[i][2]]=true
		if blows[i][1]>int(Hands.LIFT+Hands.FALL)+1: hung+=1
		if i>0 and blows[i][3]==blows[i-1][3]: followed+=1
	_check(hung>0 and followed>0 and followed<blows.size()/2 and pairs.size()==3 and shortest>=21,
		"hanging palms %d, second blows %d, shortest windup %d ticks" % [hung,followed,shortest])

func _run()->void:
	_rhythm()
	var path:="user://azrakar-course-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var original:String=NoctharChapter.save_path
	NoctharChapter.save_path=path+".seven"
	var prior:=NoctharChapter.Run.new(NoctharChapter.save_path)
	_check(not AzrakarChapter.unlocked() and prior.start_new() and prior.read_lamp() and prior.clear_columns() and prior.subdue() and not AzrakarChapter.unlocked(),"defeated VII without case is not VIII access")
	_check(prior.open_case() and not AzrakarChapter.unlocked() and prior.finish_ending() and AzrakarChapter.unlocked() and prior.start_new() and AzrakarChapter.unlocked(),"only exact acknowledged VII gates VIII; replay is monotone")
	DirAccess.remove_absolute(NoctharChapter.save_path)
	NoctharChapter.save_path=original
	AzrakarChapter.run=Run.new(path)
	_check(AzrakarChapter.run.start_new() and Leg.complete(AzrakarChapter.run),"the slope road is behind for the abyss course")
	_check(not AzrakarChapter.run.subdue() and not AzrakarChapter.run.save_soldier(),"no early subdual, rescue or VIII")
	PlaytestSession.mode=PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen=true
	PlaytestSession.fixed_seed=seed_value()
	arena=(load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	route=Route.new(arena,10)
	arena._campaign_route=route
	root.add_child(arena)
	current_scene=arena
	await _frames(10)
	input_target=arena.player
	bot=Bot.new(arena,_key)
	await _walk(Vector3(3.5,0,-11.9),0.45,270)
	await _frames(15)
	_check(route.hands.hands.size()==6 and route.hands.strikes>0 and route.run.rooms==1,"actual paired pressure and walk beyond the fossil pillars")
	await _walk(S.SLAB,0.55,220)
	for i in 210:
		if route.hands.slab_open: break
		await physics_frame
	await _interact()
	_check(route.run.rooms==2 and not route.run.ladder and route.layout.slab_faces.visible,"actual open paired palms reveal shields and Tur relief; side ladder optional")
	await _walk(S.SURRENDER_ORIGIN,0.75,400)
	if not is_instance_valid(route.boss):
		_check(false,"live golem spawned")
		_finish(report_name())
		return
	var keeper_id:=route.boss.get_instance_id()
	for i in 1250:
		if route.run.rooms==3 or arena.player.is_dead(): break
		tick+=1
		var diff:Vector3=route.boss.global_position-arena.player.motor.global_position
		diff.y=0
		bot.steer(diff if diff.length()>0.64 else Vector3.ZERO)
		if diff.length()<2.0 and i%12==0: _tap(KEY_K if i%36==0 else KEY_J)
		await physics_frame
	bot.release()
	print("AZRAKAR_YIELD bossHP=",route.boss.receiver.health," hero=",arena.player.health," room=",route.run.rooms," strikes=",route.hands.strikes," foot=",arena.player.motor.global_position)
	if route.run.rooms!=3:
		_check(false,"ordinary Kane subdued actual receiver")
		_finish(report_name())
		return
	var cold:=Run.new(path)
	_check(cold.load_save()==OK and cold.rooms==3 and cold.surrender_side==route.mercy.side and not cold.seal and not cold.ending_pending and route.boss.yielded and not route.boss.receiver.enabled,"surrender recorded, cold checkpoint before rescue, no repeat boss or seal")
	_check(route.mercy.soldier!=route.boss and route.mercy.soldier.find_children("*","HitReceiver",true,false).is_empty() and arena.grunts.is_empty(),"another disarmed soldier, neither can pay for attacks")
	var side:int=route.mercy.side
	var hand=route.hands.hands[4 if side<0 else 5]
	_check(hand.contains(S.cover_point(side)) and hand.contains(S.soldier_point(side)) and not hand.contains(S.escape_point(side)),"same real falling hand spans all 3.75m to the soldier; clear escape remains")
	if first_escape():
		await _walk(S.escape_point(side),0.69,210)
		_tap(KEY_J)
		for i in 450:
			if route.mercy.attempts==2: break
			await physics_frame
		_check(route.mercy.misses==1 and route.mercy.attempts==2 and route.boss.get_instance_id()==keeper_id and route.run.rooms==3 and not route.run.seal,"saving oneself retries only the suspended hand without HP or seal credit")
		_check(route.mercy.side==side,"retry of the same suspended moment preserves the endangered soldier and lane")
		# Hold Guard at the clear exit BEFORE walking beneath the hand. A rising
		# native defense state, without a fresh button edge at the actual brace,
		# is not a rescue. Keep it held across retry to test stale input explicitly.
		_key(KEY_L,true)
		var stood_under:=false
		for i in 370:
			var toward:Vector3=S.cover_point(side)-arena.player.motor.global_position
			toward.y=0
			bot.steer(toward if toward.length()>0.64 else Vector3.ZERO)
			if toward.length()<0.9 and arena.player.is_guarding(): stood_under=true
			await physics_frame
			if route.mercy.attempts>=3 or route.run.seal: break
		_key(KEY_L,false)
		bot.steer(Vector3.ZERO)
		await _frames(4)
		_check(stood_under and route.mercy.attempts==3 and route.mercy.misses==2 and not route.run.seal,"guard held outside then carried under the palm cannot silently rescue")

	side=route.mercy.side
	var start:Vector3=arena.player.motor.global_position
	var duration:=0
	var available:float=route.mercy.WARNING_TICKS-route.mercy.elapsed
	for i in 220:
		var at:Vector3=S.cover_point(side)-arena.player.motor.global_position
		at.y=0
		if at.length()<=0.66: break
		bot.steer(at)
		duration+=1
		await physics_frame
	bot.steer(Vector3.ZERO)
	var healthy = route.run._store
	var failed := Run.Store.new(path+".cover-fault","azrakar","Azrakar R01")
	var blocked := ProjectSettings.globalize_path(failed._staging_path)
	if first_escape():
		DirAccess.make_dir_absolute(blocked)
		route.run._store=failed
	_key(KEY_L,true)
	var saw_support:=false
	for i in 400:
		if route.run.rooms==4 or (first_escape() and route.mercy.state==route.mercy.State.SAFE): break
		saw_support=saw_support or (route.mercy.state==route.mercy.State.SUPPORTING and route._late_badge._reason.begins_with("Hold Guard"))
		await physics_frame
	_key(KEY_L,false)
	_check(saw_support,"actual supporting state shows hold-through-soldier guidance")
	var camera: Camera3D = root.get_camera_3d()
	var ward: Vector3 = route.mercy.soldier.global_position
	var foot: Vector2 = camera.unproject_position(ward)
	var head: Vector2 = camera.unproject_position(ward + Vector3.UP * 1.60)
	var figure := Rect2(head - Vector2(10, 0), Vector2(20, foot.y - head.y))
	_check(not route.subs.box().intersects(figure), "rescue subtitle leaves the evacuee visible")
	if first_escape():
		_check(not route.run.seal and route._event==&"rescue" and route._hint.text.begins_with("SAVE FAILED") and not route._late_badge.visible,"successful physical shelter with failed IO must not claim durable receipt")
		route.run._store=healthy
		DirAccess.remove_absolute(blocked)
		await _frames(70)
	_check(route._hint.text=="Soldier sheltered" and not route._late_badge.visible,"only accepted rescue clears imperative hold and shows receipt")
	print("AZRAKAR_COVER side=",side," walk_ticks=",duration," available_ticks=",available," start=",start," hit_time=",route.mercy.elapsed," guard_ticks=",route.mercy.hold," soldier=",route.mercy.soldier.position," state=",route.mercy.state," rooms=",route.run.rooms)
	_check(route.run.rooms==4 and route.mercy.state==route.mercy.State.SAFE and route.mercy.soldier.position.distance_to(S.soldier_point(side))>2.7 and route.run.has_entitlement(Run.SEAL_VIII) and route.run.ending_pending,"fresh normal guard in real support lane and actual evacuation grant unique VIII")
	var after:=Run.new(path)
	_check(after.load_save()==OK and after.finish_ending() and not after.save_soldier() and after.start_new() and after.has_entitlement(Run.ENDING_ACK) and after.has_entitlement(Run.SEAL_VIII),"cold pending, one acknowledgement, replay retains two distinct facts")
	DirAccess.remove_absolute(path)
	AzrakarChapter.reset()
	_finish(report_name())
func _walk(at:Vector3,reach:float,budget:int)->void:
	for i in budget:
		var d:Vector3=at-arena.player.motor.global_position
		d.y=0
		if d.length()<=reach: break
		bot.steer(d)
		await physics_frame
	bot.release()
func _interact()->void:
	var key:=InputEventKey.new()
	key.physical_keycode=(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	key.keycode=(InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	key.pressed=true
	Input.parse_input_event(key)
	await _frames(3)
	key=key.duplicate()
	key.pressed=false
	Input.parse_input_event(key)
	await _frames(3)
