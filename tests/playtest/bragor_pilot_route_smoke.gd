extends SmokeBase
## Scoped CP1 fixture ONLY. Actual authored map, mapped movement and attacks,
## no fabricated positions/HP after opening. Authentic I–III/IV is QA's route.
const Route := preload("res://game/campaign/bragor/route/foundry_route.gd")
const Riveter := preload("res://game/campaign/bragor/boss/riveter.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MAP := preload("res://game/campaign/bragor/route/foundry.tscn")
var arena: Node3D
var route: Route
var bot: Bot
var overlap := false
var actor_overlap := false
var companion_overlap := false
var old_path: String

func _run() -> void:
	IsolatedUserConfig.begin("bragor_pilot")
	InputSettings.reset_to_defaults()
	_check(WeaponRegistry.save_loadout([&"katana"]),"isolated Vesper-only loadout fixture")
	old_path=BragorChapter.save_path
	for side: float in [-1.0,1.0]:
		await _open(side)
		await _walk(Vector3(0,0,-16.35),.28,120)
		await _walk(Vector3(0,0,-19.2),.18,90)
		_check(arena.player.motor.global_position.z>-18 and route._active==-1 and route.run.rooms==1, "grounded forward input blocked before trigger at stock")
		await _walk(Vector3(0,0,-16.3),.28,90)
		await _walk(Vector3(side*2.8,0,-16.3),.25,120)
		await _walk(Vector3(side*2.8,0,-20.1),.28,180)
		_check(route._active==1 and route._living.size()==2 and route.run.rooms==1 and route.run.credited.size()==2,"same two actors, same credits across approach "+str(side))
		var ids: Array = route._living.values()
		_check(ids.has("shield") and ids.has("winder") and not route.run.mark_seen and not route.run.seal,"authored encounter only")
		await _walk(Vector3(side*2.8,0,-23.2),.35,160)
		_check(arena.player.motor.global_position.z<-22.4,"walk reconnects behind divider on "+str(side))
		await _walk(Vector3(-side*2.8,0,-23.2),.35,180)
		_check(arena.player.motor.global_position.x*side < -2.0,"switch approach by far turn "+str(side))
		await _walk(Vector3(-side*2.8,0,-17.1),.35,240)
		_check(arena.player.motor.global_position.z>-18.0,"backtrack other lane "+str(side))
		await _walk(Vector3(side*2.8,0,-16.4),.35,180)
		_check(arena.player.motor.global_position.x*side>2.0,"switch back across near turn "+str(side))
		for j:int in 85:
			await physics_frame
			_sample()
		_check(route.companion.global_position.distance_to(arena.player.motor.global_position)<4.3,"actual Kagari settles near Kane after switch "+str(side))
		print("ROUTE ",side," foot=",arena.player.motor.global_position," Kagari=",route.companion.global_position," enemy=",route.hammer_hand.global_position," save CP=",route.run.local_checkpoint())
		_check(not overlap and not actor_overlap and not companion_overlap,"no center-penetration observed in live path "+str(side))
		_check(route.run.rooms==1 and route.run.credited.size()==2 and route.layout.doors[1].collision_layer!=0,"no premature room grate or credit")
		await _close()
	await _jump_stock()
	await _interrupt_riveter()
	BragorChapter.save_path=old_path
	IsolatedUserConfig.end()
	_finish("BRAGOR_PILOT_ROUTE")

## The stock must not turn into a safe perch. Ground dash must collide, actual
## jump may land on it, and an ordinary opponent must still reach the player.
func _jump_stock() -> void:
	await _open(2.0)
	await _walk(Vector3(0,0,-16.3),.22,120)
	bot.steer(Vector3.FORWARD)
	_tap(KEY_F)
	await _frames(45)
	bot.steer(Vector3.ZERO)
	_check(arena.player.motor.global_position.z>-18 and route._active==-1,"real ground dash cannot pass the solid apron")
	await _walk(Vector3(0,0,-16.2),.22,100)
	_key(KEY_SPACE,true)
	await _walk(Vector3(0,0,-19.6),.18,90)
	_key(KEY_SPACE,false)
	await _frames(35)
	var pos:Vector3=arena.player.motor.global_position
	var top:bool=absf(pos.x)<.8 and pos.z<-17.7 and pos.z>-21.7 and pos.y>1.65 and arena.player.motor.is_on_floor()
	var hp:float=arena.player.health
	var got_hit:bool=false
	var saw_sweep_face:bool=false
	var sweep_band_ok:bool=true
	if top and route._active==1:
		for i:int in 420:
			await physics_frame
			_sample()
			var smith:Node3D=route.hammer_hand
			if is_instance_valid(smith) and smith.state==AshGrunt.State.WINDUP and smith._kind=="sweep":
				var at:Vector3=arena.player.motor.global_position
				if at.y>1.65 and absf(at.x)<.85 and at.z<-17.65 and at.z>-21.75 and smith._arc.contains(Vector3(at.x,1,at.z)):
					saw_sweep_face=true
					sweep_band_ok=sweep_band_ok and smith._arc.contains(at)
			if arena.player.health<hp:
				got_hit=true
			if got_hit and saw_sweep_face or arena.player.is_dead():
				break
	print("STOCK JUMP position=",pos," top=",top," active=",route._active," hp ",hp," -> ",arena.player.health," hit=",got_hit," sweep_in_planar_fan=",saw_sweep_face," retained_vertical_band=",sweep_band_ok)
	_check(top and got_hit,"a real jump lands on stock and a live opponent can hit the hero")
	_check(top and pos.y<=1.75 and sweep_band_ok,"stock-top standing motor remains in existing hammer strike height")
	await _walk(Vector3(2.8,0,pos.z),.35,160)
	_check(arena.player.motor.global_position.x>2.0 and not overlap and not actor_overlap and not companion_overlap,"jump/dash route exits stock to open approach without penetration")
	await _close()

## Real room1 east approach, target Riveter's body and wait until the visible
## ongoing stamp. A positive received hit must stop it without counting a repair.
func _interrupt_riveter() -> void:
	await _open(3.0)
	await _walk(Vector3(2.8,0,-16.3),.22,140)
	await _walk(Vector3(2.8,0,-20.2),.22,140)
	var riveter:Node3D=null
	for actor:Node3D in arena.grunts:
		if actor.get_script()==Riveter: riveter=actor
	_check(is_instance_valid(riveter),"east lane reaches real Riveter")
	if not is_instance_valid(riveter):
		await _close()
		return
	var hit:bool=false
	var last_attack:int=-100
	for i:int in 750:
		var prior_clock:float=riveter._clock
		var prior_hp:float=riveter.receiver.health
		var prior_repairs:int=riveter.repairs
		var offset:Vector3=riveter.global_position-arena.player.motor.global_position
		offset.y=0
		bot.steer(offset if offset.length()>1.2 or arena.player.motor.facing.dot(offset.normalized())<.74 else Vector3.ZERO)
		if prior_clock>0 and offset.length()<2.15 and i-last_attack>=14:
			_tap(KEY_J)
			last_attack=i
		await physics_frame
		_sample()
		if is_instance_valid(riveter) and prior_clock>0 and riveter.receiver.health<prior_hp and riveter._clock==0 and riveter._lockout>0 and riveter.repairs==prior_repairs:
			print("RIVETER BODY INTERRUPT hp ",prior_hp," -> ",riveter.receiver.health," stamp ",prior_clock," repairs=",prior_repairs," foot=",arena.player.motor.global_position," body=",riveter.global_position)
			hit=true
			break
		if arena.player.is_dead() or riveter.is_dead():
			break
	_check(hit,"native Vesper positive body damage interrupts active stamp")
	# Prioritize the actual body until its accepted death. The surviving smith
	# remains an ordinary fight; its hint must no longer ask for a dead riveter.
	for i:int in 650:
		if not is_instance_valid(riveter) or riveter.is_dead() or arena.player.is_dead():
			break
		var off:Vector3=riveter.global_position-arena.player.motor.global_position
		off.y=0
		bot.steer(off if off.length()>1.6 or arena.player.motor.facing.dot(off.normalized())<.7 else Vector3.ZERO)
		if off.length()<2.5 and i%20==0:
			_tap(KEY_K if i%40==0 else KEY_J)
		await physics_frame
		_sample()
	await _frames(3)
	if route.run.credited.has("winder") and not route.run.credited.has("shield"):
		_check(not route._objective.text.to_lower().contains("riveter"),"objective names surviving hammer after genuine Riveter death")
	else:
		_check(false,"accepted Riveter death must occur with living hammer, credits="+str(route.run.credited))
	bot.steer(Vector3.ZERO)
	await _close()

func _open(side:float) -> void:
	var path := "user://bragor-pilot-%d-%f.cfg" % [Time.get_ticks_usec(),side]
	BragorChapter.save_path=path
	var fixture := BragorChapter.Run.new(path)
	_check(fixture.start_new() and fixture.accept_actor(0,"sentry",false) and fixture.accept_actor(0,"smith",true),"isolated CP1 fixture only")
	BragorChapter.run=fixture
	PlaytestSession.fixed_seed=19
	PlaytestSession.mode=PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen=true
	CampaignBook.chapter=BragorChapter.ID
	arena=MAP.instantiate()
	root.add_child(arena)
	current_scene=arena
	await _frames(12)
	route=arena._campaign_route as Route
	input_target=arena.player
	bot=Bot.new(arena,_key)
	_check(arena.player.active_weapon().id==&"katana" and arena.player._slot_count()==1,"actual first-clear Vesper slot only")
	overlap=false
	actor_overlap=false
	companion_overlap=false
	_check(route!=null and route.run.rooms==1 and route.run.local_checkpoint()=="M6_PRESS","real map starts CP1")

func _walk(target:Vector3,reach:float,ticks:int) -> void:
	for i:int in ticks:
		var offset:Vector3=target-arena.player.motor.global_position
		offset.y=0
		if offset.length()<=reach or arena.player.is_dead(): break
		bot.steer(offset)
		await physics_frame
		_sample()
	bot.steer(Vector3.ZERO)
	await _frames(2)

func _sample() -> void:
	var foot:Vector3=arena.player.motor.global_position-Vector3.UP*AshPlayerAerial.STAND_HEIGHT
	overlap=overlap or _inside(foot)
	companion_overlap=companion_overlap or _inside(route.companion.global_position)
	for actor:Node3D in arena.grunts:
		if is_instance_valid(actor) and not actor.is_dead():
			actor_overlap=actor_overlap or _inside(actor.global_position-Vector3.UP*float(actor.air_height()))

func _inside(at:Vector3) -> bool:
	return absf(at.x)<.86 and at.z>-21.76 and at.z<-17.64 and at.y<.80

func _close() -> void:
	bot.release()
	arena.queue_free()
	await _frames(4)
	BragorChapter.reset()
