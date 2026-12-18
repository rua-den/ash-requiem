extends "res://tests/playtest/support/smoke_base.gd"

# Target lock in the real arena: input, range loss, live despawn, real KO and lock events.
# Also covers the gauntlet charge-release direction fix.
#   godot --headless --path . --script res://tests/playtest/target_lock_smoke.gd
# Set ASH_TARGET_LOCK_TRACE=1 to emit TARGET_LOCK_TRACE JSON checkpoints for before/after comparison.
# Set ASH_TARGET_AIM_TRACE=1 to also exercise and trace melee facing and startup lunge.

const KEY_A := 65
const KEY_K := 75

var _arena: Node
var _player: Node3D
var _events: Array[Dictionary] = []
var _trace_enabled: bool = OS.get_environment("ASH_TARGET_LOCK_TRACE") == "1"

## Keyboard key currently bound to an action (a player's remap in user:// must not break the smoke).
func _bound(action: StringName) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return int((ev as InputEventKey).physical_keycode)
	return 0

func _locked() -> int:
	return int(_arena.get("selector").get_locked_id())

func _trace_selection(checkpoint: String) -> void:
	if not _trace_enabled:
		return
	var selection: Dictionary = _player.get("_target_snapshot")
	var candidate_ids: Array[int] = []
	for candidate: Dictionary in selection.get("candidates", []):
		candidate_ids.append(int(candidate["id"]))
	_trace({
		"checkpoint": checkpoint,
		"candidate_ids": candidate_ids,
		"selected_id": selection.get("selected_id", 0),
		"locked_id": _locked(),
		"target_available": _player.get("_target_available"),
		"mode": selection.get("mode", ""),
		"reason": selection.get("reason", ""),
		"resolved_aim": _trace_vector(selection.get("resolved_aim", Vector3.ZERO)),
	})

## Lock is a held button: a fresh press acquires (releasing first so the edge is new), `_lock_up` drops it.
func _lock_down() -> void:
	_key(_bound(&"target_lock"), false)
	_key(_bound(&"target_lock"), true)

func _lock_up() -> void:
	_key(_bound(&"target_lock"), false)

func _trace_release(checkpoint: String) -> void:
	if not _trace_enabled:
		return
	_trace({
		"checkpoint": checkpoint,
		"action_id": _player.action_runner.current_action_id,
		"facing": _trace_vector(_player.motor.facing),
		"velocity_x": _player.motor.velocity.x,
	})

func _trace_vector(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]

func _trace(row: Dictionary) -> void:
	row["tick"] = _player.get("physics_tick")
	print("TARGET_LOCK_TRACE " + JSON.stringify(row, "", true, true))

func _place(g: Node3D, offset: Vector3) -> void:
	g.global_position = _player.motor.global_position + offset
	g.set_physics_process(false)

func _run() -> void:
	IsolatedUserConfig.begin("target_lock_smoke")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(60)
	_player = _arena.get("player")
	input_target = _player
	var record_lock := func(event: String, data: Dictionary) -> void:
		if event == "target_lock":
			_events.append(data)
			if _trace_enabled:
				_trace({"event": event, "data": data})
	_player.weapon_log.connect(record_lock)
	var grunts: Array = _arena.get("grunts")
	_check(grunts.size() >= 1, "arena spawned an enemy via the encounter director")
	_arena.call("_spawn_grunt")
	await _frames(2)
	grunts = _arena.get("grunts")
	_check(grunts.size() >= 2, "second enemy spawned later is in the roster (%d)" % grunts.size())
	var a: Node3D = grunts[0]
	var b: Node3D = grunts[1]
	_player.motor.global_position = Vector3.ZERO
	_place(a, Vector3(0, 0, -3))
	_place(b, Vector3(2, 0, -4))
	await _frames(4)
	var arena_selector: AshTargetSelector = _arena.get("selector")
	_check(arena_selector != null and _player.get("_target_selector") == arena_selector, "arena wires the selector into the player")
	_trace_selection("soft_selection")
	_lock_down()
	await _frames(4)
	var id_a := int(a.get("stable_id"))
	var id_b := int(b.get("stable_id"))
	_check(_locked() == id_a, "target_lock press hard-locks the nearest enemy (locked %d, nearest %d)" % [_locked(), id_a])
	_check(_events.size() == 1 and _events[0].get("state") == "on" and int(_events[0].get("id", 0)) == id_a, "log event target_lock on with id %s" % str(_events))
	_trace_selection("acquire")
	var marker: Node3D = _arena.get("_target_marker")
	await _frames(2)
	_check(marker != null and marker.visible, "lock marker is visible on the locked enemy")
	# a roster change (new spawn / kill elsewhere) must not drop the lock
	_arena.call("_refresh_candidates")
	await _frames(2)
	_check(_locked() == id_a, "roster refresh keeps the lock")
	_trace_selection("roster_refresh")
	_tap(_bound(&"target_switch"))
	await _frames(4)
	_check(_locked() == id_b, "target_switch cycles to the other enemy (%d)" % _locked())
	_check(_events.size() == 2 and _events[1].get("state") == "switch" and int(_events[1].get("id", 0)) == id_b, "log event target_lock switch")
	_trace_selection("cycle")
	_tap(_bound(&"target_switch"))
	await _frames(4)
	_check(_locked() == id_a, "target_switch cycles back")
	_trace_selection("cycle_back")
	# out of range drops the lock; it does NOT transfer to the other valid enemy (successor is death-only)
	var events_before := _events.size()
	_place(a, Vector3(0, 0, -30))
	await _frames(4)
	_check(_locked() == 0, "lock drops (no successor) when the target leaves range (%d)" % _locked())
	_check(not _events.any(func(e: Dictionary) -> bool: return e.get("reason") == "successor_after_death") and _events.size() == events_before + 1 and _events[_events.size() - 1].get("state") == "off", "range loss logs off, not a successor switch %s" % str(_events.slice(events_before)))
	_trace_selection("range_drop")
	_place(b, Vector3(2, 0, -40))
	await _frames(4)
	_check(_locked() == 0, "lock stays clear when no enemy is left in range")
	_trace_selection("range_clear")
	_place(b, Vector3(2, 0, -4))
	await _frames(2)
	# release / reacquire
	_lock_down()
	await _frames(4)
	var before_off := _locked()
	_lock_up()
	await _frames(4)
	_check(before_off != 0 and _locked() == 0, "releasing the held lock button drops the lock")
	_trace_selection("release")
	_lock_down()
	await _frames(4)
	var cur := _locked()
	_check(cur == id_b, "reacquire picks the enemy in range (%d)" % cur)
	_trace_selection("reacquire")
	# Tutorial-style removal recycles this real enemy while its receiver still has health.
	_place(a, Vector3(2, 0, -4))
	await _frames(2)
	var receiver_b := b.get_node("HitReceiver") as HitReceiver
	var old_kills := int(_arena.get("kills"))
	events_before = _events.size()
	_arena.despawn_enemy(b)
	await _frames(4)
	_check(receiver_b.health > 0.0 and int(_arena.get("kills")) == old_kills,
		"alive despawn recycles an enemy without counting a kill")
	var lost_events := _events.slice(events_before)
	_check(_locked() == 0 and lost_events.size() == 1 and lost_events[0].get("state") == "off"
		and lost_events[0].get("reason") != "successor_after_death",
		"alive despawn drops lock without switching (%s)" % str(lost_events))
	_trace_selection("alive_despawn")

	# A recycled node gets a fresh id, then actual lethal damage reaches the arena's died handler.
	var next_grunt := _arena.call("_spawn_grunt") as Node3D
	_place(next_grunt, Vector3(0, 0, -2))
	await _frames(2)
	if _locked() != 0:
		# Keep this probe meaningful on the unfixed baseline even after the despawn check fails.
		_lock_up()
		await _frames(4)
	_lock_down()
	await _frames(4)
	var next_id := int(next_grunt.get("stable_id"))
	_check(next_id != id_b and _locked() == next_id, "explicit lock acquires new spawn id (%d)" % _locked())
	events_before = _events.size()
	await _deal_lethal_damage(next_grunt)
	_check(int(_arena.get("kills")) == old_kills + 1 and not _arena.get("grunts").has(next_grunt),
		"lethal damage drives the real enemy death and arena removal")
	var death_events := _events.slice(events_before)
	_check(_locked() == id_a and death_events.size() == 1 and death_events[0].get("state") == "switch"
		and death_events[0].get("reason") == "successor_after_death" and int(death_events[0].get("id", 0)) == id_a,
		"real KO switches once to survivor (%s)" % str(death_events))
	_trace_selection("death_successor")
	events_before = _events.size()
	await _deal_lethal_damage(a)
	var final_events := _events.slice(events_before)
	_check(_locked() == 0 and final_events.size() == 1 and final_events[0].get("state") == "off"
		and int(_arena.get("kills")) == old_kills + 2, "real KO clears lock with no other viable enemy")
	_trace_selection("death_clear")
	_player.weapon_log.disconnect(record_lock)
	if OS.get_environment("ASH_TARGET_AIM_TRACE") == "1":
		var aim_a := _arena.call("_spawn_grunt") as Node3D
		var aim_b := _arena.call("_spawn_grunt") as Node3D
		await _melee_aim(aim_a, aim_b)
	_arena.queue_free()
	_player = null
	await _frames(3)
	await _slam_defeat_transfer()
	await _gauntlet_release()
	IsolatedUserConfig.end()
	_finish("SMOKE_RESULT")

## A real player slam zeroes the receiver before the prewarmed grunt's physics
## can report its death. The lock must survive that ordering, not the dead target's aim.
func _slam_defeat_transfer() -> void:
	var previous_seed := PlaytestSession.fixed_seed
	PlaytestSession.fixed_seed = 5083
	WeaponRegistry.save_loadout(["katana"])
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(8)
	_player = _arena.get("player")
	input_target = _player
	_arena.set("_wave_timer", 1000000.0)
	var grunt_scene: PackedScene = _arena.get("_grunt_scene")
	var pool: AshEnemyPool = _arena.get("_pool")
	var pool_before := pool.free_count(grunt_scene)
	var victim := _arena.call("_spawn_grunt", null, Vector3(0.0, 0.1, -1.15)) as AshGrunt
	var survivor := _arena.call("_spawn_grunt", null, Vector3(3.0, 0.1, -4.0)) as AshGrunt
	_check(pool.free_count(grunt_scene) == pool_before - 2, "slam uses two real prewarmed grunts")
	_arena.get("director").max_attackers = 0
	victim.speed_mult = 0.0
	survivor.speed_mult = 0.0
	victim.receiver.health = 1.0
	_player.motor.facing = Vector3.FORWARD
	var slam_lock_events: Array[Dictionary] = []
	var record_lock := func(event: String, data: Dictionary) -> void:
		if event == "target_lock":
			slam_lock_events.append(data)
	_player.weapon_log.connect(record_lock)
	await _frames(5)
	_lock_down()
	await _frames(3)
	_check(_locked() == victim.stable_id, "slam probe hard-locks the nearer victim")

	var aerial := _player.get("_aerial") as AshPlayerAerial
	var jump_key := _bound(&"jump")
	_key(jump_key, true)
	for i in 23:
		if aerial.height() >= 0.65:
			break
		await _frames(1)
	_key(jump_key, false)
	_check(aerial.height() >= 0.65, "keyboard jump reaches valid slam height")
	_tap(_bound(&"slam"))
	for i in 65:
		if int(_arena.get("kills")) > 0:
			break
		await _frames(1)
	await _frames(3)
	var shockwave: Array[Dictionary] = aerial.last_slam_events
	_check(shockwave.size() == 1 and int(shockwave[0].get("receiver_id", 0)) == victim.stable_id
		and is_zero_approx(float(shockwave[0].get("health_after", -1.0))) and int(_arena.get("kills")) == 1
		and survivor.receiver.hit_count == 0, "real slam kills the victim without damaging the survivor")
	_check(_locked() == survivor.stable_id and slam_lock_events.size() == 2
		and slam_lock_events.back().get("state") == "switch" and slam_lock_events.back().get("reason") == "successor_after_death",
		"real lethal slam transfers lock exactly once to survivor (%s)" % str(slam_lock_events))
	_trace_selection("slam_death_successor")
	_player.weapon_log.disconnect(record_lock)
	_arena.queue_free()
	_player = null
	await _frames(3)
	PlaytestSession.fixed_seed = previous_seed

func _deal_lethal_damage(enemy: Node3D) -> void:
	var receiver := enemy.get_node("HitReceiver") as HitReceiver
	enemy.set_physics_process(true)
	receiver.apply_damage({"damage": receiver.health, "style_event": "heavy"})
	await _frames(4)

func _reset_melee_aim() -> void:
	_player.reset_player()
	_player.motor.global_position = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD

func _melee_aim(a: Node3D, b: Node3D) -> void:
	_reset_melee_aim()
	a.set("alive", true)
	b.set("alive", true)
	var offset := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(50.0)) * 2.2
	_place(a, offset)
	_place(b, Vector3(0, 0, -20))
	await _frames(4)
	await _trace_melee_swing("soft_aim_lunge", offset.normalized(), 0, true)

	_reset_melee_aim()
	_place(a, Vector3(0, 0, -20))
	_place(b, Vector3(0, 0, -2.2))
	await _frames(4)
	_lock_down()
	await _frames(2)
	var locked_id := int(b.get("stable_id"))
	_check(_locked() == locked_id, "melee probe acquired lock before adding competitor")
	var locked_offset := Vector3(2.5, 0, -1.5)
	_place(a, Vector3(0, 0, -2.0))
	_place(b, locked_offset)
	await _frames(2)
	await _trace_melee_swing("hard_lock_overrides_soft", locked_offset.normalized(), locked_id, true)

	_reset_melee_aim()
	_place(a, offset)
	_place(b, Vector3(0, 0, 0.8))
	await _frames(4)
	await _trace_melee_swing("near_blocker_suppresses_lunge", offset.normalized(), 0, false)
	await _hold_lock_checks(a, b)

## Hold-to-lock: long reach, survives a jump, and attacks keep facing the target against the stick.
func _hold_lock_checks(a: Node3D, b: Node3D) -> void:
	_reset_melee_aim()
	_lock_up()
	await _frames(2)
	_place(b, Vector3(0, 0, -40))
	_place(a, Vector3(0, 0, -12.0))
	await _frames(4)
	_lock_down()
	await _frames(4)
	_check(_locked() == int(a.get("stable_id")), "held lock reaches an enemy 12 m away, beyond soft range (%d)" % _locked())
	# A jump lifts the player well above the 2 m soft height gate; the lock must not drop.
	_player.motor.global_position += Vector3(0, 4.0, 0)
	await _frames(3)
	_check(_locked() == int(a.get("stable_id")), "lock survives the player being 4 m above the target (%d)" % _locked())
	_player.motor.global_position -= Vector3(0, 4.0, 0)
	await _frames(2)
	# Stick points right while locked on an enemy straight ahead: the swing still faces the enemy.
	_place(a, Vector3(0, 0, -3.0))
	await _frames(3)
	_key(_bound(&"move_right"), true)
	await _frames(2)
	_tap(_bound(&"attack"))
	await _frames(4)
	_key(_bound(&"move_right"), false)
	_check(_player.motor.facing.dot(Vector3.FORWARD) > 0.95, "locked swing faces the target, not the stick %s" % str(_player.motor.facing))
	_lock_up()
	await _frames(2)
	_check(_locked() == 0, "releasing the held button ends the lock")

func _trace_melee_swing(checkpoint: String, expected_facing: Vector3, expected_lock: int, should_lunge: bool) -> void:
	var start: Vector3 = _player.motor.global_position
	_tap(_bound(&"attack"))
	await _frames(5)
	var delta: Vector3 = _player.motor.global_position - start
	var facing: Vector3 = _player.motor.facing
	var action: StringName = _player.action_runner.current_action_id
	var lunge_speed := float(_player.get("_lunge_speed"))
	_check(action == &"light_opener", "%s starts a light swing (%s)" % [checkpoint, action])
	_check(_locked() == expected_lock and facing.dot(expected_facing) > 0.99,
		"%s keeps expected lock and facing (%d, %s)" % [checkpoint, _locked(), facing])
	_check(lunge_speed > 0.0 and delta.dot(expected_facing) > 0.01 if should_lunge
		else is_zero_approx(lunge_speed) and Vector2(delta.x, delta.z).length_squared() < 0.000001,
		"%s startup movement matches lunge choice (speed %.3f, delta %s)" % [checkpoint, lunge_speed, delta])
	print("TARGET_AIM_TRACE " + JSON.stringify({
		"checkpoint": checkpoint, "tick": _player.get("physics_tick"), "action": action,
		"instance": _player.action_runner.instance_id, "locked_id": _locked(),
		"facing": _trace_vector(facing), "delta": _trace_vector(delta), "lunge_speed": lunge_speed,
	}, "", true, true))

func _new_gauntlet_player() -> void:
	if _player != null and is_instance_valid(_player):
		_player.queue_free()
		await process_frame
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	input_target = _player
	root.add_child(_player)
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"gauntlets"])), "gauntlet player loadout")
	await _frames(8)
	_player.motor.global_position = Vector3.ZERO
	_tap(KEY_TAB)
	await _frames(6)

const KEY_TAB := 4194306

func _charge_release(level_frames: int, hold_left: bool) -> void:
	await _new_gauntlet_player()
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	await _frames(4)
	# stale dodge direction pointing right, as left behind by an earlier dodge
	_player.set("_dash_dir", Vector3.RIGHT)
	_player.motor.facing = Vector3.LEFT
	_key(KEY_K, true)
	await _frames(level_frames)
	if hold_left:
		_key(KEY_A, true)
		await _frames(3)
	_key(KEY_K, false)
	await _frames(2)

func _gauntlet_release() -> void:
	await _charge_release(80, false) # level 2 dive
	_check(_player.action_runner.current_action_id == &"gauntlets_heavy_dive", "dive started on release (%s)" % _player.action_runner.current_action_id)
	_check(_player.motor.facing.dot(Vector3.LEFT) > 0.95, "no stick: dive follows the current left facing %s" % str(_player.motor.facing))
	_check(_player.motor.velocity.x < -1.0, "dive travels left, not along the stale right dash (vx %.2f)" % _player.motor.velocity.x)
	_trace_release("gauntlet_dive_facing")
	await _charge_release(40, false) # level 1 rise_2
	_check(_player.motor.facing.dot(Vector3.LEFT) > 0.95, "rise release keeps left facing %s" % str(_player.motor.facing))
	_trace_release("gauntlet_rise_facing")
	await _charge_release(80, true) # stick held left
	var left_world: Vector3 = (-_player.camera_right).normalized()
	_check(_player.motor.facing.dot(left_world) > 0.95, "held stick: release goes along the stick %s vs %s" % [str(_player.motor.facing), str(left_world)])
	_trace_release("gauntlet_dive_stick")
