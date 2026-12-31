extends SmokeBase
## Real arena, equipped Katana, engine-routed keyboard input and real Grunt hurtboxes.
## Headless fixture fixes target position; the push case additionally runs normal Grunt physics.

const EARLY := &"katana_heavy_sweep_spin"
const LATE := &"katana_heavy_focus"
const LEGACY_HEAVY := &"heavy_finish"
const NEUTRAL := &"heavy_neutral"
const TICKS := 60
const FORWARD := Vector3.FORWARD

var _arena: Node
var _player: Node3D
var _targets: Array[AshGrunt] = []
var _katana: WeaponDef

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _id() -> StringName:
	return StringName(_player.action_runner.current_action_id)

func _time_ticks(seconds: float) -> int:
	return ceili(seconds * float(TICKS) - 0.00001)

func _wait_action(id: StringName, limit: int = 66) -> bool:
	for i in limit:
		if _id() == id:
			return true
		await physics_frame
	return _id() == id

func _wait_tick(id: StringName, tick: int, limit: int = 66) -> bool:
	for i in limit:
		if _id() != id:
			return false
		if int(_player.action_runner.elapsed_ticks) >= tick:
			return true
		await physics_frame
	return _id() == id and int(_player.action_runner.elapsed_ticks) >= tick

func _place(actor: AshGrunt, position: Vector3) -> void:
	actor.global_position = position
	actor.reset_physics_interpolation()

func _park() -> void:
	for i in _targets.size():
		var actor: AshGrunt = _targets[i]
		actor.set_physics_process(false)
		actor.receiver.reset_health()
		_place(actor, Vector3(-7.0 + float(i) * 2.0, 0.0, 8.0))

func _reset_case() -> void:
	_park()
	_player.reset_player()
	_player.motor.global_position = Vector3.ZERO
	_player.motor.facing = FORWARD
	_player.motor.reset_physics_interpolation()
	# No soft auto-aim during measured angular tests; receivers remain real collision areas.
	_player.set_target_candidates([])
	await _frames(4)

func _route_heavy(lights: int) -> StringName:
	_tap(KEY_J)
	var opened: bool = await _wait_action(&"light_opener")
	_check(opened, "Light starts the equipped opener")
	if not opened:
		return &""
	if lights == 2:
		var opener: CombatAction = _player.action_runner.current_action
		var queue_tick: int = _time_ticks(opener.startup_seconds + opener.active_seconds) - 3
		await _wait_tick(&"light_opener", queue_tick)
		_tap(KEY_J)
		var followed: bool = await _wait_action(&"light_follow")
		_check(followed, "late route already entered the second Light before Heavy")
		if not followed:
			return &""
	var preceding: CombatAction = _player.action_runner.current_action
	var legal_tick: int = _time_ticks((preceding.cancels[0]["window"] as Vector2).x)
	var input_tick: int = legal_tick - 5
	var waited: bool = await _wait_tick(preceding.action_id, input_tick)
	_check(waited, "Heavy tap before current action's authored cancel opens")
	if not waited:
		return &""
	var old_id: StringName = preceding.action_id
	_tap(KEY_K)
	await physics_frame
	await physics_frame
	_check(_id() == old_id and _player.action_runner.get_buffered_action() == &"heavy_attack",
		"early key buffered; no premature cancel")
	var budget: int = legal_tick + 16
	var final_light_tick := -1
	for i in budget:
		if _id() != old_id:
			break
		final_light_tick = int(_player.action_runner.elapsed_ticks)
		await physics_frame
	var snapshot: Dictionary = _player.action_runner.snapshot()
	_check(String(snapshot["last_decision"].get("reason", "")) == "buffered_cancel"
		and _player.action_runner.get_buffered_action() == &"" and final_light_tick + 1 == legal_tick,
		"one buffered key consumed on first authored cancel tick (expected=%d, actual=%d)" % [legal_tick, final_light_tick + 1])
	print("KATANA_ROUTE light_count=%d before=%s heavy=%s instance=%s cancel_tick=%d" %
		[lights, old_id, _id(), snapshot.get("instance_id", 0), final_light_tick + 1])
	return _id()

func _same_authored(a: CombatAction, b: CombatAction, exceptions: Array[StringName]) -> bool:
	for property: Dictionary in b.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var key := StringName(property["name"])
		if not exceptions.has(key) and a.get(key) != b.get(key):
			return false
	return true

func _same_light_except_route(action: CombatAction, shared: CombatAction, heavy_id: StringName) -> bool:
	return _same_authored(action, shared, [&"cancels"]) and action.cancels.size() == 1 \
		and action.cancels[0]["window"] == shared.cancels[0]["window"] \
		and action.cancels[0]["destination_id"] == heavy_id

func _sim_pose_data() -> void:
	var shared_opener: CombatAction = load("res://game/combat/moveset/light_opener.tres") as CombatAction
	var shared_follow: CombatAction = load("res://game/combat/moveset/light_follow.tres") as CombatAction
	var shared_heavy: CombatAction = load("res://game/combat/moveset/heavy_finish.tres") as CombatAction
	var opener: CombatAction = _katana.find_action(&"light_opener")
	var follow: CombatAction = _katana.find_action(&"light_follow")
	var early: CombatAction = _katana.find_action(EARLY)
	var late: CombatAction = _katana.find_action(LATE)
	var shared: CombatAction = _katana.find_action(LEGACY_HEAVY)
	var neutral: CombatAction = _katana.find_action(NEUTRAL)
	_check(_katana.validate().is_empty() and early != null and late != null and shared != null and neutral != null,
		"Katana resource/action references validate")
	_check(shared == shared_heavy and not _katana.reach_profiles.has(LEGACY_HEAVY),
		"shared Heavy carry uses the original resource and original reach")
	_check(_katana.heavy_by_step == ([NEUTRAL, LEGACY_HEAVY, LEGACY_HEAVY, LEGACY_HEAVY] as Array[StringName]),
		"weapon-switch Heavy carry route remains original")
	if early == null or late == null or neutral == null:
		return
	_check(_same_light_except_route(opener, shared_opener, EARLY), "opener preserves authored fields and timing except early Heavy route")
	_check(_same_light_except_route(follow, shared_follow, LATE), "second Light preserves authored fields and timing except late Heavy route")
	_check(_same_authored(late, shared_heavy, [&"action_id", &"payload"]), "new late Heavy preserves authored heavy_finish timing, whiff and routes")
	_check(float(late.payload[&"damage"]) == 40.0 and float(shared_heavy.payload[&"damage"]) == 28.0,
		"the narrow late Heavy hits harder than the wide one, so neither dominates")
	_check(neutral == load("res://game/combat/moveset/heavy_neutral.tres")
		and _katana.find_action(&"light_finish") == load("res://game/combat/moveset/light_finish.tres"),
		"shared neutral Heavy and third Light resources unchanged")
	_check(not early.whiff_cancelable and not late.whiff_cancelable
		and early.recovery_seconds == late.recovery_seconds
		and early.hit_cancel_delay == late.hit_cancel_delay
		and early.source_constraint == CombatAction.SourceConstraint.GROUND
		and early.destination_constraint == CombatAction.DestinationConstraint.GROUND
		and not early.multi_hit and early.hit_reset_policy == CombatAction.HitResetPolicy.NONE,
		"early preserves grounded one-hit-per-target recovery")
	_check(early.payload[&"style_event"] == late.payload[&"style_event"]
		and early.payload[&"hitstop_seconds"] == late.payload[&"hitstop_seconds"]
		and late.animation_key == &"heavy_finish_anim" and neutral.animation_key == &"heavy_neutral_anim",
		"preserved authored action animation and feedback bindings")
	_check(float(early.payload[&"damage"]) > 0.0 and float(early.payload[&"damage"]) < float(late.payload[&"damage"]),
		"early trades per-target damage for coverage")

func _stage_geometry(angles: Array[float], distance: float) -> void:
	var origin: Vector3 = _player.motor.global_position
	var heading: Vector3 = _player.motor.facing
	for i in _targets.size():
		_place(_targets[i], Vector3(origin.x, 0.0, origin.z) + heading.rotated(Vector3.UP, deg_to_rad(angles[i])) * distance)

func _geometry_case(lights: int, expected: StringName, expected_counts: Array[int],
		angles: Array[float] = [0.0, -78.0, 78.0, 180.0], distance: float = 1.8) -> void:
	await _reset_case()
	var actual: StringName = await _route_heavy(lights)
	_check(actual == expected, "correct distinct Heavy action id: %s" % String(actual))
	if actual == &"":
		return
	var action: CombatAction = _player.action_runner.current_action
	_check(action.arc_half_angle_degrees > 75.0 if lights == 1 else action.arc_half_angle_degrees <= 35.0,
		"equipped hit arc is %s degrees half-angle" % action.arc_half_angle_degrees)
	var instance: int = int(_player.action_runner.snapshot().get("instance_id", 0))
	var strike_tick: int = _time_ticks(action.hit_windows[0].x)
	var reached: bool = await _wait_tick(actual, strike_tick - 1)
	_check(reached and instance > 0, "real Heavy instance reached the tick before its hit window")
	if not reached:
		return
	var before_counts: Array[int] = []
	for actor in _targets:
		before_counts.append(actor.receiver.hit_count)
	_check(before_counts == [0, 0, 0, 0], "preceding lights hit nobody in angular geometry fixture")
	_stage_geometry(angles, distance)
	var budget: int = _time_ticks(action.active_seconds + action.recovery_seconds) + 20
	var ended: bool = await _wait_action(&"", budget)
	_check(ended and int(_player.action_runner.instance_id) == instance,
		"single Heavy instance ends naturally, no phantom follow-up")
	var counts: Array[int] = []
	var damage: Array[float] = []
	var observed_ids: Array[int] = []
	var expected_damage: float = float(action.payload[&"damage"]) * float(_player.damage_mult)
	for i in _targets.size():
		var actor: AshGrunt = _targets[i]
		counts.append(actor.receiver.hit_count)
		damage.append(actor.receiver.max_health - actor.receiver.health)
		observed_ids.append(int(actor.receiver.last_event.get("attack_instance", 0)))
		var exact: bool = is_equal_approx(damage[i], expected_damage if expected_counts[i] == 1 else 0.0)
		_check(exact and observed_ids[i] == (instance if expected_counts[i] == 1 else 0),
			"real receiver %d HP and instance match (damage=%s, id=%d)" % [i, damage[i], observed_ids[i]])
	_check(counts == expected_counts, "front / left / right / rear hits = %s" % str(counts))
	print("KATANA_HITS id=%s expected=%s instance=%d distance=%.2f angles=%s counts=%s damage=%s"
		% [actual, expected, instance, distance, angles, counts, damage])

func _landed_chain_case(lights: int) -> void:
	await _reset_case()
	var grunt: AshGrunt = _targets[0]
	_place(grunt, FORWARD * 2.25)
	var actual: StringName = await _route_heavy(lights)
	var expected: StringName = EARLY if lights == 1 else LATE
	_check(actual == expected, "same front receiver: landed Light chain reaches %s" % expected)
	if actual != expected:
		return
	var light_style := &"light_opener_hit" if lights == 1 else &"light_follow_hit"
	var light_hp: float = 12.0 if lights == 1 else 26.0
	var real_light_hp: float = grunt.receiver.max_health - grunt.receiver.health
	var instance: int = int(_player.action_runner.instance_id)
	_check(grunt.receiver.hit_count == lights and is_equal_approx(real_light_hp, light_hp * float(_player.damage_mult))
		and grunt.receiver.last_event.get("style_event") == light_style
		and int(grunt.receiver.last_event.get("attack_instance", 0)) != instance,
		"separate real Light contacts before Heavy: count=%d hp=%.2f" % [grunt.receiver.hit_count, real_light_hp])
	var ended: bool = await _wait_action(&"")
	var heavy_hp: float = float(grunt.receiver.last_event.get("damage", 0.0)) # the event: the 40 cut can overkill
	_check(ended and grunt.receiver.hit_count == lights + 1 and int(grunt.receiver.last_event.get("attack_instance", 0)) == instance
		and is_equal_approx(heavy_hp, (18.0 if lights == 1 else 40.0) * float(_player.damage_mult)),
		"same receiver then takes one actual Heavy hit: count=%d heavy_hp=%.2f" % [grunt.receiver.hit_count, heavy_hp])
	print("KATANA_LANDED id=%s light_hits=%d light_damage=%.2f heavy_damage=%.2f instance=%d" %
		[actual, lights, real_light_hp, heavy_hp, instance])

func _push_case() -> void:
	await _reset_case()
	var actual: StringName = await _route_heavy(1)
	if actual != EARLY:
		_check(false, "push fixture starts early sweep")
		return
	var action: CombatAction = _player.action_runner.current_action
	var instance: int = int(_player.action_runner.snapshot().get("instance_id", 0))
	var reached: bool = await _wait_tick(actual, _time_ticks(action.hit_windows[0].x) - 1)
	if not reached:
		_check(false, "push fixture reaches real active contact")
		return
	var grunt: AshGrunt = _targets[0]
	var motor_pos: Vector3 = _player.motor.global_position
	var origin: Vector3 = Vector3(motor_pos.x, 0.0, motor_pos.z) + FORWARD * 1.65
	_place(grunt, origin)
	grunt.stagger(2.0) # disables pre-impact AI movement; actual hit replaces this with HITSTUN.
	grunt.set_physics_process(true)
	for i in 12:
		if grunt.receiver.hit_count == 1 and grunt.state == AshGrunt.State.HITSTUN:
			break
		await physics_frame
	var event: Dictionary = grunt.receiver.last_event
	_check(grunt.receiver.hit_count == 1 and int(event.get("attack_instance", 0)) == instance
		and grunt.state == AshGrunt.State.HITSTUN, "real grunt reacted to the early heavy instance")
	await _frames(16)
	var offset: Vector3 = grunt.global_position - origin
	var along: float = offset.dot(FORWARD)
	_check(along > 0.15 and along < 1.25 and absf(offset.y) < 0.001 and absf(offset.x) < 0.02
		and not grunt.is_airborne() and grunt.receiver.hit_count == 1,
		"real bounded planar push (m): %s" % str(offset))
	print("KATANA_PUSH instance=%d displacement=%s" % [instance, str(offset)])
	grunt.set_physics_process(false)

func _controls_cases() -> void:
	await _reset_case()
	_tap(KEY_K)
	var neutral: bool = await _wait_action(NEUTRAL)
	_check(neutral and _player.action_runner.current_action.animation_key == &"heavy_neutral_anim", "neutral K still uses original action/clip")
	await _reset_case()
	_tap(KEY_J)
	for step in [&"light_opener", &"light_follow", &"light_finish"]:
		var reached: bool = await _wait_action(step)
		_check(reached, "native J J J still reaches %s" % step)
		if reached and step != &"light_finish":
			await _frames(6)
			_tap(KEY_J)
	var third_ready: bool = await _wait_tick(&"light_finish", 15)
	_check(third_ready, "third Light reached its original Heavy queue before the cancel opens")
	if third_ready:
		_tap(KEY_K)
		var third_heavy: bool = await _wait_action(LEGACY_HEAVY)
		_check(third_heavy and is_equal_approx(_player.action_runner.current_action.arc_half_angle_degrees, 135.0),
			"J J J K retains shared heavy_finish and its broad legacy reach")
	await _reset_case()
	_key(KEY_L, true)
	await _frames(3)
	_tap(KEY_J)
	_tap(KEY_K)
	await _frames(20)
	_check(_player.is_guarding() and _id() == &"", "held Guard does not create a phantom finisher")
	_key(KEY_L, false)
	await _frames(5)
	_check(_id() == &"", "releasing Guard does not replay stale attack taps")
	await _reset_case()
	_tap(KEY_J)
	_check(await _wait_action(&"light_opener"), "expiry fixture uses real opener")
	var runner: ActionRunner = _player.action_runner
	# Hold only the gameplay feedback clock; no fake hit, damage, or receiver event is accepted.
	var window_ticks: int = runner.hold_ticks
	_player.melee_hitbox.local_hitstop.request(float(window_ticks + 5) / float(TICKS), Engine.get_physics_frames())
	_tap(KEY_K)
	var seen_expired := false
	var phantom := false
	for i in window_ticks + 58:
		seen_expired = seen_expired or String(runner.last_decision.get("reason", "")) == "buffer_expired"
		phantom = phantom or String(_id()).contains("heavy")
		await physics_frame
	_check(seen_expired and not phantom and _id() == &"", "expired buffered Heavy never fires late or from neutral")
	await _reset_case()
	var whiff_id: StringName = await _route_heavy(1)
	_check(whiff_id == EARLY, "early swing is still legal on a Light whiff")
	if whiff_id == EARLY:
		var action: CombatAction = _player.action_runner.current_action
		var total: int = _time_ticks(action.startup_seconds + action.active_seconds + action.recovery_seconds)
		var recovery_tick: int = _time_ticks(action.startup_seconds + action.active_seconds) + 2
		await _wait_tick(whiff_id, recovery_tick)
		_tap(KEY_F)
		await _frames(4)
		_check(not _player.is_dodging() and _id() == EARLY and _player.melee_hitbox.accepted_receiver_ids.is_empty(),
			"whiff recovery cannot dodge-cancel; no fabricated contact")
		var waited: bool = await _wait_tick(whiff_id, total - 1)
		_check(waited and not _player.is_dodging(), "early whiff must keep its complete authored recovery")
		await _frames(2)
		_check(_id() == &"", "whiff ends without a phantom Heavy start")

func _rapid_keys_case() -> void:
	await _reset_case()
	_tap(KEY_J)
	if not await _wait_action(&"light_opener") or not await _wait_tick(&"light_opener", 6):
		_check(false, "rapid input fixture enters opener")
		return
	_tap(KEY_J)
	await _frames(2)
	_check(_id() == &"light_opener" and _player.action_runner.get_buffered_action() == &"attack",
		"second J is still buffered, not an already started second Light")
	_tap(KEY_K)
	var first_heavy := &""
	var entered_follow := false
	for i in 25:
		entered_follow = entered_follow or _id() == &"light_follow"
		if String(_id()).contains("heavy"):
			first_heavy = _id()
			break
		await physics_frame
	_check(not entered_follow and first_heavy == EARLY, "stock precedence with very rapid raw JJK still takes opener's Heavy route")
	print("KATANA_RAPID_JJK entered_second_light=%s resulting_heavy=%s" % [entered_follow, first_heavy])

func _carry_case(from_katana: bool) -> void:
	var gauntlets: WeaponDef = WeaponRegistry.get_def(&"gauntlets")
	var loadout := WeaponLoadout.new()
	var old_def: WeaponDef = _katana if from_katana else gauntlets
	var new_def: WeaponDef = gauntlets if from_katana else _katana
	loadout.slots = [old_def, new_def] as Array[WeaponDef]
	_check(_player.set_loadout(loadout) and _player.active_weapon().id == old_def.id, "carry fixture equips both real weapons")
	await _reset_case()
	var front: AshGrunt = _targets[0]
	var flank: AshGrunt = _targets[1]
	_place(front, FORWARD * 1.35)
	await _frames(12)
	var switches: Array[Dictionary] = []
	var capture := func(event: String, data: Dictionary) -> void:
		if event == "weapon_switch":
			switches.append(data)
	_player.weapon_log.connect(capture)
	_tap(KEY_J)
	var old_started: bool = await _wait_action(old_def.opener_id)
	var old_runner: ActionRunner = _player.action_runner
	var light_instance: int = old_runner.instance_id
	await _wait_tick(old_def.opener_id, 6)
	_tap(KEY_TAB)
	for i in 56:
		if not switches.is_empty():
			break
		await physics_frame
	_player.weapon_log.disconnect(capture)
	_check(old_started and front.receiver.hit_count == 1
		and int(front.receiver.last_event.get("attack_instance", 0)) == light_instance and flank.receiver.hit_count == 0,
		"one real outgoing Light hit unlocked the switch, with no outgoing flank hit")
	_check(switches.size() == 1 and switches[0].get("carry_step") == 1 and switches[0].get("cancel") == true
		and switches[0].get("from") == String(old_def.id) and switches[0].get("to") == String(new_def.id)
		and _player.active_weapon().id == new_def.id and old_runner.current_action_id == &"" and _id() == &"",
		"switch is a one-step hit cancel: old runner reset and new weapon starts neutral")
	if switches.is_empty():
		return
	var front_before: float = front.receiver.health
	_tap(KEY_K)
	var expected: StringName = gauntlets.neutral_heavy_id if from_katana else LEGACY_HEAVY
	var carried: bool = await _wait_action(expected, 2)
	var runner: ActionRunner = _player.action_runner
	var instance: int = runner.instance_id
	_check(carried and instance > light_instance, "carried Heavy keeps its original weapon action and next fresh attack instance")
	if not carried:
		return
	if from_katana:
		_check(_player.weapon_loadout.active == 1 and runner.get_buffered_action() == &"", "reverse carry consumes one Heavy tap on the new slot")
		print("KATANA_CARRY reverse active=%s carry=%s heavy=%s state=%s instance=%d"
			% [_player.active_weapon().id, switches[0]["carry_step"], _id(), switches[0]["player_state"], instance])
		return
	var action: CombatAction = runner.current_action
	var strike: int = _time_ticks(action.hit_windows[0].x)
	_check(await _wait_tick(LEGACY_HEAVY, strike - 1), "legacy carry reaches its real hit window")
	var origin: Vector3 = _player.motor.global_position
	var heading: Vector3 = _player.motor.facing
	_place(flank, Vector3(origin.x, 0.0, origin.z) + heading.rotated(Vector3.UP, deg_to_rad(78.0)) * 1.8)
	var ended: bool = await _wait_action(&"")
	var front_damage: float = front_before - front.receiver.health
	var flank_damage: float = flank.receiver.max_health - flank.receiver.health
	_check(ended and runner.instance_id == instance and is_equal_approx(action.arc_half_angle_degrees, 135.0)
		and front.receiver.hit_count == 2 and flank.receiver.hit_count == 1
		and int(front.receiver.last_event.get("attack_instance", 0)) == instance
		and int(flank.receiver.last_event.get("attack_instance", 0)) == instance
		and is_equal_approx(front_damage, 28.0 * float(_player.damage_mult))
		and is_equal_approx(flank_damage, 28.0 * float(_player.damage_mult)),
		"legacy carry hits both front and 78-degree flank for 28 each, one instance")
	print("KATANA_CARRY forward carry=%s heavy=%s arc=%.1f state=%s instance=%d front_delta=%.2f flank_delta=%.2f"
		% [switches[0]["carry_step"], action.action_id, action.arc_half_angle_degrees, switches[0]["player_state"], instance, front_damage, flank_damage])

func _run() -> void:
	IsolatedUserConfig.begin("katana_ground_endings")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 42
	_arena = (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false) # fixed encounter; Player and receiver child physics remain live.
	_player = _arena.player
	_katana = WeaponRegistry.get_def(&"katana")
	var loadout := WeaponLoadout.new()
	loadout.slots = [_katana] as Array[WeaponDef]
	_check(_player.set_loadout(loadout) and _player.active_weapon().id == &"katana", "real arena Player explicitly equips Katana")
	for i in 4:
		var actor := _arena.spawn_enemy(&"grunt", Vector3(-7.0 + float(i) * 2.0, 0.0, 8.0)) as AshGrunt
		if actor != null:
			_targets.append(actor)
	_check(_targets.size() == 4, "four actual Grunt receiver fixtures spawned")
	if _targets.size() == 4:
		await _reset_case()
		_check(_player.motor.is_on_floor(), "Player grounded in production arena")
		_sim_pose_data()
		await _geometry_case(1, EARLY, [1, 1, 1, 0])
		await _geometry_case(2, LATE, [1, 0, 0, 0])
		# The stock swept sphere size/lunge can still touch multiple adjacent grunts point-blank.
		await _geometry_case(1, EARLY, [1, 1, 1, 1], [30.0, 78.0, 95.0, 180.0], 0.65)
		await _geometry_case(2, LATE, [1, 1, 1, 0], [30.0, 78.0, 95.0, 180.0], 0.65)
		await _landed_chain_case(1)
		await _landed_chain_case(2)
		await _push_case()
		await _controls_cases()
		await _rapid_keys_case()
		await _carry_case(false)
		await _carry_case(true)
	_arena.queue_free()
	await _frames(4)
	IsolatedUserConfig.end()
	_finish("KATANA_GROUND_ENDINGS")
