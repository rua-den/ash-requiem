extends "res://tests/playtest/support/smoke_base.gd"

# Chain Issen smoke (P5-F04). Run:
#   godot --headless --path . --script res://tests/playtest/chain_issen_smoke.gd

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const KEY_F := 70
const KEY_J := 74
const KEY_L := 76

var _player: Node3D
var _chains: Array[int] = []
var _stubs: Array[Node3D] = []
var _next_id := 600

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
	input_target = _player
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

	await _obstacle_regressions()
	_finish("CHAIN_ISSEN_SMOKE")

func _real_wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func _wall(pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	root.add_child(body)
	return body

func _reset_obstacles(pos := Vector3(0, 0.9, 0)) -> void:
	_player.reset_player()
	_player.motor.global_position = pos
	for stub in _stubs:
		stub.queue_free()
	_stubs.clear()
	_player.set_target_candidates([])
	_chains.clear()
	await _frames(4)

func _obstacle_regressions() -> void:
	await _reset_obstacles()
	var wall := _wall(Vector3(0, 1, -1.3), Vector3(4, 4, 0.06))
	var occluded := await _link(Vector3(0, -0.9, -2.5))
	_check(occluded.issen_calls.is_empty() and _player.chain_count() == 0 and _player.motor.global_position.z > -1.3, "wall blocks True Issen and chain credit: calls=%d z=%.3f" % [occluded.issen_calls.size(), _player.motor.global_position.z])

	# An already-open chain may not count an occluded follow-up.
	wall.queue_free()
	await _reset_obstacles()
	var legal := await _link(Vector3(0, -0.9, -2.5))
	var start: Vector3 = _player.motor.global_position
	wall = _wall(start + Vector3(1.3, 0.1, 0), Vector3(0.06, 4, 4))
	occluded = await _link(Vector3(2.5, -0.9, 0))
	_check(legal.issen_calls.size() == 1 and occluded.issen_calls.is_empty() and _chains.is_empty() and _player.motor.global_position.x < wall.position.x, "occluded follow-up cannot add to a valid chain")
	wall.queue_free()

	# The centre ray is clear; the capsule clips an offset, thin strip.
	await _reset_obstacles()
	wall = _wall(Vector3(0.30, 0.9, -1.3), Vector3(0.12, 3, 0.06))
	var clipped := await _link(Vector3(0, -0.9, -2.5))
	# The fallback normal dodge may slide around the edge; it must not award an Issen.
	_check(clipped.issen_calls.is_empty() and _player.chain_count() == 0, "capsule sweep rejects passage the centre ray alone would allow: calls=%d z=%.3f" % [clipped.issen_calls.size(), _player.motor.global_position.z])
	wall.queue_free()

	# A solid blocker inserted after an unobstructed start aborts the strike without crossing it.
	await _reset_obstacles()
	var moving := _spawn(Vector3(0, -0.9, -2.5))
	moving.threatening = true
	moving.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	await _frames(3)
	_check(_player.get_state_label() == "issen", "clear path starts True Issen before the new blocker")
	wall = _wall(Vector3(0, 1, -1.6), Vector3(4, 4, 0.06))
	await _frames(14)
	_check(moving.issen_calls.is_empty() and _player.chain_count() == 0 and _player.motor.global_position.z > -1.6, "late wall stops active Issen without awarding damage")
	wall.queue_free()

	# Deflect travel itself stops early; the clear-path requirement still covers the enemy.
	await _reset_obstacles()
	var guarded := _spawn(Vector3(0, -0.9, -2.5))
	wall = _wall(Vector3(0, 1, -2.0), Vector3(4, 4, 0.06))
	_key(KEY_L, true)
	await _frames(3)
	var parry: String = _player.receive_enemy_attack({"damage": 10.0, "attacker_position": guarded.global_position, "attacker_id": guarded.stable_id})
	_key(KEY_L, false)
	_tap(KEY_J)
	await _frames(14)
	_check(parry == "perfect_guard" and guarded.issen_calls.is_empty() and _player.chain_count() == 0, "Deflect Issen cannot strike beyond its stop point through a wall")
	wall.queue_free()

	# At (10,9), the old radial clamp sent the player backwards even in clear space.
	await _reset_obstacles(Vector3(10, 0.9, 9))
	var corner := await _link(Vector3(0, -0.9, 1.0))
	var endpoint: Vector3 = _player.motor.global_position
	_check(corner.issen_calls.size() == 1 and absf(endpoint.x - 10.0) < 0.03 and endpoint.z > 10.0 and endpoint.z <= 11.01, "clear corner Issen stays collinear and finishes past the target: %s" % endpoint)

	# The same body sweep must stop Gravechain's anchored zip.
	await _reset_obstacles()
	wall = _wall(Vector3(0, 1, -1.3), Vector3(4, 4, 0.06))
	var anchor := _spawn(Vector3(0, -0.9, -4.0))
	await _frames(2)
	_player._start_zip(anchor, 10)
	await _frames(14)
	_check(_player.motor.global_position.z > -1.3 and _player.get_state_label() != "zip", "anchored zip stops at wall instead of teleporting across")

	wall.queue_free()
	await _reset_obstacles()
	anchor = _spawn(Vector3(0, -0.9, -4.0))
	await _frames(2)
	_player._start_zip(anchor, 10)
	await _frames(14)
	_check(absf(_player.motor.global_position.z + 3.0) < 0.03 and _player.get_state_label() != "zip", "clear zip still finishes 1 m short of its anchor")
