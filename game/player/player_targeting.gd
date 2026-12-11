extends RefCounted
## Binds the player's targeting roster and validates the receiver resolved by the selector.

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
