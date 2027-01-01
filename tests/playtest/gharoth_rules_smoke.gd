extends SmokeBase
## Native component fixture. Middle checkpoint is seeded openly; subsequent sword and arrow
## cuts come only through the input collector. An independent F5 playthrough remains separate.
const Run := preload("res://game/campaign/gharoth/logic/run.gd")
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Ending := preload("res://game/campaign/gharoth/ending/ending.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const KEEPER := preload("res://game/campaign/gharoth/boss/gharoth.tscn")
const Rolls := preload("res://tests/playtest/support/boss_rhythm_rolls.gd")
var arena: Node3D
var route: Route
var bot: Bot

func _run() -> void:
	var path := "user://gharoth-contract-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	var fifth_path := path+".prior"
	var normal_fifth: String = NerissaChapter.save_path
	NerissaChapter.save_path = fifth_path
	var fifth := NerissaChapter.Run.new(fifth_path)
	_check(not GharothChapter.unlocked() and fifth.start_new() and fifth.reach_tower() and fifth.clear_archer() and fifth.subdue() and not GharothChapter.unlocked(), "first V ending pending is not VI access")
	_check(fifth.finish_ending() and GharothChapter.unlocked() and fifth.start_new() and GharothChapter.unlocked(),"validated exact acknowledged V remains usable while replaying")
	NerissaChapter.save_path = normal_fifth
	DirAccess.remove_absolute(fifth_path)
	var saved := Run.new(path)
	_check(saved.start_new() and not saved.free_first_cart() and not saved.subdue(),"skipping cannot open keeper or award VI")
	_check(saved.clear_demo() and saved.claim_guard(0) and not saved.claim_guard(0) and saved.free_first_cart() and saved.repair_road(),"first cart, unique guard, optional repaired station")
	var all := {S.WHEEL:true,S.FLANK:true,S.HIGH:true}
	_check(not saved.rescue_food({S.WHEEL:true,S.FLANK:true},true) and not saved.rescue_food(all,false) and not saved.subdue(),"requires all three identified feeders and actual safe cart")
	var cold := Run.new(path)
	_check(cold.load_save() == OK and cold.road and cold.guard_bits == 1 and cold.rooms == 2,"cold at station without invented cuts")
	_check(saved.rescue_food(all,true) and saved.subdue() and not saved.subdue() and saved.finish_ending() and saved.start_new() and saved.has_entitlement(Run.SEAL_VI) and saved.has_entitlement(Run.ENDING_ACK),"settle once, acknowledge, retain merit on replay")
	PlaytestSession.fixed_seed = 87
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(8)
	input_target = arena.player
	GharothChapter.run = cold
	route = Route.new(arena,8)
	arena._campaign_route = route
	route.build_art()
	route.place_player(arena.player.motor)
	route.start()
	bot = Bot.new(arena,_key)
	await _frames(18)
	_check(route.cart_running and is_instance_valid(route.boss) and not route.boss.exposed,"real meadow starts with three feeds, no free boss target")
	_check(route.layout.cart.find_children("*","Hurtbox",true,false).is_empty() and route.layout.family.find_children("*","HitReceiver",true,false).is_empty(),"civilian and ration cart have no HP/reward receivers")
	var base_hp: float = arena.player.health
	var previous_attempt := route.attempt
	await _frames(870)
	print("GHAROTH_CART_TIMEOUT ",route.attempt," misses ",route.misses," at ",route.layout.cart.position)
	_check(route.misses > 0 and route.attempt > previous_attempt and route.cuts.is_empty() and arena.player.health == base_hp and route.run.guard_bits == 1,"uncut cart rolls across real end and retries locally, no HP or guard payout")
	var kills: int = arena.kills
	for id: StringName in [S.WHEEL,S.FLANK]:
		var target: Vector3 = S.ROOTS[id]
		for i in 300:
			var offset: Vector3 = target-arena.player.motor.global_position
			offset.y = 0
			if offset.length() > 1.04: bot.steer(offset)
			else:
				bot.release()
				if i%12 == 0: _tap(KEY_J)
			await physics_frame
			if route.cuts.has(id): break
		bot.release()
		print("GHAROTH_CUT ",id," cuts=",route.cuts," at=",arena.player.motor.global_position," cart=",route.layout.cart.position," hit=",arena.player.melee_hitbox.last_reason)
		_check(route.cuts.has(id),"real base sword physically cut "+String(id))
	var high: Node3D = route.layout.roots[S.HIGH]
	_check(high.find_children("*","Hurtbox",true,false).is_empty() and not route.boss.exposed,"a sword cannot claim the high knot or damage closed shell")
	for i in 210:
		var offset: Vector3 = S.COMMAND_LEDGE-arena.player.motor.global_position
		offset.y = 0
		if offset.length() < 0.60: break
		bot.steer(offset)
		await physics_frame
	bot.release()
	_tap(KEY_U)
	await _frames(3)
	_check(route.flights == 1 and route.landings == 0 and not route.boss.exposed,"real command starts one visible flight, not a cut on key press")
	await _frames(90)
	print("GHAROTH_ARROW flights=",route.flights," landed=",route.landings," safe=",route.rescued," cuts=",route.cuts," rooms=",route.run.rooms," loc=",arena.player.motor.global_position)
	_check(route.landings == 1 and route.rescued and route.run.rooms == 3 and route.boss.exposed and not route.run.seal and arena.kills == kills,"three real interruptions and cart escape open live boss without score or Seal VI")
	await _check_rhythm()
	GharothChapter.reset()
	DirAccess.remove_absolute(path)
	_finish("gharoth_rules_smoke")

## Seed checks, then one live keeper: a held third swing and the lunge that sometimes follows the combo.
func _check_rhythm() -> void:
	_check(Rolls.fair_and_seeded(root, KEEPER), "Gharoth's choices and holds vary by seed, repeat with it, never wind up under 0.35 s")
	var rolled := Rolls.elite(root, KEEPER, 3)
	var follows := 0
	for line: String in rolled:
		follows += int(line.ends_with("|lunge"))
	_check(follows > 0 and follows < rolled.size(), "the follow-up lunge only sometimes comes (%d of %d)" % [follows, rolled.size()])
	if is_instance_valid(route.boss):
		route.boss.set_physics_process(false)
	var keeper: AshGrunt = arena._spawn_grunt(KEEPER, arena.player.motor.global_position * Vector3(1,0,1) + Vector3(1.8,0,0))
	keeper.shell(true, [] as Array[StringName])
	keeper._begin_windup("combo")
	keeper._hold = 0.5
	keeper._held_swing = 3
	keeper._follow = "lunge"
	var third := 0.0
	var followed := false
	for i in 420:
		await physics_frame
		if keeper.state == AshGrunt.State.WINDUP and keeper._kind == "combo" and keeper._combo_idx == 3:
			third = keeper._windup_len
		if keeper.state == AshGrunt.State.WINDUP and keeper._kind == "lunge":
			followed = true
			break
	print("GHAROTH_MIXUP third=%.2f followed=%s" % [third, followed])
	_check(is_equal_approx(third, 0.85), "the third swing hangs half a second longer in live physics")
	_check(followed, "the lunge comes out of the combo's recovery")
	arena.despawn_enemy(keeper)
