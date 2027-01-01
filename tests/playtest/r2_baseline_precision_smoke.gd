extends "res://tests/playtest/support/issen_arena_harness.gd"
## Combat R2 measurement only. Frozen geometry and live threat scenarios are separate cohorts.
## All player commands are physical key edges through SmokeBase/collector; no injected enemy blows,
## health refills, unlocked + skills or changed production tuning. A new arena is opened per row.

const SEED := 61
const GEOMETRY_TICKS := 210
const LIVE_TICKS := 360
const BASE_POWER := {"skill_b": true, "a_plus": false, "b_plus": false, "damage_mult": 1.0, "cooldown_mult": 1.0}

var _used: Array[Dictionary] = []
var _denied: Array[Dictionary] = []
var _defense: Array[String] = []
var _issen: Array[String] = []
var _hits: Array[Dictionary] = []
var _souls: Array[Dictionary] = []
var _damage := 0.0
var _tick := 0
var _damage_rows: Array[Dictionary] = []
var _hp_low: Array[float] = []
var _posture_peak: Array[float] = []
var _charge_releases: Array[int] = []

func _run() -> void:
	IsolatedUserConfig.begin("r2_baseline_precision")
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"), "isolated Kane")
	SkillRuntime.profile = SkillProfile.new()
	VowRun.set_picked([])
	# Geometry controls share weapon, target type and exact placement, and differ only by the input.
	for method: String in ["point", "dash"]:
		await _measure(&"katana", "distant_line", method, "context" if method == "point" else "no_skill",
			[Vector3(0, 0, -3.8), Vector3(2.4, 0, -3.5)], false)
		await _measure(&"katana", "outside_reach", method, "ready" if method == "point" else "no_skill",
			[Vector3(0, 0, -10)], false)
	await _measure(&"katana", "cooldown_probe", "point", "ready", [Vector3(0, 0, -3.8)], false)
	for method: String in ["armor_break", "charged_heavy"]:
		await _measure(&"gauntlets", "elite_front", method, "context" if method == "armor_break" else "no_skill",
			[Vector3(0, 0, -1.6)], false)
	for method: String in ["quake", "light"]:
		await _measure(&"gauntlets", "front_group", method, "context" if method == "quake" else "no_skill",
			[Vector3(0, 0, -2.4), Vector3(1.7, 0, -1.7), Vector3(-1.7, 0, -1.7)], false)
		await _measure(&"gauntlets", "surrounded", method, "context" if method == "quake" else "no_skill",
			[Vector3(0, 0, -2.4), Vector3(0, 0, 2.4), Vector3(-2.4, 0, 0), Vector3(5, 0, 0)], false)
	# Same actual grunt AI and bounded horizon. Ready fires immediately; context reads a threat.
	for count: int in [1, 2]:
		var places: Array[Vector3] = [Vector3(0, 0, -1.5)]
		if count == 2:
			places.append(Vector3(1.5, 0, 0))
		for method: String in ["riposte", "perfect_guard", "deflect", "true"]:
			await _measure(&"katana", "live_%d_threats" % count, method, "context" if method == "riposte" else "no_skill",
				places, true)
		await _measure(&"katana", "live_%d_threats" % count, "riposte", "ready", places, true)
	IsolatedUserConfig.end()
	_finish("R2_BASELINE_PRECISION_SMOKE")

func _record_hit(enemy: AshGrunt, event: Dictionary, index: int) -> void:
	_hits.append({"target": index, "tick": _tick, "style_event": String(event.get("style_event", "")),
		"attack_instance": event.get("attack_instance", null), "hp_after_reactions": enemy.receiver.health})
	_hp_low[index] = minf(_hp_low[index], enemy.receiver.health)
	if enemy is AshElite:
		_posture_peak[index] = maxf(_posture_peak[index], (enemy as AshElite).posture)

func _measure(weapon: StringName, scenario: String, method: String, policy: String,
		places: Array, live: bool) -> void:
	await _open_arena(weapon, SEED)
	_player.skills.power_source = func(_id: StringName) -> Dictionary: return BASE_POWER.duplicate()
	_player.skills.refresh_power()
	_check(_player.get_meta(&"character_id") == &"ronin" and AshDifficulty.current().id == &"normal"
		and _player.skills.weapon_damage_mult() == 1.0 and not _player.skills.is_plus(0)
		and not _player.skills.is_plus(1), "Kane Normal unmodified baseline")
	_place_player(Vector3.ZERO)
	_used.clear()
	_denied.clear()
	_defense.clear()
	_damage_rows.clear()
	_issen.clear()
	_hits.clear()
	_souls.clear()
	_charge_releases.clear()
	_hp_low.clear()
	_posture_peak.clear()
	_damage = 0.0
	_tick = 0
	_player.skill_used.connect(func(index: int, skill: AshSkillDef) -> void:
		_used.append({"index": index, "skill": String(skill.id), "tick": _tick, "cd": _player.skills.cooldown_left_ticks(index)}))
	_player.skill_denied.connect(func(index: int, reason: String) -> void: _denied.append({"index": index, "reason": reason, "tick": _tick}))
	_player.damaged.connect(func(row: Dictionary) -> void:
		_damage += float(row.get("damage", 0.0))
		_defense.append(String(row.get("outcome", "")))
		_damage_rows.append({"tick": _tick, "outcome": String(row.get("outcome", "")), "damage": row.get("damage", 0.0)}))
	_player.issen_performed.connect(func(kind: String, _target: Node) -> void: _issen.append(kind))
	_player.weapon_log.connect(func(event: String, row: Dictionary) -> void:
		if event == "weapon_charge_release":
			_charge_releases.append(int(row.level)))
	_arena.souls.soul_dropped.connect(func(id: int, value: int, enemy_id: int, _count: int) -> void:
		_souls.append({"kind": "drop", "soul": id, "value": value, "enemy": enemy_id, "tick": _tick}))
	_arena.souls.absorbed.connect(func(count: int, heal: float) -> void:
		_souls.append({"kind": "absorb", "count": count, "heal": heal, "tick": _tick}))
	var enemies: Array[AshGrunt] = []
	var hp_before: Array[float] = []
	var posture_before: Array[float] = []
	for i: int in places.size():
		var enemy := _arena.spawn_enemy(&"grunt" if live else &"elite", places[i]) as AshGrunt
		enemy.set_physics_process(live)
		enemies.append(enemy)
		hp_before.append(enemy.receiver.health)
		_hp_low.append(enemy.receiver.health)
		var posture: float = (enemy as AshElite).posture if enemy is AshElite else 0.0
		posture_before.append(posture)
		_posture_peak.append(posture)
		enemy.hit_taken.connect(_record_hit.bind(i))
	var hp_player: float = _player.health
	var style_before: float = _arena.style_meter.points
	var demon_before: float = _player.demon_energy.value
	var slot := 0 if method in ["riposte", "armor_break"] else (1 if method in ["point", "quake"] else -1)
	var skill_name: String = String(_player.skills.skill(slot).id) if slot >= 0 else method
	var presses := 0
	var guarded := false
	var answered := false
	var first_contact := -1
	var threat_ticks := 0
	var max_concurrent_threats := 0
	var active_cues := 0
	var ticks_after_input := 0
	var action_completed := false
	var recovery_tick := -1
	var action_ticks := 0
	var occupied := 0
	var actions: Array[String] = []
	var killed_at := -1
	var limit := LIVE_TICKS if live else GEOMETRY_TICKS
	for frame: int in limit:
		_tick = frame
		if _player.is_dead() or _arena.grunts.is_empty():
			if _arena.grunts.is_empty():
				killed_at = frame
			break
		var cue := false
		active_cues = 0
		if live:
			for enemy: AshGrunt in enemies:
				if enemy.is_dead():
					continue
				var threat: Dictionary = enemy.get_threat()
				if bool(threat.get("in_cue", false)) and float(threat.get("seconds_to_strike", 1.0)) <= 0.1:
					cue = true
					active_cues += 1
		max_concurrent_threats = maxi(max_concurrent_threats, active_cues)
		if cue:
			threat_ticks += 1
		if presses == 0 and ((not live and frame == 3) or (live and (cue or policy == "ready"))):
			presses += 1
			first_contact = frame
			match method:
				"riposte", "armor_break": _tap(KEY_SEMICOLON)
				"point", "quake": _tap(KEY_P)
				"dash":
					_tap(KEY_J)
					_tap(KEY_F)
				"charged_heavy": _key(KEY_K, true)
				"light": _tap(KEY_J)
				"perfect_guard", "deflect":
					_key(KEY_L, true)
					guarded = true
				"true": _tap(KEY_F)
		if scenario == "cooldown_probe" and frame == 100:
			presses += 1
			_tap(KEY_P)  # intentional retry before the first cast is ready; record refusal
		if method == "charged_heavy" and frame == 95:
			_key(KEY_K, false)
		if guarded and not _defense.is_empty():
			_key(KEY_L, false)
			guarded = false
			if method == "deflect" and _defense.back() == "perfect_guard":
				_tap(KEY_J)
				answered = true
		await physics_frame
		# The harness disables wave scheduling; advance the actual meter as the native arena does.
		_arena.style_meter.advance(1)
		if first_contact >= 0:
			ticks_after_input = frame - first_contact
			if not action_completed and ticks_after_input > 1 and _player.is_neutral():
				action_completed = true
				recovery_tick = frame
		# Frozen targets still need to run their genuine queued receiver reactions; no AI is advanced.
		if not live:
			for enemy: AshGrunt in enemies:
				enemy.receiver.drain_reactions(enemy._on_hit)
		if not _player.is_neutral():
			occupied += 1
		var action: String = String(_player.action_runner.current_action_id)
		if not action.is_empty():
			action_ticks += 1
			if not actions.has(action):
				actions.append(action)
	for code: int in [KEY_L, KEY_K]:
		_key(code, false)
	var hp_lost: Array[float] = []
	var posture_after: Array = []
	for i: int in enemies.size():
		var enemy := enemies[i]
		hp_lost.append(hp_before[i] - _hp_low[i])
		posture_after.append((enemy as AshElite).posture if enemy is AshElite else null)
	var reward_rows: Array = _arena.style_meter.breakdown().map(func(row: Dictionary) -> Dictionary:
		return {"event": String(row.event), "move": String(row.move), "delta": row.delta})
	var non_skill_accepted := int(presses > 0 and (not actions.is_empty() or _defense.has("perfect_guard")
		or _defense.has("guard") or not _issen.is_empty()))
	var accepted := _used.size() if slot >= 0 else non_skill_accepted
	var whiff: Variant = null if method == "perfect_guard" else (accepted > 0 and _hits.is_empty())
	var expect_presses := 2 if scenario == "cooldown_probe" else 1
	_check(presses == expect_presses and accepted <= presses and _hp_low.size() == places.size()
		and hp_lost.all(func(x: float) -> bool: return x >= 0.0), scenario + " bounded observation")
	_check(not live or threat_ticks > 0, scenario + " saw a live cue")
	_check(accepted == 1, scenario + " performed the measured input: " + method)
	# Validate that the controls were exercised, not that one move is stronger than another.
	if live and policy != "ready":
		match method:
			"perfect_guard": _check(_defense.has("perfect_guard"), "ordinary PG witness")
			"deflect": _check(_issen.has("deflect"), "Deflect witness")
			"true": _check(_issen.has("true"), "True Issen witness")
			"riposte": _check(actions.has("katana_skill_riposte_answer") and _defense.has("guard"), "Riposte answer witness")
	if scenario == "cooldown_probe":
		_check(_denied.size() == 1 and _denied[0].reason == "cooldown", "real repeat press denied during cooldown")
	if method == "charged_heavy":
		_check(_charge_releases == [2] and action_completed, "full charge released and reached neutral before horizon")
	var attacks_started: Array = enemies.map(func(enemy: AshGrunt) -> int: return enemy.attacks_started)
	var survived: Array = enemies.map(func(enemy: AshGrunt) -> bool: return not enemy.is_dead())
	var row := {"weapon": String(weapon), "slot": "A" if slot == 0 else ("B" if slot == 1 else null),
		"skill": skill_name, "scenario": scenario, "policy": policy, "seed": SEED,
		"profile": "Kane/Normal, base power, Skill B explicitly accessible (no upgrade/plus)", "live": live,
		"attempted": presses, "accepted": accepted, "denied": _denied.duplicate(), "actions": actions,
		"first_input_tick": first_contact, "followup_attack": answered, "cue_ticks": threat_ticks, "max_concurrent_cues": max_concurrent_threats,
		"enemy_attacks_started": attacks_started, "targets_survived": survived, "action_completed": action_completed,
		"geometry_positions": places.map(func(v: Vector3) -> Array: return [v.x,v.y,v.z]),
		"hits": _hits.size(), "hit_events": _hits.duplicate(), "true_hp_lost": hp_lost,
		"posture_before": posture_before if not live else null, "posture_after": posture_after if not live else null,
		"posture_peak": _posture_peak if not live else null, "cd_ticks": _used.front().cd if not _used.is_empty() else null,
		"cd_remaining": _player.skills.cooldown_left_ticks(slot) if slot >= 0 else null,
		"occupied_ticks": occupied, "action_ticks": action_ticks, "first_recovery_tick": recovery_tick if recovery_tick >= 0 else null,
		"damage_taken": _damage, "player_hp_lost": hp_player - _player.health,
		"ttk": killed_at if killed_at >= 0 else null, "limit_ticks": limit,
		"outcome": "all_targets_killed" if killed_at >= 0 else ("player_dead" if _player.is_dead() else "bounded"),
		"whiff": whiff,
		"style": _arena.style_meter.points - style_before, "demon": _player.demon_energy.value - demon_before,
		"souls": _souls.duplicate(), "attributable_reward_events": reward_rows, "issen": _issen.duplicate(),
		"defense": _defense.duplicate(), "damage_events": _damage_rows.duplicate(), "charge_releases": _charge_releases.duplicate(),
		"notes": "one input (except cooldown probe and Deflect follow-up); no health refill; Training waves stopped, Style advanced 1/tick; occupied_ticks includes guard/evade/hitstun/actions over horizon; null posture for grunts, cd for normal attacks, ttk if not all killed, whiff for guard-only; no campaign banking"}
	print("R2_BASELINE ", JSON.stringify(row))
	await _close_arena()
