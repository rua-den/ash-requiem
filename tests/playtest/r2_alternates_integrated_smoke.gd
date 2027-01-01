extends "res://tests/playtest/support/r2_training_harness.gd"
## Integrated prototype reception: no manually installed hooks. Each weapon lane owns deeper shape/role tests.
const SEED := 61
const E := &"katana_epitaph_cut"
const M := &"gauntlets_anvil_gate"
const T := &"twin_blades_cross_weave"
const R := &"chain_whip_reave_line"
const J := &"bow_twin_rail"
const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
var _used: Array[Dictionary] = []
var _hits: Array[Dictionary] = []
var _arrow_hits: Array[Dictionary] = []
var _souls: Array[Dictionary] = []

func _run() -> void:
	IsolatedUserConfig.begin("r2_alternates_integrated")
	InputSettings.reset_to_defaults()
	_check(CharacterRegistry.select(&"ronin"), "isolated Kane")
	for id: StringName in [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]:
		_check(AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(id)) != null,
			"all five real alternate resources available: " + String(id))
	await _epitaph()
	await _effect_lifecycle()
	await _anvil_cross_swap()
	await _reave_cross_swap()
	await _twin()
	await _rail()
	IsolatedUserConfig.end()
	_finish("R2_ALTERNATES_INTEGRATED_SMOKE")

func _start(ids: Array[StringName], choices: Dictionary, frozen := true) -> void:
	await _open_prototype(ids, choices, SEED, frozen)
	_place_player(Vector3.ZERO)
	_used.clear()
	_hits.clear()
	_arrow_hits.clear()
	_souls.clear()
	_player.skill_used.connect(func(index: int, skill: AshSkillDef) -> void:
		_used.append({"slot":index, "id":skill.id, "weapon":_player.active_weapon().id,
			"cd":_player.skills.cooldown_left_ticks(index)}))
	_player.melee_hits_confirmed.connect(func(_a: CombatAction, events: Array[Dictionary]) -> void:
		for event: Dictionary in events:
			_hits.append(event))
	_arena.child_entered_tree.connect(func(node: Node) -> void:
		if node is BowArrow:
			(node as BowArrow).hit.connect(func(event: Dictionary, _receiver: HitReceiver) -> void:
				_arrow_hits.append(event)))
	_arena.souls.soul_dropped.connect(func(id: int, value: int, enemy: int, _live: int) -> void:
		_souls.append({"id":id,"value":value,"enemy":enemy}))
	_check(not _arena._settlement.banks_progress and not _arena.has_node("WeaponMastery"), "prototype never banks progression")
	_check(_player.skills.weapon_damage_mult() == 1.0 and not _player.skills.is_plus(0) and not _player.skills.is_plus(1), "native clean no power")

func _tick(count: int) -> void:
	for _i: int in count:
		await physics_frame
		if _prototype_geometry:
			for foe: Node in _arena.grunts.duplicate():
				if is_instance_valid(foe):
					var receiver := foe.get_node_or_null("HitReceiver") as HitReceiver
					if receiver != null and receiver.has_pending_reactions():
						receiver.drain_reactions(Callable(foe, "_on_hit"))
		_arena.style_meter.advance(1)

func _skill(slot: int, expected: StringName, pad := false) -> void:
	if pad:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = JOY_AXIS_RIGHT_X
		e.axis_value = -1.0 if slot == 0 else 1.0
		_player.collector.accept_input_event(e)
		var neutral := InputEventJoypadMotion.new()
		neutral.device = 0
		neutral.axis = JOY_AXIS_RIGHT_X
		neutral.axis_value = 0.0
		_player.collector.accept_input_event(neutral)
	else:
		_tap(KEYS[slot])
	await _tick(4)
	_check(not _used.is_empty() and _used.back().id == expected, "actual selected input cast: " + String(expected))

func _settle(limit: int = 120) -> void:
	await _tick(3) # consume an actual key edge before checking neutral
	for _i: int in limit:
		if _player.is_neutral() and not _player.skills.running():
			return
		await _tick(1)

func _receiver(foe: Node) -> HitReceiver:
	return foe.get_node("HitReceiver") as HitReceiver

func _score_receipt(label: String, exact_hit_count := false) -> void:
	var rows: Array[Dictionary] = _arena.style_meter.breakdown()
	var credited := rows.filter(func(row: Dictionary) -> bool: return row.event == &"hit")
	var events := _hits + _arrow_hits
	var direct := events.filter(func(event: Dictionary) -> bool:
		var move := String(event.get("style_event", ""))
		return not move.begins_with("issen") and not EnemyStatus.is_status_damage(move))
	var blood := direct.filter(func(event: Dictionary) -> bool:
		return float(event.get("health_after",0.0)) < float(event.get("health_before",0.0)))
	if exact_hit_count:
		_check(credited.size() == direct.size(), "ordinary Style credit count matches actual non-status hit receipts: " + label)
	print("R2_INTEGRATED_SCORE ",JSON.stringify({"scenario":label,"actual_nonstatus_receipts":direct.size(),
		"blood_loss_receipts":blood.size(),"style_hit_rows":credited.size(),"style":_arena.style_meter.snapshot(),
		"demon":_player.demon_energy.value,"souls":_souls,"kills":_arena.kills,"banked_mastery_xp":0,
		"banking_reason":"explicit unscored Training has no WeaponMastery observer","hit_moves":direct.map(func(event: Dictionary)->String: return String(event.get("style_event","")))}))

func _epitaph() -> void:
	await _start([&"katana"], {&"katana":E})
	var foe := _spawn_prototype_enemy(&"elite", Vector3(0,0,-1.3)) as AshElite
	await _tick(3)
	await _skill(1, E)
	await _settle()
	_check(_player.skills.has_method("r2_seam_snapshot"), "automatic seam binder exists")
	if not _player.skills.has_method("r2_seam_snapshot"):
		await _close_arena()
		return
	var snapshot: Dictionary = _player.skills.call("r2_seam_snapshot")
	_check(int(snapshot.get("receiver_id", -1)) == foe.receiver.receiver_id, "actual real Epitaph hit auto binds one seam without fixture hook")
	var hp := foe.receiver.health
	var posture := foe.posture
	var first_count := foe.receiver.hit_count
	# Positioning fixture only; attack still native input. Lane T9 verifies a native walked flank.
	_place_player(foe.global_position + Vector3(1.3,0,0), Vector3.LEFT)
	await _tick(2)
	_tap(KEY_J)
	await _settle()
	_check(foe.receiver.hit_count == first_count + 1 and hp - foe.receiver.health == 12.0,
		"ordinary hit pays one real HP event")
	_check(is_equal_approx(foe.posture-posture, 38.0) and (_player.skills.call("r2_seam_snapshot") as Dictionary).is_empty(),
		"auto-bound eligible flank consumes once, ordinary +8 plus30 posture")
	print("R2_INTEGRATED_EPITAPH HP=", hp-foe.receiver.health," posture=",foe.posture-posture," ticks=",_player.physics_tick)
	_score_receipt("Epitaph+one ordinary flank",true)
	await _close_arena()

func _effect_lifecycle() -> void:
	await _start([&"katana",&"gauntlets"], {&"katana":E,&"gauntlets":M})
	var foe := _spawn_prototype_enemy(&"elite", Vector3(0,0,-1.3)) as AshElite
	await _tick(3)
	await _skill(1,E)
	await _settle()
	_check(not _player.skills.r2_seam_snapshot().is_empty(), "first accepted mark alive before swap")
	_tap(KEY_TAB)
	await _tick(10)
	_check(_player.active_weapon().id == &"gauntlets" and _player.skills.r2_seam_snapshot().is_empty(), "legal outgoing swap clears visible seam")
	await _tick(20)
	_tap(KEY_TAB)
	await _tick(10)
	_check(_player.active_weapon().id == &"katana" and _player.skills.r2_seam_snapshot().is_empty(), "returning cannot resurrect previous mark")
	_player.reset_player() # genuine player reset lifecycle, not a cooldown mutation
	_place_player(Vector3.ZERO)
	await _tick(3)
	await _skill(1,E)
	await _settle()
	_check(int(_player.skills.r2_seam_snapshot().get("receiver_id",-1)) == foe.receiver.receiver_id,
		"real reset rebinds explicit session hook and creates fresh accepted mark")
	_player.reset_player()
	_check(_player.skills.r2_seam_snapshot().is_empty(), "genuine reset clears transient accepted mark")
	# Captured outgoing selected B cannot turn into incoming alternate B.
	var n := _used.size()
	_tap(KEY_P)
	_tap(KEY_TAB)
	await _tick(4)
	_check(_player.active_weapon().id == &"gauntlets" and _used.size() == n, "alternate same-tick swap drops old intent")
	await _skill(1,M)
	await _settle()
	await _close_arena()

func _anvil_cross_swap() -> void:
	await _start([&"gauntlets",&"katana"], {&"gauntlets":M})
	var foe := _spawn_prototype_enemy(&"elite", Vector3(0,0,-1.6)) as AshElite
	await _tick(3)
	foe.add_posture(60.0) # labeled frozen posture fixture, not live boss progression
	await _skill(1, M)
	await _settle()
	_check(foe.is_broken(), "actual Anvil reaches existing posture break threshold")
	_tap(KEY_TAB)
	await _tick(8)
	_check(_player.active_weapon().id == &"katana" and _player.skills.skill(1).id == &"katana_single_point", "legal swap keeps original incoming skill")
	await _skill(1, &"katana_single_point")
	await _settle()
	_score_receipt("Anvil to Single Point")
	await _close_arena()

func _reave_cross_swap() -> void:
	await _start([&"chain_whip",&"bow"], {&"chain_whip":R})
	var a := _spawn_prototype_enemy(&"grunt", Vector3(-1.0,0,-1.8)) as AshGrunt
	var b := _spawn_prototype_enemy(&"caster", Vector3(1.0,0,-3.2)) as AshCaster
	a.practice_dummy = true
	b.practice_stationary = true
	await _tick(3)
	var initial_a := absf(a.global_position.x)
	var initial_b := absf(b.global_position.x)
	# Hold the depth direction, not aim assistance at the closer off-axis body.
	_key(KEY_W,true)
	_key(KEY_D,true)
	await _skill(1,R)
	_key(KEY_W,false)
	_key(KEY_D,false)
	await _tick(30)
	a.set_physics_process(true)
	b.set_physics_process(true)
	_prototype_geometry = false
	await _tick(30)
	_check(_hits.any(func(event: Dictionary) -> bool: return event.get("r2_reave_goal") is Vector3),
		"actual Reave native callback emitted real per-receiver alignment goal")
	_check(absf(a.global_position.x) < initial_a and absf(b.global_position.x) < initial_b,
		"two eligible accepted bodies move toward lane via automatic binding")
	_tap(KEY_TAB)
	await _tick(9)
	_check(_player.active_weapon().id == &"bow", "legal swap after alignment")
	var before := a.receiver.health + b.receiver.health
	await _skill(1, &"bow_piercing")
	await _tick(60)
	_check(a.receiver.health + b.receiver.health < before, "aligned native targets receive real outgoing Pierce follow-up")
	print("R2_INTEGRATED_REAVE native aligned Pierce HP before=",before," after=",a.receiver.health+b.receiver.health)
	_score_receipt("Reave to Piercing",true)
	await _close_arena()

func _twin() -> void:
	await _start([&"twin_blades"], {&"twin_blades":T})
	var foe := _spawn_prototype_enemy(&"elite", Vector3(0,0,-1.1)) as AshElite
	await _tick(3)
	var before := foe.receiver.health
	await _skill(0,T,true)
	await _settle()
	_check(_hits.any(func(e: Dictionary) -> bool: return int(e.window_index)==0)
			and _hits.any(func(e: Dictionary) -> bool: return int(e.window_index)==1),
		"real pad cast contacts both distinct windows at crossing")
	_check(before-foe.receiver.health > 0.0 and foe.receiver.hit_count >= 2, "actual Twin status contacts")
	print("R2_INTEGRATED_CROSS actual HP=",before-foe.receiver.health," receipts=",foe.receiver.hit_count)
	_score_receipt("Cross Weave",true)
	await _close_arena()

func _rail() -> void:
	await _start([&"bow",&"chain_whip"], {&"bow":J})
	var a := _spawn_prototype_enemy(&"grunt", Vector3(-0.8,0,-3.0))
	var b := _spawn_prototype_enemy(&"grunt", Vector3(0.8,0,-3.0))
	var center := _spawn_prototype_enemy(&"grunt", Vector3(0,0,-3.0))
	await _tick(3)
	var center_hp := _receiver(center).health
	await _skill(0,J,true)
	await _tick(65)
	_check(_receiver(a).hit_count == 1 and _receiver(b).hit_count == 1 and _receiver(center).health == center_hp,
		"real selected paired projectile paths, blind center and one accepted hit each")
	_score_receipt("Twin Rail",true)
	await _close_arena()
