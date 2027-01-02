extends "res://tests/playtest/support/r2_training_harness.gd"
## Cross Weave: authored windows, actual hurtbox queries, and native Training input/status.
const PATH := "res://game/weapons/twin_blades/skills/r2_alternate.tres"
const ID := &"twin_blades_cross_weave"
const FIRE := "twin_blades_skill_pass_fire_hit"
const ICE := "twin_blades_skill_pass_ice_hit"
const SEED := 61
var _stage: Node3D
var _box: MeleeHitbox
var _events: Array[Dictionary] = []
var _casts := 0

func _run() -> void:
	IsolatedUserConfig.begin("r2_cross_weave")
	InputSettings.reset_to_defaults()
	_check(CharacterRegistry.select(&"ronin"), "Kane selected")
	var def := WeaponRegistry.get_def(&"twin_blades")
	var skill := AshR2SkillCatalog.load_alternate(def)
	_check(ResourceLoader.exists(PATH) and skill != null, "registered Cross Weave resource")
	if skill == null:
		IsolatedUserConfig.end()
		_finish("R2_CROSS_WEAVE_SMOKE")
		return
	_check(skill.id == ID and skill.cooldown_ticks == 120, "trial identity and cooldown")
	var a := skill.action
	_check(a.hit_windows == [Vector2(0.08, 0.17), Vector2(0.2, 0.32)] and a.multi_hit
		and a.hit_reset_policy == CombatAction.HitResetPolicy.RESET_PER_WINDOW, "separate reset windows")
	_check(a.movement_distance_m == 0.0 and a.active_move_factor == 0.0 and a.requires_world_clear
		and a.turn_windows.is_empty() and not a.whiff_cancelable and not a.tags.has(&"dash"), "stationary commitment")
	_check(a.window_sample_offsets.size() == 2 and a.window_sample_radii.size() == 2
		and is_equal_approx(a.window_sample_radii[0], 0.3) and is_equal_approx(a.window_sample_radii[1], 0.3)
		and a.window_sample_offsets[0].size() == 9 and a.window_sample_offsets[1].size() == 9, "bounded two bands of trial samples")
	_check(skill.window_styles == [StringName(FIRE), StringName(ICE)] and float(a.payload.damage) == 18.0, "original status styles and damage")
	await _geometry(a)
	await _case(true, "intersection", false, false, false)
	await _case(true, "interrupted", false, true, false)
	await _case(true, "wall", false, false, true)
	await _case(true, "chase", false, false, false)
	await _case(false, "chase", false, false, false)
	await _case(true, "side_pressure", true, false, false)
	await _case(false, "side_pressure", true, false, false)
	IsolatedUserConfig.end()
	_finish("R2_CROSS_WEAVE_SMOKE")

func _tiny(id: int, at: Vector3) -> HitReceiver:
	var body := Node3D.new()
	_stage.add_child(body)
	body.position = at
	var r := HitReceiver.new()
	r.name = "HitReceiver"
	r.receiver_id = id
	r.team_id = 2
	body.add_child(r)
	var h := Hurtbox.new()
	h.receiver_path = NodePath("../HitReceiver")
	h.collision_layer = 1 << 4
	h.collision_mask = 0
	body.add_child(h)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.06
	collision.shape = sphere
	h.add_child(collision)
	return r

func _wall(parent: Node, at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	parent.add_child(wall)
	wall.global_position = at
	var collision := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	collision.shape = block
	wall.add_child(collision)

func _ids(events: Array[Dictionary]) -> Array:
	return events.map(func(event: Dictionary) -> int: return event.receiver_id)

func _geometry(action: CombatAction) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_box = MeleeHitbox.new()
	_stage.add_child(_box)
	_box.attacker_receiver_id = 1
	_box.attacker_team = 1
	_box.feedback_enabled = false
	var first := _tiny(201, Vector3(-0.8, 1, -0.6))
	var second := _tiny(202, Vector3(0.8, 1, -0.6))
	var intersect := _tiny(203, Vector3(0, 1, -1.1))
	var miss := _tiny(204, Vector3(1.5, 1, -1.1))
	await _frames(3)
	var pos := Vector3(0, 1, 0)
	var frame := {"instance_id": 1, "elapsed_seconds": 0.1}
	_check(_ids(_box.step_hit(action, frame, pos, Vector3.FORWARD)) == [201,203], "first-only and crossing, second and outside untouched")
	_check(_box.step_hit(action, frame, pos, Vector3.FORWARD).is_empty(), "first window max one paid hit per receiver")
	frame.elapsed_seconds = 0.18
	_check(_box.step_hit(action, frame, pos, Vector3.RIGHT).is_empty(), "gap between bands")
	frame.elapsed_seconds = 0.25
	_check(_ids(_box.step_hit(action, frame, pos, Vector3.RIGHT)) == [202,203], "second-only and crossing, original facing latched")
	_check(_box.step_hit(action, frame, pos, Vector3.FORWARD).is_empty(), "second window max one paid hit")
	_check(first.health == 82.0 and second.health == 82.0 and intersect.health == 64.0 and miss.health == 100.0, "tiny actual HP proves distinct bands")
	_stage.queue_free()
	await _frames(3)

func _record(event: Dictionary) -> void:
	_events.append(event.duplicate())

func _case(alternate: bool, scenario: String, live: bool, interrupt: bool, blocked: bool) -> void:
	var chosen := {&"twin_blades": ID} if alternate else {}
	await _open_prototype([&"twin_blades"], chosen, SEED, not live)
	if not is_instance_valid(_player):
		_check(false, "native Training admission")
		return
	_place_player(Vector3.ZERO)
	var start: Vector3 = _player.motor.global_position
	var chase := scenario == "chase"
	var foe := _spawn_prototype_enemy(&"elite", Vector3(0, 0, -3.0 if chase else (-2.6 if live else -1.1))) as AshElite
	var enemies: Array[Node3D] = [foe]
	if scenario == "intersection":
		# Stock grunt sphere radius .5, placed outside the opposite diagonal's combined radius.
		enemies.append(_spawn_prototype_enemy(&"grunt", Vector3(-1.1, 0, -0.6)))
		enemies.append(_spawn_prototype_enemy(&"grunt", Vector3(1.1, 0, -0.6)))
	if live:
		enemies.append(_spawn_prototype_enemy(&"grunt", Vector3(2.6, 0, 0)))
	if blocked:
		_wall(_arena, Vector3(0,1,-0.85), Vector3(3,2,0.08))
	_events.clear()
	_casts = 0
	var cast_cooldowns: Array[int] = []
	_player.skill_used.connect(func(index: int, _skill: AshSkillDef) -> void:
		_casts += 1
		cast_cooldowns.append(_player.skills.cooldown_left_ticks(index)))
	for enemy in enemies:
		enemy.hit_taken.connect(func(_e: Node, event: Dictionary) -> void: _record(event))
	_check(_player.skills.weapon_damage_mult() == 1.0 and not _player.skills.is_plus(0), "Training uses no power")
	await _frames(12 if blocked else 3)
	var setup_drift: float = _player.motor.global_position.distance_to(start)
	start = _player.motor.global_position
	var health: float = foe.receiver.health
	var player_hp: float = _player.health
	var interrupted := false
	var did_fire := false
	var burn_seen := false
	var cc := 0
	var max_drift := 0.0
	_tap(KEY_SEMICOLON)
	for t: int in (180 if live else 85):
		await physics_frame
		if not live:
			for enemy in enemies: enemy.receiver.drain_reactions(enemy._on_hit)
		if _events.any(func(event: Dictionary) -> bool: return String(event.style_event) == FIRE):
			burn_seen = burn_seen or float(foe.get_status().burn_s) > 0.0
			did_fire = true
			if interrupt and not interrupted:
				interrupted = _player.receive_enemy_attack({"damage": 1.0, "attacker_id": 999, "attacker_position":start + Vector3.RIGHT * 2}) == "hit"
		if _player.is_dead(): break
		if _player.skills.running():
			cc += 1
			var diff: Vector3 = _player.motor.global_position - start
			diff.y = 0.0
			max_drift = maxf(max_drift, diff.length())
		if not live and not interrupt and alternate and not _player.skills.running() and cc > 0: break
	_check(not _arena._settlement.banks_progress and not _arena.has_node("WeaponMastery"),
		"native Training does not bank XP or install mastery observer")
	var events_fire := _events.filter(func(event: Dictionary) -> bool: return String(event.style_event) == FIRE)
	var events_ice := _events.filter(func(event: Dictionary) -> bool: return String(event.style_event) == ICE)
	var displacement: Vector3 = _player.motor.global_position - start
	displacement.y = 0
	var shatters: int = foe.status.shatter_count
	var skill_log := _events.map(func(e: Dictionary) -> Dictionary: return {"receiver":e.receiver_id,"window":e.window_index,"instance":e.attack_instance,"style":e.style_event})
	var paid: Dictionary = {}
	for event: Dictionary in skill_log:
		var key := "%s:%s:%s" % [event.receiver,event.instance,event.window]
		_check(not paid.has(key), "one actual payment per receiver/window")
		paid[key] = true
	print("R2_CROSS_WEAVE ", JSON.stringify({"alternate":alternate,"scenario":scenario,"live":live,"casts":_casts,"fire":events_fire.size(),"ice":events_ice.size(),"shatters":shatters,"health_lost":health-foe.receiver.health,"damage_taken":player_hp-_player.health,"travel_m":displacement.length(),"setup_drift_m":setup_drift,"cd_left":_player.skills.cooldown_left_ticks(0),"occupied_ticks":cc,"max_cast_travel_m":max_drift,"actual_events":skill_log,"enemy_attacks":foe.attacks_started}))
	_check(_casts == 1 and cast_cooldowns == [120], "real input accepted once, with a two-second cooldown")
	if not live and not interrupt and alternate:
		_check(max_drift < 0.05 and displacement.length() < 0.05, "no dash or teleport during cast")
	if scenario == "intersection":
		_check(events_fire.size() == 2 and events_ice.size() == 2 and burn_seen and shatters == 1, "real crossing and side hits make one existing shatter")
		var left = enemies[1]
		var right = enemies[2]
		var left_events := _events.filter(func(event: Dictionary) -> bool: return int(event.receiver_id) == left.receiver.receiver_id)
		var right_events := _events.filter(func(event: Dictionary) -> bool: return int(event.receiver_id) == right.receiver.receiver_id)
		_check(left_events.size() == 1 and String(left_events[0].style_event) == FIRE and left.status.is_burning()
			and not left.status.is_chilled() and left.status.shatter_count == 0, "native first-only target burns with no shatter")
		_check(right_events.size() == 1 and String(right_events[0].style_event) == ICE and right.status.is_chilled()
			and not right.status.is_burning() and right.status.shatter_count == 0, "native second-only target chills with no shatter")
	if interrupt:
		_check(did_fire and interrupted and events_ice.is_empty() and shatters == 0, "actual enemy attack interrupts before ice, no invulnerability")
	if blocked or (chase and alternate):
		_check(events_fire.is_empty() and events_ice.is_empty() and not foe.status.is_burning() and not foe.status.is_chilled() and shatters == 0 and health == foe.receiver.health, "whiff has no hit/status/payoff")
	if chase and not alternate:
		_check(not events_fire.is_empty() or not events_ice.is_empty(), "original Twin Pass chases out-of-reach foe")
	if live and alternate:
		_check(max_drift < 0.05, "stationary live cast despite closing/side pressure")
	if live:
		_check(enemies.any(func(e: Node3D) -> bool: return e.attacks_started > 0), "live side pressure actually attacks")
	await _close_arena()
