extends "res://tests/playtest/support/issen_arena_harness.gd"
## R2 control baseline. Measures the pre-R2 skills, not desired mechanics or tuning.
## Training harness suppresses wave refill; live rows keep actors/AI running, geometry
## rows freeze actors except queued hit reaction ticks. No combat state is seeded
## except the scenario layout and the explicit neutral test progression seam.

const SEED := 61
const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
const LIVE_LIMIT := 600
const GEOMETRY_LIMIT := 100
const POWER := {"skill_b": true, "a_plus": false, "b_plus": false, "cooldown_mult": 1.0, "damage_mult": 1.0}
const POLICIES: Array[String] = ["no_skill", "context_skill", "ready_skill"]

var _targets: Array[Node3D] = []
var _start_hp: Dictionary = {}
var _last_hp: Dictionary = {}
var _posture: Dictionary = {}
var _starts: Array[Dictionary] = []
var _hits: Array[Dictionary] = []
var _denials: Array[String] = []
var _grapples: Array[String] = []
var _reward: Array[Dictionary] = []
var _status_seen: Dictionary = {}
var _damage_taken := 0.0
var _telegraphs := 0
var _attempted := 0
var _occupied := 0
var _cd_peak := 0
var _tick := 0
var _rows := 0


func _run() -> void:
	IsolatedUserConfig.begin("r2_baseline_control")
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	VowRun.set_picked([])
	_check(CharacterRegistry.select(&"ronin"), "Kane selected on isolated config")
	# Frozen geometry matches the established weapon_skills smoke placements.
	await _case(&"twin_blades", 0, "pass_fire_ice", [[&"elite", Vector3(0, 0, -2.2)]], false, "geometry")
	await _case(&"twin_blades", 1, "ring_two_sides", [[&"elite", Vector3(0, 0, -1.8)], [&"elite", Vector3(0, 0, 1.8)]], false, "geometry")
	await _case(&"chain_whip", 0, "hook_yank", [[&"grunt", Vector3(0, 0, -5.2)]], false, "geometry")
	await _case(&"chain_whip", 0, "hook_anchor", [[&"elite", Vector3(0, 0, -5.2)]], false, "geometry")
	await _case(&"chain_whip", 0, "hook_min_reach", [[&"elite", Vector3(0, 0, -0.65)]], false, "geometry")
	await _case(&"chain_whip", 1, "cyclone_group", [[&"elite", Vector3(0, 0, -3.4)], [&"elite", Vector3(0, 0, 3.4)], [&"elite", Vector3(3.4, 0, 0)]], false, "geometry")

	# Matching inputs and fresh identical setups for each bounded policy.
	for policy: String in POLICIES:
		await _case(&"twin_blades", 0, "pass_live_elite", [[&"elite", Vector3(0, 0, -2.6)]], true, policy)
		await _case(&"twin_blades", 1, "ring_live_flank", [[&"grunt", Vector3(0, 0, -2.4)], [&"grunt", Vector3(2.4, 0, 0)]], true, policy)
		await _case(&"chain_whip", 0, "hook_live_approach", [[&"grunt", Vector3(0, 0, -5.2)]], true, policy)
		await _case(&"chain_whip", 1, "cyclone_live_peel", [[&"grunt", Vector3(0, 0, -2.5)], [&"grunt", Vector3(0, 0, 2.5)], [&"elite", Vector3(3.0, 0, 0)]], true, policy)
	_check(_rows == 18, "all 18 baseline rows emitted")
	IsolatedUserConfig.end()
	_finish("R2_BASELINE_CONTROL")


func _case(weapon: StringName, index: int, scenario: String, layout: Array, live: bool, policy: String) -> void:
	_targets.clear()
	_start_hp.clear()
	_last_hp.clear()
	_posture.clear()
	_starts.clear()
	_hits.clear()
	_denials.clear()
	_grapples.clear()
	_reward.clear()
	_status_seen.clear()
	_damage_taken = 0.0
	_telegraphs = 0
	_attempted = 0
	_occupied = 0
	_cd_peak = 0
	_tick = 0

	await _open_arena(weapon, SEED)
	_player.skills.power_source = func(_id: StringName) -> Dictionary: return POWER.duplicate()
	_player.skills.refresh_power()
	_check(_player.skills.unlocked(index) and not _player.skills.is_plus(index) and _player.skills.weapon_damage_mult() == 1.0, "explicit unmodified power")
	_place_player(Vector3.ZERO)
	_player.skill_used.connect(_on_cast)
	_player.skill_denied.connect(func(_slot: int, reason: String) -> void: _denials.append(reason))
	_player.weapon_log.connect(func(event: String, data: Dictionary) -> void:
		if event == "grapple":
			_grapples.append(String(data.get("response", ""))))
	_player.damaged.connect(func(result: Dictionary) -> void:
		if result.get("outcome") == "hit":
			_damage_taken += float(result.get("damage", 0.0)))
	_arena.enemy_killed.connect(_on_kill)
	_arena.souls.soul_dropped.connect(func(id: int, value: int, enemy_id: int, _live: int) -> void:
		_reward.append({"kind": "soul_dropped", "soul": id, "value": value, "target": enemy_id, "tick": _tick, "source": _kill_source(enemy_id)}))
	_arena.souls.absorbed.connect(func(count: int, _heal: float) -> void:
		_reward.append({"kind": "absorbed", "count": count, "tick": _tick}))

	for item: Array in layout:
		var foe := _arena.spawn_enemy(item[0], _player.motor.global_position + item[1]) as Node3D
		foe.set_physics_process(false)
		_targets.append(foe)
		var id := int(foe.get("stable_id"))
		var hp := _receiver(foe).health
		_start_hp[id] = hp
		_last_hp[id] = hp
		_posture[id] = [float(foe.get("posture")) if foe is AshElite else null, null]
		_status_seen[id] = {"burning_seen": false, "chilled_seen": false, "shatters": 0}
		foe.hit_taken.connect(_on_hit)
		foe.attack_telegraphed.connect(func(_enemy: Node, _windup: float) -> void: _telegraphs += 1)
	# Physics registration before input; no AI has advanced.
	await _frames(3)
	var initial_distances: Array[float] = []
	for foe: Node3D in _targets:
		initial_distances.append(_offset(foe).length())
		foe.set_physics_process(live)
	var skill: AshSkillDef = _player.skills.skill(index)
	var limit := LIVE_LIMIT if live else GEOMETRY_LIMIT
	var outcome := "bounded"
	for frame: int in limit:
		_tick = frame
		if _player.is_dead():
			outcome = "player_dead"
			break
		if _arena.grunts.is_empty():
			outcome = "targets_defeated"
			break
		if live:
			# Same light-attack policy for all rows; only skill decision differs.
			if not _player.skills.running() and _player.action_runner.current_action == null and frame % 6 == 0:
				var wants := policy == "ready_skill" or (policy == "context_skill" and _context(weapon, index))
				if wants and _player.skills.cooldown_left_ticks(index) == 0:
					_press_skill(index)
				else:
					_tap(KEY_J)
		elif frame == 0 or frame == 80:
			# A second real press during cooldown records the refusal without another cast.
			_press_skill(index)

		# Only a queued combat reaction receives an actor tick in geometry rows.
		if not live:
			for foe: Node3D in _targets:
				if is_instance_valid(foe) and _arena.grunts.has(foe):
					foe.set_physics_process(_receiver(foe).has_pending_reactions())
		await physics_frame
		_arena.style_meter.advance(1)
		_occupied += int(_player.skills.running())
		_cd_peak = maxi(_cd_peak, _player.skills.cooldown_left_ticks(index))
		_sample_targets()
	# Read actual HP after receiver settlement, including matchup, burn/shatter and caps.
	var lost := 0.0
	var target_rows: Array[Dictionary] = []
	for n: int in _targets.size():
		var foe := _targets[n]
		var id := int(foe.get("stable_id"))
		lost += float(_start_hp[id]) - float(_last_hp[id])
		target_rows.append({"kind": String(layout[n][0]), "id": id, "hp_before": _start_hp[id], "hp_after": _last_hp[id],
			"posture_before": _posture[id][0], "posture_after": _posture[id][1], "status_seen": _status_seen[id], "range_before_m": initial_distances[n],
			"range_after_m": _offset(foe).length() if _arena.grunts.has(foe) else null})
	var instances := {}
	var styles: Array[String] = []
	for hit: Dictionary in _hits:
		var style := String(hit["style"])
		if "_skill_" in style:
			instances[int(hit["instance"])] = true
			styles.append(style)
	var whiffs := 0
	for cast: Dictionary in _starts:
		if not instances.has(int(cast["instance"])):
			whiffs += 1
	if not live:
		_check(_starts.size() == 1 and _attempted == 2 and _denials == ["cooldown"], "%s real key casts once and cooldown refuses the second press" % scenario)
		match scenario:
			"pass_fire_ice":
				_check(styles.has("twin_blades_skill_pass_fire_hit") and styles.has("twin_blades_skill_pass_ice_hit"), "both actual Twin Pass windows")
				_check(int(_status_seen.values()[0]["shatters"]) == 1, "Twin Pass records one actual shatter")
			"ring_two_sides":
				_check(styles.size() == 2, "ring hits both sides")
				for state: Dictionary in _status_seen.values():
					_check(state.burning_seen and state.chilled_seen, "ring applies ember and rime")
			"hook_yank":
				_check(_grapples.has("yank"), "Hook Pull yanks the grunt")
			"hook_anchor":
				_check(_grapples.has("anchor"), "Hook Pull anchors the elite")
			"cyclone_group":
				_check(styles.size() == 3, "Cyclone hits the three-target group")
	elif policy == "no_skill":
		_check(_starts.is_empty() and _attempted == 0, "no-skill policy never casts")
	_check(lost >= 0.0 and _starts.size() <= _attempted, "valid bounded measurement")
	var reward_events := _reward.duplicate(true)
	var style_summary: Dictionary = _arena.style_meter.snapshot()
	var row := {"weapon": String(weapon), "slot": index, "skill": String(skill.id), "scenario": scenario, "policy": policy,
		"seed": SEED, "profile": "Kane/Normal/no_power/B_unlocked", "live": live, "limit_ticks": limit, "elapsed_ticks": _tick + 1,
		"attempted": _attempted, "accepted": _starts.size(), "denied": _denials.size(), "denial_reasons": _denials,
		"unresolved_presses": _attempted - _starts.size() - _denials.size(), "hits": _hits.size(), "skill_hits": styles.size(),
		"hit_rows": _hits, "cast_rows": _starts, "true_hp_lost": lost, "targets": target_rows, "cd_ticks": skill.cooldown_ticks,
		"cd_observed_peak_ticks": _cd_peak, "cd_end_ticks": _player.skills.cooldown_left_ticks(index),
		"occupied_ticks": _occupied, "damage_taken": _damage_taken, "ttk_ticks": _tick + 1 if outcome == "targets_defeated" else null,
		"outcome": outcome, "whiff": whiffs, "style": style_summary, "demon": _player.demon_energy.value,
		"soul": reward_events.filter(func(e: Dictionary) -> bool: return e.kind != "kill"),
		"attributable_reward_events": reward_events, "grapple_responses": _grapples, "threat_telegraphs": _telegraphs,
		"cinders_banked": null, "cinders_reason": "Training harness never banks economy; kill/soul events observed, not a campaign award",
		"posture_null_reason": "non-elite target has no posture meter; null after defeat if unavailable",
		"ttk_null_reason": "non-defeat outcome is right-censored at elapsed_ticks",
		"reward_attribution": "kill and soul source from receiver last_event; status source is null where it cannot identify a skill cast",
		"hp_measurement": "net receiver health after accepted reactions; hit_rows are direct combat signal events; status pulses may add HP loss without a direct hit row"}
	print("R2_BASELINE ", JSON.stringify(row))
	_rows += 1
	await _close_arena()


func _receiver(enemy: Node3D) -> HitReceiver:
	return enemy.get_node("HitReceiver") as HitReceiver


func _sample_targets() -> void:
	for foe: Node3D in _targets:
		if not is_instance_valid(foe):
			continue
		var id := int(foe.get("stable_id"))
		if not _arena.grunts.has(foe):
			_last_hp[id] = 0.0 if _reward.any(func(e: Dictionary) -> bool: return e.kind == "kill" and e.target == id) else _last_hp[id]
			continue
		_last_hp[id] = _receiver(foe).health
		_posture[id][1] = float(foe.get("posture")) if foe is AshElite else null
		var status: EnemyStatus = foe.get("status")
		if status != null:
			var seen: Dictionary = _status_seen[id]
			seen.burning_seen = bool(seen.burning_seen) or status.is_burning()
			seen.chilled_seen = bool(seen.chilled_seen) or status.is_chilled()
			seen.shatters = maxi(int(seen.shatters), status.shatter_count)


func _on_kill(id: int) -> void:
	var source: Dictionary = {}
	for foe: Node3D in _targets:
		if is_instance_valid(foe) and int(foe.get("stable_id")) == id:
			var event := _receiver(foe).last_event
			source = {"style": String(event.get("style_event", "")), "skill_cast": event.get("skill_cast"),
				"attack_instance": event.get("attack_instance"), "status": EnemyStatus.is_status_damage(String(event.get("style_event", "")))}
			break
	_reward.append({"kind": "kill", "target": id, "tick": _tick, "source": source})


func _kill_source(id: int) -> Variant:
	for entry: Dictionary in _reward:
		if entry.kind == "kill" and entry.target == id:
			return entry.get("source")
	return null


func _press_skill(index: int) -> void:
	_attempted += 1
	_tap(KEYS[index])


func _on_cast(index: int, def: AshSkillDef) -> void:
	_starts.append({"slot": index, "skill": String(def.id), "tick": _tick, "instance": _player.action_runner.instance_id})


func _on_hit(enemy: Node3D, event: Dictionary) -> void:
	_hits.append({"target": int(enemy.get("stable_id")), "style": String(event.get("style_event", "")),
		"instance": int(event.get("attack_instance", -1)), "tick": _tick, "knockback_mps": float(event.get("knockback_speed_mps", 0.0))})


func _context(weapon: StringName, index: int) -> bool:
	var nearest := INF
	var close := 0
	for foe: Node3D in _arena.grunts:
		var d := _offset(foe).length()
		nearest = minf(nearest, d)
		if d <= (3.0 if weapon == &"twin_blades" else 4.0):
			close += 1
	if index == 1:
		return close >= 2
	if weapon == &"chain_whip":
		return nearest >= 1.8 and nearest <= 6.0
	return nearest >= 1.2 and nearest <= 3.5
