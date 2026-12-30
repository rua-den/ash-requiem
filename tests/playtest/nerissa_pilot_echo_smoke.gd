extends SmokeBase
## Real Kane strokes and movement. The endpoint cases place the motor only to sample exact coordinates.
const Ink := preload("res://game/campaign/nerissa/route/ink_echo.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const ArrowRules := preload("res://game/campaign/garden/rules/held_arrow.tres")
const Run := preload("res://game/campaign/nerissa/logic/run.gd")

var _arena: Node3D
var _motor: AshPlayerMotor
var _echo: Ink
var _pool: MeshInstance3D

func _run() -> void:
	PlaytestSession.fixed_seed = 17
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false) # Keep player physics, without unrelated Lab waves.
	await _frames(15)
	input_target = _arena.player
	_motor = input_target.motor
	var bot := Bot.new(_arena, _key)
	var skills := SkillRuntime.current_profile()
	var cinders: int = skills.cinders
	var mastery: Dictionary = skills.mastery_xp.duplicate()
	var hp: float = input_target.health
	_setup_echo()
	var pool_at: Vector3 = _pool.global_position
	bot.steer(Vector3.FORWARD)
	await _tick(2, false)
	bot.release()
	_check(_echo.recorded == 0 and not _reflection_visible(), "ordinary movement starts no replay or reflection")
	await _commit(false)
	var origin: Vector3 = _echo.last_origin
	var target: Vector3 = _echo.last_target
	var heading: Vector3 = _echo._last_heading
	var lateral := heading.cross(Vector3.UP)
	bot.steer(lateral + heading * 0.35)
	await _tick(int(Ink.RULES.echo_delay) - 1, false)
	bot.release()
	_check(_echo.resolved == 0 and not _reflection_visible(), "one tick before the original delay there is no signal")
	var offset: Vector3 = _motor.global_position - origin
	_check(_motor.is_on_floor() and absf(offset.dot(lateral)) > Ink.RULES.echo_radius
		and offset.dot(heading) >= 0.0 and offset.dot(heading) <= Ink.RULES.echo_reach, "Kane walks sideways out of the stroke without leaving its longitudinal span")
	_check(_echo.last_origin == origin and _echo.last_target == target and _echo.global_position == origin
		and _motor.facing.dot(heading) < 0.9 and _pool.global_position == pool_at, "turning leaves the committed origin, target and shore pool fixed")
	await _tick(1, false)
	var feedback := _reflection()
	_check(_echo.resolved == 1 and _echo._after == 23.0 and input_target.health == hp and _echo.harmful_hits == 0,
		"shore replay resolves at its original tick and remains harmless")
	_check(_reflection_visible() and feedback.get_child_count() == 3 and _echo.get_child_count() == 1,
		"resolved miss leaves three ground fragments and the original single actor")
	if feedback != null:
		var full_scale: Vector3 = feedback.scale
		_check((feedback.global_position - origin).slide(Vector3.UP).is_zero_approx(), "reflection sits beneath the committed footprint")
		await _tick(12, false)
		_check(feedback.visible and feedback.scale.x < full_scale.x, "fragments collapse during the existing recovery")
		await _tick(11, false)
		_check(not feedback.visible and _echo._after == 0.0, "reflection ends with the original recovery")
	await _idle(false)
	await _commit(false)
	await _tick(int(Ink.RULES.echo_delay), false)
	_check(_echo.resolved == 2 and input_target.health == hp and not _reflection_visible(), "staying inline on the shore leaves the water still")

	_reset_echo()
	await _commit(true)
	await _tick(int(Ink.RULES.echo_delay), true)
	_check(_echo.resolved == 1 and input_target.health == hp and not _reflection_visible(), "first committed tower swing stays harmless")
	await _idle(true)
	await _commit(true)
	await _tick(int(Ink.RULES.echo_delay), true)
	_check(_echo.harmful_hits == 1 and is_equal_approx(input_target.health, hp - Ink.RULES.echo_damage)
		and not _reflection_visible(), "second inline tower replay keeps its original hit and damage with no fragments")
	hp = input_target.health

	await _sample_offset(0.0, true, "near endpoint")
	await _sample_offset(Ink.RULES.echo_reach, true, "far endpoint")
	await _sample_offset(-0.1, false, "before the blade span")
	await _sample_offset(Ink.RULES.echo_reach + 0.1, false, "beyond the blade span")
	await _sample_offset(1.0, false, "airborne escape", true)
	_check(_echo.harmful_hits == 1 and input_target.health == hp, "all spatial tower misses keep original health and hit count")

	await _idle(false)
	var arrow := AshGardenArrow.spawn(_arena, ArrowRules, Vector3(6.0, 1.0, -10.0), Vector3.FORWARD, input_target)
	arrow.hold()
	await _commit(false)
	await _tick(int(Ink.RULES.echo_delay), false)
	_check(arrow.is_held() and input_target.health == hp and _echo.harmful_hits == 1 and not _reflection_visible(),
		"a live arrow keeps the replay harmless even at inline tower contact")
	arrow.clear()
	await _sample_offset(1.0, true, "grounded tower miss before clear")
	_echo.clear()
	_check(not _reflection_visible() and not _echo.visible and _pool.visible,
		"archer-death clear removes the temporary feedback and leaves the original pool")
	_check(skills.cinders == cinders and skills.mastery_xp == mastery and not FileAccess.file_exists(Run.DEFAULT_SAVE_PATH),
		"strokes and misses confer no skill rewards or campaign credit")
	_finish("nerissa_pilot_echo_smoke")

func _setup_echo() -> void:
	_echo = Ink.new()
	_arena.add_child(_echo)
	_echo.setup(input_target)
	_pool = _arena.get_child(_echo.get_index() + 1) as MeshInstance3D

func _reset_echo() -> void:
	var feedback := _reflection()
	if feedback != null:
		feedback.free()
	_pool.free()
	_echo.free()
	_setup_echo()

func _reflection() -> Node3D:
	return _arena.get_node_or_null("BrokenEchoReflection") as Node3D

func _reflection_visible() -> bool:
	var feedback := _reflection()
	return feedback != null and feedback.is_visible_in_tree()

func _tick(count: int, danger: bool) -> void:
	for index in count:
		await physics_frame
		_echo.step(1.0 / 60.0, danger)

func _idle(danger: bool) -> void:
	await _tick(int(Ink.RULES.echo_cooldown) + 1, danger)

func _commit(danger: bool) -> void:
	var before: int = _echo.recorded
	# A cardinal starting heading lets the endpoint cases use exact axis-aligned coordinates.
	_motor.facing = Vector3.FORWARD
	_tap(KEY_J)
	for index in 8:
		await _tick(1, danger)
		if _echo.recorded > before:
			break
	_check(_echo.recorded == before + 1 and _echo._life == Ink.RULES.echo_delay and not _reflection_visible(),
		"a committed light attack starts the original delay with no preview")

func _sample_offset(along: float, expect_visible: bool, label: String, airborne := false) -> void:
	await _idle(true)
	_motor.global_position.x = 0.0
	_motor.global_position.z = 0.0
	await _commit(true)
	await _tick(int(Ink.RULES.echo_delay) - 1, true)
	var before: int = _echo.resolved
	if airborne:
		_motor.global_position.y += 2.5
		await physics_frame
		await physics_frame
	var heading: Vector3 = _echo._last_heading
	var lateral := heading.cross(Vector3.UP)
	var sample: Vector3 = _echo.last_origin + heading * along + lateral * (Ink.RULES.echo_radius + 0.2)
	_motor.global_position = Vector3(sample.x, _motor.global_position.y, sample.z)
	_check(_motor.is_on_floor() != airborne, "%s samples the intended ground contact" % label)
	_echo.step(1.0 / 60.0, true)
	_check(_echo.resolved == before + 1 and _reflection_visible() == expect_visible,
		"%s: correct reflection state on the original resolution tick" % label)
