extends SceneTree

# Ashen Longbow + hard target lock: with a lock the arrows are aimed (and lead a moving target) and hit from
# reachable positions; `aimed`/`lock` in the bow_shot log are honest; lost locks are reported with a reason.
# The lock is acquired through the selector API (no key presses).
#   godot --headless --path . --script res://tests/playtest/bow_lock_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const KEY_J := 74
const KEY_K := 75
const KEY_A := 65
const CONFIG := "user://bow_lock_smoke.cfg"
const MIN_HIT_RATE := 0.9

class StubCamera extends Node:
	func get_viewport_observation(_p: Vector3) -> Dictionary:
		return {"on_screen": true, "behind": false}

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _holder: Node3D
var _selector: AshTargetSelector
var _logs: Array[Dictionary] = []
## A grunt the smoke drags at a fixed velocity every physics frame (scripted sprinter).
var _drag: Node3D
var _drag_vel := Vector3.ZERO

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		if _player != null and is_instance_valid(_player):
			_player.set("_invuln_left", 100000)
		if _drag != null and is_instance_valid(_drag):
			_drag.global_position += _drag_vel / 60.0
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _make_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	root.add_child(body)

func _on_log(event: String, data: Dictionary) -> void:
	if event == "bow_shot":
		_logs.append(data)

func _setup() -> void:
	_holder = Node3D.new()
	root.add_child(_holder)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"bow"]))
	await _frames(8)
	_tap(KEY_TAB)
	await _frames(8)
	_selector = AshTargetSelector.new()
	root.add_child(_selector)
	var cam := StubCamera.new()
	root.add_child(cam)
	_player.configure_targeting(_selector, cam, [])
	_player.weapon_log.connect(_on_log)

func _grunt(sid: int, moving: bool) -> AshGrunt:
	var g: AshGrunt = GRUNT.instantiate()
	_holder.add_child(g)
	g.setup(_player, null, sid, 40.0)
	g.receiver.max_health = 100000.0
	g.receiver.reset_health()
	g.set_physics_process(moving)
	return g

func _shooter() -> BowShooter:
	return (_player.get_node("Motor/ArmRig/Forearm/Sword/BowRig") as BowRig).shooter

func _idle() -> void:
	for i in 90:
		await _frames(1)
		if _player.action_runner.current_action_id == &"":
			break
	await _frames(4)

## One shot at a grunt `dist` m away at `bearing_deg` from -Z, player facing `face_deg`. Returns {hits, arrows, log}.
func _trial(press: Callable, dist: float, bearing_deg: float, face_deg: float, moving: bool, strafe: bool, lock: bool, airborne := false, sprint := Vector3.ZERO) -> Dictionary:
	var sid := 700 + _logs.size() + int(dist * 10.0)
	var g := _grunt(sid, moving)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(face_deg))
	g.global_position = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(bearing_deg)) * dist
	_player.set_target_candidates([g])
	_selector.set("_locked_id", sid if lock else 0)
	_drag = g if sprint != Vector3.ZERO else null
	_drag_vel = sprint
	await _frames(3 if lock else 40)
	if sprint != Vector3.ZERO:
		await _frames(6)
	if airborne:
		_player.motor.launch(4.0)
		await _frames(5)
	if strafe:
		_key(KEY_A, true)
		await _frames(6)
	var before := _logs.size()
	var shooter := _shooter()
	var arrows_before := shooter.arrows_fired
	press.call()
	await _frames(45)
	if strafe:
		_key(KEY_A, false)
	var result := {"hits": g.receiver.hit_count, "arrows": shooter.arrows_fired - arrows_before, "log": _logs[before] if _logs.size() > before else {}, "bash": shooter.last_shot.get("bash", false)}
	_drag = null
	g.queue_free()
	for arrow in get_nodes_in_group(BowArrow.GROUP):
		arrow.queue_free()
	await _idle()
	return result

func _run() -> void:
	WeaponRegistry.config_path = CONFIG
	DirAccess.remove_absolute(CONFIG)
	PlaytestSession.intro_seen = true
	_make_floor()
	await _setup()
	var shots := {"light": func() -> void: _tap(KEY_J), "heavy": func() -> void: _tap(KEY_K)}
	for name in ["light", "heavy"]:
		var arrows := 0
		var hits := 0
		var all_aimed := true
		var all_locked := true
		for dist in [3.5, 7.0]:
			for bearing in [0.0, 110.0, 180.0]:
				for face in [0.0, 120.0]:
					for variant in [0, 1, 2]:
						var moving: bool = variant >= 1
						var strafe: bool = variant == 2
						var r := await _trial(shots[name], dist, bearing, face, moving, strafe, true)
						var log: Dictionary = r["log"]
						arrows += int(r["arrows"])
						hits += int(r["hits"])
						if int(r["arrows"]) > 0:
							all_aimed = all_aimed and bool(log.get("aimed", false))
							all_locked = all_locked and String(log.get("lock", "")) == "locked"
						if int(r["hits"]) < int(r["arrows"]):
							print("  miss %s d=%.0f b=%.0f f=%.0f moving=%s strafe=%s log=%s" % [name, dist, bearing, face, moving, strafe, str(log)])
		# Sprinter crossing the line of fire at 5 m/s: only a lead hits it.
		var sprint_arrows := 0
		var sprint_hits := 0
		for dist in [4.0, 6.0, 7.0]:
			for dir in [1.0, -1.0]:
				var r := await _trial(shots[name], dist, 0.0, 0.0, false, false, true, false, Vector3(5.0 * dir, 0.0, 0.0))
				sprint_arrows += int(r["arrows"])
				sprint_hits += int(r["hits"])
				if int(r["hits"]) < int(r["arrows"]):
					print("  sprint miss %s d=%.0f dir=%.0f log=%s" % [name, dist, dir, str(r["log"])])
		_check(sprint_arrows > 0 and float(sprint_hits) / float(maxi(sprint_arrows, 1)) >= MIN_HIT_RATE, "%s locked vs 5 m/s sprinter: %d/%d hit (lead)" % [name, sprint_hits, sprint_arrows])
		_check(arrows > 0 and float(hits) / float(maxi(arrows, 1)) >= MIN_HIT_RATE, "%s locked: %d/%d arrows hit (>= 90%%)" % [name, hits, arrows])
		_check(all_aimed and all_locked, "%s locked: every shot logged aimed=true lock=locked" % name)
	# Air volley from a small hop, grunt moving on the ground within lock height.
	var air := await _trial(func() -> void: _tap(KEY_J), 5.0, 0.0, 0.0, true, false, true, true)
	_check(int(air["arrows"]) == 3 and int(air["hits"]) == 3, "air volley locked: all 3 arrows hit (%s)" % str(air))
	# Unlocked: flies along facing (grunt straight ahead still hit, grunt behind never aimed).
	var open := await _trial(func() -> void: _tap(KEY_J), 5.0, 180.0, 0.0, false, false, false)
	_check(int(open["arrows"]) == 1 and int(open["hits"]) == 0 and not bool((open["log"] as Dictionary).get("aimed", true)), "no lock, target behind: arrow flies along facing, logged aimed=false")
	_check(String((open["log"] as Dictionary).get("lock", "")) == "none", "no lock, nothing in the cone: lock=none")
	# Lock lost: target beyond lock range drops the lock; the shot says why.
	var lost := await _trial_lost()
	_check(String(lost.get("lock", "")).begins_with("lost:") and not bool(lost.get("aimed", true)), "lock dropped by range: logged %s aimed=%s" % [lost.get("lock"), str(lost.get("aimed"))])
	# Lock A, kill A: the lock moves to B and the next arrow flies at B, aimed.
	var succ := await _trial_successor()
	_check(bool(succ["confirmed_ko"]) and int(succ["locked_after"]) == 992 and bool(succ["aimed"])
		and String(succ["lock"]) == "locked" and int(succ["hits_b"]) >= 1,
		"successor lock: confirmed KO of A locks B and the aimed arrow hits B (%s)" % str(succ))
	DirAccess.remove_absolute(CONFIG)
	print("BOW_LOCK_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _trial_lost() -> Dictionary:
	var sid := 990
	var g := _grunt(sid, false)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.facing = Vector3.FORWARD
	g.global_position = Vector3(0, 0, -5.0)
	_player.set_target_candidates([g])
	_selector.set("_locked_id", sid)
	await _frames(4)
	g.global_position = Vector3(0, 0, -20.0)
	await _frames(3)
	var before := _logs.size()
	_tap(KEY_J)
	await _frames(30)
	g.queue_free()
	return _logs[before] if _logs.size() > before else {}

func _trial_successor() -> Dictionary:
	var a := _grunt(991, false)
	var b := _grunt(992, false)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	a.global_position = Vector3(0, 0, -4.0)
	b.global_position = Vector3(2.0, 0, -6.0)
	_player.set_target_candidates([a, b])
	_selector.set("_locked_id", a.stable_id)
	await _frames(4)

	# Neither disabling A nor omitting it from a refreshed roster is evidence of death.
	a.enabled = false
	await _frames(4)
	_check(a.alive and a.receiver.health > 0.0 and _selector.get_locked_id() == 0,
		"disabled living A drops lock despite eligible B")
	a.enabled = true
	_selector.set("_locked_id", a.stable_id)
	await _frames(2)
	_player.set_target_candidates([b])
	await _frames(4)
	_check(a.alive and a.receiver.health > 0.0 and _selector.get_locked_id() == 0,
		"removing living A from the roster drops lock despite eligible B")

	_player.set_target_candidates([a, b])
	_selector.set("_locked_id", a.stable_id)
	await _frames(4)
	_check(_selector.get_locked_id() == a.stable_id, "A is locked before lethal damage")
	# This isolated bow fixture has no arena: forward the real died signal and
	# refresh the roster in the same order as PlaytestArena's callback.
	a.died.connect(func(dead: Node) -> void:
		_selector.note_target_defeated(int(dead.get("stable_id")))
		_player.set_target_candidates([b]), CONNECT_ONE_SHOT)
	a.set_physics_process(true)
	a.receiver.apply_damage({"damage": a.receiver.health, "style_event": "heavy"})
	await _frames(4)
	var locked_after := _selector.get_locked_id()
	var confirmed_ko := a.is_dead() and is_zero_approx(a.receiver.health)
	var before := _logs.size()
	var hits_before := b.receiver.hit_count
	_tap(KEY_J)
	await _frames(45)
	var log: Dictionary = _logs[before] if _logs.size() > before else {}
	var result := {"aimed": log.get("aimed", false), "lock": log.get("lock", ""), "locked_after": locked_after,
		"hits_b": b.receiver.hit_count - hits_before, "confirmed_ko": confirmed_ko}
	if is_instance_valid(a):
		a.queue_free()
	b.queue_free()
	for arrow in get_nodes_in_group(BowArrow.GROUP):
		arrow.queue_free()
	await _idle()
	return result
