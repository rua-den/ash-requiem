extends SmokeBase
## Real Kane attacks, defense and a tower arrow. Exact offsets sample the wake's ground endpoints.
const Ink := preload("res://game/campaign/nerissa/route/ink_echo.gd")
const Route := preload("res://game/campaign/nerissa/route/lake_route.gd")
const MAP := preload("res://game/campaign/nerissa/route/lake.tscn")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const ARROW_RULES := preload("res://game/campaign/garden/rules/held_arrow.tres")
const TOWER_SAVE := "user://nerissa_wake_tower.cfg"
const ECHO_DELAY: int = 44
const RECOVERY_TICKS: int = 23

var _arena: Node3D
var _echo: Ink
var _motor: AshPlayerMotor
var _outcome: String
var _displace_on_hit: bool

func _run() -> void:
	PlaytestSession.fixed_seed = 17
	PlaytestSession.intro_seen = true
	await _setup_training()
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
		var contact_mesh: Mesh = wake.mesh
		var crest: StandardMaterial3D = wake.get_active_material(0) as StandardMaterial3D
		_check(crest != null and is_equal_approx(crest.albedo_color.a, 1.0), "connected wake reads at full strength on impact")
		await _steps(2)
		_check(_wake_visible() and wake.scale.y < 1.0 and crest != null
			and crest.albedo_color.a > 0.0 and crest.albedo_color.a < 1.0,
			"the crest starts folding and fading at the same ground position")
		await _steps(3)
		var foam: StandardMaterial3D
		if wake.mesh.get_surface_count() > 1:
			foam = wake.get_active_material(1) as StandardMaterial3D
		_check(_wake_visible() and crest != null and is_zero_approx(crest.albedo_color.a)
			and foam != null and foam.albedo_color.a > 0.0 and foam.albedo_color.a < 1.0,
			"only separated fading foam remains five ticks after impact")
		_check(wake.mesh == contact_mesh and wake.scale.x == 1.0 and wake.scale.z == 1.0
			and AshGardenShape.flat(wake.global_position).is_equal_approx(wake_at)
			and AshGardenShape.flat(wake.to_global(Vector3(0.0, 0.0, bounds.position.z))).is_equal_approx(wake_end),
			"wake and foam stay pinned without moving or rebuilding the mesh")
		await _steps(6)
		_check(_echo._after == RECOVERY_TICKS - 11 and not _wake_visible(),
			"all wake feedback ends eleven ticks after impact during the original recovery")
		await _steps(RECOVERY_TICKS - 11)
		_check(_echo._after == 0.0 and not _wake_visible(), "wake stays gone when the original recovery ends")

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

	await _check_player_death(true)
	await _check_player_death(false)
	await _check_tower_lifetime()
	_finish("nerissa_wake_smoke")

func _setup_training() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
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

func _check_player_death(lethal_echo: bool) -> void:
	await _setup_training()
	await _stage_resolution()
	_place_at(Vector2.ZERO)
	_resolve()
	await _stage_resolution()
	_place_at(Vector2(1.0, 0.0))
	input_target.health = Ink.RULES.echo_damage if lethal_echo else Ink.RULES.echo_damage + ARROW_RULES.damage
	_resolve()

	if lethal_echo:
		_check(input_target.is_dead() and _outcome == "hit" and _echo.harmful_hits == 1
			and _echo._after == RECOVERY_TICKS, "lethal echo counts as the original hit")
		_check(not _wake_visible(), "lethal echo leaves no wake when the arena stops stepping")
	else:
		_check(not input_target.is_dead() and _wake_visible(), "nonlethal echo leaves a wake before the arrow hits")
		# Force the second contact inside recovery so the test exercises death while a wake is visible.
		input_target._invuln_left = 0
		var from: Vector3 = _motor.global_position + Vector3.UP * ARROW_RULES.height_m
		var arrow := AshGardenArrow.spawn(_arena, ARROW_RULES, from, Vector3.FORWARD, input_target)
		arrow.step(1.0 / 60.0)
		_check(input_target.is_dead() and arrow.outcome == "hit" and _echo._after == RECOVERY_TICKS,
			"a real arrow kills Kane before echo recovery can step")
		_check(not _wake_visible(), "a lethal arrow clears the existing wake immediately")
	_arena.queue_free()
	await _frames(4)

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

func _check_tower_lifetime() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	NerissaChapter.reset()
	NerissaChapter.run = NerissaChapter.Run.new(TOWER_SAVE)
	_check(NerissaChapter.run.start_new() and NerissaChapter.run.reach_tower(),
		"live tower fixture saves the tower checkpoint")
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
		await _check_failed_clear(route, arrow)
	_arena.queue_free()
	await _frames(4)
	NerissaChapter.reset()

func _check_failed_clear(route: Route, arrow: AshGardenArrow) -> void:
	# Keep the real archer in place but control the gap between shots.
	var archer: Route.Archer = route.archer
	archer.set_physics_process(false)
	arrow.clear()
	await _frames(int(Ink.RULES.echo_cooldown) + 1)
	_tap(KEY_J)
	for tick in 8:
		await physics_frame
		if _echo.recorded == 3:
			break
	_check(_echo.recorded == 3 and _echo._show_damage and _echo._life == ECHO_DELAY,
		"tower commits the next harmful replay after the arrow clears")
	await _frames(ECHO_DELAY - 1)
	_place_at(Vector2(1.0, 0.0))
	await _frames(1)
	_check(_echo.resolved == 3 and _echo.harmful_hits == 1 and _wake_visible(),
		"real tower route shows a wake before the archer dies")

	var staging_path: String = route.run._store._staging_path
	var save_before: PackedByteArray = FileAccess.get_file_as_bytes(TOWER_SAVE)
	_check(DirAccess.make_dir_absolute(staging_path) == OK, "block the real archer-clear staging write")
	var verdict: Dictionary = archer.receive_issen("true", {"damage": archer.receiver.health})
	_check(verdict.killed and route._pending == archer and route.run.save_error != OK
		and route.run.rooms == 1 and _arena.kills == 0 and _arena.souls.rules.souls.is_empty()
		and FileAccess.get_file_as_bytes(TOWER_SAVE) == save_before,
		"failed archer-clear save keeps the prior checkpoint and withholds kill and soul credit")
	_check(not _wake_visible(), "failed archer-clear save hides the wake before recovery freezes")
	var before_pause: float = _echo._after
	await _frames(16)
	_check(_echo._after == before_pause and not _wake_visible(), "pending save does not leave a wake during retry")
	_check(DirAccess.remove_absolute(staging_path) == OK, "unblock the staged archer-clear write")
	await _frames(80)
	var cold := NerissaChapter.Run.new(TOWER_SAVE)
	_check(cold.load_save() == OK and cold.rooms == 2 and route._pending == null and route.run.rooms == 2
		and _arena.kills == 1 and route.unique_kills() == 1 and _arena.souls.rules.souls.size() == 1,
		"retry saves the next checkpoint and grants the same kill and soul once")
