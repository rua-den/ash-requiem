extends SmokeBase
## Hit feedback and enemy depth: chain enders read as finishers (flash, spark, rumble, shake), two attack turns never
## land their blows together, a grunt held in flinch braces and gets its attack out, weapon matchups scale damage and
## say so, and the scored challenge fields its pairs.

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const LANCER := preload("res://game/enemy/lancer/lancer.tscn")
const ASSASSIN := preload("res://game/enemy/assassin/assassin.tscn")
const ENCOUNTER := preload("res://game/playtest/encounter/combat_lab.tres")

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	var weapon: WeaponDef
	## [physics frame, attacker id] of every blow that reached the player.
	var blows: Array = []
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(payload: Dictionary) -> String:
		blows.append([Engine.get_physics_frames(), int(payload.get("attacker_id", 0))])
		return "miss"
	func is_dead() -> bool:
		return false
	func active_weapon() -> WeaponDef:
		return weapon

var _world: Node3D
var _player: FakePlayer
var _director: AshGruntDirector


func _run() -> void:
	IsolatedUserConfig.begin("enemy_depth")
	_test_finishers()
	await _test_finisher_on_enemy()
	await _test_spacing([GRUNT, GRUNT], "two grunts")
	await _test_spacing([ELITE, GRUNT], "elite and grunt")
	await _test_spacing([LANCER, ASSASSIN], "lancer and assassin")
	_test_director_waves()
	await _test_brace()
	await _test_resistances()
	_test_pairs()
	IsolatedUserConfig.end()
	_finish("ENEMY_DEPTH_SMOKE")


func _open(wave: int) -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_player = FakePlayer.new()
	_world.add_child(_player)
	_director = AshGruntDirector.new()
	_world.add_child(_director)
	_director.set_wave(wave)


func _close() -> void:
	_world.queue_free()
	await _frames(2)


func _make(scene: PackedScene, at: Vector3, id: int) -> Node3D:
	var enemy: Node3D = scene.instantiate()
	_world.add_child(enemy)
	enemy.global_position = at
	enemy.call("setup", _player, _director, id, 12.0)
	return enemy


func _hit(enemy: Node3D, style: String, damage: float) -> void:
	(enemy.get_node("HitReceiver") as HitReceiver).apply_damage({"damage": damage, "style_event": style})
	await _frames(2)


func _test_finishers() -> void:
	for style: String in ["light_finish_hit", "heavy_finish_hit", "twin_blades_light_finish_hit", "gauntlets_light_finish_hit",
			"chain_whip_light_finish_hit", "air_finisher_hit"]:
		_check(AshHitTier.is_finisher(style) and AshRumblePresenter.hit_kind({"style_event": style}) == &"hit_finisher"
			and AshEnemyBodyPresenter.emphasizes_hit(style, false), "%s reads as a finisher" % style)
	for style: String in ["light_opener_hit", "heavy_neutral_hit", "launcher_hit", "gauntlets_light_1_hit"]:
		_check(not AshHitTier.is_finisher(style), "%s is not a finisher" % style)
	var heavy: Dictionary = AshRumblePresenter.PROFILES[&"hit_heavy"]
	var finisher: Dictionary = AshRumblePresenter.PROFILES[&"hit_finisher"]
	var issen: Dictionary = AshRumblePresenter.PROFILES[&"issen"]
	for key: String in ["weak", "strong", "seconds", "shake"]:
		_check(float(finisher[key]) > float(heavy[key]), "finisher %s is above heavy" % key)
	_check(float(finisher["strong"]) < float(issen["strong"]) and float(finisher["shake"]) < float(issen["shake"]),
		"Issen stays the strongest")


func _test_finisher_on_enemy() -> void:
	_open(1)
	var grunt := _make(GRUNT, Vector3(4, 0, 0), 1) as AshGrunt
	grunt.set_physics_process(false)
	await _hit(grunt, "light_opener_hit", 1.0)
	grunt._physics_process(1.0 / 60.0)
	_check(not grunt._look._impact_flash, "an opener flashes as a routine hit")
	await _hit(grunt, "light_finish_hit", 1.0)
	grunt._physics_process(1.0 / 60.0)
	_check(grunt._look._impact_flash and grunt._look.flash > 0.0, "a light chain ender gets the impact flash")
	var sparks := _world.get_children().filter(func(n: Node) -> bool: return n is AshHitSpark)
	_check(sparks.any(func(s: AshHitSpark) -> bool: return s.amount == maxi(roundi(AshHitTier.FINISHER_SPARKS * GameSettings.effects_scale()), 4)),
		"and the bigger spark")
	await _close()


## Two turns out: blows of different attackers stay at least the impact gap apart, and both keep attacking.
func _test_spacing(scenes: Array, label: String) -> void:
	_open(2)
	_check(_director.max_attackers == 2, "%s: wave 2 has two turns" % label)
	var spots := [Vector3(3.5, 0, 0.3), Vector3(-3.5, 0, -0.3)]
	for i in 2:
		_make(scenes[i], spots[i], 201 + i)
	var most := 0
	for i in 60 * 40:
		await physics_frame
		most = maxi(most, _director.attacker_count())
	var closest := 1000000
	var ids := {}
	for i in _player.blows.size():
		ids[_player.blows[i][1]] = true
		if i > 0 and _player.blows[i][1] != _player.blows[i - 1][1]:
			closest = mini(closest, _player.blows[i][0] - _player.blows[i - 1][0])
	var gap_frames := floori(_director.tuning.min_impact_gap_seconds * 60.0) - 2
	_check(most == 2, "%s: both held a turn at once (%d)" % [label, most])
	_check(ids.size() == 2, "%s: both reached the player (%d blows, %d attackers)" % [label, _player.blows.size(), ids.size()])
	_check(closest >= gap_frames, "%s: blows of the two stay apart (closest %d frames, gap %d)" % [label, closest, gap_frames])
	await _close()


func _test_director_waves() -> void:
	var director := AshGruntDirector.new()
	for row: Array in [[1, 1], [2, 2], [3, 2], [9, 2]]:
		director.set_wave(row[0])
		_check(director.max_attackers == row[1], "wave %d gives %d turns" % row)
	director.free()


## A lone grunt under a steady light chain: without the brace it never swings; with it, it answers.
func _test_brace() -> void:
	for braced: bool in [false, true]:
		_open(1)
		var grunt := _make(GRUNT, Vector3(1.3, 0, 0), 1) as AshGrunt
		grunt.tuning = grunt.tuning.duplicate()
		if not braced:
			grunt.tuning.brace_after_hits = 0
		grunt.receiver.max_health = 100000.0
		grunt.receiver.reset_health()
		for i in 60 * 8:
			if i % 18 == 0:
				_player.motor.global_position = grunt.global_position - Vector3(1.3, 0, 0)
				grunt.receiver.apply_damage({"damage": 1.0, "style_event": "light_follow_hit"})
			await physics_frame
		if braced:
			_check(_player.blows.size() >= 1, "a braced grunt gets its attack out (%d blows)" % _player.blows.size())
			_check(_player.blows.size() <= 4, "and stays open most of the time (%d blows in 8 s)" % _player.blows.size())
			grunt._brace_left = 1.0
			await _hit(grunt, "heavy_neutral_hit", 1.0)
			_check(grunt.state == AshGrunt.State.HITSTUN and grunt._brace_left == 0.0, "a heavy breaks the brace")
			grunt.practice_dummy = true
			for i in 6:
				await _hit(grunt, "light_follow_hit", 1.0)
			_check(grunt._brace_left == 0.0, "a practice dummy never braces")
		else:
			_check(_player.blows.is_empty(), "without it the chain holds the grunt (%d blows)" % _player.blows.size())
		await _close()


func _test_resistances() -> void:
	var table := load(AshResistances.DATA_PATH) as AshResistances
	var weak_to := {}
	for kind: StringName in table.table:
		for weapon: StringName in table.table[kind]:
			var mult := table.multiplier(kind, weapon)
			_check(mult == 1.25 or mult == 0.75, "%s against %s is mild (%.2f)" % [kind, weapon, mult])
			_check(WeaponRegistry.is_available(weapon) and weapon != WeaponRegistry.DEFAULT_ID,
				"%s is a real weapon and the story blade stays neutral" % weapon)
			if mult > 1.0:
				weak_to[weapon] = true
	_check(weak_to.size() == WeaponRegistry.ALL.size() - 1, "every other weapon is some enemy's weakness (%s)" % str(weak_to.keys()))
	_check(table.multiplier(&"grunt", &"bow") == 1.0 and table.multiplier(&"puppet_lancer", &"chain_whip") == 1.0,
		"grunts and campaign subclasses are neutral")
	_open(1)
	var lancer := _make(LANCER, Vector3(6, 0, 0), 1) as AshLancer
	lancer.set_physics_process(false)
	_player.weapon = WeaponRegistry.get_def(&"gauntlets")
	_check(AshResistances.weapon_of("launcher_hit", _player) == &"gauntlets" and AshResistances.weapon_of("bow_light_hit", _player) == &"bow",
		"shared moves count as the weapon in hand, a named hit as its own weapon")
	var rows := [["gauntlets_light_1_hit", 12.5], ["chain_whip_light_1_hit", 7.5], ["issen_true", 10.0], ["burn_tick", 10.0],
		["launcher_hit", 12.5]]
	for row: Array in rows:
		lancer.receiver.reset_health()
		lancer.receiver.apply_damage({"damage": 10.0, "style_event": row[0]})
		lancer._physics_process(1.0 / 60.0)
		_check(is_equal_approx(lancer.receiver.max_health - lancer.receiver.health, row[1]),
			"%s takes %.1f from a lancer (%.1f)" % [row[0], row[1], lancer.receiver.max_health - lancer.receiver.health])
	var words := _world.get_children().filter(func(n: Node) -> bool: return n is AshDamageNumber)\
		.map(func(n: AshDamageNumber) -> String: return n.text)
	_check(words.has("13 WEAK") and words.has("8 RESIST"), "the number says so (%s)" % str(words))
	lancer.reset_for_reuse()
	lancer.receiver.health = 10.0
	lancer.receiver.apply_damage({"damage": 12.0, "style_event": "chain_whip_light_1_hit"})
	lancer._physics_process(1.0 / 60.0)
	_check(not lancer.is_dead() and is_equal_approx(lancer.receiver.health, 1.0), "a resisted blow that would have killed leaves it standing")
	lancer.receiver.health = 12.0
	lancer.receiver.apply_damage({"damage": 10.0, "style_event": "gauntlets_light_1_hit"})
	lancer._physics_process(1.0 / 60.0)
	_check(lancer.is_dead(), "a weakness finishes what the raw blow would not")
	# The log and Results count the health really lost, not the event's figure from before the matchup.
	lancer.reset_for_reuse()
	var logger := PlaytestLogger.new()
	logger.bind_hit_source(lancer)
	for row: Array in [["chain_whip_light_1_hit", 7.5], ["gauntlets_light_1_hit", 20.0]]:
		lancer.receiver.apply_damage({"damage": 10.0, "style_event": row[0]})
		lancer._physics_process(1.0 / 60.0)
		_check(is_equal_approx(float(logger._stats["damage_dealt"]), row[1]),
			"%s leaves %.1f damage logged (%.1f)" % [row[0], row[1], float(logger._stats["damage_dealt"])])
	logger.free()
	await _close()


func _test_pairs() -> void:
	var kinds := {}
	var total := 0
	for wave: AshWaveDef in ENCOUNTER.waves:
		for group: AshSpawnGroup in wave.groups:
			total += group.count
			kinds[group.kind] = int(kinds.get(group.kind, 0)) + group.count
	_check(total == 40, "still forty enemies (%d)" % total)
	for kind: StringName in [&"lancer", &"assassin", &"chainbearer", &"burster"]:
		_check(kinds.has(kind) and ENCOUNTER.scenes.has(kind) and ENCOUNTER.pool_size(kind) >= 1, "the challenge fields a %s" % kind)
	_check(not ENCOUNTER.waves[0].groups.any(func(g: AshSpawnGroup) -> bool: return ENCOUNTER.scenes.has(g.kind)),
		"wave 1 stays the lesson")
