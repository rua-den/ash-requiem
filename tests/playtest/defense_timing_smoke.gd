extends SceneTree

# Real arena, real grunt: a precisely timed guard / dodge registers the matching outcome.
#   godot --headless --path . --script res://tests/playtest/defense_timing_smoke.gd

var _failures: Array[String] = []
var _checks := 0
var _arena: Node
var _player: Node3D
var _grunt: Node3D
var _outcomes: Array[String] = []
var _issen: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _key(action: StringName, pressed: bool) -> void:
	var key := KEY_F
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

## Runs one grunt attack. Presses `action` when the strike is `lead_ticks` away (held for guard).
## Returns the outcome the player resolved ("" when the strike never reached the player).
func _trial(action: StringName, lead_ticks: int, hold: bool) -> String:
	_player.reset_player()
	_player.set("health", 100.0)
	_outcomes.clear()
	_issen.clear()
	_grunt.call("_end_attack")
	_grunt.set("state", AshGrunt.State.CIRCLE)
	var motor := _player.get_node("Motor") as Node3D
	_grunt.global_position = motor.global_position + Vector3(0.0, 0.0, -1.4)
	for i in 10:
		await physics_frame
	var pressed := false
	var seen_windup := false
	for i in 1200:
		await physics_frame
		var threat: Dictionary = _grunt.get_threat()
		if bool(threat.get("threatening", false)):
			seen_windup = true
			if not pressed and float(threat.get("seconds_to_strike", 99.0)) * 60.0 <= float(lead_ticks):
				_key(action, true)
				if not hold:
					_key(action, false)
				pressed = true
		if seen_windup and not bool(threat.get("threatening", false)) and (not _outcomes.is_empty() or not _issen.is_empty()):
			break
		if seen_windup and String(_grunt.get("last_attack_result")) == "miss" and _grunt.get_state_label() == "recovery":
			break
	if hold:
		_key(action, false)
	for i in 20:
		await physics_frame
	if not _issen.is_empty():
		return "issen"
	print("  trial %s lead=%d outcomes=%s windup=%.2f" % [action, lead_ticks, str(_outcomes), float(_grunt.get("last_windup_seconds"))])
	return _outcomes[0] if not _outcomes.is_empty() else ""

## A dodged strike registers only when the player was in front of the attacker (grunt and elite share the rule).
func _check_dodge_needs_front() -> void:
	_player.reset_player()
	_grunt.call("_end_attack")
	_grunt.set("state", AshGrunt.State.RECOVERY)
	for i in 10:
		await physics_frame
	_key(&"dodge", true)
	_key(&"dodge", false)
	for i in 4:
		await physics_frame
	_check(bool(_grunt.call("_player_dodging_through")), "player is in dodge i-frames for the facing checks")
	var motor := _player.get_node("Motor") as Node3D
	var p := motor.global_position
	var dist: float = AshGrunt.ATTACK_RANGE + 0.8
	_grunt.global_position = p + Vector3(0.0, 0.0, -dist)
	_grunt.rotation.y = 0.0  # faces -Z, away from the player (+Z)
	_grunt.call("_strike", p, dist)
	_check(String(_grunt.get("last_attack_result")) == "miss", "dodge behind the grunt is not credited (got '%s')" % String(_grunt.get("last_attack_result")))
	_grunt.rotation.y = PI  # faces +Z, toward the player
	_grunt.call("_strike", p, dist)
	_check(String(_grunt.get("last_attack_result")) == "dodge", "dodge out of reach in front of the grunt is credited (got '%s')" % String(_grunt.get("last_attack_result")))

func _spend_all_dodges() -> void:
	var tick: int = _player.physics_tick
	for i in int(_player.dodge_max_in_window):
		_player._dodge_starts.append(tick)
	_player._dodge_lockout_until = tick + 120

## A hit and a focus loss cost nothing back: charges, lockout, hitstun and i-frames stay. Only reset_player refills.
func _check_hit_and_focus_keep_costs() -> void:
	_player.reset_player()
	_grunt.set_physics_process(false)
	for i in 10:
		await physics_frame
	_spend_all_dodges()
	var lockout: int = _player._dodge_lockout_until
	var front: Vector3 = _player.motor.global_position + _player.motor.facing
	_check(_player.receive_enemy_attack({"damage": 1.0, "attacker_position": front, "unblockable": true}) == "hit", "setup: the attack lands")
	_check(_player._dodge_charges() == 0 and _player._dodge_lockout_until == lockout, "a hit keeps spent charges and the lockout (%d charges)" % _player._dodge_charges())
	var stun: int = _player._hitstun_left
	var invuln: int = _player._invuln_left
	_player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(stun > 0 and _player._hitstun_left == stun and _player._invuln_left == invuln, "focus loss keeps hitstun and i-frames (%d/%d, %d/%d)" % [_player._hitstun_left, stun, _player._invuln_left, invuln])
	_check(_player._dodge_charges() == 0 and _player._dodge_lockout_until == lockout, "focus loss refills nothing")
	_player.reset_player()
	_check(_player._dodge_charges() == _player.dodge_max_in_window and _player._dodge_lockout_until == 0, "reset_player gives full charges")
	# A dodge cut short by focus loss stops, and still costs what a finished one does.
	for i in 10:
		await physics_frame
	_key(&"dodge", true)
	_key(&"dodge", false)
	for i in 3:
		await physics_frame
	var dodging: bool = _player.is_dodging()
	_player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(dodging and not _player.is_dodging() and _player._dodge_ready_tick > _player.physics_tick and _player._dodge_charges() == _player.dodge_max_in_window - 1, "focus loss ends a dodge without giving its cost back")
	_player.reset_player()
	_grunt.set_physics_process(true)

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true  # the intro card gates the encounter
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	for i in 60:
		await physics_frame
	_player = _arena.get("player")
	var all: Array = _arena.get("grunts")
	_grunt = all[0]
	for g in all.duplicate():
		if g != _grunt and is_instance_valid(g):
			g.queue_free()
	all.clear()
	all.append(_grunt)
	_player.damaged.connect(func(r: Dictionary) -> void: _outcomes.append(String(r.get("outcome", ""))))
	_player.issen_performed.connect(func(k, _t) -> void: _issen.append(String(k)))
	_check(_player.dodge_invuln_ticks > 12, "dodge i-frames (%d) outlast the 12-tick Issen cue so a pre-cue dodge can cover the strike" % _player.dodge_invuln_ticks)

	var pg := int(_player.call("_perfect_guard_ticks"))
	print("perfect guard window ticks: ", pg)
	var r := await _trial(&"guard", pg - 3, true)
	_check(r == "perfect_guard", "guard raised %d ticks before the strike is a perfect guard (got '%s')" % [pg - 3, r])
	r = await _trial(&"guard", pg + 15, true)
	_check(r == "guard", "guard raised %d ticks before the strike is only a normal guard (got '%s')" % [pg + 15, r])
	r = await _trial(&"dodge", 14, false)
	_check(r == "dodge", "dodge pressed 14 ticks before the strike (before the Issen cue) registers a dodge (got '%s')" % r)
	r = await _trial(&"dodge", 6, false)
	_check(r == "issen", "dodge pressed inside the cue performs Issen (got '%s')" % r)
	r = await _trial(&"dodge", 40, false)
	_check(r == "hit" or r == "", "a dodge far too early does not register (got '%s')" % r)

	await _check_dodge_needs_front()
	await _check_hit_and_focus_keep_costs()

	print("DEFENSE_TIMING_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
