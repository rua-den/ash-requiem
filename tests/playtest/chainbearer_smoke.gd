extends SmokeBase
## Chainbearer: driven tick by tick against a probe (brain, sweep, threat, every interruption, pool), then against the
## real Kane on a bare floor (each correct answer and each punishment, slow motion, pause).

const SCENE := preload("res://game/enemy/chainbearer/chainbearer.tscn")
const Tuning := preload("res://game/enemy/chainbearer/chainbearer_tuning.tres")
const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const DT := 1.0 / 60.0
const HIT := {"damage": 5.0, "style_event": "light_1"}
## The sweep points down the screen at Kane, so W walks into it, S away, A and D across.
const TOWARD := Vector3(0.7071068, 0.0, 0.7071068)

class ProbePlayer extends Node3D:
	var motor := Node3D.new()
	var attacks: Array[Dictionary] = []
	var outcome := "hit"
	var dead := false
	var on_attack := Callable()

	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)

	func is_dead() -> bool:
		return dead

	func receive_enemy_attack(attack: Dictionary) -> String:
		attacks.append(attack)
		if on_attack.is_valid():
			on_attack.call()
		return outcome

var _world: Node3D
var _hero: ProbePlayer
var _director: AshGruntDirector
var _arc_def: AshGardenLowArcDef = Tuning.arc
var _warn := int(Tuning.arc.warn_ticks)

func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_hero = ProbePlayer.new()
	_world.add_child(_hero)
	_director = AshGruntDirector.new()
	_director.set_physics_process(false)
	_world.add_child(_director)
	await _frames(2)
	_test_sweep()
	_test_shape()
	_test_crowding()
	_test_lesson()
	_test_exits()
	_test_outcomes()
	await _test_owner_clock()
	await _test_gone_mid_sweep()
	await _test_pool()
	await _test_start_guards()
	_world.queue_free()
	await process_frame
	await _test_real_player()
	_check(Engine.time_scale == 1.0, "time_scale is back to 1")
	_finish("CHAINBEARER_SMOKE")

# ---- helpers ----------------------------------------------------------------

func _make(at: Vector3, id: int = 2) -> AshChainbearer:
	var enemy: AshChainbearer = SCENE.instantiate()
	_world.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.setup(_hero, _director, id, 11.0)
	enemy.global_position = at
	return enemy

func _fresh(at := Vector3(0, 0, -5), player_at := Vector3(0, 0.9, 0)) -> AshChainbearer:
	_director.reset()
	_hero.motor.position = player_at
	_hero.attacks.clear()
	_hero.outcome = "hit"
	_hero.dead = false
	_hero.on_attack = Callable()
	return _make(at)

## Past its first sweep: the ordinary body.
func _taught(enemy: AshChainbearer) -> AshChainbearer:
	enemy._lesson_owed = false
	return enemy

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

## Sweep instances still running, anywhere in the game.
func _arcs(node: Node = root) -> int:
	var found := 1 if node is AshGardenLowArc and not node.is_queued_for_deletion() and (node as AshGardenLowArc).phase != AshGardenLowArc.Phase.DONE else 0
	for child in node.get_children():
		found += _arcs(child)
	return found

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---- brain and sweep --------------------------------------------------------

func _test_sweep() -> void:
	_check([_arc_def.inner_radius_m, _arc_def.outer_radius_m, _arc_def.angle_degrees, _arc_def.damage] == [1.8, 3.8, 150.0, 16.0]
		and _arc_def.resource_path == "res://game/campaign/garden/rules/low_arc_chainbearer.tres", "the sweep is the Garden's Chainbearer arc")
	var enemy := _fresh(Vector3(0, 0, -8))
	_check(enemy.receiver.health == Tuning.max_health and enemy.receiver.receiver_id == 2 and enemy.stable_id == 2, "health and stable_id")
	var telegraphed: Array[float] = []
	enemy.attack_telegraphed.connect(func(_e: Node, secs: float) -> void: telegraphed.append(secs))
	_check(_until(enemy, AshGrunt.State.WINDUP), "it commits to a sweep")
	var from := _flat(enemy.global_position, _hero.motor.position)
	_check(from <= Tuning.sweep_start_range and from >= Tuning.sweep_start_range - 0.1, "from the start range (%.2f m)" % from)
	_check(_director.has_token(enemy) and telegraphed.size() == 1 and is_equal_approx(telegraphed[0], _warn * DT), "one token, one telegraph")
	var arc := enemy.sweep_arc()
	_check(arc != null and _arcs() == 1 and not arc.auto_step and arc.global_position.is_equal_approx(enemy.global_position)
		and arc.facing.is_equal_approx(-enemy.global_transform.basis.z), "one fan at its feet, along its heading, stepped by it")
	_check(arc.get_child_count() == 0 and not enemy.telegraph.is_visible_in_tree(), "sweep draws no ground sector or overhead mark")
	var at := enemy.global_position
	var yaw := enemy.rotation.y
	_hero.motor.position += Vector3(1.0, 0, 0.3) # still covered; nothing follows the player
	var ticks := 0
	var cue := 0
	while enemy.state == AshGrunt.State.WINDUP and ticks < 200:
		var threat := enemy.get_threat()
		_check(threat["threatening"] and not threat["unblockable"], "windup reports a guardable threat")
		cue += 1 if threat["in_cue"] else 0
		_tick(enemy)
		ticks += 1
	_check(absi(ticks - _warn) <= 1 and absi(cue - roundi(Tuning.cue_seconds / DT)) <= 1, "warns %d ticks, cue %d" % [ticks, cue])
	_check(enemy.rotation.y == yaw and _flat(at, enemy.global_position) < 0.001, "the body neither turns nor moves")
	_check(_hero.attacks.size() == 1 and _hero.attacks[0]["damage"] == _arc_def.damage and _hero.attacks[0]["attacker_id"] == 2
		and _hero.attacks[0]["attacker"] == enemy and enemy.attacks_landed == 1 and enemy.last_attack_result == "hit", "one blow, with its owner named")
	_check(enemy.presentation_info()["attack"] == "combo_2" and not enemy.get_threat()["threatening"], "slice clip; no threat after the blow")
	ticks = 0
	while enemy.state != AshGrunt.State.CIRCLE and ticks < 200:
		_tick(enemy)
		ticks += 1
	_check(absi(ticks - roundi((Tuning.active_seconds + Tuning.recovery_seconds) / DT)) <= 2, "punish window (%d ticks)" % ticks)
	_check(_hero.attacks.size() == 1 and _arcs() == 0 and _director.attacker_count() == 0, "ends with no fan and no token")
	enemy.free()

## strike_contains, the threat, the drawn fan's own test and the blow agree; jump height takes the threat away.
func _test_shape() -> void:
	var wrong := 0
	var inside := 0
	var enemy := _fresh(Vector3(0, 0, -2.4))
	_until(enemy, AshGrunt.State.WINDUP)
	var forward := -enemy.global_transform.basis.z
	for radius: float in [1.0, 1.75, 1.85, 2.8, 3.75, 3.85]:
		for degrees: float in [-90.0, -76.0, -74.0, 0.0, 74.0, 76.0]:
			var point := enemy.global_position + forward.rotated(Vector3.UP, deg_to_rad(degrees)) * radius + Vector3.UP * 0.9
			_hero.motor.position = point
			var covered := enemy.sweep_arc().contains(point)
			inside += int(covered)
			wrong += int(covered != enemy.strike_contains(point) or covered != bool(enemy.get_threat()["threatening"]))
	_check(wrong == 0 and inside == 9, "shape, threat and strike_contains agree (%d wrong, %d inside)" % [wrong, inside])
	_hero.motor.position = enemy.global_position + forward * 2.6 + Vector3.UP * (0.9 + _arc_def.clear_height_m + 0.05)
	_check(not enemy.get_threat()["threatening"], "feet above the jump height are no threat")
	_until(enemy, AshGrunt.State.ACTIVE)
	_check(_hero.attacks.is_empty() and enemy.last_attack_result == "jump", "and are not hit")
	enemy.free()

func _test_crowding() -> void:
	var enemy := _taught(_fresh(Vector3(0, 0, -1.6)))
	_tick(enemy, 2)
	_check(enemy.get_state_label() == "retreat" and _director.attacker_count() == 0 and _arcs() == 0, "crowded, it backs off without sweeping")
	var ticks := 0
	while enemy.is_retreating() and ticks < 200:
		_tick(enemy)
		ticks += 1
	_check(ticks <= roundi(Tuning.retreat_seconds / DT) + 1, "one short burst (%d ticks)" % ticks)
	_hero.motor.position = enemy.global_position + Vector3(0, 0.9, 1.4)
	var at := enemy.global_position
	_tick(enemy, roundi(Tuning.retreat_rest_seconds / DT) - 4)
	_check(_flat(at, enemy.global_position) < 0.01 and enemy.attacks_started == 0, "then it stands, open to be hit")
	enemy.free()
	enemy = _taught(_fresh())
	_until(enemy, AshGrunt.State.CLOSE)
	_hero.motor.position = enemy.global_position + Vector3(0, 0.9, 1.5)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.CIRCLE and _director.attacker_count() == 0, "rushed while closing in, it gives the turn back")
	enemy.free()

## The first sweep of a life is shown whatever the player does with light blows; after it the body is as before.
func _test_lesson() -> void:
	var enemy := _fresh(Vector3(0, 0, -1.4)) # hugged, inside the fan's inner edge
	_tick(enemy, 2)
	_check(enemy.state == AshGrunt.State.WINDUP and not enemy.is_retreating() and _director.has_token(enemy), "hugged, the first turn still sweeps")
	_check(not enemy.get_threat()["threatening"], "and the player who stepped in is safe from it")
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.WINDUP and _arcs() == 1 and enemy.receiver.health == Tuning.max_health - 5.0,
		"a light hit hurts but does not stop it")
	_until(enemy, AshGrunt.State.ACTIVE)
	_check(enemy.last_attack_result == "miss" and _hero.attacks.is_empty(), "the blow falls, past the hugger")
	_until(enemy, AshGrunt.State.CIRCLE)
	_tick(enemy, 2)
	_check(enemy.is_retreating() and enemy.attacks_started == 1, "shown once, it gives ground to a hugger as before")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage({"damage": 5.0, "style_event": "heavy"})
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.HITSTUN and _arcs() == 0 and _director.attacker_count() == 0, "a heavy blow still stops the first sweep")
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.WINDUP, "which is then still owed")
	_until(enemy, AshGrunt.State.CIRCLE)
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage(HIT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.HITSTUN and _arcs() == 0, "later sweeps flinch from a light hit")
	enemy.free()
	enemy = _fresh(Vector3(0, 0, -1.6))
	enemy.tuning = Tuning.duplicate()
	(enemy.tuning as AshChainbearerTuning).first_sweep_forced = false
	_tick(enemy, 2)
	_check(enemy.get_state_label() == "retreat" and enemy.attacks_started == 0, "switched off in tuning, no forced sweep")
	enemy.free()

# ---- interruptions ----------------------------------------------------------

func _test_exits() -> void:
	var exits: Dictionary = {
		"hit": func(e: AshChainbearer) -> void:
			e.receiver.apply_damage(HIT)
			_tick(e),
		"stagger": func(e: AshChainbearer) -> void: e.stagger(1.0),
		"launch": func(e: AshChainbearer) -> void:
			e.receiver.apply_damage({"damage": 1.0, "style_event": "launcher", "launch_velocity_mps": Vector3(0, 9, 0)})
			_tick(e)
			_check(e.is_airborne(), "a launcher sends it airborne"),
		"grapple": func(e: AshChainbearer) -> void: e.grapple_response(_hero, {}),
		"death": func(e: AshChainbearer) -> void:
			e.receiver.apply_damage({"damage": 999.0, "style_event": "heavy"})
			_tick(e),
		"burn death": func(e: AshChainbearer) -> void:
			e.receiver.health = 0.5
			e.status.apply_burn(20.0, 1.0)
			e.status._physics_process(0.3)
			_tick(e),
		"park": func(e: AshChainbearer) -> void: e.park(),
		"reset": func(e: AshChainbearer) -> void: e.reset_for_reuse(),
		"removed": func(e: AshChainbearer) -> void: _world.remove_child(e),
	}
	for phase: int in [AshGrunt.State.WINDUP, AshGrunt.State.ACTIVE, AshGrunt.State.RECOVERY]:
		for exit_name: String in exits:
			var enemy := _taught(_fresh())
			_until(enemy, phase)
			var label := "%s during %s" % [exit_name, AshGrunt.State.keys()[phase]]
			var blows := _hero.attacks.size()
			_check(_director.has_token(enemy) and (phase != AshGrunt.State.WINDUP or _arcs() == 1), "mid-sweep: " + label)
			(exits[exit_name] as Callable).call(enemy)
			_check(_arcs() == 0 and _director.attacker_count() == 0 and not (enemy.is_inside_tree() and enemy.get_threat()["threatening"])
				and not enemy.telegraph.visible and _hero.attacks.size() == blows, "nothing left: " + label)
			enemy.free()
	# The blow's own signals end the attack: it must not carry on as if it were still swinging.
	for how: String in ["park", "die", "reset"]:
		var enemy := _fresh()
		_hero.on_attack = func() -> void:
			match how:
				"park": enemy.park()
				"die": enemy._die()
				"reset": enemy.reset_for_reuse()
		for i in 600:
			_tick(enemy)
			if not _hero.attacks.is_empty():
				break
		var wanted: int = AshGrunt.State.APPROACH if how == "reset" else AshGrunt.State.DEAD
		_check(enemy.state == wanted and _arcs() == 0 and _director.attacker_count() == 0,
			"%s from inside the blow is final (%s)" % [how, enemy.get_state_label()])
		enemy.free()

func _test_outcomes() -> void:
	var enemy := _fresh()
	_hero.outcome = "guard"
	_until(enemy, AshGrunt.State.RECOVERY)
	_check(_hero.attacks.size() == 1 and enemy.last_attack_result == "guard" and enemy.attacks_landed == 0, "a guarded sweep is one blocked blow")
	enemy.free()
	enemy = _fresh()
	_hero.outcome = "perfect_guard"
	_until(enemy, AshGrunt.State.STAGGER)
	_check(enemy.state == AshGrunt.State.STAGGER and _arcs() == 0 and _director.attacker_count() == 0, "Perfect Guard staggers it")
	var result := enemy.receive_issen("deflect", {"damage": 10.0, "posture": 50.0})
	_check(not result["killed"] and enemy.state == AshGrunt.State.HITSTUN and enemy.receiver.health == Tuning.max_health - 10.0, "Deflect Issen lands")
	enemy.free()
	enemy = _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	result = enemy.receive_issen("true", {"damage": 999.0})
	_check(result["killed"] and enemy.is_dead() and _arcs() == 0, "True Issen kills it mid-windup")
	enemy.free()

## Hitstop holds the fan, chill and a still zone slow it, in the body's own time.
func _test_owner_clock() -> void:
	var enemy := _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	_tick(enemy, 5)
	var age := enemy.sweep_arc().age_ticks
	enemy.receiver.request_feedback(0.1)
	await _frames(1)
	_tick(enemy, 10)
	_check(enemy.sweep_arc().age_ticks == age and enemy.state == AshGrunt.State.WINDUP, "the fan holds through hitstop")
	await _frames(12)
	_tick(enemy)
	_check(enemy.sweep_arc().age_ticks > age, "and goes on after it")
	enemy.free()
	for source: String in ["chill", "zone"]:
		enemy = _fresh()
		_until(enemy, AshGrunt.State.WINDUP)
		if source == "chill":
			enemy.status.apply_chill(0.5, 10.0)
		else:
			enemy.status.set_external_slow(&"zone", 0.5)
		var secs: float = enemy.get_threat()["seconds_to_strike"]
		var ticks := 0
		while enemy.state == AshGrunt.State.WINDUP and ticks < 300:
			_tick(enemy)
			ticks += 1
		_check(absi(ticks - 2 * _warn) <= 2 and absf(secs - 2.0 * _warn * DT) < 0.05, "%s: half speed, %d ticks, threat said %.2f s" % [source, ticks, secs])
		enemy.free()

# ---- leaving the world ------------------------------------------------------

func _test_gone_mid_sweep() -> void:
	for how: String in ["free", "queue_free"]:
		var enemy := _fresh()
		_until(enemy, AshGrunt.State.WINDUP)
		_tick(enemy, 10)
		_check(_arcs() == 1 and _director.attacker_count() == 1, "mid-windup before %s" % how)
		if how == "free":
			enemy.free()
		else:
			enemy.queue_free()
		await _frames(_warn + 5)
		_check(_arcs() == 0 and _director.attacker_count() == 0 and _hero.attacks.is_empty(), "%s mid-windup leaves no fan, token or blow" % how)

func _test_pool() -> void:
	_director.reset()
	var pool := AshEnemyPool.new(_world)
	var first: AshChainbearer
	var clean := true
	var nodes := 0
	for life in 20:
		var enemy: AshChainbearer = pool.acquire(SCENE)
		if first == null:
			first = enemy
		enemy.set_physics_process(false)
		_director.reset()
		_hero.motor.position = Vector3(0, 0.9, 0)
		_hero.attacks.clear()
		enemy.unpark(Vector3(0, 0, -2.4))
		enemy.setup(_hero, _director, 10 + life, 11.0)
		clean = clean and enemy == first and enemy.state == AshGrunt.State.APPROACH and enemy.alive and enemy.receiver.health == Tuning.max_health \
			and enemy.sweep_arc() == null and enemy._lesson_owed and not enemy.is_retreating() and enemy._retreat_rest == 0.0 \
			and enemy.attacks_started == 0 and not enemy._has_token and not enemy.telegraph.visible and enemy.status.speed_scale() == 1.0 and _arcs() == 0
		if life == 1:
			nodes = enemy.find_children("*", "", true, false).size()
		_until(enemy, AshGrunt.State.WINDUP)
		_tick(enemy, (life * 5) % (_warn + 20)) # leave it at a different point of the sweep every life
		match life % 4:
			0: enemy.park()
			1:
				enemy.receiver.apply_damage({"damage": 999.0, "style_event": "heavy"})
				_tick(enemy, roundi(Tuning.death_seconds / DT) + 3)
				clean = clean and not enemy.visible
			2:
				enemy.stagger(2.0)
				enemy.park()
			3:
				enemy.status.set_external_slow(&"zone", 0.5)
				enemy.park()
		if pool.free_count(SCENE) == 0:
			enemy.park()
			pool._park(SCENE, enemy)
		await process_frame
		clean = clean and _arcs() == 0 and _director.attacker_count() == 0
	_check(clean, "20 pooled lives start and end clean")
	_check(first.find_children("*", "", true, false).size() <= nodes, "no nodes pile up over the lives")
	first.free()

# ---- where a sweep may start ------------------------------------------------

func _test_start_guards() -> void:
	# Off screen: the director's view test, then the live camera when the arena gives none.
	var enemy := _fresh(Vector3(0, 0, -2.4))
	_director.ranged_view = func(_p: Vector3) -> bool: return false
	_tick(enemy, 200)
	_check(enemy.attacks_started == 0 and _arcs() == 0, "no sweep from off screen (arena view)")
	_director.ranged_view = Callable()
	enemy.free()
	var camera := Camera3D.new()
	_world.add_child(camera)
	camera.look_at_from_position(Vector3(0, 6, 8), Vector3(0, 6, 20))
	camera.current = true
	await _frames(2)
	enemy = _fresh(Vector3(0, 0, -2.4))
	_tick(enemy, 200)
	_check(enemy.attacks_started == 0, "no sweep from off screen (camera)")
	camera.look_at_from_position(Vector3(0, 6, 8), Vector3(0, 0, -2))
	await _frames(2)
	_check(_until(enemy, AshGrunt.State.WINDUP), "it sweeps once the camera sees it")
	enemy.free()
	camera.free()
	enemy = _fresh(Vector3(0, 0, -2.4), Vector3(0, 0.9 + Tuning.strike_height + 0.4, 0))
	_tick(enemy, 200)
	_check(enemy.attacks_started == 0, "no sweep at a player a level up")
	enemy.free()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(6, 3, 0.2)
	wall.add_child(shape)
	wall.position = Vector3(0, 1.5, -1.2)
	_world.add_child(wall)
	await physics_frame
	await physics_frame
	enemy = _fresh(Vector3(0, 0, -2.4))
	_tick(enemy, 200)
	_check(enemy.attacks_started == 0, "no sweep through a wall")
	enemy.free()
	wall.free()

# ---- the real Kane ----------------------------------------------------------

var _room: Node3D
var _player: Node3D
var _foes: Array[Node] = []
var _damage: Array[String] = []
var _issen: Array[String] = []

## Floor, camera and Kane with his chapter loadout: the Garden test room without its sky and its boss.
func _build_room() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	_room = Node3D.new()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(30, 1, 30)
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	_room.add_child(floor_body)
	root.add_child(_room)
	current_scene = _room
	var camera_rig := CAMERA.instantiate() as AshCombatCamera
	_room.add_child(camera_rig)
	var selector := AshTargetSelector.new()
	_room.add_child(selector)
	_player = PLAYER.instantiate() as Node3D
	_room.add_child(_player)
	camera_rig.bind_anchors(_player.motor, null, 0.0)
	_player.set_loadout(VeyrChapter.loadout())
	CharacterRegistry.apply_to(_player, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	_player.configure_targeting(selector, camera_rig, _foes)
	input_target = _player
	_director = AshGruntDirector.new()
	_room.add_child(_director)

func _place_player(at: Vector3) -> void:
	_player.motor.global_position = Vector3(at.x, AshPlayerAerial.STAND_HEIGHT, at.z)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = -TOWARD
	_player.motor.reset_physics_interpolation()

func _test_real_player() -> void:
	_build_room()
	_player.damaged.connect(func(r: Dictionary) -> void: _damage.append(String(r["outcome"])))
	_player.issen_performed.connect(func(kind: String, _t: Node) -> void: _issen.append(kind))
	await _frames(20)
	var far := Tuning.sweep_start_range # the worst start for stepping in and the worst for stepping back
	var out: Array = await _trial(far, Callable(), 0)
	_check(out == ["hit", 16.0], "standing still is hit for 16 (%s)" % str(out))
	out = await _trial(far, _hold(KEY_W), 21)
	_check(out == ["miss", 0.0], "walking in at 350 ms answers it (%s)" % str(out))
	out = await _trial(far, _hold(KEY_S), 15)
	_check(out[0] == "hit", "walking back at 250 ms is still hit (%s)" % str(out))
	for code: int in [KEY_A, KEY_D]:
		out = await _trial(far, _hold(code), 15)
		_check(out[0] == "hit", "walking aside is still hit (%s)" % str(out))
	out = await _trial(far, func() -> void: _tap(KEY_SPACE), 21)
	_check(out == ["jump", 0.0], "a jump at 350 ms clears it (%s)" % str(out))
	out = await _trial(far, func() -> void: _tap(KEY_F), _warn - 10)
	_check(out[1] == 0.0 and out[0] in ["dodge", "miss"], "a late dodge avoids it (%s)" % str(out))
	out = await _trial(far, func() -> void: _key(KEY_L, true), 6)
	_check(out[0] == "guard" and out[1] < 16.0, "a held guard blocks it (%s)" % str(out))
	out = await _trial(far, func() -> void: _key(KEY_L, true), _warn - 6)
	_check(out == ["perfect_guard", 0.0], "a late guard is a Perfect Guard (%s)" % str(out))
	_check(_foes[0].state == AshGrunt.State.STAGGER, "which staggers the real thing")
	# A dodge press inside the cue, standing in the fan: True Issen, and it is hurt.
	out = await _trial(far, func() -> void: _tap(KEY_F), _warn - 7)
	await _frames(40)
	var foe: AshGrunt = _foes[0]
	_check(_issen == ["true"] and out[1] == 0.0 and foe.receiver.health < Tuning.max_health, "True Issen answers the cue (%s %s)" % [_issen, out])
	_check(_arcs() == 0, "and its fan is gone")
	await _slow_and_pause()
	_clear_foes()
	_room.queue_free()
	await _frames(3)

func _clear_foes() -> void:
	for other: Node in _foes:
		other.free()
	_foes.clear()

func _real_foe(distance: float, id: int) -> AshChainbearer:
	var foe: AshChainbearer = SCENE.instantiate()
	_room.add_child(foe)
	foe.setup(_player, _director, id, 0.0)
	foe.global_position = -TOWARD * distance
	_foes.append(foe)
	_player.set_target_candidates(_foes)
	return foe

func _hold(code: int) -> Callable:
	return func() -> void: _key(code, true)

## A fresh chainbearer `distance` up-screen of Kane, one sweep; `answer` pressed `at_tick` frames after it starts.
## Returns [outcome, health lost].
func _trial(distance: float, answer: Callable, at_tick: int) -> Array:
	_clear_foes()
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_place_player(Vector3.ZERO)
	await _frames(20)
	_director.reset()
	var foe := _real_foe(distance, 41)
	foe.set_physics_process(false)
	_place_player(Vector3.ZERO)
	await _frames(2)
	_damage.clear()
	_issen.clear()
	var health: float = _player.health
	foe._begin_sweep(TOWARD)
	foe.set_physics_process(true)
	for frame in 400:
		if frame == at_tick and answer.is_valid():
			answer.call()
		await physics_frame
		if foe.state != AshGrunt.State.WINDUP:
			break
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	await _frames(2)
	return [foe.last_attack_result, health - _player.health]

func _slow_and_pause() -> void:
	var frames: Array[int] = []
	for scale: float in [1.0, 0.25]:
		_clear_foes()
		Engine.time_scale = 1.0
		_player.reset_player()
		_place_player(Vector3(0, 0, 8))
		var foe := _real_foe(2.4, 42)
		Engine.time_scale = scale
		await _frames(2)
		foe._begin_sweep(TOWARD)
		var count := 0
		while foe.state == AshGrunt.State.WINDUP and count < 400:
			if count == 10 and scale == 1.0:
				var age := foe.sweep_arc().age_ticks
				paused = true
				await _frames(20)
				_check(foe.sweep_arc() != null and foe.sweep_arc().age_ticks == age, "pause holds the fan")
				paused = false
			await physics_frame
			count += 1
		frames.append(count)
		Engine.time_scale = 1.0
	_check(absi(frames[0] - _warn) <= 2 and absi(frames[1] - 4 * _warn) <= 4, "time_scale 0.25 makes the warning four times as long (%s)" % str(frames))
