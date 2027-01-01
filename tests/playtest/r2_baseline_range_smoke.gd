extends "res://tests/playtest/support/issen_arena_harness.gd"
## Jupiter baseline, not a balance target. Geometry keeps actual projectiles/collision with stationary receivers.
## Live rows drive the player's collector against ordinary, moving, unmodified Normal AI.

const SEED := 61
const BASE_POWER := {"skill_b": true, "a_plus": false, "b_plus": false, "damage_mult": 1.0, "cooldown_mult": 1.0}

var _tick := 0
var _used: Array[Dictionary] = []
var _denied: Array[Dictionary] = []
var _impacts: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _shots: Array[Dictionary] = []

func _run() -> void:
	IsolatedUserConfig.begin("r2_baseline_range")
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"), "Kane selectable")
	SkillRuntime.profile = SkillProfile.new()
	VowRun.set_picked([])
	for shape: String in ["fan", "overlap", "line", "wall", "empty"]:
		var code := KEY_P if shape in ["line", "wall"] else KEY_SEMICOLON
		await _sample(shape, KEY_J, "no_skill")
		await _sample(shape, code, "ready" if shape in ["empty", "wall"] else "context")
	await _sample("distant_switch", KEY_SEMICOLON, "context")
	for policy: String in ["no_skill", "context", "ready"]:
		await _sample("closing", KEY_J if policy == "no_skill" else KEY_SEMICOLON, policy)
	IsolatedUserConfig.end()
	_finish("R2_BASELINE_RANGE_SMOKE")

func _positions(shape: String) -> Array[Vector3]:
	match shape:
		"fan": return [Vector3(0, 0, -6), Vector3(-1.25, 0, -6), Vector3(1.25, 0, -6), Vector3(-2.6, 0, -6), Vector3(2.6, 0, -6)]
		"overlap": return [Vector3(0, 0, -1.85)]
		"line": return [Vector3(0, 0, -2.5), Vector3(0, 0, -3.4), Vector3(0, 0, -4.3), Vector3(0, 0, -5.2), Vector3(0, 0, -6.1)]
		"wall": return [Vector3(0, 0, -4)]
		"empty": return []
		"distant_switch": return [Vector3(0, 0, -8.8)]
		_: return [Vector3(0, 0, -6)]

func _solid(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_arena.add_child(body)
	body.global_position = at

func _on_impact(event: Dictionary) -> void:
	_impacts.append({"tick": _tick, "equipped_on_impact": String(_player.active_weapon().id),
		"instance": event.get("attack_instance"), "arrow": event.get("arrow_index"), "receiver": event.get("receiver_id"),
		"style_event": String(event.get("style_event", "")), "hp_loss": float(event.get("health_before", 0)) - float(event.get("health_after", 0))})

func _sample(shape: String, code: Key, policy: String) -> void:
	var live := shape == "closing"
	await _open_arena(&"bow", SEED)
	if shape == "distant_switch":
		_check(_player.set_loadout(WeaponRegistry.build_loadout([&"bow", &"katana"])), "two-slot switch witness")
	_player.skills.power_source = func(_id: StringName) -> Dictionary: return BASE_POWER.duplicate()
	_player.skills.refresh_power()
	_check(_player.skills.weapon_damage_mult() == 1.0 and not _player.skills.is_plus(0)
		and not _player.skills.is_plus(1) and AshDifficulty.current().id == &"normal", "base power, Normal")
	var start := Vector3(0, 0, 8.8) if shape == "distant_switch" else Vector3.ZERO
	_place_player(start)
	if shape == "distant_switch":
		# An elevated firing lane lets an unaimed real projectile travel beyond soft-lock range.
		_solid(Vector3(3, 0.8, 2), start + Vector3.UP * 0.4)
		_player.motor.global_position += Vector3.UP * 0.8
	_used.clear()
	_denied.clear()
	_impacts.clear()
	_shots.clear()
	_drops.clear()
	_player.skill_used.connect(func(index: int, skill: AshSkillDef) -> void:
		_used.append({"tick":_tick,"skill":String(skill.id),"cd":_player.skills.cooldown_left_ticks(index)}))
	_player.skill_denied.connect(func(_index: int, reason: String) -> void: _denied.append({"tick": _tick, "reason": reason}))
	_arena.souls.soul_dropped.connect(func(id: int, value: int, stable_id: int, _count: int) -> void:
		_drops.append({"tick":_tick,"id":id,"value":value,"enemy":stable_id}))
	var shooter: BowShooter = _player._weapons.slots[_player._active_slot].rig.shooter
	shooter.arrow_hit.connect(_on_impact)
	_player.weapon_log.connect(func(tag: String, row: Dictionary) -> void:
		if tag == "bow_shot": _shots.append({"tick": _tick,"event":row.duplicate(),"instance":shooter.last_shot.get("instance")}))
	var enemies: Array[AshGrunt] = []
	var hp0: Array[float] = []
	var lows: Array[float] = []
	for place: Vector3 in _positions(shape):
		var e := _arena.spawn_enemy(&"grunt", place) as AshGrunt
		e.set_physics_process(live)
		enemies.append(e)
		hp0.append(e.receiver.health)
		lows.append(e.receiver.health)
	if shape == "wall": _solid(Vector3(6, 4, 0.2), Vector3(0, 2, -2))
	var hp: float = _player.health
	var style: float = _arena.style_meter.points
	var demon: float = _player.demon_energy.value
	var slot := -1 if code == KEY_J else (0 if code == KEY_SEMICOLON else 1)
	var skill_name: String = "bow_light" if slot < 0 else String(_player.skills.skill(slot).id)
	var attempted := 0
	var first := -1
	var occupied := 0
	var non_neutral := 0
	var intended_action: StringName = &"bow_light" if slot < 0 else (&"bow_skill_scatter" if slot == 0 else &"bow_skill_lance_heavy")
	var stuck := 0
	var swap_tick := -1
	var killed_at := -1
	var contact_dist := -1.0
	var horizon := 300 if live else 105
	for t: int in horizon:
		_tick = t
		var context := not live or policy == "ready" or _offset(enemies[0]).length() <= 3.3
		if attempted == 0 and t >= 3 and context:
			attempted = 1
			first = t
			contact_dist = _offset(enemies[0]).length() if not enemies.is_empty() else -1.0
			_tap(code)
		# Request a normal legal swap as the recovery ends; never force a slot or certify a hit on fire.
		if shape == "distant_switch" and t >= 39 and swap_tick < 0:
			_tap(KEY_TAB)
		await physics_frame
		_arena.style_meter.advance(1)
		if not _player.is_neutral(): non_neutral += 1
		if _player.action_runner.current_action_id == intended_action: occupied += 1
		if _player.active_weapon().id == &"katana" and swap_tick < 0: swap_tick = t
		for j: int in enemies.size():
			var e := enemies[j]
			if not live: e.receiver.drain_reactions(e._on_hit)
			lows[j] = minf(lows[j], e.receiver.health)
		for arrow: Node in get_nodes_in_group(BowArrow.GROUP):
			if (arrow as BowArrow).stuck_in_world: stuck = 1
		if not enemies.is_empty() and lows.all(func(v: float) -> bool: return v <= 0):
			killed_at = t
			break
		if _player.is_dead(): break
	var losses: Array[float] = []
	for j: int in enemies.size(): losses.append(hp0[j] - lows[j])
	# Last-frame deaths may recycle the node after the hit. Use accepted receiver events for true loss.
	var real_loss := 0.0
	for h: Dictionary in _impacts: real_loss += h.hp_loss
	var accepted := _shots.size() if slot < 0 else _used.size()
	var reward_rows: Array = _arena.style_meter.breakdown().map(func(row: Dictionary) -> Dictionary:
		return {"event":row.event,"move":row.move,"delta":row.delta})
	var row := {"weapon":"bow","slot":null if slot < 0 else ("A" if slot == 0 else "B"),
		"skill":skill_name,"scenario":shape,"policy":policy,"seed":SEED,"live":live,
		"profile":"Kane/Normal/no Vows/explicit 1x no plus; Training unlocks A/B",
		"attempted":attempted,"accepted":accepted,"denied":_denied.size(),"denial_events":_denied.duplicate(),"first_input_tick":first,
		"distance_at_input":contact_dist,"shots":_shots.duplicate(),"arrows_fired":shooter.arrows_fired,
		"hits":_impacts.size(),"hit_events":_impacts.duplicate(),"true_hp_lost":real_loss,
		"targets_hp_lost":losses,"posture_before":null,"posture_after":null,
		"cd_ticks":_used[0].cd if not _used.is_empty() else null,"occupied_ticks":occupied,"window_non_neutral_ticks":non_neutral,
		"damage_taken":hp-_player.health,"ttk":killed_at if killed_at >= 0 else null,
		"outcome":"all_targets_killed" if killed_at >= 0 else ("player_dead" if _player.is_dead() else "bounded"),
		"limit_ticks":horizon,"whiff":accepted > 0 and _impacts.is_empty(),"stuck_world_seen":bool(stuck),
		"swap_tick":swap_tick,"style":_arena.style_meter.points-style,"demon":_player.demon_energy.value-demon,
		"souls":_drops.duplicate(),"xp_banked":null,"attributable_reward_events":reward_rows,
		"enemy_attacks_started":enemies.map(func(e: AshGrunt) -> int: return e.attacks_started),
		"notes":"One physical key opportunity; no refill. Grunts have no posture; null TTK = did not kill all by cap; no CD on light. Training has no XP banking. Style/Demon are net over the window; reward rows retain event attribution."}
	print("R2_BASELINE ", JSON.stringify(row))
	_check(attempted == 1 and accepted == 1 and _shots.size() == 1, "%s/%s starts one intended shot" % [shape, policy])
	_check(shooter.arrows_fired == (5 if slot == 0 else 1), "plain Jupiter arrow count")
	if shape == "fan" and slot == 0: _check(losses.filter(func(v: float) -> bool: return v > 0).size() >= 2, "fan actually hits separate bodies")
	if shape == "overlap" and slot == 0: _check(_impacts.size() > 1, "multiple fan arrows reach one close body")
	if shape == "line": _check(_impacts.size() == (4 if slot == 1 else 1), "row distinguishes piercing vs ordinary")
	if shape == "wall": _check(stuck > 0 and _impacts.is_empty(), "real wall intercepts shots")
	if shape == "empty": _check(_impacts.is_empty(), "empty lane whiffs")
	if shape == "distant_switch":
		_check(swap_tick >= 0 and _impacts.any(func(h: Dictionary) -> bool: return h.equipped_on_impact == "katana" and h.instance == _shots[0].instance and h.style_event == "bow_skill_scatter_hit"), "original bow projectile lands after accepted swap")
	if shape == "distant_switch":
		_check(reward_rows.any(func(r: Dictionary) -> bool: return r.move == "bow_skill_scatter_hit"), "late projectile keeps original move in style ledger")
	if live: _check(enemies[0].attacks_started > 0 or killed_at >= 0, "closing threat actually attacks or dies")
	await _close_arena()
