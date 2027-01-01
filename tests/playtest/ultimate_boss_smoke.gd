extends "res://tests/playtest/support/issen_arena_harness.gd"
## The Ultimate against every boss rule, through the real V press and each boss's own receiver: shields, plates,
## strings, gates, shells, wards, projections and surrenders answer it as they answer a swing. Boss brains are frozen
## (except Morthis, who runs in his own room) so each protected state holds while the strike lands.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/ultimate_boss_smoke.gd

const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")
const VARKHAN := preload("res://game/campaign/maps/map_two_boss.tscn")
const VEYR_BOSS := preload("res://game/campaign/veyr/logic/boss.tscn")
const BRAGOR := preload("res://game/campaign/bragor/boss/bragor.tscn")
const NERISSA := preload("res://game/campaign/nerissa/boss/nerissa.tscn")
const GHAROTH := preload("res://game/campaign/gharoth/boss/gharoth.tscn")
const AZRAKAR := preload("res://game/campaign/azrakar/boss/azrakar.tscn")
const MALACHAR := preload("res://game/campaign/throne/boss/malachar.tscn")
const CrownReceiver := preload("res://game/campaign/throne/boss/crown_receiver.gd")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const SOLDIER := preload("res://game/enemy/models/baked/guard.scn")
const MORTHIS_ROOM := preload("res://game/campaign/morthis/boss/test_room.tscn")
const GroveRun := preload("res://game/campaign/gharoth/logic/run.gd")
const GroveRoute := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Grove := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const GroveFloor := preload("res://game/campaign/gharoth/route/grove_floor.gd")

var _home := Vector3.ZERO
var _signals := 0


func _run() -> void:
	IsolatedUserConfig.begin("ultimate_boss")
	await _open_arena(&"katana", 7)
	for enemy: Node in _arena.get("grunts").duplicate():
		_arena.call("despawn_enemy", enemy)
	await _frames(4)
	_home = Vector3(0, _player.motor.global_position.y, 0)
	await _veyr_and_varkhan()
	await _bragor()
	await _nerissa()
	await _gharoth_shell()
	await _nocthar()
	await _azrakar()
	await _malachar()
	await _kagari()
	await _close_arena()
	await _morthis()
	await _gharoth_feeders()
	IsolatedUserConfig.end()
	_finish("ULTIMATE_BOSS_SMOKE")


## One full Ultimate from `at`, with `before_tick` re-asserting a timed state until it is over.
func _ultimate(at: Vector3 = Vector3.INF, before_tick := Callable()) -> void:
	_player.reset_player()
	_player.motor.global_position = _home if at == Vector3.INF else at
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_player.motor.reset_physics_interpolation()
	await _frames(8)
	_player.demon_energy.add(1000.0)
	_key(KEY_V, true)
	_key(KEY_V, false)
	var started := false
	for i in 80:
		if before_tick.is_valid():
			before_tick.call()
		await physics_frame
		started = started or _player.get_state_label() == "attack:ultimate_heavy_spin"
	_check(started, "the Ultimate started (%s)" % _player.get_state_label())


## A boss from the arena's pool, frozen 1.8 m ahead and facing the player.
func _boss(scene: PackedScene) -> AshGrunt:
	var boss := _arena.call("_spawn_grunt", scene, Vector3(0.0, 0.0, -1.8)) as AshGrunt
	boss.set_physics_process(false)
	boss.rotation.y = PI
	await _frames(4)
	return boss


## Delivers the queued reactions a frozen boss would have taken on its own tick.
func _settle(boss: Node, reaction: StringName = &"_on_hit") -> void:
	boss.get_node("HitReceiver").drain_reactions(Callable(boss, reaction))


func _drop(boss: Node) -> void:
	_arena.call("despawn_enemy", boss)
	await _frames(4)


func _veyr_and_varkhan() -> void:
	var shield: AshGrunt = await _boss(SHIELD)
	var receiver := shield.receiver
	var health := receiver.health
	await _ultimate()
	_settle(shield)
	_check(receiver.health == health and receiver.last_event.get("shield_blocked", false), "Veyr's raised shield blocks it from the front (%.0f -> %.0f)" % [health, receiver.health])
	shield.rotation.y = 0.0 # his back to Kane
	await _ultimate()
	_settle(shield)
	_check(receiver.health < health and receiver.hit_count == 2, "from behind it lands once")
	await _drop(shield)
	for scene: PackedScene in [VARKHAN, VEYR_BOSS]:
		var boss: AshGrunt = await _boss(scene)
		var before := boss.receiver.health
		await _ultimate()
		_settle(boss)
		_check(boss.receiver.hit_count == 1 and before - boss.receiver.health <= 90.0 and not boss.is_dead(),
			"%s takes one ordinary heavy hit, no more (%.0f of %.0f)" % [boss.name, before - boss.receiver.health, before])
		await _drop(boss)


func _bragor() -> void:
	var boss: AshGrunt = await _boss(BRAGOR)
	var receiver := boss.receiver
	var health := receiver.health
	await _ultimate()
	_settle(boss)
	_check(receiver.health == health and boss.plates_left == 3, "closed plates: no health and no plate (%d)" % boss.plates_left)
	var open := func() -> void:
		boss.state = AshGrunt.State.RECOVERY
		boss._timer = 0.0
	await _ultimate(Vector3.INF, open)
	_settle(boss)
	_check(receiver.health == health and boss.plates_left == 2, "an open seam sheds exactly one plate (%d)" % boss.plates_left)
	await _ultimate(Vector3.INF, open)
	_settle(boss)
	_check(boss.plates_left == 2, "one plate per opening, a second Ultimate takes no other (%d)" % boss.plates_left)
	boss.plates_left = 0
	receiver.health = 10.0
	_signals = 0
	boss.subdued.connect(func(_b: Node) -> void: _signals += 1)
	await _ultimate()
	_settle(boss)
	_check(boss.yielded and _signals == 1 and not receiver.enabled, "exposed, it subdues him once")
	var hits := receiver.hit_count
	await _ultimate()
	_check(receiver.hit_count == hits and _signals == 1, "a yielded smith is not struck again")
	await _drop(boss)


func _nerissa() -> void:
	var boss: AshGrunt = await _boss(NERISSA)
	var receiver := boss.receiver
	var health := receiver.health
	boss.shelter()
	await _ultimate()
	_check(receiver.health == health and receiver.hit_count == 0, "her memory and reflection cannot be struck")
	boss.reveal(Vector3(0.0, 0.0, -1.8))
	boss.set_physics_process(false)
	await _frames(3)
	await _ultimate()
	_settle(boss)
	_check(receiver.health < health and receiver.hit_count == 1, "the true step takes one hit")
	receiver.health = 5.0
	_signals = 0
	boss.yielded.connect(func(_b: Node) -> void: _signals += 1)
	await _ultimate()
	_settle(boss)
	await _ultimate()
	_check(boss.subdued and _signals == 1 and not receiver.enabled, "she yields once")
	await _drop(boss)


func _gharoth_shell() -> void:
	var boss: AshGrunt = await _boss(GHAROTH)
	var receiver := boss.receiver
	var health := receiver.health
	var feeds: Array[StringName] = [&"wheel"]
	boss.shell(false, feeds)
	await _ultimate()
	_check(receiver.health == health and receiver.hit_count == 0, "a closed shell takes nothing")
	feeds.clear()
	boss.shell(true, feeds)
	boss.set_physics_process(false)
	await _frames(3)
	await _ultimate()
	_settle(boss)
	_check(receiver.health < health and receiver.hit_count == 1, "the open shell takes one hit")
	receiver.health = 5.0
	_signals = 0
	boss.yielded.connect(func(_b: Node) -> void: _signals += 1)
	await _ultimate()
	_settle(boss)
	await _ultimate()
	_check(boss.subdued and _signals == 1 and not receiver.enabled, "Gharoth is subdued once")
	await _drop(boss)


func _nocthar() -> void:
	var watch := Watch.new()
	_arena.add_child(watch)
	watch.setup(_player, 3)
	watch.begin(false)
	var real: int = watch.real_slot
	var fake := (real + 1) % 3
	var other := (real + 2) % 3
	var near := Vector3(0.0, 0.0, -1.5)
	watch.forms[real].global_position = near
	watch.forms[fake].global_position = Vector3(2.6, 0.0, 0.0)
	watch.forms[other].global_position = Vector3(-2.8, 0.0, 0.0)
	await _frames(6)
	var full: float = watch.pool.health
	_signals = 0
	watch.yielded.connect(func() -> void: _signals += 1)
	await _ultimate()
	_check(watch.pool.health < full and watch.correct == 1 and watch.mistaken == 0, "nearest real body: one paid hit, copies untouched (%.0f of %.0f)" % [full - watch.pool.health, full])
	watch.forms[real].global_position = Vector3(0.0, 0.0, -3.2)
	watch.forms[fake].global_position = near
	await _frames(6)
	var left: float = watch.pool.health
	await _ultimate()
	_check(watch.pool.health == left and watch.correct == 1 and watch.mistaken == 1, "nearest copy: one miss, no damage and no credit, the real one is not searched out (%d)" % watch.mistaken)
	for form in watch.forms:
		form.dark()
	await _ultimate()
	_check(watch.pool.health == left and watch.mistaken == 1, "dark forms cannot be struck")
	for i in 3:
		watch.forms[i].relight(i == real)
	watch.forms[real].global_position = near
	watch.forms[fake].global_position = Vector3(2.6, 0.0, 0.0)
	await _frames(6)
	await _ultimate()
	await _ultimate()
	_check(watch.finished and _signals == 1 and watch.pool.health <= 0.0, "the keeper yields once")
	watch.queue_free()
	await _frames(4)


func _azrakar() -> void:
	var boss: AshGrunt = await _boss(AZRAKAR)
	var receiver := boss.receiver
	_signals = 0
	boss.surrendered.connect(func(_b: Node) -> void: _signals += 1)
	await _ultimate()
	_settle(boss, &"_received")
	_check(receiver.hit_count == 1 and not boss.yielded, "one Ultimate does not end a full keeper")
	await _ultimate()
	_settle(boss, &"_received")
	_check(not boss.yielded, "nor do two")
	await _ultimate()
	_settle(boss, &"_received")
	_check(boss.yielded and _signals == 1 and not receiver.enabled and not boss.is_dead(), "he surrenders, alive, once")
	var hits := receiver.hit_count
	var soldier := SOLDIER.instantiate() as Node3D # the rescue's unarmed man, as mercy.gd stands him
	_arena.add_child(soldier)
	soldier.global_position = Vector3(1.2, 0.0, 0.0)
	var health: float = receiver.health
	await _ultimate()
	_check(receiver.hit_count == hits and receiver.health == health and _player.melee_hitbox.last_events.is_empty()
		and soldier.find_children("*", "Hurtbox", true, false).is_empty(), "a surrendered keeper and the soldier cannot be struck")
	soldier.queue_free()
	await _drop(boss)


func _malachar() -> void:
	var boss: AshGrunt = await _boss(MALACHAR)
	var receiver := boss.receiver
	var stone := CrownReceiver.stone_health()
	_signals = 0
	boss.stone.connect(func(_b: Node) -> void: _signals += 1)
	receiver.health = stone + 6.0
	await _ultimate()
	_settle(boss)
	_check(receiver.health == stone and not boss.submitted, "the human duel stops at the stone, the blow cannot reach the crown (%.0f)" % receiver.health)
	boss.set_wings()
	boss.set_physics_process(false)
	await _frames(4)
	var hits := receiver.hit_count
	await _ultimate()
	_check(receiver.hit_count == hits and receiver.health == stone, "outside the ward's window nothing lands")
	boss.submitted_crown.connect(func(_b: Node) -> void: _signals += 100)
	boss.set_window(true)
	await _ultimate()
	boss.set_window(false) # delivers the queued contact, as the ward does on closing
	_check(receiver.hit_count == hits + 1 and boss.submitted and _signals == 100 and not receiver.enabled, "one hit in the open window, the crown is yielded once")
	await _drop(boss)


func _kagari() -> void:
	var boss := KAGARI.instantiate() as AshGardenKagari
	boss.setup(_player, _arena.get("director"), 940, 0.0, Vector3.ZERO)
	_arena.add_child(boss)
	boss.auto_attack = false
	boss.set_physics_process(false)
	boss.global_position = Vector3(0.0, 0.0, -1.8)
	await _frames(6)
	var receiver := boss.receiver
	var gates := receiver as AshGardenKagariReceiver
	var floor_health := gates.floor_health
	receiver.health = floor_health + 5.0
	await _ultimate()
	_check(receiver.health == floor_health and gates.immune, "her gate drops the excess, no phase is skipped (%.0f, gate %.0f)" % [receiver.health, floor_health])
	var hits := receiver.hit_count
	await _ultimate()
	_check(receiver.hit_count == hits and receiver.health == floor_health, "nothing lands while she is behind it")
	boss.queue_free()
	await _frames(4)


func _morthis() -> void:
	var room := MORTHIS_ROOM.instantiate() as Node3D
	room.with_boss = false
	root.add_child(room)
	current_scene = room
	_player = room.player
	input_target = _player
	await _frames(8)
	var boss: AshMorthis = room.add_boss()
	boss.auto_attack = false
	room.place_player(Vector3(0, 0, -3))
	boss.begin()
	await _frames(100)
	var bodies: Array = boss.strung_bodies()
	_check(bodies.size() == 2 and boss.is_protected(), "Morthis stands behind two strings (%d)" % bodies.size())
	for i in bodies.size():
		bodies[i].practice_dummy = true
		bodies[i].global_position = Vector3(-8.0 + 16.0 * i, 0, 4.0)
	var receiver := boss.receiver
	var health := receiver.health
	var at := Vector3(0, _player.motor.global_position.y, -3.2)
	await _ultimate(at)
	_check(receiver.health == health, "strung, he takes nothing")
	for body: Node3D in bodies:
		body.let_go()
	await _frames(10)
	var gate: float = (receiver as AshGardenKagariReceiver).floor_health
	receiver.health = gate + 5.0
	await _ultimate(at)
	_check(receiver.health == gate and boss.phase == 2, "the half-health gate holds and opens phase two (%.0f, phase %d)" % [receiver.health, boss.phase])
	await _frames(240)
	for body: Node3D in boss.strung_bodies():
		body.practice_dummy = true
		if body.uncuttable:
			body.global_position = Vector3(1.6, 0, -3.2)
		else:
			body.let_go()
	await _frames(20)
	var held: Node3D = null
	for body: Node3D in boss.strung_bodies():
		if body.uncuttable:
			held = body
	_check(held != null, "plate 0730 is strung in phase two")
	await _ultimate(at)
	_check(held != null and not held.is_dead() and held.receiver.health >= 1.0, "it slackens 0730 and cannot cut her string")
	await _frames(30)
	_check(not boss.is_protected() and not (receiver as AshGardenKagariReceiver).immune, "only 0730's string is left: he can be struck")
	receiver.health = 5.0
	await _ultimate(at)
	await _frames(20)
	_check(boss.state == AshMorthis.State.LAST_KNOT and boss.alive and not boss.is_dead(), "at no health the last knot holds (state %d)" % boss.state)
	var hits := receiver.hit_count
	await _ultimate(at)
	_check(receiver.hit_count == hits and boss.state == AshMorthis.State.LAST_KNOT and held != null and not held.is_dead(),
		"the knot is not struck through: only her arrow opens it")
	boss.knot_cut()
	_signals = 0
	boss.subdued.connect(func(_b: Node) -> void: _signals += 1)
	await _frames(4)
	await _ultimate(at)
	await _frames(20)
	_check(boss.state == AshMorthis.State.SUBDUED and _signals == 1, "the closing blow subdues him once (state %d)" % boss.state)
	input_target = null
	room.queue_free()
	await _frames(4)


## The real grove route: its knots are world objects the Ultimate touches like a swing.
func _grove(path: String, rooms: int) -> Array:
	var run := GroveRun.new(path)
	run.start_new()
	if rooms == 2:
		run.clear_demo()
		run.claim_guard(0)
		run.claim_guard(1)
		run.free_first_cart()
	GharothChapter.run = run
	var arena := (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	await _frames(8)
	var route := GroveRoute.new(arena, 8)
	arena._campaign_route = route
	route.build_art()
	route.place_player(arena.player.motor)
	route.start()
	_player = arena.player
	input_target = _player
	await _frames(18)
	return [arena, route]


func _gharoth_feeders() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var path := "user://ultimate-grove-%d.cfg" % OS.get_process_id()
	var built: Array = await _grove(path, 0)
	var arena: Node3D = built[0]
	var route: GroveRoute = built[1]
	var a: Vector3 = GroveFloor.DEMOS[&"demo_a"]
	var b: Vector3 = GroveFloor.DEMOS[&"demo_b"]
	var mid := a.lerp(b, 0.5)
	_check(a.distance_to(b) < 8.0, "both demonstration knots can be in reach (%.1f m apart)" % a.distance_to(b))
	await _ultimate(Vector3(mid.x, _player.motor.global_position.y, mid.z))
	_check(route._demo_hit.size() == 1, "one Ultimate answers one demonstration knot, not both (%d)" % route._demo_hit.size())
	arena.queue_free()
	await _frames(4)
	DirAccess.remove_absolute(path)

	built = await _grove(path, 2)
	arena = built[0]
	route = built[1]
	_player.motor.global_position = Grove.CART_START + Vector3(2.0, _player.motor.global_position.y, -1.0) # walking in starts the pull
	await _frames(12)
	_check(route.cart_running and is_instance_valid(route.boss) and not route.boss.exposed, "the meadow cart runs with the shell closed")
	if not is_instance_valid(route.boss):
		return
	var health: float = route.boss.receiver.health
	var between: Vector3 = Grove.ROOTS[Grove.WHEEL].lerp(Grove.ROOTS[Grove.FLANK], 0.5)
	await _ultimate(Vector3(between.x, _player.motor.global_position.y, between.z))
	_check(route.cuts.has(Grove.WHEEL) and route.cuts.has(Grove.FLANK) and not route.cuts.has(Grove.HIGH), "it severs the two sword feeders in reach, never the high one (%s)" % str(route.cuts.keys()))
	_check(not route.boss.exposed and route.boss.receiver.health == health and route.run.rooms == 2, "the shell stays closed until her arrow takes the third")
	input_target = null
	arena.queue_free()
	await _frames(4)
	DirAccess.remove_absolute(path)
