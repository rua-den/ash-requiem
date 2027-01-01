extends SmokeBase
## Real campaign entry, with the same keys through the old and retuned tower.
const MAP := preload("res://game/campaign/nerissa/route/lake.tscn")
const Route := preload("res://game/campaign/nerissa/route/lake_route.gd")
const Ink := preload("res://game/campaign/nerissa/route/ink_echo.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const OPENER := &"light_opener"
const APPROACH_Z := -17.48
const ECHO_TICKS := 44

enum Path { WEST, EAST, INLINE }

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 17
	for path: Path in [Path.WEST, Path.EAST, Path.INLINE]:
		await _tower(path)
	_finish("nerissa_tower_return_smoke")

func _tower(path: Path) -> void:
	var label: String = Path.keys()[path]
	NerissaChapter.reset()
	NerissaChapter.run = NerissaChapter.Run.new()  # memory only, past the tide wharf
	Leg.complete(NerissaChapter.run)
	await process_frame
	var arena: Node3D = MAP.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(12)
	input_target = arena.player
	var motor: AshPlayerMotor = input_target.motor
	var route: Route = arena._campaign_route
	var echo: Ink = route.echo
	var bot := Bot.new(arena, _key)
	var hp: float = input_target.health

	bot.steer(Vector3.FORWARD)
	for tick in 100:
		if motor.global_position.z <= -4.0:
			break
		await physics_frame
	bot.release()
	_tap(KEY_J)
	await _frames(50)
	_check(route.run.rooms == 0 and echo.last_action == OPENER and echo.recorded == 1 and echo.resolved == 1
		and echo.harmful_hits == 0 and input_target.health == hp, label + " rehearses the harmless shore stroke")

	bot.steer(Vector3.LEFT)
	await _frames(13)
	bot.steer(Vector3.FORWARD)
	for tick in 250:
		if motor.global_position.z <= APPROACH_Z:
			break
		await physics_frame
	bot.release()
	_check(route.run.rooms == 1 and is_instance_valid(route.archer) and motor.global_position.z <= APPROACH_Z,
		label + " reaches the live tower on foot")
	if is_instance_valid(route.archer):
		await _echo_and_return(path, label, route, bot, motor, hp)
	arena.queue_free()
	await _frames(4)
	NerissaChapter.reset()

func _echo_and_return(path: Path, label: String, route: Route, bot: Bot, motor: AshPlayerMotor, hp: float) -> void:
	var echo: Ink = route.echo
	var archer: Route.Archer = route.archer
	var receiver: HitReceiver = archer.receiver
	var archer_hp: float = receiver.health
	var anchor: Vector3 = archer.global_position
	_tap(KEY_J)
	for tick in 8:
		await physics_frame
		if echo.recorded == 2:
			break
	var origin: Vector3 = echo.last_origin
	var heading: Vector3 = echo._last_heading
	_check(echo.recorded == 2 and echo.resolved == 1 and echo._show_damage and echo._life == ECHO_TICKS
		and echo.last_action == OPENER and heading.is_equal_approx(Vector3.FORWARD)
		and absf(origin.x + 1.0) < 0.3 and absf(origin.z + 18.0) < 0.5 and archer.shots == 0,
		label + " commits a north-facing harmful light near the tower before the first arrow")

	var side: float = -1.0 if path == Path.WEST else 1.0
	var clean_echo: bool = true
	for tick in ECHO_TICKS:
		if path == Path.INLINE:
			if tick == 24:
				bot.steer(Vector3.FORWARD)
		elif tick == 0:
			bot.steer(Vector3(side, 0.0, 0.0))
		elif tick == 40:
			bot.steer(Vector3(side, 0.0, -1.0))
		clean_echo = clean_echo and archer.shots == 0 and not is_instance_valid(archer.arrow)
		await physics_frame
	bot.release()
	var exit: Vector3 = motor.global_position
	var exit_heading: Vector3 = motor.facing
	var along: float = (exit - origin).dot(heading)
	var across: float = (exit - origin).dot(heading.cross(Vector3.UP))
	_check(clean_echo and echo.resolved == 2 and echo.last_origin == origin and echo._last_heading == heading
		and motor.is_on_floor() and along >= 0.0 and along <= Ink.RULES.echo_reach,
		label + " resolves on tick 44, grounded inside the original blade's forward span without an overlapping arrow")
	_check(receiver.health == archer_hp and receiver.hit_count == 0, label + " approach swing misses the archer")

	var arrow: AshGardenArrow = archer.arrow
	var held_at_resolution: bool = archer.shots == 1 and is_instance_valid(arrow) and arrow.is_held()
	var return_instance: int = 0
	if path == Path.INLINE:
		_check(absf(across) <= Ink.RULES.echo_radius and echo.harmful_hits == 1
			and is_equal_approx(hp - input_target.health, 9.0), label + " forward control takes one original 9 HP echo hit")
	else:
		_check(across * side > Ink.RULES.echo_radius and echo.harmful_hits == 0 and input_target.health == hp,
			label + " ordinary lateral step clears the blade at full HP")
		_check(input_target.is_neutral() and input_target.collector.get_direction().is_zero_approx()
			and exit_heading.is_equal_approx(Vector3(side, 0.0, -1.0).normalized()),
			label + " releases the movement keys before the fresh return press")
		var before_instance: int = input_target.action_runner.instance_id
		_tap(KEY_J)
		await physics_frame
		return_instance = input_target.action_runner.instance_id
		_check(return_instance > before_instance and input_target.action_runner.current_action_id == OPENER,
			label + " presses one fresh light opener on the tick immediately after resolution")
		await _frames(14)
		if path == Path.WEST:
			_check(receiver.hit_count == 1 and receiver.health < archer_hp
				and receiver.last_event.get("attack_instance") == return_instance,
				"WEST return opener contacts the real archer exactly once")
		else:
			_check(receiver.hit_count == 0 and receiver.health == archer_hp, "EAST immediate return opener misses")
		_check(input_target.health == hp and is_instance_valid(arrow) and arrow.is_held()
			and is_zero_approx(arrow.travelled_m), label + " return finishes before the arrow flies")
	_check(held_at_resolution and route.run.rooms == 1 and route.unique_kills() == 0,
		label + " preserves the first held-arrow phase and leaves kill credit pending")
	print("NERISSA_TOWER_RETURN ", label, " anchor=", anchor, " origin=", origin, " heading=", heading,
		" exit=", exit, " exit_heading=", exit_heading, " along=", along, " across=", across,
		" player_hp=", hp, "→", input_target.health, " archer_hp=", archer_hp, "→", receiver.health,
		" contacts=", receiver.hit_count, " return_instance=", return_instance, " arrow_held_at_resolution=", held_at_resolution)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
