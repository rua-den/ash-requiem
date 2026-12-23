extends SceneTree

# Issen + hit reliability smoke. Run:
#   godot --headless --path . --script res://tests/playtest/issen_smoke.gd

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const KEY_J := 74
const KEY_F := 70
const KEY_L := 76

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _stub: Node3D
var _issen_signals: Array[String] = []
var _denied: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _real_wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func _reset(stub_pos: Vector3) -> void:
	_player.reset_player()
	_player.motor.global_position = Vector3.ZERO
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_stub.global_position = stub_pos
	_stub.threatening = false
	_stub.in_cue = false
	_stub.unblockable = false
	_stub.issen_calls.clear()
	_stub.get_node("HitReceiver").reset_health()

## A fresh cue after `gap` idle ticks, answered by one press. True when it performed an Issen.
func _answer_cue(gap: int) -> bool:
	_stub.issen_calls.clear()
	_stub.threatening = false
	_stub.in_cue = false
	_player.motor.global_position = Vector3.ZERO
	_player.motor.velocity = Vector3.ZERO
	_stub.global_position = Vector3(0, 0, -2.5)
	await _frames(gap)
	_stub.threatening = true
	_stub.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	await _frames(16)
	_stub.threatening = false
	_stub.in_cue = false
	return not _stub.issen_calls.is_empty()

## Blind presses every `cadence` ticks while cues open on their own unrelated beat; returns the Issens
## landed after the first three presses.
func _blind_rhythm(cadence: int) -> int:
	_reset(Vector3(0, 0, -2.5))
	var landed := 0
	for tick in cadence * 3 + 1200:
		if tick % cadence == 0:
			_tap(KEY_F)
		# 12-tick cue on a 67-tick beat: coprime with every cadence, so all phases occur.
		_stub.threatening = tick % 67 >= 30
		_stub.in_cue = tick % 67 >= 55
		if _player.get_state_label() != "dodge" and _player.get_state_label() != "issen":
			# x/z only: the resting height must stay, or the floor blocks every Issen path.
			_player.motor.global_position = Vector3(0, _player.motor.global_position.y, 0)
			_stub.global_position = Vector3(0, 0, -2.5)
		await physics_frame
		if tick == cadence * 3:
			_stub.issen_calls.clear()
	landed = _stub.issen_calls.size()
	_stub.threatening = false
	_stub.in_cue = false
	await _frames(40)
	return landed

## The HUD answers the rejected-dodge signal: a short note for the rhythm rule, the red shake for no charge.
func _check_rhythm_cue_hud() -> void:
	var hud := (load("res://game/ui/playtest_hud.gd") as Script).new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	hud.bind_souls(null, _player)
	var caption: String = hud.dodge_label.text
	_player.set("denied_reason", "issen_rhythm")
	hud.dodge_denied()
	_check(hud.dodge_label.text.contains("ISSEN") and hud.dodge_pips.get("_deny") == 0.0, "rhythm cue shows a note without the no-charge shake")
	hud._process(2.0)
	_check(hud.dodge_label.text == caption, "the note clears (%s)" % hud.dodge_label.text)
	_player.set("denied_reason", "no_charge")
	hud.dodge_denied()
	_check(hud.dodge_label.text == caption and float(hud.dodge_pips.get("_deny")) > 0.0, "no charge keeps the old shake")
	hud.queue_free()

## Press rhythm: blind repetition loses True Issen, deliberate dodges keep it.
func _check_dodge_rhythm() -> void:
	_reset(Vector3(0, 0, -2.5))
	await _frames(100)
	_tap(KEY_F)
	await _frames(2)
	_check(await _answer_cue(20), "one earlier evasive dodge keeps True Issen")
	# 45 ticks clears the chain window (same target) yet stays inside the press window of the evasive dodge.
	_check(await _answer_cue(45), "a landed Issen is not mashing: the next cue still answers")
	_check(await _answer_cue(45), "a third Issen in a row still answers")

	_reset(Vector3(0, 0, -2.5))
	await _frames(100)
	_tap(KEY_F)
	await _frames(60)
	_tap(KEY_F)
	await _frames(40)
	_check(await _answer_cue(5), "two earlier dodges spread over more than the window keep True Issen")

	_reset(Vector3(0, 0, -2.5))
	await _frames(100)
	_denied.clear()
	for i in 2:
		_tap(KEY_F)
		await _frames(30)
	_check(_denied.is_empty(), "no rhythm cue without a threat to answer %s" % str(_denied))
	_stub.threatening = true
	_stub.in_cue = true
	await _frames(2)
	_check(not _player.get_feedback_state().issen_ready, "issen_ready is off after repeated blind presses")
	_tap(KEY_F)
	await _frames(3)
	_check(_player.is_dodging() and _player.get_feedback_state().invulnerable, "a refused Issen is still a normal invulnerable dodge")
	await _frames(20)
	_check(_stub.issen_calls.is_empty(), "third rapid press gives no True Issen")
	_check(_denied == ["issen_rhythm"], "a refused True Issen is explained once %s" % str(_denied))
	_tap(KEY_F)
	await _frames(30)
	_check(_denied == ["issen_rhythm"], "the cue is rate limited %s" % str(_denied))
	_stub.threatening = false
	_stub.in_cue = false
	await _frames(100)
	_check(await _answer_cue(5), "True Issen returns once the rhythm stops")
	await _check_rhythm_cue_hud()

	_reset(Vector3(0, 0, -2.5))
	await _frames(100)
	for i in 2:
		_tap(KEY_F)
		await _frames(30)
	_reset(Vector3(0, 0, -2.5))
	_check(await _answer_cue(2), "reset clears the press history")

	_reset(Vector3(0, 0, -2.5))
	await _frames(100)
	_tap(KEY_F)
	await _frames(20)
	_player.receive_enemy_attack({"damage": 1.0, "attacker_position": _stub.global_position, "attacker_id": 501})
	_check(_player.get_state_label() != "dodge", "hit lands after the dodge ends")
	await _frames(2)
	_tap(KEY_F)
	await _frames(30)
	_check(not await _answer_cue(2), "a hit neither clears the rhythm nor hides a press made in hitstun")

	for cadence: int in [12, 18, 24, 32, 40]:
		var landed := await _blind_rhythm(cadence)
		_check(landed == 0, "blind dodge every %d ticks lands no True Issen once established (got %d)" % [cadence, landed])

func _run() -> void:
	SkillSandbox.use_requested_profile()
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.issen_performed.connect(func(kind: String, _target: Node) -> void: _issen_signals.append(kind))
	_player.dodge_denied.connect(func(reason: String) -> void: _denied.append(reason))
	_stub = STUB.new()
	_stub.stable_id = 501
	root.add_child(_stub)
	_stub.global_position = Vector3(0, 0, -1.6)
	_player.set_target_candidates([_stub])
	await _frames(8)
	var receiver: HitReceiver = _stub.get_node("HitReceiver")

	# Hit reliability: J J J against a stub at 1.6m.
	_reset(Vector3(0, 0, -1.6))
	await _frames(3)
	_tap(KEY_J)
	await _frames(17)
	_tap(KEY_J)
	await _frames(23)
	_tap(KEY_J)
	await _frames(30)
	_check(receiver.hit_count == 3, "J J J lands 3/3 at 1.6m (hits %d)" % receiver.hit_count)
	await _frames(60)

	# Aim assist: stub 50 degrees off facing, 2.2m away still gets hit.
	_reset(Vector3(sin(deg_to_rad(50.0)) * 2.2, 0, -cos(deg_to_rad(50.0)) * 2.2))
	await _frames(3)
	_tap(KEY_J)
	await _frames(25)
	_check(receiver.hit_count == 1, "aim assist connects at 50 deg / 2.2m (hits %d)" % receiver.hit_count)
	await _frames(40)

	# True Issen: dodge during cue.
	_reset(Vector3(0, 0, -2.5))
	_stub.threatening = true
	await _frames(3)
	_stub.in_cue = true
	await _frames(2)
	_check(_player.get_feedback_state().issen_ready, "issen_ready in cue")
	_tap(KEY_F)
	await _frames(3)
	_check(_player.get_state_label() == "issen" and _player.get_feedback_state().invulnerable, "issen state + invulnerable")
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": _stub.global_position, "attacker_id": 501}) == "invulnerable", "no damage during issen")
	await _frames(14)
	_check(_stub.issen_calls.size() == 1 and _stub.issen_calls[0][0] == "true", "receive_issen(true) called: %s" % str(_stub.issen_calls))
	if not _stub.issen_calls.is_empty():
		var payload: Dictionary = _stub.issen_calls[0][1]
		_check(float(payload.get("damage")) == 60.0 and float(payload.get("posture")) == 40.0, "true payload")
	_check(absf(_player.motor.global_position.z + 4.0) < 0.3, "player ends behind enemy z=%.2f" % _player.motor.global_position.z)
	_check(_issen_signals == ["true"], "issen_performed emitted")
	_check(is_equal_approx(Engine.time_scale, 0.25), "slow-mo engaged")
	await _real_wait(0.5)
	_check(is_equal_approx(Engine.time_scale, 1.0), "slow-mo restored")
	_stub.in_cue = false
	_stub.threatening = false
	await _frames(10)

	# Anti-mash: dodge pressed 0.2s before the cue opens -> normal dodge, locked out.
	_reset(Vector3(0, 0, -2.5))
	_stub.threatening = true
	await _frames(3)
	_tap(KEY_F)
	await _frames(12)
	_check(_player.is_dodging(), "mash press is a normal dodge")
	_stub.in_cue = true
	await _frames(25)
	_check(_stub.issen_calls.is_empty() and not _player.get_feedback_state().issen_ready, "locked out after early dodge")
	_tap(KEY_F)
	await _frames(20)
	_check(_stub.issen_calls.is_empty(), "no issen for locked-out threat")

	# Out of range (>3.5m) cue does not trigger.
	_reset(Vector3(0, 0, -6.0))
	_stub.threatening = true
	_stub.in_cue = true
	await _frames(3)
	_check(not _player.get_feedback_state().issen_ready, "out of range not ready")

	# Deflect Issen.
	_reset(Vector3(0, 0, -2.0))
	_key(KEY_L, true)
	await _frames(3)
	var outcome: String = _player.receive_enemy_attack({"damage": 10.0, "attacker_position": _stub.global_position, "attacker_id": 501})
	_check(outcome == "perfect_guard", "perfect guard: " + outcome)
	_check(_player.get_feedback_state().issen_ready, "deflect ready")
	_key(KEY_L, false)
	_tap(KEY_J)
	await _frames(14)
	_check(_stub.issen_calls.size() == 1 and _stub.issen_calls[0][0] == "deflect", "deflect issen: %s" % str(_stub.issen_calls))
	if not _stub.issen_calls.is_empty():
		_check(float(_stub.issen_calls[0][1].get("damage")) == 40.0 and float(_stub.issen_calls[0][1].get("posture")) == 50.0, "deflect payload")
	await _real_wait(0.5)
	_check(is_equal_approx(Engine.time_scale, 1.0), "slow-mo restored after deflect")

	# Unblockable cannot be perfect guarded.
	_reset(Vector3(0, 0, -2.0))
	_key(KEY_L, true)
	await _frames(3)
	_check(_player.receive_enemy_attack({"damage": 10.0, "attacker_position": _stub.global_position, "attacker_id": 501, "unblockable": true}) == "hit", "unblockable returns hit")
	_key(KEY_L, false)
	await _frames(30)

	# Unblockable threat: True Issen still works.
	_reset(Vector3(0, 0, -2.5))
	_stub.threatening = true
	_stub.unblockable = true
	await _frames(3)
	_stub.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	await _frames(16)
	_check(_stub.issen_calls.size() == 1, "true issen vs unblockable")

	# Slow-mo restored on reset; never triggers while dead.
	_player.reset_player()
	_check(is_equal_approx(Engine.time_scale, 1.0), "reset restores time scale")
	await _frames(40)
	_reset(Vector3(0, 0, -2.5))
	_stub.threatening = true
	await _frames(3)
	_stub.in_cue = true
	_player.receive_enemy_attack({"damage": 500.0, "attacker_position": Vector3(0, 0, 5), "attacker_id": 9})
	_check(_player.is_dead(), "player dead")
	_tap(KEY_F)
	await _frames(10)
	_check(_stub.issen_calls.is_empty() and not _player.get_feedback_state().issen_ready, "no issen while dead")
	_player.reset_player()
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale 1.0 at end")

	await _check_dodge_rhythm()

	print("ISSEN_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
