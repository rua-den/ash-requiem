extends SmokeBase
## The newer kinds in the arena: the Endless wave table and its three acts, unchanged early waves and spawn-ring draws,
## pools built before the fight, no line-up repeated soon, five bodies and two attack turns at most, casters and lancers
## holding fire off screen, the scored encounter's own roster, a self-burst paying nothing (the kit's kill passive
## included), a real melee kill on a burster, and ENTER LAB practice.

const ARENA := "res://game/playtest/playtest_arena.tscn"
const ENCOUNTER := "res://game/playtest/encounter/combat_lab.tres"
const SEED := 77

const KINDS: Array[String] = ["elite", "grunt", "lancer", "burster", "caster", "assassin"]
const LAST_WAVE := 30
## Wave -> [elites, grunts, lancers, bursters, casters, assassins]. From wave 22 the acts (7-21) come round again.
const TABLE := {1: [0, 1, 0, 0, 0, 0], 2: [0, 2, 0, 0, 0, 0], 3: [1, 1, 0, 0, 0, 0], 4: [0, 3, 1, 0, 0, 0],
	5: [0, 4, 1, 0, 0, 0], 6: [1, 2, 1, 0, 0, 0],
	# Distance.
	7: [0, 2, 0, 1, 0, 0], 8: [0, 3, 2, 0, 0, 0], 9: [1, 1, 1, 1, 0, 0], 10: [0, 3, 1, 1, 0, 0], 11: [0, 2, 2, 1, 0, 0],
	# Sight.
	12: [1, 1, 0, 0, 1, 0], 13: [0, 4, 0, 0, 1, 0], 14: [0, 2, 2, 0, 1, 0], 15: [1, 1, 1, 0, 1, 0], 16: [0, 2, 1, 0, 2, 0],
	# Flank.
	17: [0, 2, 0, 0, 0, 1], 18: [1, 1, 0, 0, 1, 1], 19: [0, 2, 0, 1, 0, 2], 20: [0, 2, 0, 0, 2, 1], 21: [1, 1, 0, 1, 0, 1]}

static func _expected(wave: int) -> Array:
	return TABLE[wave if wave <= 21 else 7 + (wave - 7) % 15]

func _run() -> void:
	IsolatedUserConfig.begin("endless_variety")
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = SEED
	_test_lineups()
	await _test_waves()
	await _test_ranged_gate()
	await _test_live_turns()
	await _test_scored()
	await _test_self_burst()
	await _test_kill_passive()
	await _test_lab()
	PlaytestSession.fixed_seed = -1
	PlaytestSession.endless = false
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	IsolatedUserConfig.end()
	_finish("ENDLESS_VARIETY_SMOKE")

func _open(mode: PlaytestSession.Mode, endless: bool) -> Node:
	PlaytestSession.mode = mode
	PlaytestSession.endless = endless
	PlaytestSession.tutorial = false
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 240:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	arena.player.set("max_health", 100000.0)
	arena.player.set("health", 100000.0)
	return arena

func _close(arena: Node) -> void:
	arena.queue_free()
	current_scene = null
	await _frames(3)

func _kind(enemy: Node) -> String:
	return (enemy.get_script() as Script).resource_path.get_file().get_basename()

func _clear(arena: Node) -> void:
	for enemy: Node in arena.grunts.duplicate():
		arena.despawn_enemy(enemy)

## Waves 1..LAST_WAVE started by hand on a stopped arena: [{counts, positions, ids, new_nodes, built}].
func _play_table(variety: bool) -> Array:
	var arena := await _open(PlaytestSession.Mode.PLAY, true)
	arena.set_physics_process(false)
	_clear(arena)
	if not variety:
		arena._variety = null
	var motor := arena.player.get_node("Motor") as Node3D
	var pooled: int = arena._pool._all.size()
	var out: Array = []
	for wave in range(1, LAST_WAVE + 1):
		motor.global_position = Vector3(0.0, 0.1, 0.0)
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		arena._start_next_wave()
		var row := {"counts": [0, 0, 0, 0, 0, 0], "positions": [], "ids": [],
			"new_nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes}
		for enemy: Node3D in arena.grunts:
			row.counts[KINDS.find(_kind(enemy))] += 1
			row.positions.append(enemy.global_position)
			row.ids.append(enemy.get("stable_id"))
		row["built"] = arena._pool._all.size() - pooled
		out.append(row)
		_clear(arena)
	await _close(arena)
	return out

func _test_waves() -> void:
	var plain := await _play_table(false)
	var mixed := await _play_table(true)
	for wave in range(1, LAST_WAVE + 1):
		var was: Dictionary = plain[wave - 1]
		var now: Dictionary = mixed[wave - 1]
		_check(now.counts == _expected(wave), "wave %d is %s %s, got %s" % [wave, str(_expected(wave)), str(KINDS), str(now.counts)])
		_check(now.built == 0, "wave %d takes every body from the pool (%d built)" % [wave, now.built])
		if wave <= 6:
			_check(now.positions == was.positions and now.ids == was.ids,
				"wave %d keeps the spawn-ring draws, ids and body count of the old formula" % wave)
			_check(now.new_nodes <= was.new_nodes, "wave %d builds nothing for the newer kinds (%d vs %d nodes)" % [wave, now.new_nodes, was.new_nodes])
		if wave < 4:
			_check(now.counts == was.counts, "wave %d is unchanged" % wave)

## The Resource alone, over elite (3 slots) and plain (5) waves far past the table.
func _test_lineups() -> void:
	var variety := load("res://game/playtest/endless_variety.tres") as EndlessVariety
	_check(variety.cycle.size() % 3 == 0, "the act cycle keeps step with the elite waves")
	var lineups: Array = []
	for wave in range(7, 97):
		var elite := 1 if wave % 3 == 0 else 0
		var bodies := variety.bodies_for(wave, 3 if elite == 1 else 5)
		var newer := variety.kinds_for(wave, bodies)
		var lineup: Array = [elite, bodies - newer.size()]
		for kind: StringName in [&"lancer", &"burster", &"caster", &"assassin"]:
			lineup.append(newer.count(kind))
		lineups.append(lineup)
		var lancers: int = lineup[2]
		var bursters: int = lineup[3]
		var casters: int = lineup[4]
		var assassins: int = lineup[5]
		_check(elite + bodies <= 5 and lineup[1] >= 1 and lancers <= 2 and bursters <= 1 and casters <= 2 and assassins <= 2,
			"wave %d stays inside the caps %s" % [wave, str(lineup)])
		var act := (wave - 7) % 15 / 5
		var fits := false
		match act:
			0: fits = casters == 0 and assassins == 0 and lancers + bursters > 0
			1: fits = casters > 0 and bursters == 0 and assassins == 0 and lancers + lineup[1] > 0
			2: fits = assassins > 0 and lancers == 0
		_check(fits, "wave %d belongs to act %d %s" % [wave, act + 1, str(lineup)])
		if (wave - 7) % 5 == 0:
			_check(elite + bodies <= 3, "wave %d opens its act light (%d bodies)" % [wave, elite + bodies])
	for i in lineups.size():
		for j in range(i + 1, mini(i + 10, lineups.size())):
			_check(lineups[i] != lineups[j], "waves %d and %d share the line-up %s within ten waves" % [i + 7, j + 7, str(lineups[i])])

## Casters and lancers attack only from on screen. The arena wires the camera's test; a stub then stands in for it.
func _test_ranged_gate() -> void:
	var arena := await _open(PlaytestSession.Mode.PLAY, true)
	arena.set_physics_process(false)
	_clear(arena)
	var director: AshGruntDirector = arena.director
	_check(director.ranged_view == arena.camera_rig.is_in_logical_viewport, "Endless gates ranged attacks on the camera")
	director.set_wave(12)
	var motor := arena.player.get_node("Motor") as Node3D
	await _frames(30)
	var seen := [false]
	director.ranged_view = func(_at: Vector3) -> bool: return seen[0]
	for kind: StringName in [&"lancer", &"caster"]:
		motor.global_position = Vector3(0.0, motor.global_position.y, 0.0)
		var enemy: Node3D = arena.spawn_enemy(kind, Vector3(0.0, 0.0, -5.0))
		seen[0] = false
		await _frames(240)
		_check(int(enemy.get("attacks_started")) == 0 and not director.has_token(enemy),
			"a %s off screen neither attacks nor holds a turn" % kind)
		seen[0] = true
		var winding := false
		for i in 900:
			await physics_frame
			if String(enemy.call("get_state_label")).begins_with("windup"):
				winding = true
				break
		_check(winding, "a %s on screen winds up" % kind)
		seen[0] = false
		await _frames(2)
		_check(not String(enemy.call("get_state_label")).begins_with("windup") and not director.has_token(enemy),
			"a %s dashed off screen before its cue drops the attack and the turn" % kind)
		arena.despawn_enemy(enemy)
	await _close(arena)

## Waves of every act fought live for a while: never more than two attack turns, no ranged attack from off screen.
func _test_live_turns() -> void:
	var arena := await _open(PlaytestSession.Mode.PLAY, true)
	arena.set_physics_process(false)
	var director: AshGruntDirector = arena.director
	for wave: int in [11, 16, 19, 20]:
		_clear(arena)
		arena.wave = wave - 1
		arena._start_next_wave()
		var most := 0
		var shots := [0, 0] # ranged attacks started, of those from off screen
		var listeners: Array = []
		for enemy: Node3D in arena.grunts:
			if not (enemy is AshCaster or enemy is AshLancer):
				continue
			var listener := func(who: Node3D, _seconds: float) -> void:
				shots[0] += 1
				if not arena.camera_rig.is_in_logical_viewport(who.global_position + Vector3.UP):
					shots[1] += 1
			enemy.connect("attack_telegraphed", listener)
			listeners.append([enemy, listener])
		for i in 900:
			await physics_frame
			most = maxi(most, director.attacker_count() + director.live_bolt_count())
		_check(director.max_attackers == 2 and most <= 2, "wave %d takes at most two attack turns (%d)" % [wave, most])
		_check((shots[0] > 0 or listeners.is_empty()) and shots[1] == 0, "wave %d: ranged attacks start on screen (%d, %d off)" % [wave, shots[0], shots[1]])
		for pair: Array in listeners:
			(pair[0] as Node).disconnect("attack_telegraphed", pair[1])
	await _close(arena)

func _test_scored() -> void:
	var encounter := load(ENCOUNTER) as AshEncounterDef
	var total := 0
	var kinds: Dictionary = {}
	for wave in encounter.waves:
		for group in wave.groups:
			total += group.count
			kinds[group.kind] = true
	_check(total == 40, "scored challenge is still 40 enemies (%d, %s)" % [total, str(kinds.keys())])
	var arena := await _open(PlaytestSession.Mode.PLAY, false)
	_check(arena.runner != null and arena._variety == null, "scored challenge does not load the Endless line-ups")
	var pooled: int = arena._pool._all.size()
	var extra := 0
	for kind: StringName in encounter.scenes:
		extra += encounter.pool_size(kind)
	_check(pooled == arena.GRUNT_POOL + arena.ELITE_POOL + arena.CASTER_POOL + extra,
		"scored challenge pools its own pairs before the fight (%d)" % pooled)
	await _close(arena)

func _test_self_burst() -> void:
	var arena := await _open(PlaytestSession.Mode.PLAY, true)
	arena.set_physics_process(false)
	_clear(arena)
	var log_path: String = arena.logger.log_path
	var emitted: Array[int] = []
	arena.enemy_killed.connect(func(id: int) -> void: emitted.append(id))
	var first: AshBurster = arena.spawn_enemy(&"burster", Vector3(3, 0, 0))
	var other: Node = arena.spawn_enemy(&"grunt", Vector3(-3, 0, 0))
	var style: Dictionary = arena.style_meter.snapshot()
	arena._wave_timer = -1.0
	first._burn_up()
	_check(not arena.grunts.has(first) and arena.grunts == [other] and arena._wave_timer < 0.0,
		"a burst with a grunt still up leaves the roster and does not end the wave")
	_check(arena.kills == 0 and emitted.is_empty() and arena.stats.summary(0.0, "DEFEAT").get("kills", 0) == 0,
		"a self-burst is not a kill")
	_check(arena.souls.rules.souls.is_empty() and arena.style_meter.snapshot() == style and not first.has_meta(&"issen_kill"),
		"a self-burst drops no soul and scores no style")
	arena.despawn_enemy(other)
	var last: AshBurster = arena.spawn_enemy(&"burster", Vector3(3, 0, 0))
	last._burn_up()
	_check(arena.grunts.is_empty() and is_equal_approx(arena._wave_timer, arena.WAVE_DELAY) and arena.kills == 0,
		"a burst of the last body starts the next wave's delay")
	# The same pooled body, killed by the player, pays like anyone else.
	await _frames(90)
	var again: AshBurster = arena.spawn_enemy(&"burster", Vector3(3, 0, 0))
	_check(not again.has_meta(AshBurster.SELF_BURST), "the reused burster has forgotten its burst")
	var victim := again.stable_id
	again.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _frames(5)
	_check(arena.kills == 1 and emitted == [victim] and arena.souls.rules.souls.size() == 1
		and arena.style_meter.snapshot() != style, "a burster the player kills pays a kill, a soul and style")
	arena.spawn_enemy(&"lancer", Vector3(0, 0, 5))
	await _frames(2)
	arena.logger.flush_now(false)
	await _close(arena)
	var spawned: Dictionary = {}
	var bursts := 0
	var killed: Array[int] = []
	for line in FileAccess.get_file_as_string(log_path).split("\n", false):
		var row: Dictionary = JSON.parse_string(line)
		match String(row.get("event", "")):
			"grunt_spawn": spawned[row.kind] = true
			"grunt_self_burst": bursts += 1
			"grunt_killed": killed.append(int(row.id))
	_check(spawned.has("burster") and spawned.has("lancer"), "the log names both kinds (%s)" % str(spawned.keys()))
	_check(bursts == 2 and killed == [victim], "the log tells two self-bursts from the one player kill (%d, %s)" % [bursts, str(killed)])

## The character kit polls the bodies instead of hearing `died`. Nokori's "Ember Reprieve" (a kill just after a dodge
## refunds the charge) is the one kill passive, so it is attached here although the fighter is retired from the roster.
func _test_kill_passive() -> void:
	var arena := await _open(PlaytestSession.Mode.PLAY, true)
	arena.set_physics_process(false)
	_clear(arena)
	var player: Node = arena.player
	input_target = player
	var kit := NokoriKit.new()
	player.add_child(kit)
	var motor := player.get_node("Motor") as Node3D
	await _frames(30)
	var full: int = player.get_feedback_state().dodge_charges

	# A real burster, its fuse dodged.
	var burster: AshBurster = arena.spawn_enemy(&"burster", motor.global_position + Vector3(0, -motor.global_position.y, -3.0))
	var dodged := false
	for i in 600:
		await physics_frame
		var threat := burster.get_threat()
		if not dodged and bool(threat.threatening) and float(threat.seconds_to_strike) * 60.0 <= 14.001:
			_tap(KEY_F)
			dodged = true
		if burster.is_dead():
			break
	await _frames(4)
	_check(dodged and burster.has_meta(AshBurster.SELF_BURST) and player.health == player.max_health,
		"the burst is dodged (%s, %s)" % [str(dodged), burster.last_attack_result])
	_check(kit.refunds == 0 and player.get_feedback_state().dodge_charges == full,
		"a dodged self-burst pays no kill refund, only the evading dodge's own charge (refunds %d, charges %d of %d)" % [kit.refunds, player.get_feedback_state().dodge_charges, full])

	# Burst and reuse the body between two polls: the meta is gone, and so is any death to see.
	_clear(arena)
	await _frames(180)
	var reused: AshBurster = arena.spawn_enemy(&"burster", Vector3(0, 0, -8))
	await _frames(10)
	_tap(KEY_F)
	await _frames(4)
	var before := kit.refunds
	reused._burn_up()
	arena.despawn_enemy(reused)
	var again: AshBurster = arena.spawn_enemy(&"burster", Vector3(0, 0, -8))
	await _frames(4)
	_check(again == reused and not again.has_meta(AshBurster.SELF_BURST) and kit.refunds == before,
		"a body reused before the poll saw its burst refunds nothing")
	# Burst and park it without reuse: the poll still sees a dead body and must read the meta.
	_tap(KEY_F)
	await _frames(4)
	again._burn_up()
	arena.despawn_enemy(again)
	await _frames(4)
	_check(kit.refunds == before, "a burst body parked before the poll refunds nothing")

	# The player's own melee kill still pays the passive, the kill and the soul.
	_clear(arena)
	await _frames(180)
	var victim: AshBurster = arena.spawn_enemy(&"burster", motor.global_position + Vector3(0, -motor.global_position.y, -1.4))
	victim.practice_dummy = true  # it holds still and lights no fuse: the kill is the sword's
	victim.receiver.health = 1.0
	await _frames(10)
	var kills: int = arena.kills
	var souls: int = arena.souls.rules.souls.size()
	before = kit.refunds
	_tap(KEY_F)
	await _frames(30)  # past the dodge, so the attack is a plain light strike; still inside the 1 s refund window
	var to := victim.global_position - motor.global_position
	to.y = 0.0
	motor.global_position = victim.global_position - to.normalized() * 1.4 + Vector3.UP * motor.global_position.y
	motor.set("facing", to.normalized())
	_tap(KEY_J)
	for i in 30:
		await physics_frame
		if victim.is_dead():
			break
	await _frames(4)
	_check(victim.is_dead() and not victim.has_meta(AshBurster.SELF_BURST) and arena.kills == kills + 1
		and arena.souls.rules.souls.size() == souls + 1, "a melee hit kills the burster and pays a kill and a soul")
	_check(kit.refunds == before + 1, "a burster the player kills still refunds the dodge (%d -> %d)" % [before, kit.refunds])
	await _close(arena)

func _test_lab() -> void:
	var arena := await _open(PlaytestSession.Mode.LAB, false)
	var lancer: AshLancer
	var burster: AshBurster
	for enemy: Node in arena.grunts:
		if enemy is AshLancer:
			lancer = enemy
		elif enemy is AshBurster:
			burster = enemy
	_check(lancer != null and burster != null, "ENTER LAB has a lancer and a burster")
	if lancer == null or burster == null:
		await _close(arena)
		return
	await _frames(180)
	_check(lancer.attacks_started == 0 and burster.attacks_started == 0, "both wait while the player stays at the start")
	var motor := arena.player.get_node("Motor") as Node3D
	motor.global_position = Vector3(-5.0, motor.global_position.y, 1.0)
	for i in 600:
		await physics_frame
		if lancer.attacks_landed > 0:
			break
	_check(lancer.attacks_landed > 0, "the lancer thrusts and hits once approached")
	_check(burster.practice_dummy and burster.attacks_started == 0, "the burster across the room still waits")
	# The player walks off to the grunt's station: the woken lancer goes home instead of following.
	var lancer_id := lancer.stable_id
	motor.global_position = Vector3(-3.0, motor.global_position.y, -2.7)
	var home: AshLancer
	for i in 900:
		await physics_frame
		for enemy: Node in arena.grunts:
			if enemy is AshLancer and enemy.stable_id != lancer_id:
				home = enemy
		if home != null:
			break
	_check(home != null and home.practice_dummy, "a woken lancer goes home when the player practises elsewhere")
	if home != null:
		await _frames(240)
		_check(home.practice_dummy and home.attacks_started == 0, "and leaves that practice alone")
	var old_id := burster.stable_id
	motor.global_position = Vector3(5.0, motor.global_position.y, 1.0)
	var burst := false
	for i in 600:
		await physics_frame
		if burster.is_dead():
			burst = true
			break
	_check(burst and burster.has_meta(AshBurster.SELF_BURST) and arena.kills == 0, "the burster rushes, bursts, and is no kill")
	motor.global_position = Vector3(0.0, motor.global_position.y, 3.0)
	await _frames(200)
	var renewed: AshBurster
	for enemy: Node in arena.grunts:
		if enemy is AshBurster:
			renewed = enemy
	_check(renewed != null and renewed.stable_id != old_id and renewed.practice_dummy, "its station refills, waiting again")
	await _close(arena)
