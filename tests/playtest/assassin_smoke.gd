extends SmokeBase
## Assassin behaviour, driven tick by tick: flank, telegraph, locked lunge, retreat, punish window, token release,
## Perfect Guard / Issen, death and pooled reuse, walkable ground (synthetic and real Veyr terrain), determinism.
## The last case fights the real player in the Combat Lab arena.

const SCENE := preload("res://game/enemy/assassin/assassin.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const Tuning := preload("res://game/enemy/assassin/assassin_tuning.tres")
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const DT := 1.0 / 60.0
const HIT := {"damage": 5.0, "style_event": "light_1"}

class ProbeMotor extends Node3D:
	var facing := Vector3.FORWARD

class ProbePlayer extends Node3D:
	var motor := ProbeMotor.new()
	var attacks: Array[Dictionary] = []
	var outcome := "hit"
	var dead := false

	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)

	func is_dead() -> bool:
		return dead

	func receive_enemy_attack(attack: Dictionary) -> String:
		attacks.append(attack)
		return outcome

var _world: Node3D
var _hero: ProbePlayer
var _director: AshGruntDirector

func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_hero = ProbePlayer.new()
	_world.add_child(_hero)
	_director = AshGruntDirector.new()
	_director.set_physics_process(false)
	_world.add_child(_director)
	await _frames(2)
	_test_flank_and_telegraph()
	_test_cue_look()
	_test_lunge()
	_test_retreat_and_punish()
	_test_token_exits()
	_test_guard_and_issen()
	_test_death_and_pool()
	_test_determinism()
	_test_lab_bounds()
	_test_on_screen_rule()
	await _test_ledge_and_wall()
	await _test_veyr_terrain()
	_world.queue_free()
	await process_frame
	await _test_real_player()
	_finish("ASSASSIN_SMOKE")

# ---- helpers ----------------------------------------------------------------

func _make(at: Vector3, id: int = 2) -> AshAssassin:
	var enemy: AshAssassin = SCENE.instantiate()
	_world.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.setup(_hero, _director, id, 11.0)
	enemy.global_position = at
	return enemy

func _fresh(at := Vector3(0, 0, -5), player_at := Vector3.ZERO) -> AshAssassin:
	_director.reset()
	_hero.motor.position = player_at
	_hero.motor.facing = Vector3.FORWARD
	_hero.attacks.clear()
	_hero.outcome = "hit"
	_hero.dead = false
	return _make(at)

func _tick(enemy: AshGrunt, count: int = 1) -> void:
	for i in count:
		_director._physics_process(DT)
		enemy._physics_process(DT)

func _until(enemy: AshGrunt, state: int, limit: int = 600) -> bool:
	for i in limit:
		if enemy.state == state:
			return true
		_tick(enemy)
	return enemy.state == state

## Ticks until the heading is locked inside the windup.
func _until_locked(enemy: AshAssassin) -> bool:
	if not _until(enemy, AshGrunt.State.WINDUP):
		return false
	for i in 60:
		if enemy._locked:
			return true
		_tick(enemy)
	return false

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---- behaviour --------------------------------------------------------------

func _test_flank_and_telegraph() -> void:
	var enemy := _fresh()
	var grunt: AshGrunt = GRUNT.instantiate()
	_world.add_child(grunt)
	grunt.set_physics_process(false)
	_check(enemy.receiver.health == 40.0 and enemy.receiver.health < grunt.receiver.health, "assassin is more fragile than the grunt")
	grunt.free()
	var telegraphed: Array[float] = []
	enemy.attack_telegraphed.connect(func(_e: Node, secs: float) -> void: telegraphed.append(secs))
	_check(_until(enemy, AshGrunt.State.WINDUP), "assassin commits to an attack")
	var bearing := Vector3(enemy.global_position.x, 0, enemy.global_position.z).normalized()
	var off_front := rad_to_deg(Vector3.FORWARD.angle_to(bearing))
	_check(off_front >= 60.0, "it strikes from the flank, not head on (%.0f deg)" % off_front)
	_check(_director.has_token(enemy) and telegraphed == [Tuning.windup_seconds], "one token and one telegraph per attack")
	_check(enemy.telegraph.visible, "telegraph shows for the windup")
	var ticks := 0
	var cue_ticks := 0
	while enemy.state == AshGrunt.State.WINDUP and ticks < 120:
		var threat := enemy.get_threat()
		_check(threat["threatening"] and not threat["unblockable"], "windup reports a guardable threat")
		cue_ticks += 1 if threat["in_cue"] else 0
		_tick(enemy)
		ticks += 1
	_check(absi(ticks - roundi(Tuning.windup_seconds / DT)) <= 1, "windup lasts %.2fs (%d ticks)" % [Tuning.windup_seconds, ticks])
	var info := enemy.presentation_info()
	_check(info["phase"] == "active" and info["attack"] == "strike_2", "animator sees an active slash")
	while _hero.attacks.is_empty() and ticks < 200:
		cue_ticks += 1 if enemy.get_threat()["in_cue"] else 0
		_tick(enemy)
		ticks += 1
	_check(absi(cue_ticks - roundi(Tuning.cue_seconds / DT)) <= 2, "cue spans the last %.2fs before the blow (%d ticks)" % [Tuning.cue_seconds, cue_ticks])
	enemy.free()

## The lit look keeps its old moments (windup cue, then the whole strike state) without whitening the body.
func _test_cue_look() -> void:
	var enemy := _fresh()
	var entry: Dictionary = enemy.model.body_materials[0]
	var material := entry["mat"] as ShaderMaterial
	var base: Color = entry["base"]
	var lit_ticks := 0
	var active_ticks := 0
	var wrong := 0
	var tint := 0.0
	var energy := 0.0
	for i in 600:
		_tick(enemy)
		var expected: bool = enemy.state == AshGrunt.State.ACTIVE \
			or (enemy.state == AshGrunt.State.WINDUP and bool(enemy.get_threat()["in_cue"]))
		var lit := is_equal_approx(float(material.get_shader_parameter(&"rim_strength")), Tuning.cue_rim_strength)
		wrong += 0 if lit == expected else 1
		if lit:
			var albedo: Color = material.get_shader_parameter(&"albedo")
			tint = maxf(tint, maxf(albedo.r - base.r, maxf(albedo.g - base.g, albedo.b - base.b)))
			energy = maxf(energy, float(material.get_shader_parameter(&"hit_energy")))
			lit_ticks += 1
			active_ticks += 1 if enemy.state == AshGrunt.State.ACTIVE else 0
		if enemy.state == AshGrunt.State.RECOVERY:
			break
	_check(wrong == 0 and active_ticks > 0 and lit_ticks > active_ticks, "cue lights on the same ticks (%d, %d of them striking, %d wrong)" % [lit_ticks, active_ticks, wrong])
	_check(tint <= 0.08 and energy <= 0.15 and energy > 0.0, "lit body stays dark (albedo +%.3f, glow %.2f)" % [tint, energy])
	_check(is_equal_approx(float(material.get_shader_parameter(&"rim_strength")), enemy.model.rim_strength), "recovery restores the rim")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.ACTIVE)
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	material = enemy.model.body_materials[0]["mat"]
	_check((material.get_shader_parameter(&"hit_glow") as Color) == Color.WHITE
		and is_equal_approx(float(material.get_shader_parameter(&"rim_strength")), enemy.model.rim_strength), "a hit mid-lunge shows the usual hit flash")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.ACTIVE)
	enemy.reset_for_reuse()
	material = enemy.model.body_materials[0]["mat"]
	_check(is_equal_approx(float(material.get_shader_parameter(&"rim_strength")), enemy.model.rim_strength), "pooled reuse starts with the resting rim")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.ACTIVE)
	material = enemy.model.body_materials[0]["mat"]
	enemy.receiver.apply_damage({"damage": 9999.0})
	_tick(enemy)
	_check(enemy.is_dead() and is_equal_approx(float(material.get_shader_parameter(&"rim_strength")), enemy.model.rim_strength), "killed while the cue is lit: the gold rim goes at once")
	enemy.free()

func _test_lunge() -> void:
	# Standing still: one blow, and the lunge carries on past the player.
	var enemy := _fresh()
	_check(_until(enemy, AshGrunt.State.ACTIVE), "lunge starts")
	var start := enemy.global_position
	var heading := enemy._lunge_dir
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1 and _hero.attacks[0]["damage"] == Tuning.attack_damage, "standing still is hit exactly once (%d)" % _hero.attacks.size())
	_check(heading.dot(_hero.motor.position - start) > 0.0 and heading.dot(enemy.global_position - _hero.motor.position) > 0.3, "it lunges through, ending behind the player")
	_check(_flat(start, enemy.global_position) <= Tuning.lunge_distance + 0.01, "lunge never exceeds its distance")
	enemy.free()
	# Sidestep after the lock: heading stays, blade misses.
	enemy = _fresh()
	_check(_until_locked(enemy), "heading locks during the windup")
	var locked := -enemy.global_transform.basis.z
	var left := (enemy._windup_len - enemy._timer)
	_check(left >= Tuning.cue_seconds and left <= Tuning.lock_seconds + DT, "lock comes before the cue (%.2fs left)" % left)
	_hero.motor.position += locked.cross(Vector3.UP) * 1.4
	while enemy.state == AshGrunt.State.WINDUP:
		_tick(enemy)
	_check(locked.is_equal_approx(enemy._lunge_dir) and locked.is_equal_approx(-enemy.global_transform.basis.z), "no tracking after the lock")
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.is_empty() and enemy.last_attack_result == "miss", "a sidestep avoids the lunge")
	enemy.free()

func _test_retreat_and_punish() -> void:
	var enemy := _fresh()
	_check(_until(enemy, AshGrunt.State.RECOVERY), "lunge ends in recovery")
	_check(not enemy.get_threat()["threatening"], "recovery is no threat")
	var at := enemy.global_position
	var ticks := 0
	while enemy.state == AshGrunt.State.RECOVERY and ticks < 200:
		_tick(enemy)
		ticks += 1
	_check(absi(ticks - roundi(Tuning.recovery_seconds / DT)) <= 1, "recovery is a %.2fs punish window (%d ticks)" % [Tuning.recovery_seconds, ticks])
	_check(_flat(at, enemy.global_position) < 0.01, "it holds still while open")
	_check(_director.attacker_count() == 0 and enemy.get_state_label() == "retreat", "recovery ends by releasing the token and retreating")
	var near := _flat(enemy.global_position, _hero.motor.position)
	for i in 120:
		_tick(enemy)
		if not enemy.is_retreating():
			break
	var far := _flat(enemy.global_position, _hero.motor.position)
	_check(far >= Tuning.retreat_distance - 0.2 and far > near + 1.0, "it retreats to distance (%.1f -> %.1f)" % [near, far])
	enemy.free()
	# A hit in the window lands and interrupts.
	enemy = _fresh()
	_until(enemy, AshGrunt.State.RECOVERY)
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	_check(enemy.receiver.health == 35.0 and enemy.state == AshGrunt.State.HITSTUN and _director.attacker_count() == 0, "punishing recovery staggers it")
	enemy.free()

func _test_token_exits() -> void:
	var exits: Dictionary = {
		"hit": func(e: AshAssassin) -> void:
			e.receiver.apply_damage(HIT)
			_tick(e),
		"stagger": func(e: AshAssassin) -> void: e.stagger(1.0),
		"launch": func(e: AshAssassin) -> void:
			e.receiver.apply_damage({"damage": 1.0, "style_event": "launcher", "launch_velocity_mps": Vector3(0, 9, 0)})
			_tick(e)
			_check(e.is_airborne(), "launcher sends it airborne"),
		"grapple": func(e: AshAssassin) -> void: e.grapple_response(_hero, {}),
		"death": func(e: AshAssassin) -> void:
			e.receiver.apply_damage({"damage": 999.0, "style_event": "heavy"})
			_tick(e),
		"park": func(e: AshAssassin) -> void: e.park(),
		"player down": func(e: AshAssassin) -> void:
			_hero.dead = true
			_tick(e),
	}
	for phase: int in [AshGrunt.State.CLOSE, AshGrunt.State.WINDUP, AshGrunt.State.ACTIVE, AshGrunt.State.RECOVERY]:
		for exit_name: String in exits:
			# Committed states ignore the player's death, like the grunt: the blow plays out, then it lets go.
			var enemy := _fresh()
			if phase == AshGrunt.State.CLOSE:
				_until(enemy, AshGrunt.State.CLOSE)
			else:
				_until(enemy, phase)
			var label := "%s during %s" % [exit_name, AshGrunt.State.keys()[phase]]
			_check(enemy.state == phase and _director.has_token(enemy), "holds a token: " + label)
			(exits[exit_name] as Callable).call(enemy)
			if exit_name == "player down":
				_tick(enemy, 180)
			_check(_director.attacker_count() == 0 and not enemy._has_token, "token released: " + label)
			_check(exit_name == "player down" or (not enemy.get_threat()["threatening"] and not enemy.telegraph.visible), "no leftover threat: " + label)
			enemy.free()
	# Close-in that never reaches: the timeout lets go.
	var stuck := _fresh()
	_until(stuck, AshGrunt.State.CLOSE)
	_hero.motor.position = Vector3(0, 0, -200)
	stuck.speed_mult = 0.0
	_tick(stuck, roundi(Tuning.close_timeout / DT) + 2)
	_check(stuck.state != AshGrunt.State.CLOSE and _director.attacker_count() == 0, "close timeout releases the token")
	stuck.free()

func _test_guard_and_issen() -> void:
	var enemy := _fresh()
	_hero.outcome = "perfect_guard"
	_until(enemy, AshGrunt.State.ACTIVE)
	_until(enemy, AshGrunt.State.STAGGER, 40)
	_check(enemy.state == AshGrunt.State.STAGGER and _director.attacker_count() == 0 and _hero.attacks.size() == 1,
		"Perfect Guard staggers it and frees the token")
	_check(_hero.attacks[0]["attacker_id"] == enemy.stable_id, "the blow carries its owner for deflects")
	_tick(enemy, roundi(Tuning.perfect_guard_stagger / DT) + 2)
	_check(enemy.state != AshGrunt.State.STAGGER and _hero.attacks.size() == 1, "it recovers without a second blow")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	while not enemy.get_threat()["in_cue"]:
		_tick(enemy)
	var result := enemy.receive_issen("deflect", {"damage": 10.0})
	_check(not result["killed"] and enemy.state == AshGrunt.State.HITSTUN and _director.attacker_count() == 0, "a non-lethal Issen interrupts the cue")
	result = enemy.receive_issen("true", {"damage": 999.0})
	_check(result["killed"] and enemy.is_dead(), "a lethal Issen kills it")
	enemy.free()

func _test_death_and_pool() -> void:
	_director.reset()
	_hero.motor.position = Vector3.ZERO
	_hero.attacks.clear()
	_hero.outcome = "hit"
	_hero.dead = false
	var pool := AshEnemyPool.new(_world)
	var enemy: AshAssassin = pool.acquire(SCENE)
	enemy.set_physics_process(false)
	enemy.unpark(Vector3(0, 0, -5))
	enemy.setup(_hero, _director, 7, 11.0)
	_check(enemy.receiver.health == 40.0 and enemy.receiver.receiver_id == 7, "pooled assassin is built with its own health")
	_until(enemy, AshGrunt.State.ACTIVE)
	var deaths: Array[int] = []
	enemy.died.connect(func(_e: Node) -> void: deaths.append(1))
	enemy.receiver.apply_damage({"damage": 999.0, "style_event": "heavy"})
	_tick(enemy, roundi(Tuning.death_seconds / DT) + 3)
	_check(deaths.size() == 1 and not enemy.visible and pool.free_count(SCENE) == 1, "death reports once and returns to the pool")
	var again: AshAssassin = pool.acquire(SCENE)
	_check(again == enemy, "the pool reuses the body")
	again.set_physics_process(false)
	again.unpark(Vector3(0, 0, -5))
	again.setup(_hero, _director, 8, 11.0)
	_check(again.state == AshGrunt.State.APPROACH and again.alive and again.receiver.health == 40.0 and not again._locked
		and not again.is_retreating() and not again._has_token and not again.telegraph.visible and again.attacks_started == 0,
		"reuse starts clean")
	_hero.attacks.clear()
	_until(again, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1, "the reused body attacks again")
	again.free()

func _trace() -> Array:
	var enemy := _fresh()
	var rows: Array = []
	for i in 600:
		_hero.motor.position = Vector3(sin(i * 0.02) * 2.0, 0, cos(i * 0.013) - 1.0)
		_hero.motor.facing = Vector3.FORWARD.rotated(Vector3.UP, i * 0.01)
		_tick(enemy)
		rows.append([enemy.state, enemy.global_position, enemy.rotation.y, _hero.attacks.size()])
	enemy.free()
	return rows

func _test_determinism() -> void:
	var first := _trace()
	var second := _trace()
	_check(first == second, "same inputs give the same trace")

func _test_lab_bounds() -> void:
	for corner: Vector3 in [Vector3(10.6, 0, 10.6), Vector3(-10.6, 0, 0), Vector3(0, 0, -10.8)]:
		var enemy := _fresh(corner * 0.4, corner)
		var inside := true
		for i in 900:
			_tick(enemy)
			inside = inside and absf(enemy.global_position.x) <= 11.0 and absf(enemy.global_position.z) <= 11.0
		_check(inside and enemy.attacks_started >= 2, "keeps fighting inside the arena at %s (%d attacks)" % [corner, enemy.attacks_started])
		enemy.free()

## Endless wires the director's on-screen test (ranged_view): no turn and no windup off screen, it walks into view, and
## leaving the screen drops the attack only before the cue. A stub stands in for the camera. Veyr ignores it.
func _test_on_screen_rule() -> void:
	var seen := [false]
	var enemy := _fresh()
	_director.ranged_view = func(_at: Vector3) -> bool: return seen[0]
	var held := false
	for i in 240:
		_tick(enemy)
		held = held or _director.has_token(enemy)
	_check(enemy.attacks_started == 0 and not held, "off screen it neither attacks nor holds a turn (%d attacks)" % enemy.attacks_started)
	seen[0] = true
	_check(_until(enemy, AshGrunt.State.WINDUP), "on screen it winds up")
	seen[0] = false
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.CIRCLE and not _director.has_token(enemy) and not enemy.telegraph.visible,
		"off screen before the cue drops the attack and the turn")
	seen[0] = true
	_until(enemy, AshGrunt.State.WINDUP)
	while not enemy.get_threat()["in_cue"]:
		_tick(enemy)
	seen[0] = false
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.WINDUP or enemy.state == AshGrunt.State.ACTIVE, "once the cue is lit the blow goes through")
	enemy.free()
	# A view smaller than its flank circle: it walks in until it is visible instead of waiting outside for ever.
	enemy = _fresh()
	_director.ranged_view = func(at: Vector3) -> bool: return _flat(at, _hero.motor.position) <= 2.0
	_check(_until(enemy, AshGrunt.State.WINDUP) and _flat(enemy.global_position, _hero.motor.position) <= 2.0,
		"it closes into view and attacks from there (%.1f m)" % _flat(enemy.global_position, _hero.motor.position))
	enemy.free()
	enemy = _fresh()
	enemy.set_meta(&"veyr_ground", 0.0)
	_director.ranged_view = func(_at: Vector3) -> bool: return false
	_check(enemy._on_screen(), "Veyr never asks the screen")
	enemy.free()
	_director.ranged_view = Callable()

# ---- walkable ground --------------------------------------------------------

func _slab(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position = center
	_world.add_child(body)
	return body

func _test_ledge_and_wall() -> void:
	# A 3 m wide bridge at height 8, far from everything else.
	var path := _slab(Vector3(100, 7.5, 0), Vector3(3, 1, 24))
	await _frames(2)
	for spot: Vector3 in [Vector3(101.3, 8.9, -11.3), Vector3(98.8, 8.9, 0)]:
		var enemy := _fresh(Vector3(100, 8, 5), spot)
		enemy.set_meta(&"veyr_ground", 8.0)
		var on_path := true
		for i in 900:
			_tick(enemy)
			on_path = on_path and absf(enemy.global_position.x - 100.0) <= 1.5 and absf(enemy.global_position.z) <= 12.0 \
				and is_equal_approx(enemy.global_position.y, 8.0)
		_check(on_path and enemy.attacks_started >= 2 and not _hero.attacks.is_empty(),
			"stays on the narrow path and still attacks at %s (%d attacks, %d blows)" % [spot, enemy.attacks_started, _hero.attacks.size()])
		enemy.free()
	# A wall that appears between the two after the lock stops the lunge and the blade.
	var enemy := _fresh(Vector3(100, 8, -3), Vector3(100, 8.9, 0))
	enemy.set_meta(&"veyr_ground", 8.0)
	_check(_until_locked(enemy), "locks on the path")
	var mid := (enemy.global_position + _hero.motor.position) * 0.5
	var wall := _slab(Vector3(mid.x, 9.0, mid.z), Vector3(3, 2, 0.3))
	wall.rotation.y = atan2(-enemy._lunge_dir.x, -enemy._lunge_dir.z)
	await _frames(2)
	var side := signf(enemy.global_position.dot(enemy._lunge_dir) - wall.position.dot(enemy._lunge_dir))
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.is_empty() and signf(enemy.global_position.dot(enemy._lunge_dir) - wall.position.dot(enemy._lunge_dir)) == side,
		"no lunge and no hit through a wall")
	enemy.free()
	wall.free()
	path.free()

## The three real encounter spots: whatever the player does at the ledges, the assassin never leaves the floor.
func _test_veyr_terrain() -> void:
	var layout := Layout.new()
	_world.add_child(layout)
	for spot: Array in [[1, "A3", "Veyr.A3.02"], [1, "B3", "Veyr.B3.02"], [2, "05c", "Veyr.05c.02"]]:
		layout.build(spot[0], false)
		await _frames(2)
		var home: Vector3 = layout.point(spot[2])
		var center: Vector3 = layout.point(spot[1])
		var space := _world.get_world_3d().direct_space_state
		for offset: Vector3 in [Vector3.ZERO, Vector3(5.5, 0, -6), Vector3(-5.5, 0, -2)]:
			var player_at: Vector3 = center + offset + Vector3.UP * 0.9
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(player_at, player_at + Vector3.DOWN * 2.0, 1))
			if floor_hit.is_empty():
				player_at = center + offset * 0.5 + Vector3.UP * 0.9
			var enemy := _fresh(home, player_at)
			enemy.set_meta(&"veyr_ground", home.y)
			var grounded := true
			for i in 900:
				_tick(enemy)
				var at := enemy.global_position
				grounded = grounded and not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.6, 1)).is_empty()
			_check(grounded and enemy.attacks_started >= 1, "%s player offset %s: on the floor, %d attacks" % [spot[1], offset, enemy.attacks_started])
			enemy.free()
	layout.free()

# ---- real player ------------------------------------------------------------

func _test_real_player() -> void:
	IsolatedUserConfig.begin("assassin")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(60)
	for other: Node in arena.grunts.duplicate():
		arena.director.unregister(other)
		arena.despawn_enemy(other)
	arena.runner = null
	arena._wave_timer = 0.0
	var player: Node3D = arena.player
	var results: Array[String] = []
	var issen: Array[String] = []
	player.damaged.connect(func(r: Dictionary) -> void:
		if String(r.get("attack", "")) == "assassin_lunge":
			results.append(String(r["outcome"])))
	player.issen_performed.connect(func(kind: String, _t: Node) -> void: issen.append(kind))
	var enemy: AshAssassin = arena._spawn_grunt(SCENE, player.motor.global_position + Vector3(0, -0.9, -5))
	for i in 600:
		await physics_frame
		if not results.is_empty():
			break
	_check(results == ["hit"], "the real player takes the lunge (%s)" % str(results))
	_check(enemy.get_node_or_null("HealthBar") != null and player.health < player.max_health, "bar present and health lost")
	var pressed := false
	for i in 900:
		await physics_frame
		if not pressed and bool(enemy.get_threat().get("in_cue", false)) and player.get_state_label() == "idle":
			_press_dodge(player)
			pressed = true
		if not issen.is_empty():
			break
	_check(issen == ["true"], "True Issen on the real assassin (%s)" % str(issen))
	for i in 20:
		await physics_frame
	_check(enemy.is_dead() or enemy.receiver.health < 40.0, "Issen damaged it")
	Engine.time_scale = 1.0
	await _test_real_cue_length(arena, player, issen)
	await _test_real_passed(arena, player, issen)
	await _test_real_dwell(arena, player)
	await _test_real_wall_stop(arena, player)
	await _test_real_approach_issen(arena, player, issen)
	Engine.time_scale = 1.0
	arena.queue_free()
	await _frames(5)
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()

func _press_dodge(player: Node3D) -> void:
	for down: bool in [true, false]:
		var key := KEY_F
		for e in InputMap.action_get_events(&"dodge"):
			if e is InputEventKey:
				key = (e as InputEventKey).physical_keycode
				break
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = down
		player.collector.accept_input_event(ev)

## A lone assassin 5 m in front of a settled, idle player in the middle of the arena.
func _real_assassin(arena: Node, player: Node3D) -> AshAssassin:
	Engine.time_scale = 1.0
	for other: Node in arena.grunts.duplicate():
		arena.director.unregister(other)
		arena.despawn_enemy(other)
	for i in 90:
		await physics_frame
	player.motor.global_position = Vector3(0, player.motor.global_position.y, 0)
	for i in 30:
		await physics_frame
	return arena._spawn_grunt(SCENE, Vector3(0, 0, -5))

func _real_locked(enemy: AshAssassin) -> bool:
	for i in 600:
		if enemy._locked:
			return true
		await physics_frame
	return false

func _ahead(enemy: AshAssassin, player: Node3D) -> float:
	var to: Vector3 = player.motor.global_position - enemy.global_position
	to.y = 0.0
	return enemy._lunge_dir.dot(to)

## Ticks of cue one lunge offers a player who stands and takes it.
func _test_real_cue_length(arena: Node, player: Node3D, issen: Array[String]) -> void:
	var enemy := await _real_assassin(arena, player)
	issen.clear()
	var before: float = player.health
	var cue_ticks := 0
	for i in 600:
		await physics_frame
		cue_ticks += 1 if enemy.get_threat()["in_cue"] else 0
		if enemy.state == AshGrunt.State.RECOVERY:
			break
	print("ASSASSIN_SMOKE cue ticks standing in the lane: %d" % cue_ticks)
	_check(player.health < before, "standing in the lane is hit")
	_check(absi(cue_ticks - roundi(Tuning.cue_seconds / DT)) <= 2, "cue lasts about %.2fs before the blow (%d ticks)" % [Tuning.cue_seconds, cue_ticks])

## Sidestep after the lock and let it go by: never a threat, never an Issen.
func _test_real_passed(arena: Node, player: Node3D, issen: Array[String]) -> void:
	var enemy := await _real_assassin(arena, player)
	issen.clear()
	_check(await _real_locked(enemy), "real lunge locks")
	player.motor.global_position += enemy._lunge_dir.cross(Vector3.UP) * 1.6
	var threats := 0
	var pressed := false
	for i in 200:
		await physics_frame
		if enemy.is_dead() or enemy.state == AshGrunt.State.RECOVERY:
			break
		var threat := enemy.get_threat()
		threats += 1 if threat["threatening"] else 0
		if not pressed and enemy.state == AshGrunt.State.ACTIVE and _ahead(enemy, player) < -0.3:
			_press_dodge(player)
			pressed = true
	for i in 10:
		await physics_frame
	_check(pressed and threats == 0, "a sidestepped lunge is no threat (%d ticks, pressed %s)" % [threats, pressed])
	_check(issen.is_empty() and not enemy.is_dead() and enemy.receiver.health == 40.0 and enemy.last_attack_result == "miss",
		"no Issen off a lunge that missed (%s)" % str(issen))

## Stopped at the end of its path, the blade only threatens what is still within its reach.
func _test_real_dwell(arena: Node, player: Node3D) -> void:
	var enemy := await _real_assassin(arena, player)
	_check(await _real_locked(enemy), "real lunge locks (dwell)")
	var side: Vector3 = enemy._lunge_dir.cross(Vector3.UP)
	player.motor.global_position += side * 2.5
	for i in 120:
		await physics_frame
		if enemy.state == AshGrunt.State.ACTIVE and enemy._lunge_left <= 0.001:
			break
	_check(enemy.state == AshGrunt.State.ACTIVE and enemy._lunge_left <= 0.001, "reaches the end of its path")
	var y: float = player.motor.global_position.y
	var at := Vector3(enemy.global_position.x, y, enemy.global_position.z)
	player.motor.global_position = at - enemy._lunge_dir * 0.9
	_check(not enemy.get_threat()["threatening"], "dwell: behind it is no threat")
	player.motor.global_position = at + enemy._lunge_dir * 2.0
	_check(not enemy.get_threat()["threatening"], "dwell: beyond reach is no threat")
	player.motor.global_position = at + enemy._lunge_dir * 0.8
	var threat := enemy.get_threat()
	_check(threat["threatening"] and threat["in_cue"], "dwell: within reach still threatens")

## A wall that stops the lunge ends the threat to whoever stands behind it.
func _test_real_wall_stop(arena: Node, player: Node3D) -> void:
	var enemy := await _real_assassin(arena, player)
	enemy.set_meta(&"veyr_ground", 0.0) # campaign ground step, so the wall physically stops the body
	_check(await _real_locked(enemy), "real lunge locks (wall)")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(3, 2, 0.3)
	wall.add_child(shape)
	root.add_child(wall)
	var mid: Vector3 = enemy.global_position.lerp(player.motor.global_position, 0.5)
	wall.global_position = Vector3(mid.x, 1.0, mid.z)
	wall.rotation.y = atan2(-enemy._lunge_dir.x, -enemy._lunge_dir.z)
	var before: float = player.health
	var active_threats := 0
	for i in 200:
		await physics_frame
		if enemy.state == AshGrunt.State.RECOVERY:
			break
		active_threats += 1 if enemy.get_threat()["threatening"] else 0
	_check(player.health == before and active_threats == 0, "a wall between them is no threat (%d ticks)" % active_threats)
	enemy.remove_meta(&"veyr_ground")
	wall.queue_free()

## The press that waits until the blade is already travelling still earns a True Issen.
func _test_real_approach_issen(arena: Node, player: Node3D, issen: Array[String]) -> void:
	var enemy := await _real_assassin(arena, player)
	issen.clear()
	for i in 600:
		await physics_frame
		if enemy.state == AshGrunt.State.ACTIVE:
			_check(enemy.get_threat()["in_cue"], "approach part of the lunge is in cue")
			_press_dodge(player)
			break
	for i in 30:
		await physics_frame
	_check(issen == ["true"], "True Issen during the approach (%s)" % str(issen))
