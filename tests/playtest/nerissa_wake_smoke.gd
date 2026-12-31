extends SmokeBase
## Real Kane attacks, defense and a tower arrow. Exact offsets sample the wake's ground endpoints.
const Ink := preload("res://game/campaign/nerissa/route/ink_echo.gd")
const Route := preload("res://game/campaign/nerissa/route/lake_route.gd")
const MAP := preload("res://game/campaign/nerissa/route/lake.tscn")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const ECHO_DELAY: int = 44
const RECOVERY_TICKS: int = 23

var _arena: Node3D
var _echo: Ink
var _motor: AshPlayerMotor
var _outcome: String
var _displace_on_hit: bool

func _run() -> void:
	PlaytestSession.fixed_seed = 17
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false)
	await _frames(15)
	input_target = _arena.player
	_motor = input_target.motor
	input_target.damaged.connect(_note_damage)
	_echo = Ink.new()
	_arena.add_child(_echo)
	_echo.setup(input_target)
	var hp: float = input_target.health

	await _stage_resolution()
	_place_at(Vector2.ZERO)
	_resolve()
	_check(_echo.resolved == 1 and _outcome.is_empty() and input_target.health == hp
		and not _wake_visible(), "first tower replay resolves harmlessly without a wake")

	await _stage_resolution()
	_place_at(Vector2(1.0, Ink.RULES.echo_radius + 0.2))
	_resolve()
	var reflection: Node3D = _arena.get_node("BrokenEchoReflection") as Node3D
	_check(reflection.visible and _outcome.is_empty() and input_target.health == hp
		and not _wake_visible(), "lateral miss keeps the old reflection only")

	await _stage_resolution()
	_tap(KEY_F)
	await _frames(2)
	_place_at(Vector2(0.8, 0.0))
	_resolve()
	_check(_outcome == "dodge" and input_target.health == hp and not _wake_visible(),
		"real in-span dodge is received without a wake")

	await _stage_resolution()
	var origin: Vector3 = _echo.last_origin
	var impact: Vector3 = _place_at(Vector2(1.9, 0.45))
	_displace_on_hit = true
	_resolve()
	_displace_on_hit = false
	var wake: MeshInstance3D = _wake()
	_check(_outcome == "hit" and is_equal_approx(input_target.health, hp - Ink.RULES.echo_damage)
		and _echo.harmful_hits == 1 and not reflection.visible and _echo.get_child_count() == 1,
		"long replay keeps one echo actor and its original hit and damage")
	_check(AshGardenShape.flat(_motor.global_position).distance_to(AshGardenShape.flat(impact)) > 1.0,
		"damage callback displaces the motor before the receiver returns")
	_motor.global_position.x = impact.x
	_motor.global_position.z = impact.z
	_check(_wake_visible(), "long replay deposits a visible wake on the actual hit tick")
	if wake != null and wake.mesh != null:
		var bounds: AABB = wake.mesh.get_aabb()
		var wake_at: Vector2 = AshGardenShape.flat(wake.global_position)
		var wake_end: Vector2 = AshGardenShape.flat(wake.to_global(Vector3(0.0, 0.0, bounds.position.z)))
		_check(wake_at.is_equal_approx(AshGardenShape.flat(origin))
			and wake_end.is_equal_approx(AshGardenShape.flat(impact))
			and is_zero_approx(bounds.end.z), "wake geometry reaches the pre-damage footprint along the actual offset")
		_check(bounds.size.x > 0.1 and bounds.size.y > 0.0 and bounds.size.y < 0.25,
			"wake is a low mesh with nonzero width and relief")
		var full_width: float = wake.scale.x
		await _steps(12)
		_check(_wake_visible() and wake.scale.x < full_width
			and AshGardenShape.flat(wake.to_global(Vector3(0.0, 0.0, bounds.position.z))).is_equal_approx(AshGardenShape.flat(impact)),
			"wake collapses sideways during recovery while the impact endpoint stays pinned")
		await _steps(RECOVERY_TICKS - 12)
		_check(_echo._after == 0.0 and not _wake_visible(), "wake ends with the original recovery")

	await _stage_resolution()
	hp = input_target.health
	var short_span: float = 0.16
	_place_at(Vector2(short_span, 0.0))
	_resolve()
	wake = _wake()
	_check(_outcome == "hit" and is_equal_approx(input_target.health, hp - Ink.RULES.echo_damage)
		and _echo.harmful_hits == 2 and _wake_visible(), "short replay deposits a wake on its hit tick")
	if wake != null and wake.mesh != null:
		var bounds: AABB = wake.mesh.get_aabb()
		_check(is_equal_approx(bounds.size.z, short_span) and bounds.size.x > short_span,
			"short wake widens without extending past the span between footprints")

	await _stage_resolution()
	hp = input_target.health
	_place_at(Vector2.ZERO)
	_resolve()
	_check(_outcome == "hit" and is_equal_approx(input_target.health, hp - Ink.RULES.echo_damage)
		and _echo.harmful_hits == 3 and _wake_visible(), "coincident footprints leave a wake at the original damage tick")
	wake = _wake()
	if wake != null and wake.mesh != null:
		var bounds: AABB = wake.mesh.get_aabb()
		_check(wake.global_transform.is_finite() and bounds.size.x > 0.1 and bounds.size.z > 0.1
			and bounds.size.z < 1.0 and AshGardenShape.flat(wake.global_position).is_equal_approx(AshGardenShape.flat(_echo.last_origin)),
			"coincident footprints produce a finite compact disturbance at the shared footprint")
	_echo.clear()
	_check(not _echo.visible and not _wake_visible() and not reflection.visible,
		"route clear removes the temporary feedback")
	_arena.queue_free()
	await _frames(4)

	await _check_live_arrow()
	_finish("nerissa_wake_smoke")

func _stage_resolution() -> void:
	await _steps(int(Ink.RULES.echo_cooldown) + 1)
	_outcome = ""
	var before: int = _echo.recorded
	_motor.facing = Vector3.FORWARD
	_tap(KEY_J)
	for index in 8:
		await _steps(1)
		if _echo.recorded > before:
			break
	_check(_echo.recorded == before + 1 and _echo._life == ECHO_DELAY and not _wake_visible(),
		"committed opener starts the original delay without a wake")
	await _steps(ECHO_DELAY - 1)
	_check(_echo.resolved == before and _echo._life == 1.0 and not _wake_visible(),
		"no wake one tick before resolution")

func _place_at(offset: Vector2) -> Vector3:
	var heading: Vector3 = _echo._last_heading
	var at: Vector3 = _echo.last_origin + heading * offset.x + heading.cross(Vector3.UP) * offset.y
	_motor.global_position = Vector3(at.x, _motor.global_position.y, at.z)
	return at

func _resolve() -> void:
	_echo.step(1.0 / 60.0, true)

func _steps(count: int) -> void:
	for index in count:
		await physics_frame
		_resolve()

func _wake() -> MeshInstance3D:
	return _arena.get_node_or_null("EchoHitWake") as MeshInstance3D

func _wake_visible() -> bool:
	var wake: MeshInstance3D = _wake()
	return wake != null and wake.mesh != null and wake.is_visible_in_tree()

func _note_damage(result: Dictionary) -> void:
	if String(result.get("attack", "")).begins_with("nerissa_echo_"):
		_outcome = String(result.outcome)
		if _displace_on_hit:
			_motor.global_position.x += 2.0

func _check_live_arrow() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	NerissaChapter.reset()
	_check(NerissaChapter.for_map().reach_tower(), "live-arrow fixture opens at the tower checkpoint")
	_arena = MAP.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	await _frames(12)
	input_target = _arena.player
	_motor = input_target.motor
	var route: Route = _arena._campaign_route
	_echo = route.echo
	var bot := Bot.new(_arena, _key)
	_tap(KEY_J)
	await _frames(int(Ink.RULES.echo_cooldown) + 1)
	_check(_echo.resolved == 1 and _echo.harmful_hits == 0, "cold tower rehearses safely before meeting the archer")
	bot.steer(Vector3.FORWARD)
	for tick in 150:
		if _motor.global_position.z <= -17.4:
			break
		await physics_frame
	bot.release()
	for tick in 120:
		if is_instance_valid(route.archer) and is_instance_valid(route.archer.arrow):
			break
		await physics_frame
	if not is_instance_valid(route.archer) or not is_instance_valid(route.archer.arrow):
		_check(false, "tower archer releases a real held arrow")
	else:
		var arrow: AshGardenArrow = route.archer.arrow
		arrow.hold()
		var hp: float = input_target.health
		_tap(KEY_J)
		for tick in 8:
			await physics_frame
			if _echo.recorded == 2:
				break
		_check(_echo.recorded == 2 and _echo._life == ECHO_DELAY and not _echo._show_damage,
			"commitment happens through the real tower route with a live arrow")
		await _frames(ECHO_DELAY - 1)
		_place_at(Vector2(1.0, 0.0))
		await _frames(1)
		_check(_echo.resolved == 2 and is_instance_valid(arrow) and arrow.is_held()
			and _echo.harmful_hits == 0 and input_target.health == hp and not _wake_visible(),
			"live arrow leaves an otherwise in-span replay harmless and dry")
	_arena.queue_free()
	await _frames(4)
	NerissaChapter.reset()
