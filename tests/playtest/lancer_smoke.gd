extends SmokeBase
## Lancer behaviour, driven tick by tick: hold range, telegraph lane, locked thrust (backing away is hit, a sidestep or a
## hug is not), lane / threat agreement, back-pedal and the helpless rest, token release, pooled reuse, walls and ledges,
## determinism. The last cases fight the real player in the Combat Lab arena.

const SCENE := preload("res://game/enemy/lancer/lancer.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const Tuning := preload("res://game/enemy/lancer/lancer_tuning.tres")
const DT := 1.0 / 60.0
const HIT := {"damage": 5.0, "style_event": "light_1"}

class ProbePlayer extends Node3D:
	var motor := Node3D.new()
	var attacks: Array[Dictionary] = []
	var outcome := "hit"
	var dead := false
	var dodging := false
	## Null: the lancer falls back to the player's default True Issen reach.
	var weapon: WeaponDef = null

	func active_weapon() -> WeaponDef:
		return weapon

	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)

	func is_dead() -> bool:
		return dead

	func get_state_label() -> String:
		return "dodge" if dodging else "idle"

	func get_feedback_state() -> Dictionary:
		return {"invulnerable": dodging}

	func receive_enemy_attack(attack: Dictionary) -> String:
		attacks.append(attack)
		return "dodge" if dodging else outcome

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
	_test_telegraph()
	_test_thrust()
	_test_lane_agreement()
	_test_cue_reach()
	_test_crowding()
	_test_token_exits()
	_test_first_thrust_forced()
	_test_defense_outcomes()
	_test_death_and_pool()
	_test_determinism()
	_test_lab_bounds()
	await _test_ledge_and_wall()
	_world.queue_free()
	await process_frame
	await _test_real_player()
	_finish("LANCER_SMOKE")

# ---- helpers ----------------------------------------------------------------

func _make(at: Vector3, id: int = 2) -> AshLancer:
	var enemy: AshLancer = SCENE.instantiate()
	_world.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.setup(_hero, _director, id, 11.0)
	enemy.global_position = at
	return enemy

func _reset_hero(at := Vector3.ZERO) -> void:
	_director.reset()
	_hero.motor.position = at
	_hero.attacks.clear()
	_hero.outcome = "hit"
	_hero.dead = false
	_hero.dodging = false
	_hero.weapon = null

func _fresh(at := Vector3(0, 0, -5), player_at := Vector3.ZERO) -> AshLancer:
	_reset_hero(player_at)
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

func _until_locked(enemy: AshLancer) -> bool:
	if not _until(enemy, AshGrunt.State.WINDUP):
		return false
	for i in 60:
		if enemy._locked:
			return true
		_tick(enemy)
	return false

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Is the point on the rectangle the player sees on the ground?
func _drawn(enemy: AshLancer, point: Vector3) -> bool:
	var local := enemy.lane.to_local(point)
	return enemy.lane.visible and -local.z >= enemy.lane.near and -local.z <= enemy.lane.far and absf(local.x) <= enemy.lane.half_width

func _priorities(node: Node) -> Array[int]:
	var out: Array[int] = []
	for child in node.get_children():
		var mesh := child as MeshInstance3D
		var material := mesh.material_override if mesh.material_override != null else mesh.mesh.surface_get_material(0)
		out.append(material.render_priority)
	return out

func _lowest_priority(node: Node) -> int:
	return _priorities(node).min()

func _highest_priority(node: Node) -> int:
	return _priorities(node).max()

# ---- behaviour --------------------------------------------------------------

func _test_telegraph() -> void:
	var enemy := _fresh(Vector3(0, 0, -8))
	var grunt: AshGrunt = GRUNT.instantiate()
	_world.add_child(grunt)
	grunt.set_physics_process(false)
	_check(enemy.receiver.health == grunt.receiver.health and not enemy._in_armor(), "grunt health, no armor")
	grunt.free()
	var telegraphed: Array[float] = []
	enemy.attack_telegraphed.connect(func(_e: Node, secs: float) -> void: telegraphed.append(secs))
	_check(_until(enemy, AshGrunt.State.WINDUP), "lancer commits to an attack")
	var start_dist := _flat(enemy.global_position, _hero.motor.position)
	_check(start_dist <= Tuning.thrust_start_range and start_dist > Tuning.attack_start_range + 0.8, "thrusts from longer than the grunt (%.2f m)" % start_dist)
	_check(_director.has_token(enemy) and telegraphed == [Tuning.windup_seconds], "one token and one telegraph per attack")
	_check(enemy.telegraph.visible and enemy.lane.visible, "cue mark and ground lane show")
	var ring := preload("res://game/enemy/burster/burster_ring.gd").new()
	ring.setup(1.0)
	_check(_lowest_priority(enemy.lane) > _highest_priority(ring), "the lane draws over a burster's disc on the same ground")
	ring.free()
	_check(is_equal_approx(enemy.lane.near, Tuning.lane_near) and is_equal_approx(enemy.lane.far, Tuning.lane_reach)
		and is_equal_approx(enemy.lane.half_width, Tuning.lane_half_width), "lane is the exact reach and width")
	_check(enemy.model.body_materials.size() > 0 and enemy.model.skeleton.find_child("Spear", true, false) != null, "spear is mounted")
	var at := enemy.global_position
	var ticks := 0
	var cue_ticks := 0
	var tracked := 0
	while enemy.state == AshGrunt.State.WINDUP and ticks < 120:
		var threat := enemy.get_threat()
		_check(threat["threatening"] and not threat["unblockable"], "windup reports a guardable threat")
		cue_ticks += 1 if threat["in_cue"] else 0
		tracked += 1 if enemy.lane.mode == AshLancer.Lane.Mode.TRACKING else 0
		_tick(enemy)
		ticks += 1
	_check(absi(ticks - roundi(Tuning.windup_seconds / DT)) <= 1, "windup lasts %.2fs (%d ticks)" % [Tuning.windup_seconds, ticks])
	_check(absi(cue_ticks - roundi(Tuning.cue_seconds / DT)) <= 1, "cue spans the last %.2fs (%d ticks)" % [Tuning.cue_seconds, cue_ticks])
	_check(absi(tracked - roundi((Tuning.windup_seconds - Tuning.lock_seconds) / DT)) <= 1, "lane changes look when it locks (%d tracking ticks)" % tracked)
	var info := enemy.presentation_info()
	_check(info["phase"] == "active" and info["attack"] == "lunge", "animator sees a thrust")
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_flat(at, enemy.global_position) < 0.001, "the body stays planted: only the spear reaches")
	ticks = 0
	while enemy.state == AshGrunt.State.RECOVERY and ticks < 200:
		_check(not enemy.get_threat()["threatening"], "recovery is no threat")
		_tick(enemy)
		ticks += 1
	_check(absi(ticks - roundi(Tuning.recovery_seconds / DT)) <= 1 and _flat(at, enemy.global_position) < 0.001, "recovery is a %.2fs punish window (%d ticks)" % [Tuning.recovery_seconds, ticks])
	_check(_director.attacker_count() == 0 and not enemy.lane.visible, "recovery ends without token or lane")
	enemy.free()

func _test_thrust() -> void:
	var enemy := _fresh()
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1 and _hero.attacks[0]["damage"] == Tuning.attack_damage and enemy.attacks_landed == 1,
		"standing still is hit exactly once (%d)" % _hero.attacks.size())
	enemy.free()
	# Backing straight away at the slowest, a usual and after-the-lock paces: still in the lane.
	for row: Array in [[4.6, false], [5.0, false], [5.8, true]]:
		enemy = _fresh()
		if row[1]:
			_until_locked(enemy)
		else:
			_until(enemy, AshGrunt.State.WINDUP)
		var away := (_hero.motor.position - enemy.global_position).normalized()
		while enemy.state == AshGrunt.State.WINDUP:
			_hero.motor.position += away * float(row[0]) * DT
			_tick(enemy)
		_check(_hero.attacks.size() == 1, "backing straight off at %.1f m/s (after lock: %s) is hit at %.2f m" % [row[0], row[1], _flat(enemy.global_position, _hero.motor.position)])
		enemy.free()
	# Sidestep after the lock: heading stays, spear misses, threat goes.
	enemy = _fresh()
	_check(_until_locked(enemy), "heading locks during the windup")
	var locked := -enemy.global_transform.basis.z
	var left := enemy._windup_len - enemy._timer
	_check(left > Tuning.cue_seconds and left <= Tuning.lock_seconds + DT, "lock comes before the cue (%.2fs left)" % left)
	_hero.motor.position += locked.cross(Vector3.UP) * 1.0
	_check(not enemy.get_threat()["threatening"] and not enemy.strike_contains(_hero.motor.position), "sidestep removes the threat at once")
	var cued := 0
	while enemy.state == AshGrunt.State.WINDUP:
		cued += 1 if enemy.get_threat()["in_cue"] else 0
		_tick(enemy)
	_check(cued == 0 and locked.is_equal_approx(-enemy.global_transform.basis.z), "no tracking after the lock, no false cue")
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.is_empty() and enemy.last_attack_result == "miss", "a sidestep avoids the thrust")
	enemy.free()
	# Inside the spear head.
	enemy = _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	_hero.motor.position = enemy.global_position - enemy.global_transform.basis.z * (Tuning.lane_near - 0.3)
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.is_empty(), "hugging the body is not hit")
	enemy.free()
	# Very different height.
	enemy = _fresh()
	_until_locked(enemy)
	_hero.motor.position.y = Tuning.strike_height + 0.5
	_check(not enemy.get_threat()["threatening"], "a target far above is no threat")
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.is_empty(), "and is not hit")
	enemy.free()

## Drawn lane, strike_contains, get_threat and the blow itself answer the same for every spot.
func _test_lane_agreement() -> void:
	var enemy := _fresh()
	_until_locked(enemy)
	var wrong := 0
	var inside := 0
	for ahead: float in [0.5, 1.15, 1.25, 3.0, Tuning.lane_reach - 0.05, Tuning.lane_reach + 0.05, 7.0]:
		for side: float in [-1.0, -0.6, -0.5, 0.0, 0.5, 0.6, 1.0]:
			var point := enemy.global_position - enemy.global_transform.basis.z * ahead + enemy.global_transform.basis.x * side
			_hero.motor.position = point
			var drawn := _drawn(enemy, point)
			inside += 1 if drawn else 0
			wrong += 0 if drawn == enemy.strike_contains(point) and drawn == bool(enemy.get_threat()["threatening"]) else 1
	_check(wrong == 0 and inside == 9, "drawn lane, strike_contains and get_threat agree (%d wrong, %d inside)" % [wrong, inside])
	enemy.free()
	for spot: Vector2 in [Vector2(Tuning.lane_reach - 0.1, 0.5), Vector2(Tuning.lane_reach + 0.1, 0.0), Vector2(3.0, 0.65)]:
		enemy = _fresh()
		_until_locked(enemy)
		var point := enemy.global_position - enemy.global_transform.basis.z * spot.x + enemy.global_transform.basis.x * spot.y
		_hero.motor.position = point
		var expected := _drawn(enemy, point)
		_until(enemy, AshGrunt.State.RECOVERY)
		_check(_hero.attacks.size() == (1 if expected else 0), "the blow follows the drawing at %s" % spot)
		enemy.free()

## The cream flash promises True Issen, so it only lights for a player inside that reach when the cue starts. Further
## out the lane still warns "answer now", in a look of its own. The choice holds for the whole cue.
func _test_cue_reach() -> void:
	var reach: float = preload("res://game/player/player.gd").ISSEN_RANGE
	var wide := WeaponDef.new()
	wide.issen_range_m = 5.0
	var narrow := WeaponDef.new()
	narrow.issen_range_m = 2.5
	# [weapon, distance at the cue's first tick, distance afterwards, cream]
	for row: Array in [[null, reach - 0.1, 5.0, true], [null, reach + 0.1, 2.5, false], [null, 5.5, 5.5, false],
			[wide, 4.5, 4.5, true], [narrow, 3.0, 3.0, false]]:
		var enemy := _fresh()
		_hero.weapon = row[0]
		_until_locked(enemy)
		var forward := -enemy.global_transform.basis.z
		_hero.motor.position = enemy.global_position + forward * float(row[1])
		var label := "%.1f m, reach %.1f" % [row[1], row[0].issen_range_m if row[0] != null else reach]
		var seen: Array = []
		while enemy.state == AshGrunt.State.WINDUP:
			_tick(enemy)
			if enemy.state != AshGrunt.State.WINDUP or not enemy.get_threat()["in_cue"]:
				continue
			seen.append(_cue_look(enemy))
			_hero.motor.position = enemy.global_position + forward * float(row[2])
		var wanted := "cream" if row[3] else "far"
		_check(seen.size() > 5 and seen.count(wanted) == seen.size(), "cue at %s is %s from start to end (%s)" % [label, wanted, seen])
		_check(enemy.presentation_info()["phase"] == "active", "the thrust still follows (%s)" % label)
		enemy.free()
	# A pooled body forgets the last cue.
	var again := _fresh()
	_until_locked(again)
	_hero.motor.position = again.global_position - again.global_transform.basis.z * 5.0
	while not again.get_threat()["in_cue"]:
		_tick(again)
	_tick(again)
	again.reset_for_reuse()
	_reset_hero()
	again.setup(_hero, _director, 9, 11.0)
	again.global_position = Vector3(0, 0, -5)
	_until_locked(again)
	while not again.get_threat()["in_cue"]:
		_tick(again)
	_tick(again)
	_check(_cue_look(again) == "cream", "a reused lancer judges the reach again")
	again.free()

## What the player sees: "cream" is the shared True Issen flash, "far" an answer-now warning unlike both it and the
## ordinary windup.
func _cue_look(enemy: AshLancer) -> String:
	var mark := enemy.telegraph.get_child(0) as Label3D
	var body := enemy.model.body_materials[0]["mat"] as ShaderMaterial
	var glow: Color = body.get_shader_parameter(&"hit_glow")
	var cream_body := glow.is_equal_approx(Color(1.0, 0.95, 0.5))
	if mark.modulate.is_equal_approx(AshAttackTelegraph.CUE_COLOR):
		return "cream" if cream_body else "cream mark only"
	if cream_body or mark.modulate.is_equal_approx(AshAttackTelegraph.MARK_COLOR):
		return "no warning"
	return "far" if enemy.lane.mode != AshLancer.Lane.Mode.LOCKED else "lane unchanged"

func _test_crowding() -> void:
	var enemy := _fresh(Vector3(0, 0, -1.6))
	_tick(enemy, 2)
	_check(enemy.get_state_label() == "retreat" and _director.attacker_count() == 0, "a crowded lancer back-pedals instead of thrusting")
	var ticks := 0
	while enemy.is_retreating() and ticks < 200:
		_tick(enemy)
		ticks += 1
	var far := _flat(enemy.global_position, _hero.motor.position)
	_check(far > Tuning.crowd_range and ticks <= roundi(Tuning.retreat_seconds / DT) + 1, "one short burst (%d ticks, %.2f m)" % [ticks, far])
	# Player closes again: it is winded and can only stand.
	_hero.motor.position = enemy.global_position + Vector3(0, 0, 1.4)
	var at := enemy.global_position
	_tick(enemy, roundi(Tuning.retreat_rest_seconds / DT) - 4)
	_check(_flat(at, enemy.global_position) < 0.01 and enemy.attacks_started == 0 and _director.attacker_count() == 0, "then it stands helpless")
	_tick(enemy, 8)
	_check(enemy.is_retreating(), "and can back off again after the rest")
	enemy.free()
	# Rushed during the close-in: the token goes back.
	enemy = _fresh()
	_until(enemy, AshGrunt.State.CLOSE)
	_hero.motor.position = enemy.global_position + Vector3(0, 0, 1.5)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.CIRCLE and _director.attacker_count() == 0, "crowding the close-in cancels the attack")
	enemy.free()

func _test_token_exits() -> void:
	var exits: Dictionary = {
		"hit": func(e: AshLancer) -> void:
			e.receiver.apply_damage(HIT)
			_tick(e),
		"stagger": func(e: AshLancer) -> void: e.stagger(1.0),
		"launch": func(e: AshLancer) -> void:
			e.receiver.apply_damage({"damage": 1.0, "style_event": "launcher", "launch_velocity_mps": Vector3(0, 9, 0)})
			_tick(e)
			_check(e.is_airborne(), "launcher sends it airborne"),
		"grapple": func(e: AshLancer) -> void: e.grapple_response(_hero, {}),
		"death": func(e: AshLancer) -> void:
			e.receiver.apply_damage({"damage": 999.0, "style_event": "heavy"})
			_tick(e),
		"park": func(e: AshLancer) -> void: e.park(),
		"player down": func(e: AshLancer) -> void:
			_hero.dead = true
			_tick(e),
	}
	for phase: int in [AshGrunt.State.CLOSE, AshGrunt.State.WINDUP, AshGrunt.State.ACTIVE, AshGrunt.State.RECOVERY]:
		for exit_name: String in exits:
			var enemy := _fresh()
			_until(enemy, phase)
			var label := "%s during %s" % [exit_name, AshGrunt.State.keys()[phase]]
			_check(enemy.state == phase and _director.has_token(enemy), "holds a token: " + label)
			(exits[exit_name] as Callable).call(enemy)
			if exit_name == "player down":
				_tick(enemy, 180)
			_check(_director.attacker_count() == 0 and not enemy._has_token, "token released: " + label)
			_check(not enemy.get_threat()["threatening"] and not enemy.telegraph.visible and not enemy.lane.visible, "no leftover threat or lane: " + label)
			enemy.free()
	var stuck := _fresh()
	_until(stuck, AshGrunt.State.CLOSE)
	stuck.speed_mult = 0.0
	_hero.motor.position = Vector3(0, 0, 30)
	_tick(stuck, roundi(Tuning.close_timeout / DT) + 2)
	_check(stuck.state != AshGrunt.State.CLOSE and _director.attacker_count() == 0, "close timeout releases the token")
	stuck.free()

## The route's lesson switch: light hits cannot stop the first thrust; everything else can, and only that one.
func _test_first_thrust_forced() -> void:
	var route: Resource = load("res://game/campaign/garden/route/garden_route_tuning.tres")
	_check(route.first_attack_forced == {"07a": "P", "07c": "X", "08a": "C"}, "the route switches it on in three groups only")
	var enemy := _fresh()
	_check(not enemy.first_attack_forced, "off by default")
	enemy.first_attack_forced = true
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.WINDUP and enemy.receiver.health == Tuning.max_health - 5.0 and _director.has_token(enemy), "a light hit damages but the first thrust goes on")
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1 and not enemy.first_attack_forced, "the thrust is delivered")
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.HITSTUN, "the second windup is stopped by a light hit")
	enemy.free()
	for style: String in ["heavy", "launcher"]:
		enemy = _fresh()
		enemy.first_attack_forced = true
		_until(enemy, AshGrunt.State.WINDUP)
		enemy.receiver.apply_damage({"damage": 1.0, "style_event": style, "launch_velocity_mps": Vector3(0, 9, 0) if style == "launcher" else Vector3.ZERO})
		_tick(enemy)
		_check(enemy.state != AshGrunt.State.WINDUP and enemy.first_attack_forced, style + " still stops it")
		enemy.reset_for_reuse()
		_check(not enemy.first_attack_forced, "reuse clears it")
		enemy.free()

func _test_defense_outcomes() -> void:
	var enemy := _fresh()
	_hero.outcome = "guard"
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1 and enemy.last_attack_result == "guard" and enemy.attacks_landed == 0, "a guarded thrust is one blocked blow")
	_check(_hero.attacks[0]["attacker_id"] == enemy.stable_id and not _hero.attacks[0].has("unblockable"), "it carries its owner and is guardable")
	enemy.free()
	enemy = _fresh()
	_hero.outcome = "perfect_guard"
	_until(enemy, AshGrunt.State.STAGGER)
	_check(enemy.state == AshGrunt.State.STAGGER and _director.attacker_count() == 0 and not enemy.lane.visible, "Perfect Guard staggers it")
	_tick(enemy, roundi(Tuning.perfect_guard_stagger / DT) + 2)
	_check(enemy.state != AshGrunt.State.STAGGER and _hero.attacks.size() == 1, "it recovers without a second blow")
	enemy.free()
	# A dodge that only just clears the lane is reported as a dodge; a plain step out is a miss.
	enemy = _fresh()
	_until_locked(enemy)
	_hero.motor.position += enemy.global_transform.basis.x * 1.2
	_hero.dodging = true
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(enemy.last_attack_result == "dodge" and _hero.attacks.size() == 1, "dodging past the edge counts as a dodge")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	while not enemy.get_threat()["in_cue"]:
		_tick(enemy)
	var result := enemy.receive_issen("deflect", {"damage": 10.0})
	_check(not result["killed"] and enemy.state == AshGrunt.State.HITSTUN and _director.attacker_count() == 0 and not enemy.lane.visible, "a non-lethal Issen interrupts the cue")
	result = enemy.receive_issen("true", {"damage": 999.0})
	_check(result["killed"] and enemy.is_dead(), "a lethal Issen kills it")
	enemy.free()

func _test_death_and_pool() -> void:
	_reset_hero()
	var pool := AshEnemyPool.new(_world)
	var enemy: AshLancer = pool.acquire(SCENE)
	enemy.set_physics_process(false)
	enemy.unpark(Vector3(0, 0, -5))
	enemy.setup(_hero, _director, 7, 11.0)
	_check(enemy.receiver.health == Tuning.max_health and enemy.receiver.receiver_id == 7, "pooled lancer is built with its health")
	_until_locked(enemy)
	var deaths: Array[int] = []
	enemy.died.connect(func(_e: Node) -> void: deaths.append(1))
	enemy.receiver.apply_damage({"damage": 999.0, "style_event": "heavy"})
	_tick(enemy, roundi(Tuning.death_seconds / DT) + 3)
	_check(deaths.size() == 1 and not enemy.visible and pool.free_count(SCENE) == 1, "death reports once and returns to the pool")
	var again: AshLancer = pool.acquire(SCENE)
	_check(again == enemy, "the pool reuses the body")
	again.set_physics_process(false)
	again.unpark(Vector3(0, 0, -5))
	again.setup(_hero, _director, 8, 11.0)
	_check(again.state == AshGrunt.State.APPROACH and again.alive and again.receiver.health == Tuning.max_health and not again._locked
		and not again.is_retreating() and again._retreat_rest == 0.0 and again._timer == 0.0 and not again._has_token
		and not again.telegraph.visible and not again.lane.visible and again.attacks_started == 0, "reuse starts clean")
	_reset_hero()
	_until(again, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1, "the reused body attacks again")
	again.free()

func _trace() -> Array:
	var enemy := _fresh()
	var rows: Array = []
	for i in 900:
		_hero.motor.position = Vector3(sin(i * 0.02) * 2.0, 0, cos(i * 0.013) - 1.0)
		_tick(enemy)
		rows.append([enemy.state, enemy.global_position, enemy.rotation.y, enemy.lane.visible, _hero.attacks.size()])
	enemy.free()
	return rows

func _test_determinism() -> void:
	var first := _trace()
	_check(first == _trace(), "same inputs give the same trace")

func _test_lab_bounds() -> void:
	for corner: Vector3 in [Vector3(10.6, 0, 10.6), Vector3(-10.6, 0, 0), Vector3(0, 0, -10.8)]:
		var enemy := _fresh(corner * 0.4, corner)
		var inside := true
		for i in 900:
			_tick(enemy)
			inside = inside and absf(enemy.global_position.x) <= 11.0 and absf(enemy.global_position.z) <= 11.0
		_check(inside and enemy.attacks_started >= 2, "keeps fighting inside the arena at %s (%d attacks)" % [corner, enemy.attacks_started])
		enemy.free()
	# Crowded with its back to the arena edge: it slides or stands, never leaves.
	var cornered := _fresh(Vector3(10.9, 0, 10.9), Vector3(10.0, 0, 10.0))
	var held := true
	for i in 300:
		_tick(cornered)
		held = held and absf(cornered.global_position.x) <= 11.0 and absf(cornered.global_position.z) <= 11.0
	_check(held, "a cornered lancer stays in the arena")
	cornered.free()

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
	var path := _slab(Vector3(100, 7.5, 0), Vector3(3, 1, 24))
	await _frames(2)
	# Back-pedalling towards the end of a narrow bridge never steps off it.
	for spot: Vector3 in [Vector3(100, 8.9, -9.5), Vector3(101.3, 8.9, -11.3)]:
		var enemy := _fresh(Vector3(100, 8, -11.0), spot)
		enemy.set_meta(&"veyr_ground", 8.0)
		var on_path := true
		for i in 900:
			_tick(enemy)
			on_path = on_path and absf(enemy.global_position.x - 100.0) <= 1.5 and absf(enemy.global_position.z) <= 12.0 \
				and is_equal_approx(enemy.global_position.y, 8.0)
		_check(on_path, "stays on the narrow path at %s" % spot)
		enemy.free()
	var enemy := _fresh(Vector3(100, 8, -3), Vector3(100, 8.9, 0))
	enemy.set_meta(&"veyr_ground", 8.0)
	_check(_until_locked(enemy), "locks on the path")
	var wall := _slab(Vector3(100, 9.0, -1.4), Vector3(3, 2, 0.3))
	await _frames(2)
	_tick(enemy)
	_check(not enemy.get_threat()["threatening"] and not enemy.strike_contains(_hero.motor.position), "a wall between is no threat")
	_check(enemy.lane.far < _flat(enemy.global_position, _hero.motor.position), "the drawn lane stops at the wall (%.2f)" % enemy.lane.far)
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.is_empty(), "no hit through a wall")
	enemy.free()
	wall.free()
	path.free()

# ---- real player ------------------------------------------------------------

func _test_real_player() -> void:
	IsolatedUserConfig.begin("lancer")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(60)
	arena.runner = null
	arena._wave_timer = 1e9
	var player: Node3D = arena.player
	var results: Array[String] = []
	var issen: Array[String] = []
	player.damaged.connect(func(r: Dictionary) -> void:
		if String(r.get("attack", "")) == "lancer_thrust":
			results.append(String(r["outcome"])))
	player.issen_performed.connect(func(kind: String, _t: Node) -> void: issen.append(kind))
	# Stand still.
	var enemy := await _real_lancer(arena, player, results, issen)
	await _real_run(enemy, func() -> bool: return false, "")
	_check(results == ["hit"] and player.health < player.max_health, "the real player takes the thrust (%s)" % str(results))
	# Guard from the start of the windup.
	enemy = await _real_lancer(arena, player, results, issen)
	await _real_run(enemy, func() -> bool: return true, "guard")
	_check(results == ["guard"], "guard blocks it (%s)" % str(results))
	_action(player, &"guard", false)
	# Guard just before the blow.
	enemy = await _real_lancer(arena, player, results, issen)
	await _real_run(enemy, func() -> bool: return enemy.get_threat()["threatening"] and float(enemy.get_threat()["seconds_to_strike"]) <= 0.07, "guard")
	_check(results == ["perfect_guard"] and enemy.state == AshGrunt.State.STAGGER, "Perfect Guard staggers it (%s)" % str(results))
	_action(player, &"guard", false)
	# Dodge just before the cue window.
	enemy = await _real_lancer(arena, player, results, issen)
	await _real_run(enemy, func() -> bool: return enemy.get_threat()["threatening"] and float(enemy.get_threat()["seconds_to_strike"]) <= 0.215, "dodge")
	_check(results == ["dodge"] and issen.is_empty(), "a dodge avoids it (%s, issen %s)" % [results, issen])
	# Press in the cue: True Issen.
	enemy = await _real_lancer(arena, player, results, issen)
	await _real_run(enemy, func() -> bool: return enemy.get_threat()["in_cue"], "dodge")
	for i in 30:
		await physics_frame
	_check(issen == ["true"] and results.is_empty(), "True Issen on the thrust (%s, %s)" % [issen, results])
	_check(enemy.is_dead() or enemy.receiver.health < Tuning.max_health, "Issen damaged it")
	Engine.time_scale = 1.0
	# A press on a thrust that was sidestepped earns nothing.
	enemy = await _real_lancer(arena, player, results, issen)
	for i in 600:
		await physics_frame
		if enemy._locked:
			break
	player.motor.global_position += enemy._lane_dir.cross(Vector3.UP) * 1.2
	await _real_run(enemy, func() -> bool: return enemy._windup_len - enemy._timer <= 0.1, "dodge")
	for i in 30:
		await physics_frame
	_check(arena.grunts.size() <= 1, "no other enemy takes part (%d)" % arena.grunts.size())
	_check(issen.is_empty() and player.health == player.max_health and enemy.receiver.health == Tuning.max_health,
		"no Issen off a lane that misses (%s, %s)" % [issen, results])
	Engine.time_scale = 1.0
	arena.queue_free()
	await _frames(5)
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()

## A lone lancer in front of a settled, idle player in the middle of the arena.
func _real_lancer(arena: Node, player: Node3D, results: Array[String], issen: Array[String]) -> AshLancer:
	Engine.time_scale = 1.0
	for other: Node in arena.grunts.duplicate():
		arena.director.unregister(other)
		arena.despawn_enemy(other)
	arena._wave_timer = 1e9 # an emptied roster would otherwise bring the next wave
	for i in 120:
		await physics_frame
	player.health = player.max_health
	player.motor.global_position = Vector3(0, player.motor.global_position.y, 0)
	player.motor.facing = Vector3.FORWARD
	for i in 30:
		await physics_frame
	results.clear()
	issen.clear()
	return arena._spawn_grunt(SCENE, Vector3(0, 0, -5))

## Plays one thrust, pressing (and holding) `action` on the first windup tick where `when` is true.
func _real_run(enemy: AshLancer, when: Callable, action: String) -> void:
	var pressed := false
	var player: Node3D = enemy._player
	for i in 900:
		await physics_frame
		if action == "guard":
			var to: Vector3 = enemy.global_position - player.motor.global_position
			player.motor.facing = Vector3(to.x, 0.0, to.z).normalized()
		if not pressed and action != "" and enemy.state == AshGrunt.State.WINDUP and bool(when.call()):
			pressed = true
			_action(player, StringName(action), true)
			if action == "dodge":
				_action(player, &"dodge", false)
		if enemy.attacks_started > 0 and enemy.state in [AshGrunt.State.RECOVERY, AshGrunt.State.STAGGER, AshGrunt.State.DEAD]:
			break

func _action(player: Node3D, action: StringName, down: bool) -> void:
	for e in InputMap.action_get_events(action):
		var copy := e.duplicate() as InputEvent
		if copy is InputEventKey or copy is InputEventMouseButton:
			copy.set("pressed", down)
			player.collector.accept_input_event(copy)
			return
	_check(false, "no key or button bound to %s" % action)
