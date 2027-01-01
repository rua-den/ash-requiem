extends SmokeBase
## Native final-region course. Eight validated isolated prior replay records are fixtures.
## No throne campaign progress, opponent HP, actor position or last hit is seeded.
const Home:=preload("res://tests/playtest/support/throne_home_fixture.gd")
const Route:=preload("res://game/campaign/throne/route/throne_route.gd")
const S:=preload("res://game/campaign/throne/logic/throne_plan.gd")
const Run:=preload("res://game/campaign/throne/logic/run.gd")
const CrownReceiver:=preload("res://game/campaign/throne/boss/crown_receiver.gd")
const Store:=preload("res://game/campaign/garden/logic/run_store.gd")
const Gate:=preload("res://game/campaign/throne/logic/seal_gate.gd")
const Bot:=preload("res://tests/playtest/support/morthis_bot.gd")
const Story := preload("res://game/campaign/throne/story/throne_story.gd")
const Ward := preload("res://game/campaign/throne/boss/local_ward.gd")
const KING: PackedScene = preload("res://game/campaign/throne/boss/malachar.tscn")
## A still hero and a silent ally for the king's dice alone.
class StillHero extends Node:
	var motor := Node3D.new()
	var blows: Array = []
	func _init() -> void:
		add_child(motor)
	func is_dead() -> bool: return false
	func receive_enemy_attack(attack: Dictionary) -> String:
		blows.append(attack.damage)
		return "hit"
class StillAlly extends Node3D:
	func offer_ward(_at: Vector3, _look: Vector3) -> void: pass
	func release_ward() -> void: pass

## Each swing of the duel as [tick it left the windup, kind, windup ticks, follows another, damage seen so far].
func _swings_of(value: int) -> Array:
	PlaytestSession.fixed_seed = value
	var hall := Node3D.new()
	root.add_child(hall)
	var hero := StillHero.new()
	hall.add_child(hero)
	var king := KING.instantiate() as AshElite
	hall.add_child(king)
	king.set_physics_process(false)
	king.setup(hero, null, 1, 40.0)
	var swings: Array = []
	var was := AshGrunt.State.APPROACH
	for tick in 9000:
		# Near for the sword, now and then far enough for the lunge.
		hero.motor.global_position = king.global_position + Vector3(0, 0, 7.0 if tick % 900 > 780 else 1.6)
		king._physics_process(1.0 / 60.0)
		if king.state == AshGrunt.State.ACTIVE and was == AshGrunt.State.WINDUP and king._combo_idx == 1:
			swings.append([tick, king.last_kind, roundi(king.last_windup_seconds * 60.0), was, hero.blows.size()])
		if king.state == AshGrunt.State.WINDUP and was == AshGrunt.State.ACTIVE and not swings.is_empty():
			swings.back()[3] = -1 # the follow-up came straight out of that swing
		was = king.state
	var hits := hero.blows
	hall.free()
	swings.append(hits)
	return swings

## The wings volleys as [tick, volley, shards in the air, hits on the hero].
func _volleys_of(value: int) -> Array:
	PlaytestSession.fixed_seed = value
	var hall := Node3D.new()
	root.add_child(hall)
	var hero := StillHero.new()
	hall.add_child(hero)
	var ally := StillAlly.new()
	hall.add_child(ally)
	var ward := Ward.new()
	hall.add_child(ward)
	ward.setup(hero, ally, 23)
	hero.motor.global_position = S.THRONE_CENTER + Vector3(0, 0, 1.0)
	ward.start()
	var volleys: Array = []
	var seen: Array = []
	for tick in 4000:
		ward.advance(1.0 / 60.0)
		var now: Array = [ward.cycle, ward._shards.size(), hero.blows.size()]
		if now != seen:
			seen = now
			volleys.append([tick] + now)
	ward.stop()
	hall.free()
	return volleys

func _rhythm() -> void:
	var swings := _swings_of(23)
	var hits: Array = swings.pop_back()
	var again := _swings_of(23)
	again.pop_back()
	var other := _swings_of(24)
	other.pop_back()
	_check(swings.size() > 20 and swings == again, "one seed rolls one duel (%d swings)" % swings.size())
	_check(swings != other, "another seed rolls another duel")
	var kinds := {}
	var held := 0
	var followed := 0
	var shortest := 999
	for swing: Array in swings:
		kinds[swing[1]] = true
		var plain := {"combo": 48, "sweep": 66, "lunge": 42}
		if swing[2] > plain[swing[1]]:
			held += 1
		if swing[3] == -1:
			followed += 1
		shortest = mini(shortest, swing[2])
	_check(kinds.size() == 3 and held > 0 and followed > 0 and shortest >= 42,
		"held blades %d, follow-ups %d, shortest opening windup %d ticks" % [held, followed, shortest])
	_check(hits.any(func(damage: float) -> bool: return is_equal_approx(damage, 18.0 * 1.15)), "the king's blade hits 15% harder")
	var volleys := _volleys_of(23)
	_check(volleys.size() > 30 and volleys == _volleys_of(23) and volleys != _volleys_of(24),
		"the wings volleys repeat with the seed and differ between seeds (%d changes)" % volleys.size())

var home:=Home.new()
var arena:Node3D
var route:Route
var bot:Bot
var old_path:String
var hero:Node
func _run()->void:
	_rhythm()
	old_path=ThroneChapter.save_path
	ThroneChapter.save_path="user://throne-course-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	ThroneChapter.reset()
	var orphan:Control=(load(ThroneChapter.ENDING) as PackedScene).instantiate()
	root.add_child(orphan)
	await _frames(3)
	_check(orphan.view==null and orphan.notice!=null and not FileAccess.file_exists(ThroneChapter.save_path),"direct F6 aftermath cannot show result or create profile")
	orphan.queue_free()
	await _frames(2)
	if not home.setup():
		_check(false,"all eight isolated owner records validated")
		_close()
		return
	_check(ThroneChapter.resume()==OK and ThroneChapter.run.rooms==0,"eight exact real owner records authorize fresh throne run")
	var sixth: GharothChapter.Run = GharothChapter.peek()
	var sixth_state: Dictionary = sixth._snapshot()
	sixth_state.rooms = 3
	sixth_state.chapter_complete = true
	sixth_state.road = false
	sixth_state.leg = 3
	_check(sixth._store.write(sixth_state) == OK, "fixture VI with the washout left in place")
	var unrepaired_digest: String = FileAccess.get_sha256(GharothChapter.save_path)
	var spare:=Run.new()
	_check(spare.start_new() and not spare.take_crown() and not spare.order_withdrawal() and not spare.finish_ending(),"skip, title and isolated save cannot order retreat or acknowledge an unearned end")
	spare.pass_gate()
	spare.break_stone()
	spare.take_crown()
	spare._store=Store.new(ThroneChapter.save_path+".bad","throne","Throne R01")
	# Fault injection at the private test sibling: an existing directory cannot be
	# opened as the file. The real owner folder exists, so no noisy scan errors.
	var denied:=ProjectSettings.globalize_path(spare._store._staging_path)
	DirAccess.make_dir_absolute(denied)
	_check(not spare.order_withdrawal() and spare.rooms==3 and not spare.withdrawal_ordered and not spare.cradle_released,"failed real disk write does not issue world order or open Cradle")
	DirAccess.remove_absolute(denied)
	var invalid_path:=ThroneChapter.save_path+".invalid"
	var invalid:=Run.new(invalid_path)
	var broken:=spare._snapshot()
	broken.withdrawal_ordered=true
	broken.cradle_released=true
	var impossible:bool=invalid._store.write(broken)==OK and invalid.load_save()==ERR_FILE_CORRUPT and not invalid.start_new()
	_check(impossible and not invalid.withdrawal_ordered,"contradictory first-run room/order record is refused, not repaired or treated as evidence")
	DirAccess.remove_absolute(invalid_path)
	PlaytestSession.mode=PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen=true
	PlaytestSession.fixed_seed=23
	await _open_arena()
	var landmark_id:=route.layout.city.get_instance_id()
	await _walk(Vector3(0,0,-8),0.65,200)
	_check(route.run.rooms==1 and route.layout.inlays.size()==8 and not route.layout.entrance.closed,"physically approach eight distinct outer grooves, no center requirement")
	await _walk(S.THRONE_CENTER+Vector3(0,0,4),0.7,450)
	if not is_instance_valid(route.boss):
		_check(false,"Malachar naturally spawned")
		_close()
		return
	var costume:RefCounted=route.boss.get_meta(&"malachar_visual_state")
	_check(costume!=null and costume.current==0 and costume.crown.visible and costume.sword.visible and costume.city.get_ref()==route.layout.city and not costume.wings[0].visible,"real human uses native regalia, one sword and actual persistent city binding")
	var receiver:HitReceiver=route.boss.receiver
	var bar:AshEnemyBar=route.boss.get_node("PostureBar")
	_check(bar._rows.size()==2 and bar._rows[0].visible and bar._rows[1].visible,"human duel retains both actual health and posture rows")
	var prior_ratio:=bar._hp_ratio
	var prior_hp:=receiver.health
	var prior_hits:=receiver.hit_count
	var refused:=true
	for raw:Variant in [INF,-INF,NAN,-14.0,0.0,"50",null]:
		refused=receiver.apply_damage({"damage":raw}).is_empty() and refused
	_check(refused and receiver.health==prior_hp and receiver.hit_count==prior_hits and route.run.rooms==1 and bar._hp_ratio==prior_ratio,"malformed/non-positive damage cannot be clamped into a valid hit or advance the duel")
	# Match the independent organic heavy course that originally crossed at 40.
	# No phase health/state setter: heavy contacts must really break posture.
	# Heavies break posture on the way to the stone threshold; the bot also guards while the king winds up.
	var last_heavy:=-999
	var observed_stagger:=false
	for i in 2000:
		if route.run.rooms==2 or hero.is_dead(): break
		observed_stagger=observed_stagger or route.boss.state==AshGrunt.State.STAGGER
		var off:Vector3=route.boss.global_position-hero.motor.global_position
		off.y=0
		_key(KEY_L,route.boss.state==AshGrunt.State.WINDUP)
		bot.steer(off if off.length()>1.55 or hero.motor.facing.dot(off.normalized())<0.7 else Vector3.ZERO)
		if route.boss.posture>0.0 and off.length()<2.7 and i-last_heavy>25:
			_tap(KEY_K)
			last_heavy=i
		await physics_frame
	_key(KEY_L,false)
	bot.steer(Vector3.ZERO)
	print("THRONE_DUEL remaining=",route.boss.receiver.health," hero=",hero.health," room=",route.run.rooms)
	if hero.is_dead() or route.run.rooms!=2:
		_check(false,"human duel reached stone threshold by actual attacks")
		_close()
		return
	_check(costume.current==1 and costume.wings.size()==2 and costume.wings[0].visible and costume.wings[1].visible and costume.crown.visible and not costume.sword.visible and costume.city.get_ref()==route.layout.city,"same real actor now unfolds both wings, holds city and loses dueling blade")
	_check(observed_stagger and receiver.health==CrownReceiver.STONE_HEALTH and is_equal_approx(bar._hp_ratio,receiver.health/receiver.max_health) and bar._rows[0].visible and not bar._rows[1].visible,"actual native heavy posture break crosses to exact 80 stone HP, not pre-floor 40")
	# A fresh map from the earned wing checkpoint must start with the same HP
	# and a sealed receiver, before the first actual local ward.
	bot.release()
	arena.queue_free()
	await _frames(4)
	ThroneChapter.reset()
	_check(ThroneChapter.resume()==OK and ThroneChapter.run.rooms==2,"earned wings checkpoint cold-read exactly")
	await _open_arena()
	landmark_id=route.layout.city.get_instance_id()
	await _walk(S.THRONE_CENTER+Vector3(4.6,0,5.8),0.75,430)
	if not is_instance_valid(route.boss):
		_check(false,"cold wings actor naturally spawned")
		_close()
		return
	costume=route.boss.get_meta(&"malachar_visual_state")
	receiver=route.boss.receiver
	bar=route.boss.get_node("PostureBar")
	_check(receiver.health==CrownReceiver.STONE_HEALTH and route.boss.winged and not route.boss.open and is_equal_approx(bar._hp_ratio,receiver.health/receiver.max_health) and bar._rows[0].visible and not bar._rows[1].visible,"cold wings enter sealed at identical exact 80 HP, one real HP row and no disabled posture row")
	var before:float=route.boss.receiver.health
	var unobstructed_ward := false
	for i in 460:
		if route.ward.failures>=1: break
		await physics_frame
		if not route.ward._shards.is_empty():
			unobstructed_ward = route.ward._shown.is_visible_in_tree()
			for shot: Dictionary in route.ward._shards:
				unobstructed_ward = unobstructed_ward and shot.body.is_visible_in_tree() and not shot.has("shadow")
	_check(unobstructed_ward, "the ally ward and physical shards are visible without impact markers")
	_check(route.ward.failures>=1 and route.ward.suspended>0 and route.ward.outside_impacts>0 and route.boss.receiver.health==before and not route.run.crown_held,"missed volley: outside falls, inside hangs, no free damage or crown")
	var blocked_hp:=receiver.health
	var blocked_ratio:=bar._hp_ratio
	_check(not route.boss.open and receiver.apply_damage({"damage":25.0}).is_empty() and receiver.health==blocked_hp and bar._hp_ratio==blocked_ratio,"positive strike outside wing window changes neither HP nor native bar")
	var partial_seen:=false
	var all_live_ratios:=true
	for i in 2600:
		if route.run.rooms==3 or hero.is_dead(): break
		if route.ward.window: _duel(i)
		elif route.ward.running:
			var target:Vector3=route.ward.center
			if route.ward._visited: target=S.THRONE_CENTER
			elif route.ward._flat(hero.motor.global_position,target)<0.40 and not route.ward._shards[0].frozen:
				target+=Vector3(0.45,0,0.25)
			_steer(target,0.20)
		await physics_frame
		if route.run.rooms==2 and receiver.health<blocked_hp and receiver.health>0 and not receiver.has_pending_reactions():
			partial_seen=true
			all_live_ratios=all_live_ratios and is_equal_approx(bar._hp_ratio,receiver.health/receiver.max_health)
	bot.steer(Vector3.ZERO)
	_check(partial_seen and all_live_ratios,"actual accepted nonfatal wing contacts reduce native readout to exact authoritative ratio")
	print("THRONE_FINAL opening=",route.ward.openings," resisted=",route.ward.endured," miss=",route.ward.failures," rock in/out=",route.ward.suspended,"/",route.ward.outside_impacts," boss=",route.boss.receiver.health," hp=",hero.health," rooms=",route.run.rooms)
	if route.run.rooms!=3:
		_check(false,"real Kane reached shelter and personally struck final body")
		_close()
		return
	var cold:=ThroneChapter.peek()
	_check(cold.rooms==3 and cold.crown_held and not cold.withdrawal_ordered and not cold.ending_pending and not cold.cradle_released and not cold.has_entitlement("Malachar.Seal.IX"),"cold awaiting-order checkpoint; victory alone neither commands nor issues a ninth seal")
	_check(route._order_report == Story.order_report(Story.Road.WASHOUT) and FileAccess.get_sha256(GharothChapter.save_path) == unrepaired_digest,
		"the live crown transfer reads the unrepaired VI report without writing VI")
	var procession_at_rest: Vector3 = route.layout.procession.stretcher.position
	var spear_at_rest: float = route.layout.procession.spears[0].rotation.z
	_check(route.layout.procession.visible and route.layout.procession.stretcher.has_node("WoundedPassenger/SplitBrassShield"), "the occupied stretcher and familiar shield wait behind both ranks")
	_check(route.layout.city.get_instance_id()==landmark_id and route.layout.city.visible and is_instance_valid(route.layout.crown),"same lit city, physically held crown and relaxed keeper")
	_check(costume.current==2 and not costume.crown.visible and not costume.wings[0].visible and is_instance_valid(route.layout.crown.get_node_or_null("BrokenSixPointCrown")),"the exact regalia crown appears only on the recipient while king's wings relax")
	await _frames(20)
	_check(bar._dead and not bar.is_processing() and not bar.visible and not bar.is_shown(),"surrender hides both stock rows persistently rather than showing a defeated king as fighting")
	bot.release()
	arena.queue_free()
	await _frames(4)
	sixth_state.road = true
	_check(sixth._store.write(sixth_state) == OK, "fixture VI with the repaired road on cold reopen")
	var repaired_digest: String = FileAccess.get_sha256(GharothChapter.save_path)
	ThroneChapter.reset()
	_check(ThroneChapter.resume()==OK,"cold re-read of awaiting-order record succeeds without replay")
	await _open_arena()
	_check(route.run.rooms==3 and route.boss.submitted and not route.boss.receiver.enabled and not route.ward.running and route.layout.post.visible and not route.order_armed and route.commands==0 and not route.boss.get_node("PostureBar").visible and route.boss.get_node("PostureBar")._dead,"fresh arena restores only the surrendered king, crown and officer; no duel or automatic order")
	_check(route._order_report == Story.order_report(Story.Road.REPAIRED) and FileAccess.get_sha256(GharothChapter.save_path) == repaired_digest,
		"cold crown restoration reads the other route without changing VI")
	sixth_state.rooms = 0
	sixth_state.chapter_complete = false
	_check(sixth._store.write(sixth_state) == OK and route._read_order_report() == Story.order_report(Story.Road.UNKNOWN),
		"a replayed VI keeps its seal but falls back to the neutral officer prompt")
	_check(route._order_report == Story.order_report(Story.Road.REPAIRED), "the officer keeps his cached briefing while the player approaches")
	sixth_state.rooms = 3
	sixth_state.chapter_complete = true
	_check(sixth._store.write(sixth_state) == OK, "restore completed VI fixture before the real order")
	var interact: Key = InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	# Hold interact before entering the separate outward-facing post, then wait.
	_button(interact,true)
	await _walk(S.ORDER_POINT+Vector3(0,0,-1.30),0.55,210)
	await _walk(S.ORDER_POINT+Vector3(0,0,0.20),0.17,100)
	await _frames(55)
	route.subs.clear()
	_check(route.run.rooms==3 and route.commands==0,"held interact across approach and dismissing the briefing cannot issue the order")
	_button(interact,false)
	await _frames(5)
	var order_store:=ThroneChapter.run._store
	var order_fault:=Store.new(ThroneChapter.save_path+".order-fault","throne","Throne R01")
	var order_blocked:=ProjectSettings.globalize_path(order_fault._staging_path)
	DirAccess.make_dir_absolute(order_blocked)
	ThroneChapter.run._store=order_fault
	_button(interact,true)
	await _frames(4)
	_check(route.run.rooms==3 and route.commands==0 and route.run.save_error!=OK and not ThroneChapter.peek().withdrawal_ordered,"an actual qualified order press hits failed save and issues no order")
	_check(route.layout.procession.stretcher.position == procession_at_rest and route.layout.procession.spears[0].rotation.z == spear_at_rest,
		"failed write leaves both ranks and the wounded waiting")
	ThroneChapter.run._store=order_store
	DirAccess.remove_absolute(order_blocked)
	await _frames(60)
	_check(route.run.rooms==3 and route.commands==0 and not ThroneChapter.peek().withdrawal_ordered and not route.order_armed,"restored disk during an existing held order press does not auto-retry after cooldown")
	_button(interact,false)
	await _frames(5)
	_button(interact,true)
	await _frames(3)
	_button(interact,false)
	await _frames(3)
	_check(route._hint.text=="Withdrawal ordered" and not route._late_badge.visible,"successful order shows durable receipt rather than a fresh imperative prompt")
	print("THRONE_ORDER foot=",hero.motor.global_position," face=",hero.motor.facing," armed=",route.order_armed," room=",route.run.rooms)
	_check(route.commands==1 and route.run.ending_pending and route.run.cradle_released and route.run.withdrawal_ordered and not route.run.part_i_complete,"fresh physical order turns back reinforcements and releases the Cradle before credits")
	if not route.run.ending_pending:
		_close()
		return
	await _frames(27)
	_check(route.layout.procession.stretcher.position.z > procession_at_rest.z and absf(route.layout.procession.spears[0].rotation.z) > absf(spear_at_rest)
		and absf(route.layout.procession.spears[2].rotation.z) > absf(spear_at_rest), "only the saved order parts both ranks, lowers their spears and moves the stretcher")
	for i in 230:
		await physics_frame
		if current_scene!=null and current_scene.name=="QuietAftermath": break
	_check(current_scene!=null and current_scene.name=="QuietAftermath" and current_scene.view!=null,"actual earned route goes to the quiet epilogue, not Lab results")
	await _frames(40)
	var healthy:=ThroneChapter.run._store
	var failed:=Store.new(ThroneChapter.save_path+".ack-fault","throne","Throne R01")
	var blocked:=ProjectSettings.globalize_path(failed._staging_path)
	DirAccess.make_dir_absolute(blocked)
	ThroneChapter.run._store=failed
	_button(KEY_ESCAPE,true)
	await _frames(5)
	_button(KEY_ESCAPE,false)
	await _frames(18)
	var pending:=ThroneChapter.peek()
	var focused:=root.gui_get_focus_owner() as Button
	_check(pending.ending_pending and not pending.part_i_complete and current_scene!=null and current_scene.name=="QuietAftermath" and focused!=null and focused.text=="Retry acknowledgement","failed final write preserves pending record and offers a focused real Retry without a title/final credit")
	ThroneChapter.run._store=healthy
	DirAccess.remove_absolute(blocked)
	_button(KEY_ENTER,true)
	await _frames(2)
	_button(KEY_ENTER,false)
	await _frames(20)
	cold=ThroneChapter.peek()
	_check(cold.chapter_complete and cold.part_i_complete and not cold.ending_pending and current_scene!=null and current_scene.scene_file_path==PlaytestSession.MENU_SCENE,"fresh retry acknowledges the earned epilogue and goes straight to title without rank stinger")
	_check(ThroneChapter.resume()==OK and ThroneChapter.destination()==PlaytestSession.MENU_SCENE and ThroneChapter.peek().part_i_complete,"Continue does not silently replay or overwrite a finished Part I")
	_check(ThroneChapter.replay()==OK and ThroneChapter.peek().rooms==0 and ThroneChapter.peek().withdrawal_ordered and ThroneChapter.peek().cradle_released and ThroneChapter.peek().part_i_complete,"only intentional replay reopens the duel, never restarts the real war")
	await _check_replay_procession()
	_close()

func _check_replay_procession() -> void:
	# The original duel and order above were physical. Stage only the replay crown
	# checkpoint here to exercise its actual cold load and independent order.
	var replay: Run = ThroneChapter.run
	var staged: bool = replay.pass_gate() and replay.break_stone() and replay.take_crown()
	_check(staged, "stage the replay's saved crown without changing its completed world flags")
	if not staged:
		return
	ThroneChapter.reset()
	var restored: bool = ThroneChapter.resume() == OK
	_check(restored and ThroneChapter.run.rooms == 3, "cold replay restores the pending dramatic order")
	if not restored:
		return
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await _frames(2)
	await _open_arena()
	var waiting: Vector3 = route.layout.procession.stretcher.position
	var spear: float = route.layout.procession.spears[0].rotation.z
	_check(route.layout.shutter.visible and route.layout.procession.visible and route.layout.procession._elapsed == 0.0
		and route.run.withdrawal_ordered and route.run.cradle_released and route.run.part_i_complete,
		"the cold replay shows waiting ranks and a closed shutter with the real world already released")
	var interact: Key = InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	_button(interact, true)
	await _walk(S.ORDER_POINT + Vector3(0, 0, -1.30), 0.55, 210)
	await _walk(S.ORDER_POINT + Vector3(0, 0, 0.20), 0.17, 100)
	await _frames(55)
	_check(route.run.rooms == 3 and route.commands == 0 and route.layout.shutter.visible
		and route.layout.procession.stretcher.position == waiting and route.layout.procession.spears[0].rotation.z == spear,
		"the replay crown and a held confirm keep the ranks waiting")
	_button(interact, false)
	await _frames(5)
	_button(interact, true)
	await _frames(3)
	_button(interact, false)
	await _frames(27)
	var cold: Run = ThroneChapter.peek()
	_check(route.commands == 1 and cold.ending_pending and cold.withdrawal_ordered and cold.cradle_released and cold.part_i_complete,
		"one fresh replay order advances its checkpoint and preserves the one real release")
	_check(not route.layout.shutter.visible and route.layout.procession.stretcher.position.z > waiting.z
		and absf(route.layout.procession.spears[0].rotation.z) > absf(spear),
		"only that new physical order opens the replay shutter and moves the procession")

func _open_arena()->void:
	arena=(load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	route=Route.new(arena,11)
	arena._campaign_route=route
	root.add_child(arena)
	current_scene=arena
	await _frames(10)
	hero=arena.player
	input_target=hero
	bot=Bot.new(arena,_key)

func _duel(i:int)->void:
	var d:Vector3=route.boss.global_position-hero.motor.global_position
	d.y=0
	bot.steer(d if d.length()>0.72 else Vector3.ZERO)
	if d.length()<1.95 and i%12==0: _tap(KEY_K if i%36==0 else KEY_J)
func _steer(target:Vector3,reach:float)->bool:
	var d:Vector3=target-hero.motor.global_position
	d.y=0
	bot.steer(d if d.length()>reach else Vector3.ZERO)
	return d.length()<=reach
func _walk(target:Vector3,reach:float,budget:int)->void:
	for i in budget:
		if _steer(target,reach): break
		await physics_frame
	bot.steer(Vector3.ZERO)
func _button(code:int,on:bool)->void:
	var key:=InputEventKey.new()
	key.physical_keycode=code as Key
	key.keycode=code as Key
	key.pressed=on
	Input.parse_input_event(key)
func _close()->void:
	home.close()
	DirAccess.remove_absolute(ThroneChapter.save_path)
	ThroneChapter.save_path=old_path
	ThroneChapter.reset()
	_finish("throne_course_smoke")
