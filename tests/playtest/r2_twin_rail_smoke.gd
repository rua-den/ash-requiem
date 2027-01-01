extends "res://tests/playtest/support/r2_training_harness.gd"
## Real native Training bows and arrows. Frozen geometry and moving-AI samples are separate.
const ID := &"bow_twin_rail"
const ACTION := &"bow_skill_twin_rail_r2"
const SEED := 61
const BossLimits := preload("res://game/weapons/framework/boss_limits.gd")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const BOSS := preload("res://game/campaign/maps/map_two_boss.tscn")
var _events: Array[Dictionary] = []
var _casts := 0
var _tick := 0
var _melee_confirms := 0
var _cast_cd := 0

func _run() -> void:
	IsolatedUserConfig.begin("r2_twin_rail")
	InputSettings.reset_to_defaults()
	_check(CharacterRegistry.select(&"ronin"), "Kane selected")
	var def := WeaponRegistry.get_def(&"bow")
	var skill := AshR2SkillCatalog.load_alternate(def)
	var spec := BowTuning.shared().shot_for(ACTION)
	_check(skill != null and spec != null, "registered Twin Rail skill and shot")
	if skill == null or spec == null:
		IsolatedUserConfig.end()
		_finish("R2_TWIN_RAIL_SMOKE")
		return
	_check(skill.id == ID and skill.cooldown_ticks == 540 and skill.action.action_id == ACTION
		and skill.action.hit_windows.is_empty(), "identity and measured trial CD")
	_check(spec.arrows == 2 and spec.pierce == 1 and spec.spread_deg == 0.0
		and spec.get("parallel_offset_m") == 0.8 and spec.get("lock_parallel_cast_heading")
		and spec.get("volley_receiver_cap") == 1 and spec.boss_arrow_cap == 1, "authored two parallel rails and receiver cap")
	for scenario: String in ["separated", "large", "boss", "one_blocked", "both_blocked", "downstream", "retarget", "late_switch", "live_center", "live_separated", "gated_boss"]:
		await _sample(true, scenario)
	for scenario: String in ["separated", "large", "live_center", "live_separated", "pierce"]:
		await _sample(false, scenario)
	IsolatedUserConfig.end()
	_finish("R2_TWIN_RAIL_SMOKE")

func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	_arena.add_child(body)
	body.global_position = at
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)

func _on_hit(event: Dictionary) -> void:
	_events.append({"tick":_tick,"id":event.receiver_id,"instance":event.attack_instance,
		"arrow":event.arrow_index,"style":String(event.style_event),"owner_now":String(_player.active_weapon().id),
		"loss":float(event.health_before)-float(event.health_after)})

func _sample(alt: bool, scenario: String) -> void:
	var live := scenario.begins_with("live_")
	var late := scenario == "late_switch"
	var ids: Array[StringName] = [&"bow"]
	if late: ids.append(&"katana")
	await _open_prototype(ids, {&"bow":ID} if alt else {}, SEED, not live)
	if not is_instance_valid(_player):
		_check(false, "native alternate opens")
		return
	_place_player(Vector3(0,0,8.8) if late else Vector3.ZERO)
	if late:
		_solid(Vector3(0,.4,8.8), Vector3(3,.8,2))
		_player.motor.global_position += Vector3.UP * .8
	var shooter: BowShooter = _player._weapons.slots[_player._active_slot].rig.shooter
	var foes: Array[Node3D] = []
	if late:
		foes.append(_spawn_prototype_enemy(&"grunt", Vector3(-.8,0,-17.6)))
		# No aim target within soft range, set a real high lane toward the distant actor.
	elif scenario == "gated_boss":
		# Use the native receiver's phase floor to enter the genuine immunity state before the cast.
		var boss := KAGARI.instantiate() as AshGardenKagari
		boss.setup(_player, _arena.director, 940, 11.0, Vector3.ZERO)
		boss.position = Vector3(0,0,-4)
		_arena.add_child(boss)
		_arena.bind_campaign_hit_source(boss)
		_player.set_target_candidates([boss])
		boss.begin()
		boss.set_physics_process(false)
		boss.receiver.health = (boss.receiver as AshGardenKagariReceiver).floor_health + 1.0
		boss.receiver.apply_damage({"damage": 1.0, "receiver_id": 940, "attack_instance": 999, "style_event": &"bow_light_hit"})
		_check(boss.is_immune() and boss.phase == 2, "native boss phase gate reached before rail")
		foes.append(boss)
	elif scenario == "boss":
		var boss := _arena._spawn_grunt(BOSS, Vector3(0,0,-4)) as Node3D
		boss.set_physics_process(false)
		foes.append(boss)
	elif scenario == "pierce":
		for z: float in [-2.5,-3.4,-4.3,-5.2,-6.1]:
			foes.append(_spawn_prototype_enemy(&"grunt", Vector3(0,0,z)))
	elif scenario == "large":
		var foe := _spawn_prototype_enemy(&"grunt", Vector3(0,0,-4))
		var shape: CollisionShape3D = foe.get_node("Hurtbox/CollisionShape3D")
		var sphere := SphereShape3D.new()
		sphere.radius = 1.05
		shape.shape = sphere
		foes.append(foe)
	else:
		foes.append(_spawn_prototype_enemy(&"grunt", Vector3(0,0,-2.8)))
		if not live or scenario == "live_separated":
			foes.append(_spawn_prototype_enemy(&"grunt", Vector3(-.8,0,-4.0)))
			foes.append(_spawn_prototype_enemy(&"grunt", Vector3(.8,0,-4.0)))
	if scenario in ["one_blocked","both_blocked"]:
		# Obstacle overlaps the left spawn sphere at x=-.8, but not the opposite rail.
		_solid(Vector3(-.93,1.2,-.7),Vector3(.10,.5,.20))
		if scenario == "both_blocked":
			_solid(Vector3(.93,1.2,-.7),Vector3(.10,.5,.20))
	if scenario == "downstream":
		_solid(Vector3(0,1.2,-2),Vector3(3,2,.12))
	_events.clear()
	_casts = 0
	_cast_cd = 0
	_melee_confirms = 0
	shooter.arrow_hit.connect(_on_hit)
	_player.skill_used.connect(func(i: int, _s: AshSkillDef) -> void:
		_casts += 1
		_cast_cd = _player.skills.cooldown_left_ticks(i))
	_player.melee_hits_confirmed.connect(func(_a: CombatAction, _ev: Array[Dictionary]) -> void: _melee_confirms += 1)
	await _frames(12)
	var hp0: Array[float] = []
	for foe in foes: hp0.append(foe.get_node("HitReceiver").health)
	var player_hp: float = _player.health
	var swap_tick := -1
	var release_tick := -1
	var actual_launch: Array[Dictionary] = []
	var stuck: Array[int] = []
	var world_stuck: Array[int] = []
	var windup := {}
	var heading_at_begin := Vector3.ZERO
	_tap(KEY_P if scenario == "pierce" else KEY_SEMICOLON)
	for t: int in (240 if live else 105):
		_tick = t
		if scenario == "retarget" and t == 6:
			# Move the native target during startup, then try a new facing; cast heading must stay.
			foes[0].global_position.x += 4.0
			_player.motor.facing = Vector3.RIGHT
		if late and t >= 39 and swap_tick < 0: _tap(KEY_TAB)
		await physics_frame
		if t == 3:
			heading_at_begin = _player.motor.facing
			if alt:
				windup = shooter.call("parallel_snapshot")
				_check(not windup.get("released", true) and windup.rail_origins.size() == 2, "windup exposes only planned parallel paths")
			if scenario == "separated" and alt:
				# Deliberately stress the + metadata seam; the alternate never gains additional arrows or pierce.
				_player.action_runner.current_action.set_meta(&"extra_arrows", 4)
				_player.action_runner.current_action.set_meta(&"extra_pierce", 4)
		if late and _player.active_weapon().id == &"katana" and swap_tick < 0: swap_tick = t
		if release_tick < 0 and not shooter.last_shot.is_empty():
			release_tick = t
			for n: Node in get_nodes_in_group(BowArrow.GROUP):
				var arrow := n as BowArrow
				actual_launch.append({"index":arrow.arrow_index,"position":arrow.global_position,"velocity":arrow.velocity,"pierce":arrow.hits_left})
		for n: Node in get_nodes_in_group(BowArrow.GROUP):
			var arrow := n as BowArrow
			if arrow.state == BowArrow.State.STUCK and not stuck.has(arrow.arrow_index): stuck.append(arrow.arrow_index)
			if arrow.stuck_in_world and not world_stuck.has(arrow.arrow_index): world_stuck.append(arrow.arrow_index)
		if not live and scenario != "gated_boss":
			for foe in foes: foe.get_node("HitReceiver").drain_reactions(foe._on_hit)
		if _player.is_dead(): break
	var loss: Array[float] = []
	for i: int in foes.size(): loss.append(hp0[i] - float(foes[i].get_node("HitReceiver").health))
	var snap: Dictionary = shooter.last_shot
	var expected := 5 if not alt else (0 if scenario == "both_blocked" else (1 if scenario == "one_blocked" else 2))
	if scenario == "pierce": expected = 1
	_check(_casts == 1 and release_tick >= 0 and _cast_cd == (720 if scenario == "pierce" else 540), "accepted real input and full cooldown even when both rails blocked")
	_check(shooter.arrows_fired == expected and actual_launch.size() == expected, "actual spawned projectile count %s/%s" % [scenario, alt])
	if alt and expected == 2:
		var a: Dictionary = actual_launch[0]
		var b: Dictionary = actual_launch[1]
		_check(a.velocity.is_equal_approx(b.velocity) and is_equal_approx(a.position.distance_to(b.position),1.6)
			and a.pierce == 1 and b.pierce == 1, "two true parallel separated projectile paths, no pierce")
	if alt and scenario in ["separated","retarget"]:
		_check(loss == [0.0,12.0,12.0] and _events.size() == 2, "small center blind, both side lanes hit")
	if alt and scenario in ["large","boss"]:
		_check(_events.size() == 1 and stuck.size() == 2 and loss[0] > 0.0, "large body accepts one credit and stops both arrows")
	if alt and scenario == "boss":
		var receiver := foes[0].get_node("HitReceiver") as HitReceiver
		_check(BossLimits.boss_of(receiver) == foes[0] and receiver.has_meta(BossLimits.SPENT_META)
			and float(receiver.get_meta(BossLimits.SPENT_META).health) == 12.0, "actual boss shared cast-cap ledger")
	if scenario == "gated_boss":
		_check(_events.is_empty() and loss[0] == 0.0 and foes[0].is_immune(), "actual Kagari gate refuses rail damage")
	if alt and scenario == "one_blocked":
		_check(loss == [0.0,0.0,12.0] and actual_launch[0].index == 1 and snap.rail_blocked == [0], "blocked left rail cannot recenter or hit; right still hits")
	if alt and scenario in ["both_blocked","downstream"]:
		_check(_events.is_empty() and loss.all(func(v:float)->bool:return v == 0.0), "wall blocks all damage")
	if scenario == "downstream": _check(world_stuck.size() == 2, "both live projectiles stick in actual downstream wall")
	if scenario == "both_blocked": _check(snap.rail_blocked == [0,1] and snap.rail_spawned.is_empty(), "cue truth: both rails blocked")
	if scenario == "retarget":
		_check(Vector3(actual_launch[0].velocity.x, 0, actual_launch[0].velocity.z).normalized().is_equal_approx(heading_at_begin), "later targeting cannot redirect latched direction")
	if late:
		_check(swap_tick >= 0 and _events.size() == 1 and _events[0].owner_now == "katana"
			and _events[0].instance == snap.instance and _events[0].style == "bow_skill_scatter_hit" and _melee_confirms == 0, "late rail retains bow ownership without new weapon hit confirm")
	if not alt and scenario == "pierce": _check(_events.size() == 4, "stock Piercing reaches four")
	if not alt and scenario == "large": _check(_events.size() > 1, "stock Scatter retains multi-arrow overlap")
	if live: _check(foes[0].attacks_started > 0 or loss[0] >= hp0[0], "live threat attacks or dies, no refill")
	_check(not _arena._settlement.banks_progress and not _arena.has_node("WeaponMastery"), "no Training banking")
	print("R2_TWIN_RAIL ",JSON.stringify({"alternate":alt,"scenario":scenario,"live":live,"loss":loss,"events":_events,
		"spawned":actual_launch,"shot":snap,"stuck":stuck,"world_stuck":world_stuck,"cast_cd":_cast_cd,"player_damage":player_hp-_player.health,"swap_tick":swap_tick}))
	await _close_arena()
