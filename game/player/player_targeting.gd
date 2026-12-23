extends RefCounted
## Binds the targeting roster, validates the selected receiver, and resolves attack aim.

class MeleeAim:
	var facing: Vector3
	var has_target: bool = false
	var target_distance: float = 0.0  # flat, to the aimed target; only meaningful with has_target
	var lunge_blocked: bool = false


const AIM_ASSIST_DEGREES := 60.0
const AIM_ASSIST_RANGE := 3.0
const LUNGE_BLOCK_RANGE := 1.2

var selector: AshTargetSelector
var snapshot: Dictionary = {}

var _camera: Node
var _candidates: Array = []
var _roster_key := ""
var _override_candidate: Node
var _override_receiver: HitReceiver
var _unconfirmed_defeat_id := 0
var _unconfirmed_defeat_tick := -1


func set_receiver_override(candidate: Node, receiver: HitReceiver) -> void:
	_override_candidate = candidate
	_override_receiver = receiver


func configure(origin: Node3D, target_selector: AshTargetSelector, camera: Node, candidates: Array) -> void:
	selector = target_selector
	_camera = camera
	_candidates = candidates.duplicate()
	_roster_key = ""
	snapshot = {}
	_unconfirmed_defeat_id = 0
	_sync_roster(true, origin)


func set_candidates(candidates: Array) -> void:
	_candidates = candidates.duplicate()
	_sync_roster(false)


func valid_candidates() -> Array:
	var result: Array = []
	for candidate in _candidates:
		if is_instance_valid(candidate) and candidate is Node:
			result.append(candidate)
	return result


## Follow-ups may use any on-screen angle, independently of lock/soft-aim selection. No camera
## observer means the existing unbound/manual test policy applies; projection never steers the view.
func chain_target_visible(position: Vector3) -> bool:
	if not is_instance_valid(_camera):
		return true
	if _camera is AshCombatCamera:
		return (_camera as AshCombatCamera).is_in_logical_viewport(position)
	if not _camera.has_method("get_viewport_observation"):
		return true
	if not position.is_finite():
		return false
	var observation: Dictionary = _camera.get_viewport_observation(position)
	return bool(observation.get("on_screen", false)) and not bool(observation.get("behind", true))


## A threat counts as seen when its feet, chest or head is in view: a body whose feet are just under the view
## edge is still one the player can see.
func body_visible(feet: Vector3) -> bool:
	return chain_target_visible(feet) or chain_target_visible(feet + Vector3.UP) or chain_target_visible(feet + Vector3.UP * 1.7)


func find_candidate(stable_id: int) -> Node:
	for candidate in _candidates:
		if is_instance_valid(candidate) and candidate is Node and int(candidate.get("stable_id")) == stable_id:
			return candidate
	return null


func reset_selection() -> void:
	if selector != null:
		selector.reset_selection()
	snapshot = {}
	_unconfirmed_defeat_id = 0


func step_selection(tick: int, facing: Vector3, commands: Array[StringName]) -> void:
	snapshot = selector.step_selection(tick, facing, commands)
	if _unconfirmed_defeat_id != int(snapshot.get("locked_id", 0)):
		_unconfirmed_defeat_id = 0


func selected_is_available() -> bool:
	var selected_id := int(snapshot.get("selected_id", 0))
	if selected_id <= 0:
		return false
	var candidate := find_candidate(selected_id)
	if candidate == null or not bool(candidate.get("alive")) or not bool(candidate.get("enabled")):
		return false
	var receiver := _receiver_for(candidate)
	if not is_instance_valid(receiver) or receiver.receiver_id != selected_id:
		reset_selection()
		return false
	if receiver.is_alive():
		_unconfirmed_defeat_id = 0
		return true
	# Slam damage lands before the enemy's physics can emit died in the same
	# tick. Keep the existing lock identity just for that confirmation window.
	# Zero health is unavailable for attacks and never authorizes a successor.
	if receiver.enabled and receiver.health <= 0.0 and int(snapshot.get("locked_id", 0)) == selected_id:
		var tick := int(snapshot["tick"])
		if _unconfirmed_defeat_id != selected_id:
			_unconfirmed_defeat_id = selected_id
			_unconfirmed_defeat_tick = tick
		if tick == _unconfirmed_defeat_tick:
			return false
	reset_selection()
	return false


func _receiver_for(candidate: Node) -> HitReceiver:
	if candidate == _override_candidate and is_instance_valid(_override_receiver):
		return _override_receiver
	return candidate.get_node_or_null("HitReceiver") as HitReceiver


func _aim_receiver_is_live(candidate: Node) -> bool:
	var receiver := _receiver_for(candidate)
	return receiver == null or receiver.is_alive()


## Retain lightweight target stand-ins without a receiver, but never aim at a dead receiver.
func is_aim_candidate(candidate: Node3D) -> bool:
	return candidate != null and bool(candidate.get("alive")) and bool(candidate.get("enabled")) and _aim_receiver_is_live(candidate)


## Hard-locked live candidate, or null.
func locked_candidate() -> Node3D:
	var locked_id := int(snapshot.get("locked_id", 0))
	if locked_id <= 0:
		return null
	var c := find_candidate(locked_id) as Node3D
	return c if is_aim_candidate(c) else null


func soft_attack_facing(raw: Vector3, max_correction_degrees: float) -> Vector3:
	var resolved := horizontal_facing(snapshot.get("resolved_aim", raw) as Vector3)
	var maximum := deg_to_rad(minf(max_correction_degrees, 15.0))
	var angle := acos(clampf(raw.dot(resolved), -1.0, 1.0))
	if angle <= maximum:
		return resolved
	var direction := signf(Vector3.UP.dot(raw.cross(resolved)))
	return raw.rotated(Vector3.UP, direction * maximum).normalized() if not is_zero_approx(direction) else raw


func melee_aim(origin: Vector3, raw: Vector3) -> MeleeAim:
	var result := MeleeAim.new()
	result.facing = raw
	var reachable: Array = []  # [distance, candidate]
	var minimum := INF
	var max_angle := deg_to_rad(AIM_ASSIST_DEGREES)
	for candidate in valid_candidates():
		var c := candidate as Node3D
		if c == null or not bool(c.get("alive")) or not bool(c.get("enabled")):
			continue
		var to := c.global_position - origin
		to.y = 0.0
		var distance := to.length()
		if distance < LUNGE_BLOCK_RANGE:
			result.lunge_blocked = true
		if distance > AIM_ASSIST_RANGE or distance < 0.05 or not _aim_receiver_is_live(c):
			continue
		if acos(clampf(raw.dot(to / distance), -1.0, 1.0)) > max_angle:
			continue
		if not _assist_allowed(origin, c):
			continue
		reachable.append([distance, c])
		minimum = minf(minimum, distance)
	var best: Node3D = null
	for row: Array in reachable:
		if float(row[0]) - minimum <= AshTargetSelector.DISTANCE_TIE_EPSILON and (best == null or _stable_id(row[1]) < _stable_id(best)):
			best = row[1]
	var locked := locked_candidate()
	if locked != null:
		best = locked
	if best != null:
		var direction := best.global_position - origin
		direction.y = 0.0
		result.facing = direction.normalized()
		result.has_target = true
		result.target_distance = direction.length()
	return result


## The selector's sight and height rules, applied to melee aim assist. A launched enemy keeps its assist at any
## height (juggles), and so does a strike from above: only a grounded body well overhead is out of reach.
func _assist_allowed(origin: Vector3, candidate: Node3D) -> bool:
	var airborne: bool = candidate.has_method("is_airborne") and bool(candidate.call("is_airborne"))
	if not airborne and candidate.global_position.y - origin.y > AshTargetSelector.MAX_HEIGHT_DELTA:
		return false
	var id := _stable_id(candidate)
	for observation: Dictionary in snapshot.get("candidates", []):
		if int(observation.get("id", 0)) != id:
			continue
		match String(observation.get("global_reason", "")):
			"blocked_los", "duplicate_stable_id":
				return false
			"off_screen", "behind_camera":
				return airborne or _partly_visible(candidate.global_position)
	return true


## The selector stops at "off screen" from the feet and never casts its sight ray, so a wall is checked here.
func _partly_visible(feet: Vector3) -> bool:
	return is_instance_valid(_camera) and body_visible(feet) and (selector == null or selector._has_line_of_sight(feet))


static func _stable_id(candidate: Node) -> int:
	var id: Variant = candidate.get("stable_id")
	return id if id is int else 0


static func horizontal_facing(value: Vector3) -> Vector3:
	var planar := Vector3(value.x, 0.0, value.z)
	return planar.normalized() if planar.is_finite() and planar.length_squared() > 0.000001 else Vector3.FORWARD


func _sync_roster(force: bool, origin: Node3D = null) -> void:
	if selector == null or _camera == null:
		return
	var valid := valid_candidates()
	var ids: Array[int] = []
	for candidate in valid:
		ids.append((candidate as Object).get_instance_id())
	ids.sort()
	var key := str(ids)
	if not force and key == _roster_key:
		return
	_roster_key = key
	if force:
		selector.configure(origin, _camera, valid)
	else:
		selector.update_roster(valid)
