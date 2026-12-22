extends "res://tests/playtest/support/issen_arena_harness.gd"

# Chain Issen (P5-F04) in the real arena: real perimeter walls and corners, combat camera, grunts and
# elite. Only the attack timing is staged: an enemy is frozen in its windup so its cue stays open.
# Wall-occluder and camera-shake cases live in chain_issen_targeting_smoke with stubs.

const WALL := 11.8  # inner face of the arena boundary colliders
const BODY := 0.3  # less than the player capsule radius: the centre never comes closer to a wall face

var _performed: Array = []
var _links: Array[int] = []


func _setup(weapon: StringName, at: Vector3) -> void:
	_performed.clear()
	_links.clear()
	await _open_arena(weapon, 9)
	_player.issen_performed.connect(func(_kind: String, target: Node) -> void: _performed.append(target))
	_player.issen_chain.connect(func(link: int, _kind: String, _target: Node) -> void: _links.append(link))
	_place_player(at)
	await _frames(20)


func _spawn(kind: StringName, offset: Vector3) -> AshGrunt:
	var origin: Vector3 = _player.motor.global_position
	var enemy := _arena.call("spawn_enemy", kind, Vector3(origin.x + offset.x, 0.0, origin.z + offset.z)) as AshGrunt
	enemy.set_physics_process(false)
	return enemy


## Freeze the enemy `seconds` before its strike, inside the cue window.
func _cue(enemy: AshGrunt, seconds: float = 0.1) -> void:
	enemy.state = AshGrunt.State.WINDUP
	enemy.set("_windup_len", 1.0)
	enemy.set("_timer", 1.0 - seconds)


func _calm(enemy: AshGrunt) -> void:
	enemy.state = AshGrunt.State.CIRCLE


## One Dodge press; returns what the player did on the next tick.
func _dodge() -> String:
	_tap(KEY_F)
	await _frames(2)
	var state: String = _player.get_state_label()
	await _frames(16)
	return state


## Waits out the dodge economy so an ordinary dodge never masks the next press.
func _rest() -> void:
	await _frames(int(_player.dodge_lockout_ticks) + 2)


func _inside(label: String) -> void:
	var at: Vector3 = _player.motor.global_position
	_check(absf(at.x) <= WALL - BODY and absf(at.z) <= WALL - BODY and at.y > -0.5 and int(_arena.player_falls) == 0,
		"%s: the player stays inside the arena (%s)" % [label, at])


## True Issen with the target between the player and a wall (or corner).
func _bounds_case(label: String, player_at: Vector3, offset: Vector3) -> void:
	await _setup(&"katana", player_at)
	var enemy := _spawn(&"grunt", offset)
	var target_at := enemy.global_position
	_cue(enemy)
	await _frames(3)
	var from: Vector3 = _player.motor.global_position
	var hp: float = enemy.receiver.health
	var state := await _dodge()
	_inside(label)
	var after: Vector3 = _player.motor.global_position
	var travel := Vector2(after.x - from.x, after.z - from.z)
	var passed := travel.dot(Vector2(offset.x, offset.z).normalized()) > Vector2(offset.x, offset.z).length()
	var to_target := target_at - after
	var facing: Vector3 = _player.motor.facing
	var looks := Vector2(facing.x, facing.z).normalized().dot(Vector2(to_target.x, to_target.z).normalized())
	_check(state == "issen" and _performed == [enemy] and enemy.receiver.health < hp,
		"%s: True Issen lands (state=%s)" % [label, state])
	print("CHAIN_BOUNDS %s from=(%.2f,%.2f) target=(%.2f,%.2f) to=(%.2f,%.2f) passed_target=%s facing_dot_target=%.2f" % [
		label, from.x, from.z, target_at.x, target_at.z, after.x, after.z, passed, looks])
	await _close_arena()


## Five attackers at once: soonest first, one link per attacker, capped at four.
func _many() -> void:
	await _setup(&"katana", Vector3.ZERO)
	var tuning := AshChainIssenTuning.shared()
	var enemies: Array[AshGrunt] = []
	var offsets: Array[Vector3] = [Vector3(0, 0, -2), Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2)]
	for i in offsets.size():
		enemies.append(_spawn(&"elite" if i == 1 else &"grunt", offsets[i]))
	await _frames(3)
	for i in enemies.size():
		_cue(enemies[i], 0.05 + 0.03 * i)
	await _frames(3)
	for i in enemies.size():
		var state := await _dodge()
		_check(state == "issen" and _performed.size() == i + 1 and _performed[i] == enemies[i],
			"many: press %d takes the soonest unused attacker (state=%s)" % [i + 1, state])
		if _performed.size() > i:
			_calm(enemies[i])
		_place_player(Vector3.ZERO)
		await _frames(2)
	_check(_links == [2, 3, 4] and _player.chain_count() == tuning.max_chain,
		"many: chain climbs to the cap %s count=%d" % [_links, _player.chain_count()])
	_inside("many")
	await _close_arena()


## Zero targets, a used target, a dead target and a despawned one are all refused.
func _ineligible() -> void:
	for what: String in ["none", "repeat", "dead", "parked", "strike passed", "out of range"]:
		await _setup(&"katana", Vector3.ZERO)
		var first := _spawn(&"grunt", Vector3(0, 0, -2))
		_cue(first)
		await _frames(3)
		_check(await _dodge() == "issen" and _performed.size() == 1, "%s: the chain opens" % what)
		_calm(first)
		_place_player(Vector3.ZERO)
		var other: AshGrunt = null
		if what == "repeat":
			first.global_position = _player.motor.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -2)
			_cue(first)
		elif what != "none":
			other = _spawn(&"grunt", Vector3(3.8 if what == "out of range" else 2.0, 0, 0))
			_cue(other)
			if what == "dead":
				other.receiver.apply_damage({"damage": 10000.0})
				other.receiver.drain_reactions(other._on_hit)
			elif what == "parked":
				_arena.call("despawn_enemy", other)
			elif what == "strike passed":
				other.state = AshGrunt.State.ACTIVE
		await _frames(3)
		var state := await _dodge()
		_check(state == "dodge" and _performed.size() == 1 and _links.is_empty(),
			"%s: an ordinary dodge, no link (state=%s performed=%d)" % [what, state, _performed.size()])
		await _close_arena()


## The follow-up window: a link just inside it chains, one after it starts a new chain.
func _timing() -> void:
	for late: bool in [false, true]:
		await _setup(&"katana", Vector3.ZERO)
		var first := _spawn(&"grunt", Vector3(0, 0, -2))
		var second := _spawn(&"grunt", Vector3(0, 0, 6))
		_cue(first)
		await _frames(3)
		await _dodge()
		_calm(first)
		_place_player(Vector3.ZERO)
		second.global_position = _player.motor.global_position * Vector3(1, 0, 1) + Vector3(2, 0, 0)
		var until: int = _player.get("_chain_until_tick")
		await _rest()
		# Completion comes 12 ticks after the press, so these land before and after the deadline.
		var press_at := until + (1 if late else -13)
		while _player.physics_tick < press_at - 3:
			await physics_frame
		_cue(second)
		while _player.physics_tick < press_at:
			await physics_frame
		await _dodge()
		var want: Array[int] = []
		if not late:
			want.append(2)
		_check(_performed.size() == 2 and _links == want and _player.chain_count() == (1 if late else 2),
			"timing late=%s: links=%s count=%d performed=%d" % [late, _links, _player.chain_count(), _performed.size()])
		await _close_arena()


## Chain whip reaches past the edge of a zoomed-in screen: the follow-up must not pick that attacker.
func _off_screen() -> void:
	for on_screen: bool in [false, true]:
		await _setup(&"chain_whip", Vector3.ZERO)
		var rig: AshCombatCamera = _arena.get("camera_rig")
		rig.set_process(false)
		rig.camera.size = AshCombatCamera.ZOOM_MIN
		var first := _spawn(&"grunt", Vector3(0, 0, -2))
		_cue(first)
		await _frames(3)
		await _dodge()
		_calm(first)
		_place_player(Vector3.ZERO)
		await _rest_short()
		var origin: Vector3 = _player.motor.global_position * Vector3(1, 0, 1)
		# Farthest off-screen point inside whip range among 32 bearings.
		var offset := Vector3.ZERO
		for i in 32:
			var probe := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 32.0) * 4.9
			if not bool(rig.get_viewport_observation(origin + probe).on_screen):
				offset = probe
				break
		_check(offset != Vector3.ZERO, "off screen: a point inside whip range lies off screen")
		if on_screen:
			offset = offset.normalized() * 1.5
		var second := _spawn(&"grunt", offset)
		_cue(second)
		await _frames(3)
		var seen := bool(rig.get_viewport_observation(second.global_position).on_screen)
		var state := await _dodge()
		_check(seen == on_screen and (state == "issen") == on_screen and _performed.size() == (2 if on_screen else 1),
			"off screen: visible=%s gives state=%s performed=%d" % [seen, state, _performed.size()])
		await _close_arena()


func _rest_short() -> void:
	await _frames(2)


func _run() -> void:
	IsolatedUserConfig.begin("issen_chain_arena")
	var e := 11.0
	for side: Array in [["north", Vector3(0, 0, -1)], ["south", Vector3(0, 0, 1)], ["east", Vector3(1, 0, 0)], ["west", Vector3(-1, 0, 0)]]:
		var out: Vector3 = side[1]
		await _bounds_case("toward %s wall" % side[0], out * (e - 1.6), out * 1.4)
		await _bounds_case("along %s wall" % side[0], out * e + Vector3(out.z, 0, out.x) * -1.0, Vector3(out.z, 0, out.x) * 2.0)
	for corner: Vector3 in [Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)]:
		await _bounds_case("into corner %d,%d" % [corner.x, corner.z], corner * 9.8, corner * 1.2)
	await _bounds_case("player already past the centre limit", Vector3(11.3, 0, 0), Vector3(0.45, 0, 1.6))
	await _many()
	await _ineligible()
	await _timing()
	await _off_screen()
	IsolatedUserConfig.end()
	_finish("ISSEN_CHAIN_ARENA_SMOKE")
