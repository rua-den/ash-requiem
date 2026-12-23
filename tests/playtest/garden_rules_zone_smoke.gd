extends SmokeBase
## Garden still zone with the real Kane, grunt and caster bolt: its timeline, projectiles held on the rim (swept, so
## no speed skips it), the blink before they fly, ordinary enemies at half speed, Kane untouched, delta x 60 and pause.

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const ZONE := preload("res://game/campaign/garden/rules/still_zone.tres")
const BOSS_ZONE := preload("res://game/campaign/garden/rules/still_zone_boss.tres")
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")

var _room: Node3D
var _player: Node3D


func _run() -> void:
	_room = ROOM.instantiate() as Node3D
	_room.with_boss = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(20)
	_numbers()
	await _timeline()
	await _arrows()
	await _bolts()
	await _enemies()
	await _clock()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("GARDEN_ZONE")


func _numbers() -> void:
	_check([ZONE.radius_m, ZONE.warn_ticks, ZONE.active_ticks, ZONE.crack_ticks, ZONE.enemy_speed_scale] == [5.0, 48.0, 180.0, 45.0, 0.5],
		"5 m, rim 48, holds 180, cracks 45, half speed")
	_check(ZONE.max_held == 2 and BOSS_ZONE.max_held == 5 and BOSS_ZONE.gap_degrees > 0.0, "two shots back in ordinary fights; five and a way out for the boss")


func _place(at: Vector3, facing := Vector3.LEFT) -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_room.place_player(at, facing)
	await _frames(30)
	_room.place_player(at, facing)
	await _frames(2)


func _zone(def: AshGardenZoneDef = ZONE) -> AshGardenStillZone:
	return AshGardenStillZone.spawn(_room, def, Vector3.ZERO)


func _shoot(def: AshGardenArrowDef = ARROW, from := Vector3(-9.0, 1.1, 0.0), dir := Vector3.RIGHT) -> AshGardenArrow:
	return AshGardenArrow.spawn(_room, def, from, dir, _player)


func _until_phase(zone: AshGardenStillZone, phase: AshGardenStillZone.Phase, limit := 400) -> int:
	var frames := 0
	while is_instance_valid(zone) and zone.phase != phase and frames < limit:
		await physics_frame
		frames += 1
	return frames


func _from_centre(node: Node3D) -> float:
	return Vector2(node.global_position.x, node.global_position.z).length()


func _timeline() -> void:
	await _place(Vector3(0.0, 0.0, 9.0))
	var zone := _zone()
	var warned: int = await _until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var held: int = await _until_phase(zone, AshGardenStillZone.Phase.CRACK)
	var cracked := 0
	while is_instance_valid(zone) and cracked < 100:
		await physics_frame
		cracked += 1
	_check(absi(warned - 48) <= 1 and absi(held - 180) <= 1 and absi(cracked - 45) <= 2, "timeline %d/%d/%d" % [warned, held, cracked])


func _arrows() -> void:
	await _place(Vector3(0.0, 0.0, 0.0))
	var zone := _zone()
	var health: float = _player.health
	var early := _shoot()
	await _frames(30)  # still only the rim
	_check(is_instance_valid(early) and not early.is_held() and _from_centre(early) < 4.0, "the warning rim holds nothing")
	early.clear()
	await _until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var nocked := _shoot(ARROW, Vector3(-5.0, 1.1, 0.0))
	await _frames(20)
	_check(is_instance_valid(nocked) and nocked.is_held() and _from_centre(nocked) > 4.99, "a shot nocked on the rim is held there")
	if is_instance_valid(nocked):
		nocked.clear()
	var arrow := _shoot()
	await _frames(40)
	_check(arrow.is_held() and absf(_from_centre(arrow) - 5.0) < 0.001, "stops on the rim (%.3f m)" % _from_centre(arrow))
	_check(AshGardenStillZone.is_held(arrow) and zone.held_count() == 1, "and says it is held")
	var heading := arrow.direction
	var flown := arrow.travelled_m
	await _frames(60)
	_check(arrow.travelled_m == flown and _player.health == health and not arrow.is_blinking(), "hangs without ageing or hurting")
	var fast := ARROW.duplicate() as AshGardenArrowDef
	fast.speed_mps = 3000.0  # 50 m a tick: both sides of the circle in one step
	var quick := _shoot(fast, Vector3(-9.0, 1.1, 0.4))
	await _frames(3)
	_check(is_instance_valid(quick) and quick.is_held() and absf(_from_centre(quick) - 5.0) < 0.001 and quick.global_position.x < 0.0,
		"a very fast shot is caught at the near rim")
	var third := _shoot(ARROW, Vector3(-9.0, 1.1, -0.8))
	await _frames(40)
	_check(not is_instance_valid(third) and zone.held_count() == 2, "an ordinary zone holds two; the next is snuffed")
	quick.clear()  # 3000 m/s would reach Kane first and leave him untouchable for the slow one
	await _until_phase(zone, AshGardenStillZone.Phase.CRACK)
	var blink := 0
	while arrow.is_held() and blink < 100:
		if not arrow.is_blinking():
			_check(false, "blinking through the whole crack")
			break
		await physics_frame
		blink += 1
	_check(absi(blink - 45) <= 2, "blinks 45 ticks before flying (%d)" % blink)
	var result := ""
	var seen: Array = []
	arrow.resolved.connect(func(reason: String) -> void: seen.append(reason))
	for i in 60:
		if not seen.is_empty():
			result = seen[0]
			break
		await physics_frame
	_check(result == "hit" and _player.health < health and heading == Vector3.RIGHT, "standing on the path at the crack is hit (%s)" % result)
	await _frames(20)


func _bolts() -> void:
	await _place(Vector3(0.0, 0.0, 0.0))
	var caster := CASTER.instantiate() as Node3D
	_room.add_child(caster)
	caster.position = Vector3(-9.0, 0.0, -9.0)
	caster.set_physics_process(false)
	caster.set("stable_id", 31)
	for speed: float in [8.5, 900.0]:
		await _place(Vector3(0.0, 0.0, 0.0))
		var zone := _zone()
		await _until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
		var health: float = _player.health
		var bolt := AshCasterBolt.spawn(_room, caster, _player, Vector3(-8.0, 0.0, 0.0), Vector3.RIGHT, caster.get("tuning"), 0.0)
		bolt.velocity = Vector3.RIGHT * speed
		await _frames(30)
		_check(is_instance_valid(bolt) and AshGardenStillZone.is_held(bolt) and absf(_from_centre(bolt) - 5.0) < 0.001,
			"a caster bolt at %.0f m/s waits on the rim" % speed)
		var life := bolt.life
		await _frames(30)
		_check(bolt.life == life and _player.health == health and bolt.velocity == Vector3.RIGHT * speed, "keeping its life and heading, harmless")
		await _until_phase(zone, AshGardenStillZone.Phase.CRACK)
		var frames := 0
		while is_instance_valid(bolt) and AshGardenStillZone.is_held(bolt) and frames < 100:
			await physics_frame
			frames += 1
		_check(absi(frames - 45) <= 2, "flies when the crack ends (%d)" % frames)
		if speed < 100.0:
			await _frames(60)
			_check(_player.health < health, "and hits Kane on its path")
		elif is_instance_valid(bolt):
			bolt.queue_free()
		await _frames(30)
	caster.queue_free()


## Walks a grunt for 30 frames from `at` toward Kane and returns how far it got.
func _grunt_walk(grunt: Node3D, at: Vector3) -> float:
	grunt.global_position = at
	grunt.set("state", AshGrunt.State.APPROACH)
	await _frames(30)
	return grunt.global_position.distance_to(at)


func _enemies() -> void:
	await _place(Vector3(0.0, 0.0, 10.0))
	var grunt := GRUNT.instantiate() as Node3D
	grunt.call("setup", _player, null, 41, 11.0)
	_room.add_child(grunt)
	var free: float = await _grunt_walk(grunt, Vector3(0.0, 0.0, -4.0))
	var zone := _zone()
	zone.enemy_provider = func() -> Array: return [grunt, _player]
	await _until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var slow: float = await _grunt_walk(grunt, Vector3(0.0, 0.0, -4.0))
	_check(absf(slow / free - 0.5) < 0.06, "a grunt inside walks at half speed (%.2f of %.2f m)" % [slow, free])
	_check((grunt.get("status") as EnemyStatus).speed_scale() == 0.5, "which also slows its windups")
	grunt.global_position = Vector3(-9.0, 0.0, -9.0)
	await _frames(2)
	_check((grunt.get("status") as EnemyStatus).speed_scale() == 1.0, "leaving restores it")
	grunt.global_position = Vector3(0.0, 0.0, -2.0)
	await _frames(2)
	zone.clear()
	await _frames(2)
	_check((grunt.get("status") as EnemyStatus).speed_scale() == 1.0, "so does the zone going")
	grunt.queue_free()
	var outside: float = await _kane_walk(false)
	var inside: float = await _kane_walk(true)
	_check(outside > 1.5 and absf(inside - outside) < 0.01, "Kane walks the same inside as out (%.3f, %.3f m)" % [inside, outside])


func _kane_walk(zoned: bool) -> float:
	await _place(Vector3(1.0, 0.0, 1.0))
	var zone: AshGardenStillZone = null
	if zoned:
		zone = _zone()
		zone.enemy_provider = func() -> Array: return [_player]
		await _until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var from: Vector3 = _player.motor.global_position
	_key(KEY_W, true)
	await _frames(30)
	_key(KEY_W, false)
	var walked: float = _player.motor.global_position.distance_to(from)
	if zone != null:
		zone.clear()
	await _frames(2)
	return walked


func _clock() -> void:
	await _place(Vector3(0.0, 0.0, 9.0))
	Engine.time_scale = 0.25
	await _frames(2)
	var zone := _zone()
	await _frames(100)
	var age := zone.age_ticks
	_check(absf(age - 25.0) < 0.6, "at time_scale 0.25 a hundred frames are 25 ticks (%.2f)" % age)
	paused = true
	await _frames(30)
	_check(zone.age_ticks == age, "pause holds the zone")
	paused = false
	Engine.time_scale = 1.0
	zone.clear()
	await _frames(3)
