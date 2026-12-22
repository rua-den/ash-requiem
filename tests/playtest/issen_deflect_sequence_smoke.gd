extends "res://tests/playtest/support/issen_arena_harness.gd"

# Deflect Issen (P5-F03) as a player performs it: real arena, keys only, a real grunt's strike is the
# Perfect Guard. Run one case with `-- <name>`.

var _guards: Array[Dictionary] = []
var _performed: Array = []
var _links: Array[int] = []
var _counters := 0


func _setup(weapon: StringName) -> void:
	_guards.clear()
	_performed.clear()
	_links.clear()
	_counters = 0
	await _open_arena(weapon, 5)
	_player.damaged.connect(func(row: Dictionary) -> void: _guards.append(row))
	_player.issen_performed.connect(func(kind: String, target: Node) -> void:
		_performed.append([kind, target.get_instance_id()]))
	_player.issen_chain.connect(func(link: int, _kind: String, _target: Node) -> void: _links.append(link))
	_player.weapon_log.connect(func(event: String, _row: Dictionary) -> void:
		if event == "counter":
			_counters += 1)
	_place_player(Vector3.ZERO)


func _spawn_grunt(at: Vector3) -> AshGrunt:
	return _arena.call("spawn_enemy", &"grunt", at) as AshGrunt


## Waits for the grunt's cue, raises guard just before contact and returns the outcome. Guard stays held.
## `early_attack` taps Attack while the guard is already up, before the strike lands.
func _guard_strike(enemy: AshGrunt, lead_seconds: float = 0.1, early_attack: bool = false) -> String:
	var before := _guards.size()
	for i in 600:
		var threat: Dictionary = enemy.get_threat()
		if bool(threat.get("in_cue", false)) and float(threat.get("seconds_to_strike", 1.0)) <= lead_seconds + 1e-4:
			break
		await physics_frame
	_key(KEY_L, true)
	if early_attack:
		await _frames(2)  # the guard raise itself clears pending attacks; press after it
		_check(_player.get_state_label() == "guard" and _guards.size() == before, "early attack is pressed while guarding, before contact")
		_tap(KEY_J)
	for i in 30:
		if _guards.size() > before:
			break
		await physics_frame
	return String(_guards[-1].outcome) if _guards.size() > before else "none"


## Taps Attack so that it is consumed `offset` ticks after the guard at `guard_tick`.
func _attack_at(guard_tick: int, offset: int) -> void:
	while _player.physics_tick < guard_tick + offset - 1:
		await physics_frame
	_tap(KEY_J)
	await _frames(2)


func _single(label: String, weapon: StringName, release: bool, offset: int, early: bool, expected: bool) -> void:
	await _setup(weapon)
	var enemy := _spawn_grunt(Vector3(0, 0, -1.5))
	var hp: float = enemy.receiver.health
	var outcome := await _guard_strike(enemy, 0.1, early)
	_check(outcome == "perfect_guard", "%s: real grunt strike was Perfect Guarded (%s)" % [label, outcome])
	var guard_tick: int = _guards[-1].tick if not _guards.is_empty() else _player.physics_tick
	if release:
		_key(KEY_L, false)
	if offset > 0:
		await _attack_at(guard_tick, offset)
	var started: bool = _player.get("_issen_left") > 0 or _player.action_runner.current_action_id == &"gauntlets_counter"
	var action: String = _player.get_state_label()
	await _frames(40)
	_key(KEY_L, false)
	var deflects := _performed.size() + _counters
	_check(started == expected and deflects == int(expected),
		"%s: follow-up %s (started=%s completed=%d state=%s)" % [label, "lands" if expected else "is refused", started, deflects, action])
	if expected:
		_check(enemy.receiver.health < hp, "%s: the follow-up damaged the attacker" % label)
	print("DEFLECT_SEQ %s weapon=%s release=%s offset=%d early=%s -> state=%s completed=%d enemy_hp=%.1f/%.1f" % [
		label, weapon, release, offset, early, action, deflects, enemy.receiver.health, hp])
	await _close_arena()


## The Perfect Guard alone, or a follow-up after the arm was taken away, must not deflect.
func _interrupted() -> void:
	await _setup(&"katana")
	var enemy := _spawn_grunt(Vector3(0, 0, -1.5))
	_check(await _guard_strike(enemy) == "perfect_guard", "interrupted: Perfect Guard")
	_key(KEY_L, false)
	await _frames(2)
	var hit: String = _player.receive_enemy_attack({"damage": 5.0, "attacker_position": Vector3(0, 0, 3)})
	_check(hit == "hit" and not _player.call("_deflect_ready"), "a hit from behind clears the pending deflect (%s)" % hit)
	_tap(KEY_J)
	await _frames(20)
	_check(_performed.is_empty(), "no deflect after being hit")
	await _close_arena()


func _plain_guard() -> void:
	await _setup(&"katana")
	var enemy := _spawn_grunt(Vector3(0, 0, -1.5))
	_key(KEY_L, true)
	for i in 600:
		if not _guards.is_empty():
			break
		await physics_frame
	var outcome := String(_guards[0].outcome) if not _guards.is_empty() else "none"
	_check(outcome == "guard", "plain guard: a long-held guard is not Perfect (%s)" % outcome)
	_key(KEY_L, false)
	_tap(KEY_J)
	await _frames(20)
	_check(_performed.is_empty() and _player.get("_issen_left") == 0, "plain guard then attack is not a deflect")
	await _close_arena()


## Two real grunts, two guarded strikes, two follow-ups inside the chain window.
func _two_in_a_row() -> void:
	await _setup(&"katana")
	var first := _spawn_grunt(Vector3(0, 0, -1.5))
	var second := _spawn_grunt(Vector3(0, 0, 8.0))
	second.set_physics_process(false)
	_check(await _guard_strike(first) == "perfect_guard", "two in a row: first Perfect Guard")
	_key(KEY_L, false)
	_tap(KEY_J)
	await _frames(14)
	# Put the second attacker in front at strike range and let its own AI wind up.
	var front: Vector3 = _player.motor.facing
	front.y = 0.0
	second.global_position = _player.motor.global_position + front.normalized() * 1.5
	second.global_position.y = 0.0
	second.look_at(Vector3(_player.motor.global_position.x, 0.0, _player.motor.global_position.z))
	second.reset_physics_interpolation()
	_arena.call("despawn_enemy", first)  # or the guard would turn to the old, selected attacker
	second.state = AshGrunt.State.WINDUP
	second.set("_windup_len", 0.5)
	second.set("_timer", 0.42)  # slow-mo stretches enemy time, not the chain window
	second.set_physics_process(true)
	var outcome := await _guard_strike(second)
	_check(outcome == "perfect_guard", "two in a row: second Perfect Guard (%s)" % outcome)
	_key(KEY_L, false)
	_tap(KEY_J)
	await _frames(14)
	var kinds: Array = _performed.map(func(row: Array) -> String: return row[0])
	_check(kinds == ["deflect", "deflect"], "two in a row: two deflects landed %s" % str(kinds))
	_check(_links == [2], "two in a row: the second deflect chains %s" % str(_links))
	print("DEFLECT_SEQ two_in_a_row kinds=%s links=%s" % [kinds, _links])
	await _close_arena()


func _run() -> void:
	IsolatedUserConfig.begin("issen_deflect_sequence")
	var window: int = preload("res://game/player/player.gd").ISSEN_DEFLECT_WINDOW_TICKS
	await _single("released, immediate", &"katana", true, 2, false, true)
	await _single("guard still held", &"katana", false, 2, false, true)
	await _single("last tick of the window", &"katana", true, window, false, true)
	await _single("one tick late", &"katana", true, window + 1, false, false)
	await _single("guard only", &"katana", true, 0, false, false)
	await _single("attack before the guard, none after", &"katana", false, 0, true, false)
	await _single("attack before the guard (gauntlets)", &"gauntlets", false, 0, true, false)
	for weapon: StringName in [&"gauntlets", &"twin_blades", &"chain_whip", &"bow"]:
		await _single("released, immediate (%s)" % weapon, weapon, true, 2, false, true)
	await _interrupted()
	await _plain_guard()
	await _two_in_a_row()
	IsolatedUserConfig.end()
	_finish("ISSEN_DEFLECT_SEQUENCE_SMOKE")
