extends SceneTree

# Chain Issen smoke (P5-F04). Run:
#   godot --headless --path . --script res://tests/playtest/chain_issen_smoke.gd

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const KEY_F := 70

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _chains: Array[int] = []
var _stubs: Array[Node3D] = []
var _next_id := 600

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _tap(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code as Key
		event.keycode = code as Key
		event.pressed = pressed
		_player.collector.accept_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _spawn(offset: Vector3) -> Node3D:
	var stub: Node3D = STUB.new()
	_next_id += 1
	stub.stable_id = _next_id
	root.add_child(stub)
	stub.global_position = _player.motor.global_position + offset
	_stubs.append(stub)
	_player.set_target_candidates(_stubs)
	return stub

## Spawns an attacker beside the player, opens its cue and dodges: one Issen link. Returns the stub.
func _link(offset: Vector3) -> Node3D:
	var stub := _spawn(offset)
	stub.threatening = true
	await _frames(3)
	stub.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	await _frames(14)
	stub.threatening = false
	stub.in_cue = false
	return stub

func _run() -> void:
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
	_player.issen_chain.connect(func(count: int, _kind: String, _target: Node) -> void: _chains.append(count))
	await _frames(8)
	var tuning := AshChainIssenTuning.shared()

	# Two timed dodges against two attackers chain to 2 with an escalated payload.
	var first := await _link(Vector3(0, 0, -2.5))
	_check(first.issen_calls.size() == 1 and not first.issen_calls[0][1].has("chain"), "first link plain payload")
	_check(_player.chain_count() == 1 and _chains.is_empty(), "chain open at 1, no chain event yet")
	# The same attacker cannot extend the chain.
	first.threatening = true
	first.in_cue = true
	await _frames(2)
	_check(not _player.get_feedback_state().issen_ready, "repeat target is not eligible")
	first.threatening = false
	first.in_cue = false
	var second := await _link(Vector3(3, 0, 0))
	_check(second.issen_calls.size() == 1, "second issen landed")
	_check(_chains == [2], "issen_chain count 2 (%s)" % str(_chains))
	if not second.issen_calls.is_empty():
		var expected := 60.0 * (1.0 + tuning.payload_bonus_per_link)
		_check(is_equal_approx(float(second.issen_calls[0][1].get("damage")), expected), "escalated damage")
	await _real_wait(0.5)

	# Late third dodge (window lapsed) breaks the chain: fresh chain at 1, no event.
	await _frames(tuning.window_ticks + 10)
	_check(_player.chain_count() == 0, "window lapsed")
	var late := await _link(Vector3(-3, 0, 0))
	_check(late.issen_calls.size() == 1 and _chains == [2], "late issen lands but does not chain")
	_check(_player.chain_count() == 1, "chain restarted at 1")
	await _real_wait(0.5)

	# Cap: keep chaining; count never exceeds max_chain, then restarts at 1.
	var seen_max := 0
	for i in tuning.max_chain + 1:
		await _link(Vector3(3.0 if i % 2 == 0 else -3.0, 0, 0))
		seen_max = maxi(seen_max, _player.chain_count())
		await _real_wait(0.3)
	_check(seen_max == tuning.max_chain, "cap reached but not exceeded (%d)" % seen_max)
	_check(_chains.max() <= tuning.max_chain, "no event above cap %s" % str(_chains))
	_check(_player.chain_count() == 1, "link after cap restarts chain at 1 (%d)" % _player.chain_count())
	_player.reset_player()
	_check(_player.chain_count() == 0, "reset clears chain")

	# Advance physics ticks directly to exercise the completion window without slow-motion timing.
	_check(_player._chain_advance(first) == 1, "first completion opens a fresh window")
	_player.physics_tick = _player._chain_until_tick
	_check(_player.chain_count() == 1 and _player._chain_open(), "chain is open at its exact deadline")
	_check(_player._chain_advance(second) == 2, "a new target extends the chain on the deadline")
	_player.physics_tick = _player._chain_until_tick + 1
	_check(_player.chain_count() == 0 and not _player._chain_open(), "chain expires one tick after the deadline")
	_check(_player._chain_advance(first) == 1, "a completion after expiry starts a fresh chain")

	print("CHAIN_ISSEN_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _real_wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
