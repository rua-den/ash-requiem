extends SmokeBase

# P5-F07 observation matrix, not a balance verdict. Each row uses a fresh stock Training
# arena, one real enemy at a fixed start, unmodified HP/tuning, and keyboard events.
# This isolates the matchup; it does not replace a full-length human Combat Lab playthrough.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const SEED := 2507
const LIMIT_TICKS := 60 * 20
# Fixed delay, not a reaction to a tell: the caster must get a chance to fire before blind offense.
const BLIND_ATTACK_DELAY_TICKS := 60 * 3
const ENEMIES: Array[StringName] = [&"elite", &"caster"]
const POLICIES: Array[StringName] = [
	&"neutral", &"attack_mash", &"blind_mash", &"offense", &"wait_issen", &"mixed",
]

var _keys_down: Dictionary = {}
var _presses: Dictionary = {}
var _defenses: Dictionary = {}
var _counters: Dictionary = {}
var _telegraphs: int = 0
var _normal_hits: int = 0
var _posture_breaks: int = 0
var _followup_due: bool = false
var _cue_seen: bool = false
var _row_count: int = 0


func _tracked_key(code: Key, down: bool) -> void:
	if bool(_keys_down.get(code, false)) == down:
		return
	_keys_down[code] = down
	if down:
		var label := OS.get_keycode_string(code)
		_presses[label] = int(_presses.get(label, 0)) + 1
	_key(code, down)


func _tracked_tap(code: Key) -> void:
	_tracked_key(code, true)
	_tracked_key(code, false)


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _steer(player: Node3D, direction: Vector3) -> void:
	var normal := direction.normalized()
	var sideways := normal.dot(player.camera_right)
	var back := normal.dot(player.camera_back)
	_tracked_key(KEY_A, sideways < -0.38)
	_tracked_key(KEY_D, sideways > 0.38)
	_tracked_key(KEY_W, back < -0.38)
	_tracked_key(KEY_S, back > 0.38)


## Time to first contact of an approaching bolt already visible in the arena.
func _bolt_contact(arena: Node3D, position: Vector3) -> float:
	var soonest := INF
	for child in arena.get_children():
		var bolt := child as AshCasterBolt
		if bolt == null or not bolt.last_result.is_empty():
			continue
		var velocity := _flat(bolt.velocity)
		var relative := _flat(bolt.global_position - position)
		var speed := velocity.length()
		if speed <= 0.0:
			continue
		var closest := -relative.dot(velocity) / (speed * speed)
		var nearest2 := (relative + velocity * closest).length_squared()
		if closest < 0.0 or nearest2 >= bolt.hit_radius * bolt.hit_radius:
			continue
		var contact := closest - sqrt(bolt.hit_radius * bolt.hit_radius - nearest2) / speed
		soonest = minf(soonest, maxf(0.0, contact))
	return soonest


func _on_damage(result: Dictionary) -> void:
	var outcome := String(result.get("outcome", ""))
	_defenses[outcome] = int(_defenses.get(outcome, 0)) + 1
	if outcome == "perfect_guard":
		_followup_due = true


func _on_issen(kind: String, _target: Node) -> void:
	_counters[kind] = int(_counters.get(kind, 0)) + 1


func _on_hit(_enemy: Node, event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	if float(event.get("damage", 0.0)) > 0.0 and not style.begins_with("issen"):
		_normal_hits += 1


func _drive(arena: Node3D, player: Node3D, enemy: Node3D, policy: StringName, tick: int) -> void:
	if policy == &"neutral":
		return
	if policy == &"attack_mash" or policy == &"blind_mash":
		# No position, cue, action state or enemy lookup determines the mash schedule.
		if policy == &"attack_mash" or tick >= BLIND_ATTACK_DELAY_TICKS:
			if tick % 9 == 1:
				_tracked_tap(KEY_J)
			if tick % 13 == 4:
				_tracked_tap(KEY_K)
		if policy == &"blind_mash":
			if tick % 12 == 2:
				_tracked_tap(KEY_F)
			_tracked_key(KEY_L, tick % 19 < 7)
		return

	var position: Vector3 = player.motor.global_position
	var direction := _flat(enemy.global_position - position)
	var distance := direction.length()
	if policy != &"offense":
		var threat: Dictionary = enemy.call("get_threat")
		var melee_cue := not bool(threat.get("ranged", false)) and bool(threat.get("in_cue", false))
		var first_cue_tick := melee_cue and not _cue_seen
		_cue_seen = melee_cue
		if _followup_due:
			_followup_due = false
			_tracked_key(KEY_L, false)
			if bool(player.call("_deflect_ready")):
				_tracked_tap(KEY_J)
				return
		var guard_bolt := _bolt_contact(arena, position) <= 5.0 / 60.0
		_tracked_key(KEY_L, guard_bolt)
		if guard_bolt:
			_steer(player, Vector3.ZERO)
			return
		if first_cue_tick and distance <= 3.2:
			_tracked_tap(KEY_F)
			return
		if policy == &"wait_issen" or (not bool(threat.get("ranged", false)) and bool(threat.get("threatening", false))):
			_steer(player, Vector3.ZERO)
			return

	_steer(player, direction if distance > 1.6 else Vector3.ZERO)
	if distance <= 2.0 and tick % 8 == 0:
		_tracked_tap(KEY_K if tick % 32 == 24 else KEY_J)


func _sample(kind: StringName, policy: StringName) -> void:
	_keys_down.clear()
	_presses = {}
	_defenses = {}
	_counters = {"true": 0, "deflect": 0, "chain": 0}
	_telegraphs = 0
	_normal_hits = 0
	_posture_breaks = 0
	_followup_due = false
	_cue_seen = false
	seed(SEED)
	Engine.time_scale = 1.0

	var label := "%s / %s" % [kind, policy]
	var arena := ARENA.instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	var player := arena.get("player") as Node3D
	var eligible := bool(arena.get("ready_ok")) and is_instance_valid(player)
	_check(eligible and bool(arena.get("training")), label + " entered stock Training")
	if not eligible:
		arena.queue_free()
		await process_frame
		return
	input_target = player
	await _frames(6)
	var start: Vector3 = player.motor.global_position
	var facing := _flat(player.motor.facing).normalized()
	var distance := 2.0 if kind == &"elite" else 5.2
	var enemy := arena.call("spawn_enemy", kind, Vector3(start.x, 0.0, start.z) + facing * distance) as Node3D
	var correct_kind := (kind == &"elite" and enemy is AshElite) or (kind == &"caster" and enemy is AshCaster)
	_check(correct_kind and (arena.get("grunts") as Array).size() == 1, label + " uses only the intended stock enemy")
	if not correct_kind:
		arena.queue_free()
		await process_frame
		return
	var receiver := enemy.get("receiver") as HitReceiver
	var initial_hp: float = player.health
	var initial_enemy_hp := receiver.health
	var start_time: float = arena.get("elapsed")
	enemy.connect("attack_telegraphed", func(_source: Node, _seconds: float) -> void: _telegraphs += 1)
	enemy.connect("hit_taken", _on_hit)
	player.connect("damaged", _on_damage)
	player.connect("issen_performed", _on_issen)
	player.connect("issen_chain", func(count: int, _kind: String, _target: Node) -> void:
		if count > 1:
			_on_issen("chain", null)
	)
	var used_ticks: int = 0
	var was_broken := false
	var outcome := "TIMEOUT"
	for tick in range(LIMIT_TICKS):
		_drive(arena, player, enemy, policy, tick)
		await physics_frame
		used_ticks += 1
		if int(arena.get("kills")) > 0:
			outcome = "CLEAR"
			break
		if bool(player.call("is_dead")):
			outcome = "DEFEAT"
			break
		var broken := enemy is AshElite and (enemy as AshElite).is_broken()
		if broken and not was_broken:
			_posture_breaks += 1
		was_broken = broken
	for code: Key in _keys_down.keys():
		_tracked_key(code, false)

	var sim_seconds := maxf(float(arena.get("elapsed")) - start_time, 0.0)
	var stats := arena.get("stats") as AshRunStats
	var summary := stats.summary(sim_seconds, outcome)
	var special := int(_counters["true"]) + int(_counters["deflect"]) + int(_counters["chain"])
	var perfect := int(_defenses.get("perfect_guard", 0))
	var enemy_hp := 0.0 if outcome == "CLEAR" else receiver.health
	var bolts_fired := (enemy as AshCaster).bolts_fired if enemy is AshCaster else 0
	_row_count += 1
	print("P5_PRECISION ", JSON.stringify({
		"enemy": kind, "policy": policy, "seed": SEED, "outcome": outcome,
		"physics_ticks": used_ticks, "sim_seconds": snappedf(sim_seconds, 0.001),
		"player_start_hp": initial_hp, "player_hp": player.health,
		"enemy_start_hp": initial_enemy_hp, "enemy_hp": enemy_hp,
		"damage_taken": summary["damage_taken"], "rank": summary["rank"], "max_combo": summary["max_combo"],
		"telegraphs": _telegraphs, "bolts_fired": bolts_fired, "normal_hits": _normal_hits, "posture_breaks": _posture_breaks,
		"defenses": _defenses, "issen": _counters, "presses": _presses,
	}))
	_check(used_ticks > 0 and (outcome != "TIMEOUT" or used_ticks == LIMIT_TICKS), label + " observed a terminal event or the full horizon")
	_check(is_finite(enemy_hp) and is_finite(float(player.health)) and initial_enemy_hp == receiver.max_health, label + " started full and recorded finite HP")
	if policy == &"neutral":
		_check(_presses.is_empty() and special == 0 and perfect == 0 and enemy_hp == initial_enemy_hp and _telegraphs > 0,
			label + " threat did not trigger any counter, guard, or player attack without input")
	elif policy == &"attack_mash":
		_check(int(_presses.get("J", 0)) > 0 and int(_presses.get("K", 0)) > 0 and special == 0 and perfect == 0,
			label + " attack mashing alone cannot arm a precision counter")
	elif policy == &"blind_mash":
		_check(int(_presses.get("F", 0)) > 0 and int(_presses.get("L", 0)) > 0,
			label + " sampled blind Dodge and Guard; accidental count is evidence, not a threshold")
		_check(_telegraphs > 0 and (kind != &"caster" or bolts_fired > 0), label + " encountered an actual attack during the blind schedule")
	elif policy == &"offense":
		_check((int(_presses.get("J", 0)) + int(_presses.get("K", 0))) > 0 and _normal_hits > 0 and special == 0 and perfect == 0,
			label + " observed real weapon damage without precision defense")
	elif policy == &"wait_issen":
		_check(_telegraphs > 0 and int(_presses.get("K", 0)) == 0 and int(_presses.get("J", 0)) <= perfect
			and int(_presses.get("F", 0)) + int(_presses.get("L", 0)) > 0,
			label + " responded to a threat without unsolicited attacks")
	elif policy == &"mixed":
		_check((int(_presses.get("J", 0)) + int(_presses.get("K", 0))) > 0 and _normal_hits > 0,
			label + " exercised ordinary offense during the adaptive policy")
	input_target = null
	arena.queue_free()
	for i in range(3):
		await process_frame


func _run() -> void:
	IsolatedUserConfig.begin("p5_precision_balance")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = SEED
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	for kind in ENEMIES:
		for policy in POLICIES:
			await _sample(kind, policy)
	Engine.time_scale = 1.0
	IsolatedUserConfig.end()
	_check(_row_count == ENEMIES.size() * POLICIES.size(), "all matchup observations were recorded")
	_finish("P5_PRECISION_SMOKE rows=%d" % _row_count)
