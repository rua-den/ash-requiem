extends SceneTree

# Skill tree S3: Vigil nodes reach the player's CharacterDef / WeaponDef / Chain Issen window through SkillRuntime,
# flag OFF and Training leave every resource untouched, and recycled enemies lose their soul-director flags.
#   godot --headless --path . --script res://tests/playtest/skill_tree_vigil_smoke.gd

var _fails := 0
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_fails += 1
		print("SKILL_TREE_VIGIL_SMOKE FAIL ", label)

func _profile(id: StringName, fork: StringName = &"") -> SkillProfile:
	var profile := SkillProfile.new()
	profile.unlocked[String(id)] = String(fork)
	return profile

## The shipped tree with Vigil marked as an enabled Style (SkillRuntime.ENABLED_STYLES still lists Pyre only).
func _vigil_live_tree() -> SkillTree:
	var copy := SkillTree.shared().duplicate(true) as SkillTree
	for node in copy.nodes_of_style(SkillNode.Style.VIGIL):
		node.style = SkillNode.Style.PYRE
	return copy

func _run() -> void:
	IsolatedUserConfig.begin("skill_tree_vigil_smoke")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var real_tree := SkillTree.shared()
	var warden := load("res://game/characters/data/warden.tres") as CharacterDef
	var katana := WeaponRegistry.get_def(&"katana")
	var whip := WeaponRegistry.get_def(&"chain_whip")
	var chain := load("res://game/player/chain_issen_tuning.tres") as AshChainIssenTuning
	var soul := load("res://game/souls/soul_tuning.tres") as AshSoulTuning

	# --- flag off and Training: the very same resources come back
	var everything := _profile(&"vigil_steady_guard")
	SkillRuntime.profile = everything
	_check(not SkillTreeFlags.enabled, "flag off by default")
	_check(SkillRuntime.character_def(warden) == warden, "flag off: character untouched")
	_check(SkillRuntime.weapon_def(katana) == katana, "flag off: weapon untouched")
	_check(SkillRuntime.chain_issen_tuning(chain) == chain, "flag off: chain issen untouched")
	_check(SkillRuntime.soul_tuning(soul) == soul, "flag off: soul tuning untouched")
	var style_base := StyleConfig.new()
	_check(SkillRuntime.style_config(style_base) == style_base, "flag off: style config untouched")
	var director_off := AshSoulDirector.new()
	_check(director_off.rules.tuning == soul, "flag off: soul director keeps the shared tuning")
	director_off.free()

	SkillTreeFlags.enabled = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(SkillRuntime.character_def(warden) == warden and SkillRuntime.weapon_def(katana) == katana, "Training ignores the tree")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY

	# --- Vigil is not enabled by ENABLED_STYLES yet: a hand-edited profile cannot switch it on
	if not SkillRuntime.ENABLED_STYLES.has(SkillNode.Style.VIGIL):
		var gated := SkillRuntime.character_def(warden)
		SkillRuntime.profile = _profile(&"vigil_ember_skin", &"a")
		_check(SkillRuntime.character_def(warden).post_hit_invuln_ticks == warden.post_hit_invuln_ticks, "Vigil stays inert until it is in ENABLED_STYLES")
		_check(gated != null, "gated runtime still returns a character")

	# --- every Vigil node changes exactly the right value (Vigil treated as enabled)
	SkillTree._shared = _vigil_live_tree()
	var rows: Array = [
		[&"vigil_steady_guard", &"", "weapon", katana, "guard_walk_factor", katana.guard_walk_factor + 0.05],
		[&"vigil_thin_margin", &"a", "weapon", katana, "perfect_guard_ticks", katana.perfect_guard_ticks + 1],
		[&"vigil_thin_margin", &"b", "character", warden, "dodge_invuln_ticks", warden.dodge_invuln_ticks + 1],
		[&"vigil_ember_skin", &"a", "character", warden, "post_hit_invuln_ticks", warden.post_hit_invuln_ticks + 2],
		[&"vigil_ember_skin", &"b", "character", warden, "max_health", warden.max_health + 4.0],
		[&"vigil_reach_of_resolve", &"a", "weapon", katana, "issen_range_m", katana.issen_range_m + 0.3],
		[&"vigil_reach_of_resolve", &"b", "character", warden, "dodge_distance_m", warden.dodge_distance_m + 0.3],
		[&"vigil_chip_ward", &"a", "weapon", whip, "guard_chip", whip.guard_chip - 0.05],
		[&"vigil_chip_ward", &"b", "weapon", katana, "guard_walk_factor", katana.guard_walk_factor + 0.05],
		[&"vigil_longer_breath", &"a", "weapon", katana, "issen_slowmo_seconds", katana.issen_slowmo_seconds + 0.1],
		[&"vigil_longer_breath", &"b", "weapon", katana, "issen_slowmo_lead_ticks", katana.issen_slowmo_lead_ticks + 3],
		[&"vigil_deflect_echo", &"", "chain", chain, "window_ticks", chain.window_ticks + 1],
		[&"vigil_last_stand", &"", "character", warden, "last_stand_heal", warden.last_stand_heal + 5.0],
		[&"vigil_unbroken_vow", &"", "weapon", katana, "elite_true_issen_posture", katana.elite_true_issen_posture + 1.0],
		[&"vigil_unbroken_vow", &"", "character", warden, "damage_mult", warden.damage_mult + 0.02],
	]
	for row: Array in rows:
		SkillRuntime.profile = _profile(row[0], row[1])
		var base: Resource = row[3]
		var out: Resource
		match row[2]:
			"character":
				out = SkillRuntime.character_def(base as CharacterDef)
			"weapon":
				out = SkillRuntime.weapon_def(base as WeaponDef)
			_:
				out = SkillRuntime.chain_issen_tuning(base as AshChainIssenTuning)
		var label := "%s %s sets %s" % [row[0], row[1], row[4]]
		_check(out != base and is_equal_approx(float(out.get(row[4])), float(row[5])), label)
		_check(is_equal_approx(float(base.get(row[4])), float(row[5])) == false, label + ": shared resource not mutated")
	# the weapon-flavoured or untargeted resources stay equal where the node does not reach them
	SkillRuntime.profile = _profile(&"vigil_ember_skin", &"a")
	_check(SkillRuntime.weapon_def(katana).perfect_guard_ticks == katana.perfect_guard_ticks, "a character node leaves weapons alone")

	# --- player read sites
	SkillRuntime.profile = SkillProfile.new()
	for id: String in ["vigil_ember_skin", "vigil_last_stand", "vigil_thin_margin", "vigil_deflect_echo"]:
		SkillRuntime.profile.unlocked[id] = "a"
	var scene := load("res://game/player/player_combat.tscn") as PackedScene
	var player := scene.instantiate()
	root.add_child(player)
	await physics_frame
	var hero := warden.duplicate() as CharacterDef
	player.apply_character_stats(hero)
	_check(player.post_hit_invuln_ticks == hero.post_hit_invuln_ticks + 2, "flag on: player post-hit invulnerability +2")
	_check(is_equal_approx(player.last_stand_heal, 5.0), "flag on: player Last Stand heal 5")
	_check(hero.post_hit_invuln_ticks == warden.post_hit_invuln_ticks and hero.last_stand_heal == 0.0, "applied CharacterDef not mutated")
	var loadout := WeaponLoadout.new()
	loadout.slots = [katana, WeaponRegistry.get_def(&"gauntlets")]
	player.set_loadout(loadout)
	_check(player.active_weapon().perfect_guard_ticks == katana.perfect_guard_ticks + 1, "flag on: active weapon perfect guard +1 tick")
	_check(katana.perfect_guard_ticks == 12 and loadout.slots[0] == katana, "loadout weapon not mutated")
	var before_chain: int = player._chain_until_tick
	player.physics_tick = 100
	player._chain_advance(null)
	_check(player._chain_until_tick == 100 + chain.window_ticks + 1 and before_chain < 100, "flag on: Chain Issen window +1 tick")

	SkillTreeFlags.enabled = false
	player.apply_character_stats(hero)
	player.set_loadout(loadout)
	player._chain_reset()
	player._chain_advance(null)
	_check(player.post_hit_invuln_ticks == hero.post_hit_invuln_ticks and player.last_stand_heal == 0.0, "flag off: player keeps authored character values")
	_check(player.active_weapon() == katana and player.active_weapon().perfect_guard_ticks == 12, "flag off: player uses the authored weapon")
	_check(player._chain_until_tick == 100 + chain.window_ticks, "flag off: Chain Issen window unchanged")
	player.queue_free()
	await process_frame

	# --- S2 wiring: soul director honours Pyre when on
	SkillTree._shared = real_tree
	SkillTreeFlags.enabled = true
	SkillRuntime.profile = _profile(&"pyre_quicker_rite", &"b")
	var director_on := AshSoulDirector.new()
	_check(director_on.rules.tuning != soul and is_equal_approx(director_on.rules.tuning.soul_flight_speed, soul.soul_flight_speed + 2.0), "flag on: soul director applies Quicker Rite B")
	director_on.free()
	SkillTreeFlags.enabled = false

	# --- recycled enemies lose the soul-director flags
	var director := AshSoulDirector.new()
	root.add_child(director)
	var enemy := Node3D.new()
	root.add_child(enemy)
	enemy.set_meta(&"chain_pulled", true)
	enemy.set_meta(&"issen_kill", true)
	director.on_enemy_died(enemy)
	_check(bool(director.rules.souls[0]["issen_kill"]) and int(director.rules.souls[0]["expire_tick"]) == director.rules.tuning.lifetime_ticks + director.rules.tuning.chain_pull_soul_lifetime_ticks, "flagged death keeps its bonuses")
	_check(not enemy.has_meta(&"chain_pulled") and not enemy.has_meta(&"issen_kill"), "on_enemy_died consumes both flags")
	director.on_enemy_died(enemy)
	_check(not bool(director.rules.souls[1]["issen_kill"]) and int(director.rules.souls[1]["expire_tick"]) == director.rules.tuning.lifetime_ticks, "recycled enemy killed normally has no Issen or chain bonus")
	director.queue_free()
	enemy.queue_free()

	var pool_host := Node.new()
	root.add_child(pool_host)
	var pool := AshEnemyPool.new(pool_host)
	var grunt_scene := load("res://game/enemy/grunt.tscn") as PackedScene
	var grunt := pool.acquire(grunt_scene)
	grunt.set_meta(&"chain_pulled", true)
	grunt.set_meta(&"issen_kill", true)
	pool._park(grunt_scene, grunt)
	var again := pool.acquire(grunt_scene)
	_check(again == grunt and not again.has_meta(&"chain_pulled") and not again.has_meta(&"issen_kill"), "pool acquire clears chain_pulled and issen_kill")
	pool_host.queue_free()
	await process_frame

	SkillTree._shared = real_tree
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	IsolatedUserConfig.end()
	print("SKILL_TREE_VIGIL_SMOKE %s checks=%d fails=%d" % ["FAILED" if _fails > 0 else "OK", _checks, _fails])
	quit(1 if _fails > 0 else 0)
