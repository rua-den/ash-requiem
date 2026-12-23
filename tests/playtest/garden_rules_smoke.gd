extends SmokeBase
## The three Garden rules on their own: whip arc, hung shot, still field. The real player's answers to them are in
## garden_room_smoke.gd.

const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER_TUNING := preload("res://game/enemy/caster/caster_tuning.tres")

class StubPlayer:
	extends Node3D
	var motor := Node3D.new()
	var attacks: Array[Dictionary] = []
	var answer := "hit"

	func _init() -> void:
		add_child(motor)

	func receive_enemy_attack(attack: Dictionary) -> String:
		attacks.append(attack)
		return answer

var _world: Node3D
var _player: StubPlayer
var _caster: AshTargetCandidate
var _pool: AshHungShotPool
var _field: AshStillField


func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_player = StubPlayer.new()
	_world.add_child(_player)
	_caster = preload("res://tests/playtest/support/issen_stub_enemy.gd").new()
	_caster.stable_id = 7
	_caster.position = Vector3(40, 0, 40)
	_world.add_child(_caster)
	_pool = AshHungShotPool.new()
	_world.add_child(_pool)
	_field = AshStillField.new()
	_world.add_child(_field)
	_place(Vector3(100, 0, 100))
	await _frames(2)
	_arc()
	await _hung()
	await _rim()
	await _clock()
	await _enemies()
	await _clearing()
	_world.queue_free()
	await process_frame
	_finish("GARDEN_RULES_SMOKE")


## The player's origin rides 0.9 m above the floor it stands on.
func _place(feet: Vector3) -> void:
	_player.motor.global_position = feet + Vector3.UP * 0.9


func _fire(from: Vector3, dir: Vector3, speed := 10.0) -> AshHungShot:
	return _pool.fire(from, dir, speed, 12.0, 3.0, 1, _caster, _player)


func _arc() -> void:
	var arc := AshWhipArc.new()
	_world.add_child(arc)
	arc.setup(1.4, 4.8, 150.0)
	var origin := Vector3(2, 0, -3)
	for i: int in 8:
		var aim := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		arc.arm(origin, aim)
		var at := func(distance: float, degrees: float) -> Vector3:
			return origin + aim.rotated(Vector3.UP, deg_to_rad(degrees)) * distance
		var tag := "heading %d " % (i * 45)
		_check(arc.contains(at.call(3.0, 0.0)), tag + "hits in front")
		_check(arc.contains(at.call(4.6, 0.0)), tag + "hits a target that retreats within it")
		_check(arc.contains(at.call(3.0, 70.0)) and arc.contains(at.call(3.0, -70.0)), tag + "hits a sidestep")
		_check(not arc.contains(at.call(1.2, 0.0)) and not arc.contains(at.call(1.2, 60.0)), tag + "misses a step inside")
		_check(not arc.contains(at.call(5.0, 0.0)), tag + "misses past the reach")
		_check(not arc.contains(at.call(3.0, 80.0)) and not arc.contains(at.call(3.0, 180.0)), tag + "misses outside the angle")
		_check(not arc.contains(at.call(3.0, 0.0) + Vector3.UP * 0.8), tag + "misses a jump")
		var warned: AABB = (arc.get_child(0) as MeshInstance3D).global_transform * (arc.get_child(0) as MeshInstance3D).get_aabb()
		_check(warned.grow(0.05).has_point(at.call(4.6, 40.0) + Vector3.UP * 0.04), tag + "draws where it hits")
	arc.clear()
	_check(not arc.contains(origin + Vector3(0, 0, 3)) and not arc.visible, "a cleared arc hits nothing")
	arc.queue_free()


func _hung() -> void:
	var shot := _fire(Vector3.ZERO, Vector3(1, 0, 1))
	await _frames(6)
	shot.hold()
	var at := shot.global_position
	var velocity := shot.velocity
	var life := shot.life
	_place(Vector3(at.x, 0, at.z))
	await _frames(90)
	_check(shot.global_position == at and shot.velocity == velocity and is_equal_approx(shot.life, life), "hanging keeps place, direction and life")
	_check(_player.attacks.is_empty(), "a hanging shot is harmless to a player standing in it")
	_check(_pool.hung_count() == 1, "hung shots are counted apart")
	_place(Vector3(at.x + 3.0, 0, at.z - 3.0)) # off the line: it must not re-aim
	shot.release()
	await _frames(43)
	_check(shot.state == AshHungShot.State.FLASH and shot.global_position == at, "it blinks before it moves")
	await _frames(4)
	_check(shot.state == AshHungShot.State.FLYING, "and flies after 45 ticks")
	await _frames(3)
	_check(shot.velocity == velocity and (shot.global_position - at).normalized().dot(velocity.normalized()) > 0.999, "never re-aimed")
	shot.clear()
	shot = _fire(Vector3.ZERO, Vector3.RIGHT)
	_place(Vector3(2, 0, 0))
	shot.hang(60.0)
	await _frames(58)
	_check(shot.is_hung() and _player.attacks.is_empty(), "hang(60) hangs for 60 ticks")
	await _frames(20)
	_check(_player.attacks.size() == 1 and not shot.is_active(), "it hurts only after release")
	_check(_player.attacks[0].get("attacker") == _caster and _player.attacks[0].get("attacker_id") == 7 and _player.attacks[0].get("projectile") == true, "bolt hit contract")
	_player.attacks.clear()
	_player.answer = "dodge"
	shot = _fire(Vector3.ZERO, Vector3.RIGHT)
	await _frames(30)
	_check(_player.attacks.size() == 1 and shot.is_active() and shot.global_position.x > 3.0, "i-frames let it pass, once")
	_player.answer = "hit"
	_player.attacks.clear()
	_pool.clear()
	shot = _fire(Vector3.ZERO, Vector3.RIGHT, 600.0)
	await _frames(2)
	_check(_player.attacks.size() == 1, "a fast shot cannot step over the player")
	_player.attacks.clear()
	_pool.clear()
	_place(Vector3(100, 0, 100))
	for i: int in AshGardenRules.TUNING.pool_size:
		_check(_fire(Vector3(0, 0, i), Vector3.RIGHT) != null, "pool slot %d" % i)
	_check(_fire(Vector3.ZERO, Vector3.RIGHT) == null and _pool.get_child_count() == AshGardenRules.TUNING.pool_size, "a full pool refuses, never grows")
	_fire(Vector3.ZERO, Vector3.RIGHT)
	_pool.clear_volley(1)
	_check(_pool.active_count() == 0, "one Deflect clears the volley")


func _rim() -> void:
	_field.arm(Vector3.ZERO, Vector3.BACK)
	var early := _fire(Vector3(-12, 0, 0), Vector3.RIGHT, 40.0)
	await _frames(20)
	_check(not early.is_hung() and early.global_position.x > 0.0, "the warning rim stops nothing")
	_pool.clear()
	await _frames(32)
	_check(_field.state == AshStillField.State.ACTIVE, "active after 48 ticks")
	var fast := _fire(Vector3(-12, 0, 0), Vector3.RIGHT, 3000.0) # crosses the whole field in one step
	var bolt := AshCasterBolt.spawn(_world, _caster, _player, Vector3(0, 0, -6.0), Vector3.BACK, CASTER_TUNING, 0.0)
	await _frames(20)
	_check(fast.is_hung() and absf(fast.global_position.x + _field.radius) < 0.01, "a fast shot stops on the rim (x=%.3f)" % fast.global_position.x)
	_check(is_instance_valid(bolt) and absf(bolt.global_position.z + _field.radius) < 0.01, "a caster bolt stops on the rim")
	var bolt_life := bolt.life
	await _frames(30)
	_check(is_equal_approx(bolt.life, bolt_life), "a held bolt keeps its life")
	_check(_field.held_count() == 2, "both held")
	while _field.state != AshStillField.State.CRACK:
		await physics_frame
	await _frames(2)
	_check(fast.state == AshHungShot.State.FLASH, "cracking blinks the hung shots")
	while _field.state != AshStillField.State.OFF:
		await physics_frame
	await _frames(3)
	_check(fast.global_position.x > -_field.radius and not fast.is_hung(), "they fly on when it breaks, straight through")
	_check(is_instance_valid(bolt) and bolt.global_position.z > -_field.radius, "the bolt too")
	bolt.queue_free()
	_pool.clear()
	_player.attacks.clear()
	_check(_field.in_gap(Vector3.BACK * 5.0) == false, "no gap once off")


## Scaled seconds from arm to end, and the ticks it took.
func _length() -> Array:
	var seconds := 0.0
	var ticks := 0
	_field.arm(Vector3.ZERO, Vector3.BACK)
	while _field.state != AshStillField.State.OFF:
		await physics_frame
		seconds += _field.get_physics_process_delta_time()
		ticks += 1
	return [seconds, ticks]


func _clock() -> void:
	var normal := await _length()
	Engine.time_scale = 0.25
	var slow := await _length()
	Engine.time_scale = 1.0
	var want := (48.0 + 180.0 + 45.0) / 60.0
	_check(absf(float(normal[0]) - want) < 0.04, "273 ticks long (%.3f s)" % normal[0])
	_check(absf(float(slow[0]) - float(normal[0])) < 0.04, "same scaled length at 0.25 (%.3f s)" % slow[0])
	_check(absf(float(slow[1]) / float(normal[1]) - 4.0) < 0.1, "stretched four times in real ticks (%d vs %d)" % [slow[1], normal[1]])
	_field.arm(Vector3.ZERO, Vector3.BACK)
	var shot := _fire(Vector3(20, 0, 20), Vector3.RIGHT)
	shot.hang(60.0)
	await _frames(10)
	var age := _field.age
	paused = true
	await _frames(120)
	_check(is_equal_approx(_field.age, age) and shot.state == AshHungShot.State.HUNG, "pause adds nothing")
	paused = false
	await _frames(2)
	_check(_field.age > age, "and time resumes")
	AshGardenRules.clear_all(self)


func _enemies() -> void:
	var grunt := GRUNT.instantiate() as AshGrunt
	_world.add_child(grunt)
	grunt.setup(_player, null, 21, 0.0)
	_place(Vector3(30, 0, 0))
	grunt.global_position = Vector3.ZERO
	await _frames(5)
	var from := grunt.global_position
	await _frames(20)
	var free_step := grunt.global_position.distance_to(from)
	grunt.global_position = Vector3(-4, 0, 0)
	_field.arm(Vector3.ZERO, Vector3.BACK)
	await _frames(55)
	grunt.global_position = Vector3(-4, 0, 0)
	await _frames(2)
	from = grunt.global_position
	await _frames(20)
	var held_step := grunt.global_position.distance_to(from)
	_check(free_step > 0.3 and absf(held_step / free_step - 0.5) < 0.05, "an ordinary enemy walks at half speed (%.2f / %.2f m)" % [held_step, free_step])
	grunt.global_position = Vector3(-8, 0, 0)
	await _frames(2)
	_check(is_equal_approx(grunt.status.speed_scale(), 1.0), "full speed again outside")
	grunt.global_position = Vector3(-3, 0, 0)
	await _frames(2)
	_check(is_equal_approx(grunt.status.speed_scale(), 0.5), "slow again inside")
	_field.clear()
	_check(is_equal_approx(grunt.status.speed_scale(), 1.0), "clearing frees enemies")
	grunt.set_meta(AshStillField.EXEMPT_META, true)
	_field.arm(Vector3.ZERO, Vector3.BACK)
	grunt.global_position = Vector3(-3, 0, 0)
	await _frames(55)
	_check(is_equal_approx(grunt.status.speed_scale(), 1.0), "a boss is never slowed")
	_field.clear()
	grunt.queue_free()


func _clearing() -> void:
	var arc := AshWhipArc.new()
	_world.add_child(arc)
	arc.setup(1.4, 4.8, 150.0)
	arc.arm(Vector3.ZERO, Vector3.BACK)
	_field.arm(Vector3.ZERO, Vector3.BACK)
	await _frames(50)
	var held := _fire(Vector3(-8, 0, 0), Vector3.RIGHT, 40.0)
	await _frames(10)
	_check(held.is_hung(), "one shot held before the clear")
	var timed := _fire(Vector3(20, 0, 0), Vector3.RIGHT)
	timed.hang(60.0)
	var bolt := AshCasterBolt.spawn(_world, _caster, _player, Vector3(0, 0, -5.5), Vector3.BACK, CASTER_TUNING, 0.0)
	await _frames(10)
	AshGardenRules.clear_all(self)
	await _frames(2)
	_check(_pool.active_count() == 0 and _field.held_count() == 0 and _field.state == AshStillField.State.OFF, "nothing left after clear")
	_check(not arc.visible and not _field.visible and not held.visible and not timed.visible, "nothing left to see")
	_check(not held.is_physics_processing() and not _field.is_physics_processing(), "nothing left running")
	_check(not is_instance_valid(bolt), "held bolts are removed")
	arc.queue_free()
