extends "res://tests/playtest/support/issen_arena_harness.gd"
## R2 cross-weapon attribution and real boss openings, not a boss gate/completion test.
## Input is the real collector. Frozen geometry for switch probes only, LIVE boss brains untouched.
## Max fixture models the authored weapon progression only (not an invented max fighter).

const SEED := 61
const RULES := preload("res://game/progression/arsenal/arsenal_rules.tres")
const VARKHAN := preload("res://game/campaign/maps/map_two_boss.tscn")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const BRAGOR := preload("res://game/campaign/bragor/boss/bragor.tscn")
const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
const SOURCE := "fd835d4785e243daeb07d2e44f61a36dd3503dff"

var _max := false
var _tick := 0
var _inputs: Array[Dictionary] = []
var _events: Array[Dictionary] = []
var _hits: Array[Dictionary] = []
var _incoming: Array[Dictionary] = []
var _swaps: Array[Dictionary] = []
var _casts: Array[Dictionary] = []
var _denied: Array[Dictionary] = []
var _souls: Array[Dictionary] = []
var _held: Dictionary = {}
var _occupied := 0
var _boss: Node3D
var _receiver: HitReceiver
var _phase_trace: Array[Dictionary] = []
var _hp_before := 0.0
var _hp_low := 0.0
var _last_hp := 0.0

func _run() -> void:
	IsolatedUserConfig.begin("r2_baseline_cross")
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"), "isolated Kane")
	SkillRuntime.profile = SkillProfile.new()
	VowRun.set_picked([])
	for upgraded: bool in [false, true]:
		_max = upgraded
		# All three pairs in both directions. Skills land or whiff in a frozen placement;
		# actual switch presses, including recovery attempts, go through gameplay.
		for pair: Array in [[&"katana", &"gauntlets"], [&"twin_blades", &"chain_whip"], [&"chain_whip", &"bow"]]:
			for order: int in [0, 1]:
				var ids: Array[StringName] = [pair[order], pair[1-order]]
				await _swap_probe(ids, "landed", 0 if ids[0] == &"chain_whip" else 1)
				await _swap_probe(ids, "whiff", 1)
		await _swap_probe([&"bow", &"chain_whip"], "late_arrow", 0)
		await _swap_probe([&"chain_whip", &"bow"], "zip", 0)
		# D5 post-fix regression: both same-tick orders bind to outgoing intent;
		# a later fresh edge belongs to the newly equipped weapon.
		for pair: Array in [[&"katana", &"gauntlets"], [&"twin_blades", &"chain_whip"], [&"chain_whip", &"bow"]]:
			for order: String in ["skill_then_switch", "switch_then_skill", "switch_then_next_tick_skill"]:
				var ids: Array[StringName] = [pair[0], pair[1]]
				await _chord(ids, order)
		for weapon: StringName in [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]:
			await _normal_control(weapon)
		await _cooldown_chord(false)
		await _cooldown_chord(true)
		await _live_boss(VARKHAN, &"katana", 0)
		await _live_boss(KAGARI, &"twin_blades", 0)
		await _live_boss(BRAGOR, &"gauntlets", 0)
	IsolatedUserConfig.end()
	_finish("R2_BASELINE_CROSS_SMOKE")

func _power(weapon: StringName) -> Dictionary:
	var ladder: PackedStringArray = RULES.techniques(weapon, RULES.rank_thresholds.size())
	var cd: float = (RULES.technique_cooldown_mult if ladder.has("cooldown") else 1.0) * RULES.upgrade_cooldown_mults[-1]
	return {"skill_b": true, "a_plus": _max and ladder.has("a_plus"), "b_plus": _max and ladder.has("b_plus"),
		"cooldown_mult": cd if _max else 1.0, "damage_mult": RULES.upgrade_damage_mults[-1] if _max else 1.0}

func _open(ids: Array[StringName]) -> void:
	await _open_arena(ids[0], SEED)
	_player.skills.power_source = _power
	_check(_player.set_loadout(WeaponRegistry.build_loadout(ids)), "fixture equips " + str(ids))
	_check(_player.get_meta(&"character_id") == &"ronin" and AshDifficulty.current().id == &"normal"
		and is_equal_approx(_player.damage_mult, 1.0), "Kane Normal, no fighter multiplier injected")
	_place_player(Vector3.ZERO)
	await _frames(4)
	_tick = 0
	_inputs.clear()
	_events.clear()
	_hits.clear()
	_incoming.clear()
	_swaps.clear()
	_casts.clear()
	_denied.clear()
	_souls.clear()
	_held.clear()
	_phase_trace.clear()
	_occupied = 0
	_player.weapon_switched.connect(func(slot: int, def: WeaponDef, cancel: bool) -> void:
		_swaps.append({"tick": _tick, "slot": slot, "to": String(def.id), "cancel": cancel, "phase": _player.action_runner.snapshot().get("phase")}))
	_player.skill_used.connect(func(slot: int, skill: AshSkillDef) -> void:
		var weapon: StringName = _player.active_weapon().id
		var power := _power(weapon)
		var cd: int = _player.skills.cooldown_left_ticks(slot)
		_check(cd == roundi(skill.cooldown_ticks * float(power.cooldown_mult)), "actual CD from weapon-specific power")
		_casts.append({"tick": _tick, "weapon": String(weapon), "slot": slot, "skill": String(skill.id),
			"instance": _player.action_runner.instance_id, "cd": _player.skills.cooldown_left_ticks(slot),
			"power": power, "plus": _player.skills.is_plus(slot), "authored_cd": skill.cooldown_ticks,
			"skill_damage_multiplier": float(power.damage_mult) * (skill.plus_damage_mult if _player.skills.is_plus(slot) else 1.0)}))
	_player.skill_denied.connect(func(slot: int, reason: String) -> void:
		_denied.append({"tick": _tick, "weapon": String(_player.active_weapon().id), "slot": slot, "reason": reason}))
	_player.weapon_switch_denied.connect(func(reason: String) -> void:
		_denied.append({"tick": _tick, "reason": reason, "kind": "switch"}))
	_player.weapon_log.connect(func(event: String, data: Dictionary) -> void:
		if event in ["skill", "skill_answer", "weapon_switch", "grapple", "bow_shot"]:
			_events.append({"tick": _tick, "event": event, "data": data.duplicate(), "active": String(_player.active_weapon().id)}))
	_player.damaged.connect(func(row: Dictionary) -> void:
		_incoming.append({"tick": _tick, "outcome": row.get("outcome"), "damage": row.get("damage"), "riposte": row.get("riposte", false)}))
	_arena.souls.soul_dropped.connect(func(id: int, value: int, enemy: int, _live: int) -> void:
		_souls.append({"tick": _tick, "soul": id, "value": value, "enemy": enemy}))

func _edge(code: Key) -> void:
	var snap: Dictionary = _player.action_runner.snapshot()
	_inputs.append({"tick": _tick, "key": OS.get_keycode_string(code), "active": String(_player.active_weapon().id),
		"phase": snap.get("phase"), "action": snap.get("action_id"), "zip": int(_player._zip_left),
		"cd_a": _player.skills.cooldown_left_ticks(0), "cd_b": _player.skills.cooldown_left_ticks(1)})
	_tap(code)

func _bind_target(body: Node3D) -> void:
	_boss = body
	_receiver = body.get_node("HitReceiver") as HitReceiver
	_hp_before = _receiver.health
	_hp_low = _hp_before
	_last_hp = _hp_before
	body.connect("hit_taken", _received)

func _received(_body: Node, event: Dictionary) -> void:
	_hp_low = minf(_hp_low, _receiver.health)
	_hits.append({"tick": _tick, "style_event": String(event.get("style_event", "")),
		"skill_cast": event.get("skill_cast"), "instance": event.get("attack_instance"),
		"active_at_hit": String(_player.active_weapon().id), "hp_after_reactions": _receiver.health,
		"true_hp_delta": _last_hp - _receiver.health, "plate_contact": event.get("plate_contact"), "dent": event.get("dent"),
		"boss_phase": _boss.get("phase") if _boss is AshGardenKagari else null,
		"plates_after": _boss.get("plates_left") if _boss.has_method("seam_open") else null})
	_last_hp = _receiver.health

func _sample() -> void:
	_arena.style_meter.advance(1)
	if not _player.is_neutral():
		_occupied += 1
	var phase: String = _boss.get_state_label()
	var state: int = int(_boss.get("state"))
	var marker := {"tick": _tick, "label": phase, "state": state, "hp": _receiver.health}
	if _boss is AshGardenKagari:
		marker["boss_phase"] = (_boss as AshGardenKagari).phase
		marker["immune"] = (_boss as AshGardenKagari).is_immune()
	if _boss.has_method("seam_open"):
		marker["plates"] = _boss.get("plates_left")
		marker["seam_open"] = _boss.seam_open()
	if _phase_trace.is_empty() or _phase_trace.back().label != phase or _phase_trace.back().state != state 			or _phase_trace.back().get("plates") != marker.get("plates") or _phase_trace.back().get("seam_open") != marker.get("seam_open"):
		_phase_trace.append(marker)

func _row(scenario: String, ids: Array[StringName], live: bool, detail: Dictionary) -> void:
	var row := {"baseline_reference_sha": SOURCE, "seed": SEED, "profile": "weapon_max_fixture" if _max else "no_power",
		"fighter": "Kane", "difficulty": "Normal", "scenario": scenario, "weapons": ids,
		"live": live, "setup": "live boss lab scene, no wave scheduling/restock" if live else "frozen geometry, real receiver reactions",
		"inputs": _inputs, "casts": _casts, "denied": _denied, "swaps": _swaps, "weapon_events": _events,
		"hits": _hits, "hp_before": _hp_before, "true_hp_lost": _hp_before - minf(_hp_low, _receiver.health),
		"incoming_events": _incoming, "damage_taken": _incoming.reduce(func(sum: float, event: Dictionary) -> float:
			return sum + float(event.get("damage", 0.0)), 0.0), "player_hp": _player.health, "outcome": "player_dead" if _player.is_dead() else ("target_ended" if _boss.is_dead() else "bounded"),
		"occupied_ticks": _occupied, "ticks": _tick, "phase_trace": _phase_trace,
		"power_by_weapon": ids.map(func(w: StringName) -> Dictionary: return _power(w)),
		"cd_remaining_by_weapon_slot": _remaining_cd(), "style": _arena.style_meter.breakdown(), "demon": _player.demon_energy.value,
		"souls": _souls, "detail": detail}
	print("R2_BASELINE ", JSON.stringify(row))

func _remaining_cd() -> Dictionary:
	var result := {}
	for key: String in _player.skills._ready_tick:
		result[key] = maxi(int(_player.skills._ready_tick[key]) - int(_player.physics_tick), 0)
	return result

func _frozen(distance: float, home: Vector3 = Vector3.ZERO, line: Vector3 = Vector3.FORWARD) -> void:
	_place_player(home)
	var target := _arena.spawn_enemy(&"elite", home + line * distance) as AshGrunt
	target.set_physics_process(false)
	_bind_target(target)
	await _frames(3)

## Drain the *actual* accepted hit reaction while the geometry target is frozen.
func _fixture_frame() -> void:
	await physics_frame
	_receiver.drain_reactions(Callable(_boss, "_on_hit"))
	_sample()

func _arrow_count() -> int:
	return get_nodes_in_group(BowArrow.GROUP).filter(func(n: Node) -> bool:
		return n.is_physics_processing()).size()

func _swap_probe(ids: Array[StringName], scenario: String, slot: int) -> void:
	await _open(ids)
	var distance := 2.1 if ids[0] != &"chain_whip" else 5.2
	if scenario == "whiff":
		distance = 10.0
	if scenario == "late_arrow":
		distance = 18.4
	if scenario == "whiff" and ids[0] == &"bow":
		distance = 18.4  # far to the side, outside soft aim, unlike the landed frontal shot
		await _frozen(distance, Vector3(9.2, 0, 0), Vector3.LEFT)
	else:
		await _frozen(distance, Vector3(0, 0, 9.2) if scenario == "late_arrow" else Vector3.ZERO)
	_edge(KEYS[slot])
	var committed_switch_tried := false
	var legal_switch_tried := false
	var arrow_at_swap := 0
	var zip_at_press := 0
	for frame: int in 170:
		_tick = frame
		if not committed_switch_tried and frame >= 5 and not _casts.is_empty():
			if scenario != "zip" or _player._zip_left > 0 or frame > 100:
				zip_at_press = _player._zip_left
				_edge(KEY_TAB)
				committed_switch_tried = true
		if not legal_switch_tried and _swaps.is_empty() and committed_switch_tried and _player._weapons.switch_legal():
			arrow_at_swap = _arrow_count()
			_edge(KEY_TAB)
			legal_switch_tried = true
		await _fixture_frame()
		if _swaps.size() == 1 and not legal_switch_tried:
			arrow_at_swap = _arrow_count() # actual switch has consumed a buffered earlier edge
			legal_switch_tried = true
	_check(_casts.size() == 1 and _swaps.size() == 1, scenario + " actual skill and native switch " + str(ids))
	_row(scenario, ids, false, {"distance": distance, "zip_at_switch_attempt": zip_at_press, "arrows_alive_at_switch": arrow_at_swap,
		"real_whiff": _hits.is_empty(), "late_source_hits": _hits.filter(func(h: Dictionary) -> bool: return h.active_at_hit != String(ids[0])).size(),
		"note": "Whiff and late contact are measured, not assumed; frozen target, switch after input buffer/cancel checks."})
	await _close_arena()

func _chord(ids: Array[StringName], order: String) -> void:
	await _open(ids)
	await _frozen(2.1)
	if order == "skill_then_switch":
		_edge(KEY_P)
		_edge(KEY_TAB)
	elif order == "switch_then_skill":
		_edge(KEY_TAB)
		_edge(KEY_P)
	else:
		_edge(KEY_TAB)
		await _fixture_frame()
		_tick += 1
		_edge(KEY_P)
	for frame: int in range(_tick, 150):
		_tick = frame
		await _fixture_frame()
	var fresh := order == "switch_then_next_tick_skill"
	_check(_swaps.size() == 1 and _casts.size() == int(fresh), "D5 accepted switch and correct cast count " + order)
	var actual: Variant = _casts[0].weapon if not _casts.is_empty() else null
	if fresh:
		_check(actual == String(ids[1]), "fresh input belongs to incoming weapon")
	else:
		_check(_remaining_cd().is_empty(), "same-tick outgoing intent cannot spend incoming cooldown")
	_row("d5_" + order, ids, false, {"expected_source": String(ids[1]) if fresh else null, "actual_source": actual,
		"note": "same-tick outgoing intent discarded on accepted swap; fresh later input uses incoming weapon"})
	await _close_arena()

## Same stock light input and geometry in both profiles measures the normal (non-plus) upgrade multiplier.
func _normal_control(weapon: StringName) -> void:
	var ids: Array[StringName] = [weapon]
	await _open(ids)
	await _frozen(3.5 if weapon == &"bow" else (2.6 if weapon == &"chain_whip" else 1.6))
	_edge(KEY_J)
	for frame: int in 120:
		_tick = frame
		await _fixture_frame()
	_check(_casts.is_empty(), "normal attack is not a skill cast")
	_row("normal_power_control", ids, false, {"normal_multiplier": _power(weapon).damage_mult,
		"note": "single ordinary light, no plus applied; compare matching placement"})
	await _close_arena()

## A second press races a live cooldown in either the outgoing or the incoming slot.
## No direct cooldown setters: spend Vesper B, wait, switch by TAB, then press the chord.
func _cooldown_chord(incoming_cooling: bool) -> void:
	var ids: Array[StringName] = [&"katana", &"gauntlets"]
	await _open(ids)
	await _frozen(2.1)
	_edge(KEY_P)
	var switch_tick := 50
	var chord_tick := 75
	for frame: int in (switch_tick if incoming_cooling else chord_tick):
		_tick = frame
		await _fixture_frame()
	if incoming_cooling:
		_edge(KEY_TAB)
		for frame: int in range(switch_tick, chord_tick):
			_tick = frame
			await _fixture_frame()
	_tick += 1
	var before_cd: Dictionary = _player.skills._ready_tick.duplicate()
	_check(_player.active_weapon().id == (&"gauntlets" if incoming_cooling else &"katana")
		and int(before_cd.get("katana:1", 0)) > _player.physics_tick, "the tested slot is still cooling at the chord")
	_edge(KEY_TAB)
	_edge(KEY_P)
	for frame: int in range(_tick, _tick + 90):
		_tick = frame
		await _fixture_frame()
	_check(_casts.size() == 1 and _swaps.size() == (2 if incoming_cooling else 1),
		"cooldown race uses a prior real cast and actual swap(s)")
	_check(_player.skills._ready_tick == before_cd, "same-tick cooldown chord does not mutate either cooldown")
	_check(_denied.size() == (0 if incoming_cooling else 1) and (incoming_cooling or (_denied[0].weapon == "katana" and _denied[0].reason == "cooldown")), "only the cooling outgoing slot can deny its press")
	_row("d5_incoming_cooling" if incoming_cooling else "d5_outgoing_cooling", ids, false,
		{"note": "spent Vesper B by actual input; only outgoing cooldown denies the same-tick press; accepted swap cannot cast it",
		"second_casts": maxi(_casts.size() - 1, 0), "denial_signals": _denied.size()})
	await _close_arena()

func _steer(world: Vector3) -> void:
	var dir := world.normalized()
	var x := dir.dot(_player.camera_right)
	var y := dir.dot(_player.camera_back)
	for pair: Array in [[KEY_D, x > 0.38], [KEY_A, x < -0.38], [KEY_S, y > 0.38], [KEY_W, y < -0.38]]:
		if _held.get(pair[0], false) != pair[1]:
			_held[pair[0]] = pair[1]
			_key(pair[0], pair[1])

func _live_boss(scene: PackedScene, weapon: StringName, slot: int) -> void:
	var ids: Array[StringName] = [weapon]
	await _open(ids)
	var body: Node3D
	if scene == KAGARI:
		var kagari := KAGARI.instantiate() as AshGardenKagari
		kagari.setup(_player, _arena.director, 940, 11.0, Vector3.ZERO)
		kagari.position = Vector3(0, 0, -3.0)
		_arena.add_child(kagari)
		_arena.bind_campaign_hit_source(kagari)
		_player.set_target_candidates([kagari])
		kagari.begin()
		body = kagari
	else:
		body = _arena._spawn_grunt(scene, Vector3(0, 0, -2.2))
	_bind_target(body)
	_check(body.is_physics_processing(), "boss AI actually live")
	var tried := false
	var cast_phase: Variant = null
	var dodge_tick := -100
	var attack_seen := false
	for frame: int in 600:
		_tick = frame
		if _player.is_dead() or _boss.is_dead():
			break
		var off := _offset(_boss)
		var threat: Dictionary = _boss.get_threat()
		var threatening := bool(threat.get("threatening", false))
		var seconds: float = float(threat.get("seconds_to_strike", -1.0))
		attack_seen = attack_seen or threatening
		var in_recovery: bool = _boss.seam_open() if scene == BRAGOR else _boss.get_state_label() == "recovery"
		var run_riposte: bool = scene == VARKHAN and threatening and not threat.get("unblockable", false) and seconds <= 0.23 and off.length() < 3.2
		if not tried and _player.is_neutral() and (run_riposte or (scene != VARKHAN and in_recovery and off.length() < 3.0)):
			_steer(Vector3.ZERO)
			cast_phase = {"label": _boss.get_state_label(), "state": _boss.get("state"), "seconds_to_strike": seconds}
			tried = true
			_edge(KEYS[slot])
		elif threatening and seconds >= 0.0 and seconds < (0.35 if scene == BRAGOR else 0.10) and frame - dodge_tick > 30 and not _player.skills.running():
			_steer(-off)
			_edge(KEY_F)
			dodge_tick = frame
		elif not _player.skills.running():
			_steer(off if off.length() > 1.85 else Vector3.ZERO)
		else:
			_steer(Vector3.ZERO)
		await physics_frame
		_sample()
		if tried and not _casts.is_empty() and _tick - int(_casts.front().tick) > 100 and (_boss.get_state_label() == "recovery" or in_recovery):
			break
	_steer(Vector3.ZERO)
	_check(attack_seen, "live boss showed an actual attack: " + scene.resource_path)
	_row("live_boss", ids, true, {"scene": scene.resource_path, "attempted_skill": tried, "cast_phase": cast_phase,
		"telegraph_observed": attack_seen, "limit_ticks": 600, "note": "native AI, no forced phase, synthetic hit, health refill, or route completion"})
	await _close_arena()
