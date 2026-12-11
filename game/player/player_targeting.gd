extends RefCounted
## Binds the targeting roster, validates the selected receiver, and resolves attack aim.

class MeleeAim:
	var facing: Vector3
	var has_target: bool = false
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


func set_receiver_override(candidate: Node, receiver: HitReceiver) -> void:
	_override_candidate = candidate
	_override_receiver = receiver


func configure(origin: Node3D, target_selector: AshTargetSelector, camera: Node, candidates: Array) -> void:
	selector = target_selector
	_camera = camera
	_candidates = candidates.duplicate()
	_roster_key = ""
	snapshot = {}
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


func find_candidate(stable_id: int) -> Node:
	for candidate in _candidates:
		if is_instance_valid(candidate) and candidate is Node and int(candidate.get("stable_id")) == stable_id:
			return candidate
	return null


func reset_selection() -> void:
	if selector != null:
		selector.reset_selection()
	snapshot = {}


func step_selection(tick: int, facing: Vector3, commands: Array[StringName]) -> void:
	snapshot = selector.step_selection(tick, facing, commands)


func selected_is_available() -> bool:
	var selected_id := int(snapshot.get("selected_id", 0))
	if selected_id <= 0:
		return false
	var candidate := find_candidate(selected_id)
	if candidate == null or not bool(candidate.get("alive")) or not bool(candidate.get("enabled")):
		return false
	var receiver: HitReceiver = _override_receiver if candidate == _override_candidate and is_instance_valid(_override_receiver) else candidate.get_node_or_null("HitReceiver") as HitReceiver
	if not is_instance_valid(receiver) or receiver.receiver_id != selected_id or not receiver.is_alive():
		reset_selection()
		return false
	return true


## Hard-locked live candidate, or null.
func locked_candidate() -> Node3D:
	var locked_id := int(snapshot.get("locked_id", 0))
	if locked_id <= 0:
		return null
	var c := find_candidate(locked_id) as Node3D
	return c if c != null and bool(c.get("alive")) and bool(c.get("enabled")) else null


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
	var best: Node3D = null
	var best_distance := INF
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
		if distance > AIM_ASSIST_RANGE or distance < 0.05:
			continue
		if acos(clampf(raw.dot(to / distance), -1.0, 1.0)) > max_angle:
			continue
		if distance < best_distance:
			best_distance = distance
			best = c
	var locked := locked_candidate()
	if locked != null:
		best = locked
	if best != null:
		var direction := best.global_position - origin
		direction.y = 0.0
		result.facing = direction.normalized()
		result.has_target = true
	return result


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
