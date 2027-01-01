extends SmokeBase
## Walk the live campaign entry with the default Vesper and real keyboard events.
const Map := preload("res://game/campaign/azrakar/route/abyss.tscn")
const Route := preload("res://game/campaign/azrakar/route/abyss_route.gd")
const Hands := preload("res://game/campaign/azrakar/boss/pairs.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const PALM_ATTACK := "azrakar_paired_palm"

enum Path { DIRECT, WEST, EAST, AFTER_LIFT, DODGE }

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	for seed: int in [0, 1, 2]:
		for path: Path in [Path.DIRECT, Path.WEST, Path.EAST, Path.AFTER_LIFT, Path.DODGE]:
			await _cross(seed, path)
	_finish("azrakar_pillars_crossing_smoke")

func _cross(seed: int, path: Path) -> void:
	var tag: String = "%s seed %d" % [Path.keys()[path], seed]
	var save: String = "user://azrakar-pillars-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	AzrakarChapter.run = AzrakarChapter.Run.new(save)
	_check(AzrakarChapter.run.start_new() and Leg.complete(AzrakarChapter.run), tag + " starts a fresh crossing save past the slope road")
	PlaytestSession.fixed_seed = seed
	# Mount outside the physics tick so the arena's prewarmed enemies can park before the first motor step.
	await process_frame
	var arena: Node3D = Map.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(12)
	var route: Route = arena._campaign_route as Route
	var hands: Hands = route.hands
	var player: Node3D = arena.player
	var bot := Bot.new(arena, _device_key)
	var entry: Vector3 = player.motor.global_position
	var before: float = player.health
	var attacks: Array[Dictionary] = []
	player.damaged.connect(func(result: Dictionary) -> void: attacks.append(result))
	var first_pair: int = -1
	var side: float = -1.0 if path == Path.WEST else 1.0
	var lane: float = 2.2 if path == Path.AFTER_LIFT else 3.4
	var turning: bool = path in [Path.WEST, Path.EAST]
	var turned_after_lift: bool = false
	var dodge_pressed: bool = false
	var saw_dodge: bool = false
	var ticks: int = 0
	var strike_at: Vector3 = Vector3.INF
	# Keep walking toward the checkpoint. The bot maps each world direction to keyboard input for this camera.
	while route.run.rooms == 0 and not player.is_dead() and ticks < 240:
		var at: Vector3 = player.motor.global_position
		if hands.kind == Hands.Kind.PILLARS and first_pair < 0:
			first_pair = hands.pair
		if hands.strikes == 1 and not strike_at.is_finite():
			strike_at = at
		if path == Path.AFTER_LIFT and not turned_after_lift and hands.warning and hands.time >= 45.0:
			# Let the warned palms travel toward their planted footprints before steering off the centerline.
			turned_after_lift = true
			turning = true
		if turning and absf(at.x) >= lane:
			turning = false
		bot.steer(Vector3(side, 0.0, -1.0) if turning else Vector3.FORWARD)
		if path == Path.DODGE and not dodge_pressed and hands.warning and hands.time >= 85.0:
			dodge_pressed = true
			_device_key(KEY_F, true)
			_device_key(KEY_F, false)
		saw_dodge = saw_dodge or player.is_dodging()
		ticks += 1
		await physics_frame
	bot.release()
	var lost: float = before - player.health
	print("AZRAKAR_PILLARS ", tag, " entry=", entry, " pair=", first_pair, " strikes=", hands.strikes,
		" strike_at=", strike_at, " hp=", before, "→", player.health, " ticks=", ticks,
		" checkpoint=", route.run.local_checkpoint(), " contacts=", attacks.size())
	_check(first_pair == seed and hands.strikes == 1, tag + " crosses after one strike from the seeded pair")
	if path == Path.DIRECT:
		_check(attacks.size() == 1 and attacks[0].attack == PALM_ATTACK and attacks[0].outcome == "hit"
			and is_equal_approx(lost, 8.0), tag + " takes exactly one 8 HP planted palm hit")
	else:
		_check(is_zero_approx(lost), tag + " clears with full entry HP")
		if path == Path.DODGE:
			_check(saw_dodge, tag + " enters the real dodge state")
		else:
			_check(attacks.is_empty() and not saw_dodge, tag + " walks clear without palm contact or dodge")
	if path == Path.AFTER_LIFT:
		_check(turned_after_lift, tag + " redirects after the warning starts")
	var cold: AzrakarChapter.Run = AzrakarChapter.Run.new(save)
	_check(route.run.rooms == 1 and hands.kind == Hands.Kind.SLAB and cold.load_save() == OK
		and cold.local_checkpoint() == "M10_SLAB" and not cold.ladder and not cold.seal,
		tag + " saves only the memory slab checkpoint")
	arena.queue_free()
	await _frames(4)
	AzrakarChapter.reset()
	DirAccess.remove_absolute(save)

func _device_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
