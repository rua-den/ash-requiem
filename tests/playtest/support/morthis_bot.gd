extends RefCounted
## A scripted Kane for the Morthis foe and boss smokes: walks to a chosen body, faces it and presses a fixed pattern;
## raises the guard (or dodges) when a blow is about to land. It is a bot, not a player: its numbers say whether a
## rule changes anything, never how hard the game feels.

const REACH := 1.9

var room: Node
var key: Callable
var tap: Callable
## Presses of one combo: "J" light, "K" heavy.
var pattern: Array = ["J", "J", "K"]
## "nearest" or "holder".
var priority := "nearest"
var defend := true
## Never presses attack inside a cue window, so it cannot Issen by accident.
var no_issen := false
var trace := false
var damage_taken := 0.0
var hits_taken := 0
var _step := 0
var _wait := 0
var _guarding := false
var _held := {}

func _init(p_room: Node, p_key: Callable) -> void:
	room = p_room
	key = p_key
	room.player.damaged.connect(_on_damaged)

func _on_damaged(result: Dictionary) -> void:
	if trace:
		print("    hurt ", result.get("outcome"), " ", result.get("attack"), " ", result.get("damage"), " hp=", result.get("health"), " doing ", room.player.get_state_label())
	if float(result.get("damage", 0.0)) > 0.0:
		hits_taken += 1
		damage_taken += float(result.get("damage", 0.0))

func _set_key(code: int, down: bool) -> void:
	if _held.get(code, false) != down:
		_held[code] = down
		key.call(code, down)

func steer(world: Vector3) -> void:
	var player: Node = room.player
	var dir := world.normalized()
	var x := dir.dot(player.camera_right)
	var y := dir.dot(player.camera_back)
	_set_key(KEY_D, x > 0.38)
	_set_key(KEY_A, x < -0.38)
	_set_key(KEY_S, y > 0.38)
	_set_key(KEY_W, y < -0.38)

func release() -> void:
	steer(Vector3.ZERO)
	_set_key(KEY_L, false)

func _flat(to: Vector3) -> Vector3:
	return Vector3(to.x, 0.0, to.z)

func target() -> Node3D:
	var foot: Vector3 = room.player.motor.global_position
	var best: Node3D = null
	var best_score := INF
	for body: Node in room.enemies:
		if not is_instance_valid(body) or body.is_dead():
			continue
		var score := _flat((body as Node3D).global_position - foot).length()
		if priority == "holder" and body is AshPuppetHolder:
			score -= 1000.0
		elif body.has_method("is_slack") and body.is_slack() and not pattern.has("K"):
			score += 500.0 # a light-only bot has nothing to do with a fallen body
		if score < best_score:
			best = body as Node3D
			best_score = score
	return best

## One tick of play.
func step() -> void:
	var player: Node = room.player
	if player.is_dead():
		release()
		return
	var foot: Vector3 = player.motor.global_position
	if defend and _answer(foot):
		return
	var at := target()
	if at == null:
		release()
		return
	var to := _flat(at.global_position - foot)
	_wait -= 1
	if to.length() > REACH:
		_step = 0
		steer(to)
		return
	steer(Vector3.ZERO)
	if (defend and _soon(foot, 0.75)) or _wait > 0 or (no_issen and (_in_cue() or bool(room.player.get_feedback_state().get("issen_ready", false)))):
		return
	if player.is_neutral():
		_step = 0
		player.motor.facing = to.normalized()
	var press: String = pattern[_step % pattern.size()]
	key.call(KEY_J if press == "J" else KEY_K, true)
	key.call(KEY_J if press == "J" else KEY_K, false)
	_step += 1
	_wait = 14 if _step % pattern.size() != 0 else 30

## A blow is on its way: not the moment to start a swing.
func _soon(foot: Vector3, within: float) -> bool:
	for body: Node in room.enemies:
		if is_instance_valid(body) and body.has_method("get_threat"):
			var threat: Dictionary = body.get_threat()
			if bool(threat.get("threatening", false)) and float(threat.get("seconds_to_strike", 9.0)) < within \
					and _flat((body as Node3D).global_position - foot).length() < 9.0:
				return true
	return false

func _in_cue() -> bool:
	for body: Node in room.enemies:
		if is_instance_valid(body) and body.has_method("get_threat") and bool(body.get_threat().get("in_cue", false)):
			return true
	return false

## Guards a blow about to land, facing it. True while the guard is up.
func _answer(foot: Vector3) -> bool:
	var coming: Node3D = null
	for body: Node in room.enemies:
		if not is_instance_valid(body) or not body.has_method("get_threat"):
			continue
		var threat: Dictionary = body.get_threat()
		var seconds := float(threat.get("seconds_to_strike", -1.0))
		if bool(threat.get("threatening", false)) and seconds < 0.3 \
				and _flat((body as Node3D).global_position - foot).length() < 9.0:
			coming = body as Node3D
			break
	if coming == null:
		_set_key(KEY_L, false)
		return false
	steer(Vector3.ZERO)
	room.player.motor.facing = _flat(coming.global_position - foot).normalized()
	_set_key(KEY_L, true)
	return true
