extends SceneTree

# Headless smoke for aerial combat (P4): launcher, air chain, juggle limits, slam, elite gate, get-up.
#   godot --headless --path . --script res://tests/playtest/aerial_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const KEY_J := 74
const KEY_K := 75
const KEY_O := 79
const KEY_I := 73
const KEY_SPACE := 32

const LAUNCH_EVENT := {"damage": 5.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 9, 0), "knockback_speed_mps": 1.0}
const AIR_EVENT := {"damage": 5.0, "style_event": "air_light_1_hit", "launch_velocity_mps": Vector3(0, 0, 0)}

var _fail := 0
var _player: Node3D
var _tuning: AshAerialTuning

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	root.add_child(body)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _device_key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _device_tap(code: int) -> void:
	_device_key(code, true)
	_device_key(code, false)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _enemy(scene: PackedScene, pos: Vector3, id: int) -> Node3D:
	var enemy := scene.instantiate() as Node3D
	root.add_child(enemy)
	enemy.global_position = pos
	enemy.setup(null, null, id, 30.0)
	var receiver := enemy.get_node("HitReceiver") as HitReceiver
	receiver.max_health = 100000.0
	receiver.reset_health()
	return enemy

func _wait_until(cond: Callable, max_frames: int) -> int:
	for i in max_frames:
		if cond.call():
			return i
		await physics_frame
	return -1

func _run() -> void:
	SkillSandbox.use_requested_profile()
	_tuning = AshAerialTuning.shared()
	_floor()
	_check(_tuning.max_air_hits >= 2 and _tuning.hang_decay < 1.0, "tuning loads with decaying hang and a hit limit")

	await _body_tests()
	await _grunt_tests()
	await _elite_tests()
	await _caster_tests()
	await _player_route_tests()
	await _launcher_space_tests()
	await _launcher_grace_tests()
	await _weapon_fallback_tests()

	print("aerial smoke: %d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)

func _body_tests() -> void:
	var body := AshAirborneBody.new(_tuning)
	_check(body.apply_event(LAUNCH_EVENT, false) == &"none", "ineligible body is not launched")
	_check(body.apply_event(LAUNCH_EVENT, true) == &"launched" and body.airborne, "eligible body launches")
	var hits := 0
	var frames := 0
	while body.airborne and frames < 1200:
		if frames % 6 == 0:
			body.apply_event(AIR_EVENT, true)
			if not body.forced_fall:
				hits += 1
		body.step(1.0 / 60.0)
		frames += 1
	_check(not body.airborne and hits <= _tuning.max_air_hits + 1, "spam juggle is forced down after the hit budget (%d hits, %d frames)" % [hits, frames])
	_check(body.last_landing_knockdown and body.getup_left > 0.0, "limit-forced fall knocks down with a get-up window")
	_check(not body.can_launch(), "no relaunch during get-up / immunity")
	body.tick_timers(10.0)
	_check(body.can_launch(), "relaunch allowed once get-up and immunity are over")
	# no infinite even with zero hits: the air-time cap forces the fall
	body.launch(9.0)
	frames = 0
	while body.airborne and frames < 1200:
		body.step(1.0 / 60.0)
		frames += 1
	_check(not body.airborne and frames <= int((_tuning.max_air_seconds + 1.0) * 60.0), "idle launch lands (%d frames)" % frames)

func _grunt_tests() -> void:
	var g := _enemy(GRUNT, Vector3(0, 0, -8), 101) as AshGrunt
	var rec: HitReceiver = g.get_node("HitReceiver")
	rec.apply_damage(LAUNCH_EVENT)
	await _step(8)
	_check(g.is_airborne() and g.global_position.y > 0.3, "launcher lifts a grunt (y=%.2f)" % g.global_position.y)
	_check(g.get_state_label() == "airborne", "grunt reports airborne")
	var marker := g.get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
	_check(marker != null and marker.visible and absf(marker.global_position.y) < 0.1, "ground marker shown under the airborne grunt")
	var apex := 0.0
	var hits := 0
	var guard := 0
	while g.is_airborne() and guard < 900:
		if guard % 7 == 0:
			rec.apply_damage(AIR_EVENT)
			if not g.air.forced_fall:
				hits += 1
		await _step(1)
		apex = maxf(apex, g.global_position.y)
		guard += 1
		if guard == 40:
			_check(g.is_airborne(), "air chain keeps the grunt up after 40 frames")
	_check(not g.is_airborne() and hits <= _tuning.max_air_hits + 2, "juggle limit forces the fall (%d hits, apex %.2f)" % [hits, apex])
	await _step(3)
	_check(g.get_state_label() == "getup" and is_zero_approx(g.global_position.y), "grunt lands and gets up")
	_check(marker != null and not marker.visible, "ground marker hidden after landing")
	rec.apply_damage(LAUNCH_EVENT)
	await _step(4)
	_check(not g.is_airborne(), "no re-launch while getting up (%s)" % g.get_state_label())
	var got_up := await _wait_until(func() -> bool: return g.get_state_label() not in ["getup", "hitstun"] and not g.is_airborne(), 240)
	_check(got_up >= 0, "grunt gets up and returns to its AI (%s)" % g.get_state_label())
	# spike (air finisher) knocks down fast
	await _step(int((_tuning.relaunch_immunity_seconds + _tuning.knockdown_getup_seconds + 0.5) * 60.0))
	rec.apply_damage(LAUNCH_EVENT)
	await _step(10)
	var spike := {"damage": 5.0, "style_event": "air_finisher_hit", "launch_velocity_mps": Vector3(0, -16, 0)}
	var was_up := g.is_airborne()
	rec.apply_damage(spike)
	await _step(30)
	_check(was_up and not g.is_airborne() and g.air.last_landing_knockdown, "air finisher spikes the grunt into a knockdown")
	# killed in the air: falls and dissolves cleanly
	await _step(int((_tuning.relaunch_immunity_seconds + _tuning.knockdown_getup_seconds + 0.5) * 60.0))
	rec.apply_damage(LAUNCH_EVENT)
	await _step(6)
	rec.apply_damage({"damage": 9999999.0, "style_event": "air_light_1_hit"})
	await _step(30)
	_check(g.is_dead() and absf(g.global_position.y) < 0.05, "enemy killed in the air falls to the ground")
	await _step(40)

func _elite_tests() -> void:
	var e := _enemy(ELITE, Vector3(0, 0, -10), 201) as AshElite
	var rec: HitReceiver = e.get_node("HitReceiver")
	rec.apply_damage(LAUNCH_EVENT)
	await _step(8)
	_check(not e.is_airborne() and e.global_position.y < 0.05, "elite is not launched while its posture holds")
	e.receive_issen("deflect", {"damage": 1.0, "posture": 50.0})
	await _step(2)
	e.receive_issen("deflect", {"damage": 1.0, "posture": 50.0})
	await _step(2)
	_check(e.is_broken(), "elite posture broken")
	rec.apply_damage(LAUNCH_EVENT)
	await _step(8)
	_check(e.is_airborne() and e.global_position.y > 0.3, "posture-broken elite can be launched")
	var guard := 0
	while e.is_airborne() and guard < 900:
		if guard % 7 == 0:
			rec.apply_damage(AIR_EVENT)
		await _step(1)
		guard += 1
	_check(not e.is_airborne(), "launched elite lands within the juggle limit")
	await _step(240)
	_check(not e.is_airborne() and e.get_state_label() != "getup", "elite recovers and re-arms after landing (%s)" % e.get_state_label())
	e.queue_free()

func _caster_tests() -> void:
	var c := _enemy(CASTER, Vector3(0, 0, -10), 301) as AshCaster
	var rec: HitReceiver = c.get_node("HitReceiver")
	rec.apply_damage(LAUNCH_EVENT)
	await _step(8)
	_check(c.is_airborne() and c.global_position.y > 0.3, "launcher lifts a caster")
	var guard := 0
	while c.is_airborne() and guard < 900:
		if guard % 7 == 0:
			rec.apply_damage(AIR_EVENT)
		await _step(1)
		guard += 1
	_check(not c.is_airborne(), "caster lands within the juggle limit")
	await _step(3)
	_check(c.get_state_label() == "getup", "caster gets up after landing")
	var up := await _wait_until(func() -> bool: return c.get_state_label() == "reposition", 240)
	_check(up >= 0, "caster resumes after the get-up window")
	c.queue_free()

func _new_player() -> Node3D:
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(player)
	return player

func _player_route_tests() -> void:
	_player = _new_player()
	await _step(8)
	_check(_player.action_runner.validation_errors.is_empty(), "katana moveset + aerial set validates: %s" % str(_player.action_runner.validation_errors))
	for id in [&"launcher", &"air_light_1", &"air_light_2", &"air_light_3", &"air_finisher", &"slam"]:
		_check(_player.action_runner.has_action(id), "player has action %s" % id)
	var grunt := _enemy(GRUNT, Vector3(0, 0, -1.3), 401) as AshGrunt
	var other := _enemy(GRUNT, Vector3(2.0, 0, 0.5), 402) as AshGrunt
	var other_rec: HitReceiver = other.get_node("HitReceiver")
	var grunt_rec: HitReceiver = grunt.get_node("HitReceiver")
	await _step(4)
	# launcher held = follow-jump
	_key(KEY_O, true)
	var lifted := await _wait_until(func() -> bool: return grunt.is_airborne(), 40)
	_check(lifted >= 0, "launcher action lifts the grunt (after %d frames)" % lifted)
	var jumped := await _wait_until(func() -> bool: return _player.motor.global_position.y > 1.3, 30)
	_check(jumped >= 0, "held launcher follows the target into the air (player y=%.2f)" % _player.motor.global_position.y)
	_key(KEY_O, false)
	_check(String(_player.get_state_label()) in ["air", "idle", "move"] or String(_player.get_state_label()).begins_with("attack"), "player state while rising: %s" % _player.get_state_label())
	var marker := _player.get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
	await _step(2)
	_check(marker != null and marker.visible, "ground marker shown under the airborne player")
	# air chain
	var hp_before: float = grunt_rec.health
	var air_hits_before := grunt.air.air_hits
	_tap(KEY_J)
	await _step(10)
	_tap(KEY_J)
	await _step(12)
	_check(grunt_rec.health < hp_before, "air light chain damages the juggled grunt (hp %.0f -> %.0f)" % [hp_before, grunt_rec.health])
	_check(grunt.air.air_hits > air_hits_before and grunt.is_airborne(), "air chain keeps the grunt suspended (air hits %d)" % grunt.air.air_hits)
	_check(_player.motor.global_position.y > 1.0, "player stays aloft during the air chain (y=%.2f)" % _player.motor.global_position.y)
	# slam
	var other_hp: float = other_rec.health
	_tap(KEY_I)
	var started := await _wait_until(func() -> bool: return _player.get_state_label() == "slam", 24)
	_check(started >= 0, "slam starts from the air chain recovery (%s)" % _player.get_state_label())
	var landed := await _wait_until(func() -> bool: return _player.motor.is_on_floor(), 90)
	_check(landed >= 0, "slam drives the player down (frames %d)" % landed)
	await _step(1)
	_check(other_rec.health < other_hp, "slam shockwave damages a nearby enemy (hp %.0f -> %.0f)" % [other_hp, other_rec.health])
	var snap: Dictionary = _player.action_runner.snapshot()
	_check(snap.action_id == &"slam" and snap.phase == "recovery", "landing recovery window after the slam (%s/%s)" % [snap.action_id, snap.phase])
	await _step(40)
	_check(_player.action_runner.current_action == null and not _player._aerial.slam_active and not _player._aerial.airborne, "landing state resets after recovery")
	# slam is refused on the ground
	_tap(KEY_I)
	await _step(4)
	_check(_player.action_runner.current_action == null, "slam does nothing on the ground")
	# slam hits an airborne enemy as a spike
	grunt.queue_free()
	other.queue_free()
	await _step(2)

	# spam route: launcher, mash light + heavy + slam; nothing stays up forever
	var victim := _enemy(GRUNT, Vector3(0, 0, -1.3), 403) as AshGrunt
	await _step(int((_tuning.relaunch_immunity_seconds + 0.5) * 60.0))
	_tap(KEY_O)
	_key(KEY_O, true)
	await _step(14)
	_key(KEY_O, false)
	var spam_frames := 0
	var air_frames := 0
	while spam_frames < 1500:
		if spam_frames % 5 == 0:
			_tap(KEY_J)
		if spam_frames % 17 == 0:
			_tap(KEY_K)
		await _step(1)
		spam_frames += 1
		if victim.is_airborne():
			air_frames += 1
		if spam_frames > 60 and not victim.is_airborne() and victim.get_state_label() == "getup":
			break
	_check(not victim.is_airborne() and air_frames > 0, "spam script cannot keep an enemy airborne (%d air frames)" % air_frames)
	_check(victim.air.last_air_hits <= _tuning.max_air_hits + 2, "spam juggle hits are bounded (%d)" % victim.air.last_air_hits)
	victim.queue_free()
	_player.queue_free()
	await _step(2)

## Use real input edges and real hit receivers; never mutate a player's buffer to simulate the result.
func _launcher_space_tests() -> void:
	for route: String in ["startup", "hitstop", "recovery", "whiff", "elite", "late", "pooled", "guard_seen", "guard_down"]:
		_player = _new_player()
		var target: Node3D = null
		if route != "whiff":
			target = _enemy(ELITE if route == "elite" else GRUNT, Vector3(0, 0, -1.3), 440)
		await _step(8)
		_device_tap(KEY_O)
		await _step(2)
		var aerial: AshPlayerAerial = _player._aerial
		# Edge's Air Appetite raises the per-flight budget in the max-skill balance subprocesses.
		var expected_budget: int = SkillRuntime.aerial_tuning(_tuning).player_max_air_actions
		_check(aerial.launchers == 1 and aerial.follow_jumps == 0, "%s: release launcher after one press" % route)
		var press_tick: int = _player.physics_tick
		match route:
			"startup", "whiff", "elite":
				_device_tap(KEY_SPACE)
			"hitstop":
				var held := await _wait_until(func() -> bool: return _player.melee_hitbox.is_feedback_held(), 20)
				_check(held >= 0, "Space test reaches real hitstop")
				press_tick = _player.physics_tick
				_device_tap(KEY_SPACE)
			"recovery":
				var recovered := await _wait_until(func() -> bool: return _player.action_runner.snapshot().get("phase") == "recovery", 35)
				_check(recovered >= 0, "Space test reaches launcher recovery")
				press_tick = _player.physics_tick
				_device_tap(KEY_SPACE)
			"late":
				await _wait_until(func() -> bool: return _player.action_runner.current_action == null, 50)
				await _step(8)
				press_tick = _player.physics_tick
				_device_tap(KEY_SPACE)
			"pooled":
				var lifted := await _wait_until(func() -> bool: return target.is_airborne(), 20)
				_check(lifted >= 0 and target.receiver.is_alive(), "pooled fixture: live lift occurred")
				target.park()
				_device_tap(KEY_SPACE)
			"guard_seen":
				_device_tap(KEY_SPACE)
				var held := await _wait_until(func() -> bool: return _player.melee_hitbox.is_feedback_held(), 20)
				_check(held >= 0, "guard fixture: guard interrupts queued Jump inside hitstop")
				_device_key(KEY_L, true)
				await _step(2)
				_device_key(KEY_L, false)
			"guard_down":
				var held := await _wait_until(func() -> bool: return _player.melee_hitbox.is_feedback_held(), 20)
				_check(held >= 0, "guard fixture: held guard can reject a fresh Jump inside hitstop")
				_device_key(KEY_L, true)
				_device_tap(KEY_SPACE)
				await _step(2)
				_device_key(KEY_L, false)
		var follow_tick := await _wait_until(func() -> bool: return aerial.follow_jumps == 1, 35)
		if route in ["startup", "hitstop", "recovery"]:
			_check(follow_tick >= 0 and target.is_airborne() and aerial.airborne and aerial.jumps == 0, "%s: Space follows the confirmed lift (input-to-follow %d ticks)" % [route, _player.physics_tick - press_tick])
			if follow_tick >= 0:
				_check(aerial.snapshot().air_budget == expected_budget and not _player.melee_hitbox.is_feedback_held(), "%s: one takeoff, correct air budget, after hitstop" % route)
				await _step(65)
				_check(aerial.follow_jumps == 1 and aerial.jumps == 0 and not aerial.airborne, "%s: buffered Space consumed once" % route)
		else:
			_check(follow_tick == -1 and aerial.follow_jumps == 0, "%s: no follow-jump without a valid lift window" % route)
			if route == "elite":
				var receiver := target.get_node("HitReceiver") as HitReceiver
				_check(receiver.hit_count == 1 and not target.is_airborne(), "the intact elite was hit but never lifted")
			elif route == "late":
				_check(aerial.jumps == 1, "after the follow grace expires Space remains a normal jump")
			elif route == "whiff":
				target = _enemy(GRUNT, Vector3(0, 0, -1.3), 441)
				await _step(4)
				_device_tap(KEY_O)
				await _step(22)
				_check(target.is_airborne() and aerial.launchers == 2 and aerial.follow_jumps == 0, "Space buffered on a whiff never carries into a later confirmed launcher")
		if target != null:
			target.queue_free()
		_player.queue_free()
		await _step(2)

## Owner route: Bow -> Chain Whip, launch and release, then Space after the runner went idle.
## The old window was already closed here despite the same victim visibly staying airborne.
func _launcher_grace_tests() -> void:
	for route: String in ["owner", "last_recovery", "boundary", "expired", "whiff_other", "elite", "parked", "killed", "landed", "swapped", "new_action", "stale_hold", "guard", "late_o"]:
		_player = _new_player()
		_player.set_loadout(WeaponRegistry.build_loadout([&"bow", &"chain_whip"]))
		await _step(8)
		_device_tap(KEY_TAB)
		await _step(9)
		_check(_player.active_weapon().id == &"chain_whip", "%s: Bow switched to Chain Whip" % route)
		var target_position := Vector3(0, 0, 5.0) if route == "whiff_other" else Vector3(0, 0, -1.3)
		var target := _enemy(ELITE if route == "elite" else GRUNT, target_position, 450) as AshGrunt
		var aerial: AshPlayerAerial = _player._aerial
		var runner: ActionRunner = _player.action_runner
		await _step(4)
		if route == "stale_hold":
			_device_key(KEY_SPACE, true)
			await _step(65)
			_check(aerial.jumps == 1 and not aerial.airborne and _player.collector.get_held(&"jump"), "old Space is still held after a normal jump, before launching")
		_device_tap(KEY_O)
		await _step(2)
		_check(runner.current_action_id == &"launcher" and aerial.launchers == 1, "%s: one grounded launcher starts" % route)
		if route == "last_recovery":
			var action: CombatAction = runner.current_action
			var ticks_to_end := ceili((action.startup_seconds + action.active_seconds + action.recovery_seconds) * 60.0 - 1e-6)
			var at_tail := await _wait_until(func() -> bool: return runner.elapsed_ticks == ticks_to_end - 1, 55)
			var outside_old_window: bool = _player.physics_tick + 1 - aerial._launcher_hit_tick > roundi(_tuning.follow_jump_window_seconds * 60.0)
			_check(at_tail >= 0 and runner.snapshot().phase == "recovery" and target.is_airborne() and outside_old_window, "last-recovery fixture is past the old hit window but enemy still airborne")
			_device_tap(KEY_SPACE)
			await _step(1)
			_check(aerial.follow_jumps == 1 and aerial.jumps == 0 and aerial.airborne, "Space follows at the end of recovery without a gap before grace")
			target.queue_free()
			_player.queue_free()
			await _step(2)
			continue
		var ended := await _wait_until(func() -> bool: return runner.current_action == null, 55)
		_check(ended >= 0 and runner.last_decision.get("decision") == "natural_end" and aerial.follow_jumps == 0, "%s: launcher ends naturally with no follow yet" % route)
		var idle_tick: int = _player.physics_tick
		var press_after: int = 3
		match route:
			"boundary":
				press_after = 6
			"expired":
				press_after = 7
			"whiff_other":
				_check(target.receiver.hit_count == 0, "the launcher never hit the unrelated target")
				target.receiver.apply_damage(LAUNCH_EVENT)
			"elite":
				_check(target.receiver.hit_count == 1 and not target.is_airborne(), "armored contact does not arm grace")
			"parked":
				target.park()
			"killed":
				target.receiver.apply_damage({"damage": 1000000.0, "style_event": "fixture_lethal"})
			"landed":
				target.receiver.apply_damage({"damage": 1.0, "style_event": "air_finisher_hit", "launch_velocity_mps": Vector3(0, -50, 0)})
				press_after = 6
			"swapped":
				_device_tap(KEY_TAB)
			"new_action":
				_device_tap(KEY_J)
			"guard":
				_device_key(KEY_L, true)
		await _step(press_after - 1)
		if route in ["owner", "last_recovery", "boundary", "expired", "whiff_other"]:
			_check(target.is_airborne(), "%s: target is still airborne at input time" % route)
		elif route == "landed":
			_check(not target.is_airborne(), "spiked victim has actually landed before late Space")
		if route == "new_action":
			_check(runner.current_action != null and runner.current_action_id != &"launcher", "a separate ground attack owns the runner before Space")
		if route != "stale_hold":
			_device_tap(KEY_O if route == "late_o" else KEY_SPACE)
		await _step(1)
		var offset: int = _player.physics_tick - idle_tick
		if route in ["owner", "boundary"]:
			_check(offset == press_after and aerial.follow_jumps == 1 and aerial.jumps == 0 and aerial.airborne, "%s: Space at +%d after natural end follows the same lift, not a neutral jump (%d follow, %d jump)" % [route, offset, aerial.follow_jumps, aerial.jumps])
			await _step(65)
			_check(aerial.follow_jumps == 1 and aerial.jumps == 0 and not aerial.airborne, "%s: fresh late Space is consumed exactly once" % route)
		elif route == "guard":
			_device_key(KEY_L, false)
			await _step(3)
			_check(aerial.follow_jumps == 0, "releasing guard does not replay a guarded late Space")
		elif route == "late_o":
			_check(aerial.launchers == 2 and aerial.follow_jumps == 0 and aerial.jumps == 0, "late O starts its normal next launcher, not the late Space follow")
		elif route == "stale_hold":
			_device_key(KEY_SPACE, false)
			_check(aerial.follow_jumps == 0 and aerial.jumps == 1 and not aerial.airborne, "no second takeoff from Space held before this launcher")
		elif route == "new_action":
			_check(aerial.follow_jumps == 0, "new action ownership cannot reuse the prior launcher grace")
		else:
			_check(aerial.follow_jumps == 0 and aerial.jumps == 1, "%s: Space at +%d is a normal jump" % [route, offset])
		target.queue_free()
		_player.queue_free()
		await _step(2)

func _weapon_fallback_tests() -> void:
	for id in WeaponRegistry.available_ids():
		var def := WeaponRegistry.get_def(id)
		var loadout := WeaponRegistry.build_loadout([id])
		var player := _new_player()
		await _step(4)
		var ok: bool = player.set_loadout(loadout)
		var runner: ActionRunner = player.action_runner
		_check(ok and runner.validation_errors.is_empty(), "%s loadout validates with the aerial set %s" % [id, str(runner.validation_errors)])
		_check(runner.has_action(&"launcher") and runner.has_action(&"slam") and runner.air_opener_id == &"air_light_1", "%s gets launcher, air chain and slam" % id)
		player.queue_free()
		await _step(2)
		if def == null:
			_check(false, "%s def missing" % id)
