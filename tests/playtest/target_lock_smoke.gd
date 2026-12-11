extends SceneTree

# Target lock end to end in the real playtest arena (lock acquires a spawned enemy, switch cycles, clears on death
# and out of range, `target_lock` log event) plus the gauntlet charge-release direction fix.
#   godot --headless --path . --script res://tests/playtest/target_lock_smoke.gd

const KEY_A := 65
const KEY_K := 75

var _fail := 0
var _arena: Node
var _player: Node3D
var _events: Array[Dictionary] = []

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
	_player.weapon_log.connect(func(event: String, data: Dictionary) -> void:
		if event == "target_lock":
			_events.append(data))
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
	_tap(_bound(&"target_lock"))
	await _frames(4)
	var id_a := int(a.get("stable_id"))
	var id_b := int(b.get("stable_id"))
	_check(_locked() == id_a, "target_lock press hard-locks the nearest enemy (locked %d, nearest %d)" % [_locked(), id_a])
	_check(_events.size() == 1 and _events[0].get("state") == "on" and int(_events[0].get("id", 0)) == id_a, "log event target_lock on with id %s" % str(_events))
	var marker: Node3D = _arena.get("_target_marker")
	await _frames(2)
	_check(marker != null and marker.visible, "lock marker is visible on the locked enemy")
	# a roster change (new spawn / kill elsewhere) must not drop the lock
	_arena.call("_refresh_candidates")
	await _frames(2)
	_check(_locked() == id_a, "roster refresh keeps the lock")
	_tap(_bound(&"target_switch"))
	await _frames(4)
	_check(_locked() == id_b, "target_switch cycles to the other enemy (%d)" % _locked())
	_check(_events.size() == 2 and _events[1].get("state") == "switch" and int(_events[1].get("id", 0)) == id_b, "log event target_lock switch")
	_tap(_bound(&"target_switch"))
	await _frames(4)
	_check(_locked() == id_a, "target_switch cycles back")
	# out of range drops the lock; it does NOT transfer to the other valid enemy (successor is death-only)
	var events_before := _events.size()
	_place(a, Vector3(0, 0, -30))
	await _frames(4)
	_check(_locked() == 0, "lock drops (no successor) when the target leaves range (%d)" % _locked())
	_check(not _events.any(func(e: Dictionary) -> bool: return e.get("reason") == "successor_after_death") and _events.size() == events_before + 1 and _events[_events.size() - 1].get("state") == "off", "range loss logs off, not a successor switch %s" % str(_events.slice(events_before)))
	_place(b, Vector3(2, 0, -40))
	await _frames(4)
	_check(_locked() == 0, "lock stays clear when no enemy is left in range")
	_place(b, Vector3(2, 0, -4))
	await _frames(2)
	# release / reacquire
	_tap(_bound(&"target_lock"))
	await _frames(4)
	var before_off := _locked()
	_tap(_bound(&"target_lock"))
	await _frames(4)
	_check(before_off != 0 and _locked() == 0, "second press releases the lock")
	_tap(_bound(&"target_lock"))
	await _frames(4)
	var cur := _locked()
	_check(cur == id_b, "reacquire picks the enemy in range (%d)" % cur)
	# death transfers the lock to another valid enemy, logged as a switch
	_place(a, Vector3(0, 0, -3))
	await _frames(2)
	b.set("alive", false)
	await _frames(4)
	_check(_locked() == id_a, "lock transfers to the other enemy when the target dies (%d)" % _locked())
	var last: Dictionary = _events[_events.size() - 1]
	_check(last.get("state") == "switch" and last.get("reason") == "successor_after_death" and int(last.get("id", 0)) == id_a, "log event switch successor_after_death %s" % str(last))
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
	_arena.queue_free()
	_player = null
	await _frames(3)
	await _gauntlet_release()
	IsolatedUserConfig.end()
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)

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
	await _charge_release(40, false) # level 1 rise_2
	_check(_player.motor.facing.dot(Vector3.LEFT) > 0.95, "rise release keeps left facing %s" % str(_player.motor.facing))
	await _charge_release(80, true) # stick held left
	var left_world: Vector3 = (-_player.camera_right).normalized()
	_check(_player.motor.facing.dot(left_world) > 0.95, "held stick: release goes along the stick %s vs %s" % [str(_player.motor.facing), str(left_world)])
