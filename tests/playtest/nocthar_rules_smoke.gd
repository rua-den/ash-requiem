extends SmokeBase
## Fixed-input native body/heel/case regression. Pre-bound arena uses its native scene,
## motor, collector, collisions and combat; official F5 save/menu traversal is a separate gate.
const Run := preload("res://game/campaign/nocthar/logic/run.gd")
const Route := preload("res://game/campaign/nocthar/route/vault_route.gd")
const S := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const Ending := preload("res://game/campaign/nocthar/ending/ending.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const Tuning := preload("res://game/campaign/nocthar/boss/watch_tuning.gd")
## A still hero for the keeper's dice alone.
class StillHero extends Node:
	var motor := Node3D.new()
	func _init() -> void: add_child(motor)
	func is_dead() -> bool: return false
	func receive_enemy_attack(_attack: Dictionary) -> void: pass
var arena: Node3D
var route: Route
var bot: Bot
var ticks := 0
func _run() -> void:
	_rhythm()
	var path := "user://nocthar-contract-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	var g := Run.new(path)
	_check(g.start_new() and not g.subdue() and not g.open_case() and g.read_lamp() and g.clear_columns() and g.subdue() and not g.seal,"first subdual persists separately without issuing a crescent")
	var mid := Run.new(path)
	_check(mid.load_save()==OK and mid.rooms==3 and not mid.balcony and not mid.ending_pending and not mid.seal,"cold resume is at closed case; note optional")
	_check(mid.open_case() and not mid.open_case() and mid.ending_pending and mid.finish_ending() and mid.start_new() and mid.has_entitlement(Run.SEAL_VII) and mid.has_entitlement(Run.ENDING_ACK),"one crescent from case, durable acknowledgment")
	var optional := Run.new()
	_check(optional.start_new() and optional.read_lamp() and optional.clear_columns() and optional.read_balcony() and optional.rooms==2 and not optional.seal,"optional cuff letter can be read after the gallery without skipping keeper or case")
	var original: String = GharothChapter.save_path
	GharothChapter.save_path = path+".six"
	var sixth := GharothChapter.Run.new(GharothChapter.save_path)
	var food := {&"wheel":true,&"flank":true,&"high":true}
	_check(not NoctharChapter.unlocked() and sixth.start_new() and sixth.clear_demo() and sixth.free_first_cart() and sixth.rescue_food(food,true) and sixth.subdue() and not NoctharChapter.unlocked(),"valid earned VI without first acknowledgement still cannot open VII")
	_check(sixth.finish_ending() and NoctharChapter.unlocked() and sixth.start_new() and NoctharChapter.unlocked(),"exact earned VI and its durable ending survive prior replay")
	DirAccess.remove_absolute(GharothChapter.save_path)
	GharothChapter.save_path = original
	DirAccess.remove_absolute(path)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 14
	NoctharChapter.reset()
	arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	route = Route.new(arena,9)
	_check(Leg.complete(route.run),"the lamp street is behind this fixture (nocthar_leg_smoke walks it)")
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	await _frames(10)
	input_target = arena.player
	bot = Bot.new(arena,_key)
	await _interact()
	_check(route.run.rooms==0 and not route.layout.demo_trace.visible,"enter from far away cannot operate the lamp")
	await _walk(S.LAMP_HALL,0.54,150)
	await _interact()
	_check(route.run.rooms == 1 and route.layout.demo_trace.visible,"real walk plus local interaction reads material dust")
	await _walk(S.COLUMNS,1.2,290)
	if not route.watch.active:
		_check(false,"gallery began")
		_finish("nocthar_rules_smoke")
		return
	_check(route._late_badge._reason=="Read the dust first" and not route._late_badge._context_ready,"unread heel has no guessed target guidance")
	var full := route.watch.pool.health
	var false_slot := (route.watch.real_slot+1)%2
	var wrong0 := route.watch.mistaken
	await _swings(false_slot,3,245)
	print("NOCTHAR_GALLERY misses=",route.watch.mistaken," real=",route.watch.real_slot," cycle=",route.watch.cycle," HP=",route.watch.pool.health)
	_check(route.watch.mistaken >= wrong0+3 and route.watch.pool.health == full and arena.kills==0 and route.run.rooms==1,"three physically struck false bodies do not damage, advance, or grant kill credit")
	await _interact()
	var held_slot := route.watch.real_slot
	await _swings(held_slot,1,125)
	_check(route.run.rooms==2 and not route.run.balcony,"real gallery body advances without side letter")
	await _walk(S.STATION_CENTER+Vector3(0,0,2.2),0.75,430)
	if not route.watch.active:
		_check(false,"keeper began")
		_finish("nocthar_rules_smoke")
		return
	var before := route.watch.real_slot
	var cycle0 := route.watch.cycle
	var encounter_nodes := route.watch.get_child_count()
	var unmarked_windup := false
	var saw_dark := false
	var illegal_swap := false
	for i in 380:
		await physics_frame
		if route.watch.attacking and route.watch.get_child_count() == encounter_nodes:
			unmarked_windup = true
		if route.watch.darkened: saw_dark = true
		if route.watch.real_slot != before and not saw_dark: illegal_swap = true
		if route.watch.cycle != cycle0: break
	_check(unmarked_windup, "visible attack windup adds no floor lanes")
	_check(saw_dark and not illegal_swap and route.watch.real_slot != before and route.watch.pool.health == full,"slot changes only across visible darkness/relight; waiting cannot injure keeper")
	for i in 1900:
		if route.run.rooms==3 or arena.player.is_dead(): break
		if route.watch.darkened: bot.release()
		else:
			var target: Vector3 = route.watch.forms[route.watch.real_slot].global_position
			_drive(target,true)
		ticks += 1
		await physics_frame
	bot.release()
	print("NOCTHAR_TRUE contacts=",route.watch.correct," false=",route.watch.mistaken," HP=",route.watch.pool.health," hero=",arena.player.health," rooms=",route.run.rooms," foot=",arena.player.motor.global_position)
	_check(route.watch.pool.last_event.get("receiver_id",0)==route.watch.pool.receiver_id,"different heel slots emit one stable true victim identity")
	_check(route.run.rooms == 3 and not route.run.seal and not route.run.balcony and arena.kills==0,"only physical hits on genuine heel subdue; corpse and letters are not ordinary kills")
	await _interact()
	_check(not route.run.seal,"case cannot be claimed across the room")
	await _walk(S.CASE_POINT,0.62,200)
	var healthy = route.run._store
	var failed := Run.Store.new("user://nocthar-case-status-fault.cfg","nocthar","Nocthar R01")
	var blocked := ProjectSettings.globalize_path(failed._staging_path)
	DirAccess.make_dir_absolute(blocked)
	route.run._store=failed
	await _interact()
	_check(not route.run.seal and route._deferred==&"case" and route._hint.text.begins_with("SAVE FAILED") and not route._late_badge.visible,"case IO failure keeps truthful retry and no success badge in same frame")
	route.run._store=healthy
	DirAccess.remove_absolute(blocked)
	await _frames(70)
	_check(route.run.seal and route.run.ending_pending and route.layout.papers.visible and route._hint.text=="Courier case secured" and not route._late_badge.visible,"separate local inspection retry commits VII and clears imperative text")
	NoctharChapter.reset()
	_finish("nocthar_rules_smoke")

## Each knife as [tick it fell, windup ticks, true body, light].
func _knives(seed_value: int) -> Array:
	PlaytestSession.fixed_seed = seed_value
	var hero := StillHero.new()
	root.add_child(hero)
	var watch := Watch.new()
	root.add_child(watch)
	watch.setup(hero,14)
	watch.begin(false)
	var knives: Array = []
	var span := 0
	for tick in 6000:
		watch.advance(1.0/60.0)
		if watch.attacking: span += 1
		elif span > 0:
			knives.append([tick,span+1,watch.real_slot,watch.cycle])
			span = 0
	watch.free()
	hero.free()
	return knives

func _rhythm() -> void:
	var knives := _knives(14)
	_check(knives.size() > 20 and knives == _knives(14),"one seed rolls one fight (%d knives)" % knives.size())
	_check(knives != _knives(15),"another seed rolls another fight")
	var held := 0
	var followed := 0
	var shortest := 999
	for i in knives.size():
		shortest = mini(shortest,knives[i][1])
		if knives[i][1] > int(Tuning.WINDUP): held += 1
		if i > 0 and knives[i][3] == knives[i-1][3]: followed += 1
	_check(held > 0 and followed > 0 and followed < knives.size()/2 and shortest >= 21,
		"held knives %d, second knives %d, shortest windup %d ticks" % [held,followed,shortest])

func _swings(slot:int,total:int,budget:int)->void:
	var at:Vector3 = route.watch.forms[slot].global_position
	var n := route.watch.mistaken+route.watch.correct
	# Replant by ordinary steps after a moving slash. Standing still after a dash-through
	# strikes air, as it should; this fixture must actually land three distinct swings.
	var back := at + Vector3(0,0,1.55)
	for i in budget:
		var beat := i%44
		if beat < 16: _drive(back,false,0.22)
		else:
			var offset: Vector3 = at-arena.player.motor.global_position
			offset.y = 0
			bot.steer(offset)
			if offset.length()<1.65 and beat in [19,29,39]: _tap(KEY_J)
		ticks+=1
		await physics_frame
		if route.watch.mistaken+route.watch.correct >= n+total: break
	bot.release()
func _drive(at:Vector3,swing:bool,reach:=1.10)->bool:
	var diff:Vector3 = at-arena.player.motor.global_position
	diff.y=0
	if diff.length() > reach:
		bot.steer(diff)
		return false
	bot.release()
	if swing and ticks%10==0: _tap(KEY_K if ticks%30==0 else KEY_J)
	return true
func _walk(at:Vector3,reach:float,budget:int)->void:
	for i in budget:
		ticks+=1
		if _drive(at,false,reach): break
		await physics_frame
	bot.release()
func _interact()->void:
	var key := InputEventKey.new()
	key.physical_keycode = (InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	key.keycode = (InputSettings.current_key(AshCampaignInteract.ACTION) as Key)
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await _frames(3)
