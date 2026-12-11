extends SceneTree

# Target lock end to end in the real playtest arena (lock acquires a spawned enemy, switch cycles, clears on death
# and out of range, `target_lock` log event) plus the gauntlet charge-release direction fix.
#   godot --headless --path . --script res://tests/playtest/target_lock_smoke.gd
# Set ASH_TARGET_LOCK_TRACE=1 to emit TARGET_LOCK_TRACE JSON checkpoints for before/after comparison.
# Set ASH_TARGET_AIM_TRACE=1 to also exercise and trace melee facing and startup lunge.

const KEY_A := 65
const KEY_K := 75

var _fail := 0
var _arena: Node
var _player: Node3D
var _events: Array[Dictionary] = []
var _trace_enabled: bool = OS.get_environment("ASH_TARGET_LOCK_TRACE") == "1"

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_fail += 1

func _frames(n: int) -> void:
	for i in n:
		if _player != null and is_instance_valid(_player):
			_player.set("_invuln_left", 100000)
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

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
	_tap(_bound(&"target_lock"))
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
	_tap(_bound(&"target_lock"))
	await _frames(4)
	var before_off := _locked()
	_tap(_bound(&"target_lock"))
	await _frames(4)
	_check(before_off != 0 and _locked() == 0, "second press releases the lock")
	_trace_selection("release")
	_tap(_bound(&"target_lock"))
	await _frames(4)
	var cur := _locked()
	_check(cur == id_b, "reacquire picks the enemy in range (%d)" % cur)
	_trace_selection("reacquire")
	# death transfers the lock to another valid enemy, logged as a switch
	_place(a, Vector3(0, 0, -3))
	await _frames(2)
	b.set("alive", false)
	await _frames(4)
	_check(_locked() == id_a, "lock transfers to the other enemy when the target dies (%d)" % _locked())
	var last: Dictionary = _events[_events.size() - 1]
	_check(last.get("state") == "switch" and last.get("reason") == "successor_after_death" and int(last.get("id", 0)) == id_a, "log event switch successor_after_death %s" % str(last))
	_trace_selection("death_successor")
	for g in _arena.get("grunts"):
		if int(g.get("stable_id")) == id_a:
			g.set("alive", false)
	await _frames(4)
	_check(_locked() == 0, "lock clears when the target dies and no other enemy is valid")
	var off_logged := false
	for e in _events:
		if e.get("state") == "off":
			off_logged = true
	_check(off_logged, "log event target_lock off")
	_trace_selection("death_clear")
	_player.weapon_log.disconnect(record_lock)
	if OS.get_environment("ASH_TARGET_AIM_TRACE") == "1":
		await _melee_aim(a, b)
	_arena.queue_free()
	_player = null
	await _frames(3)
	await _gauntlet_release()
	IsolatedUserConfig.end()
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)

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
	_tap(_bound(&"target_lock"))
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
