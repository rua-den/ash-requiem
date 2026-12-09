class_name ActionRunner
extends RefCounted

const TICKS_PER_SECOND := 60
const MAX_EDGE_AGE_TICKS := 8
const TIME_EPSILON := 1e-9

var actions: Array[CombatAction] = []
var animation_library: AnimationLibrary
var opener_id: StringName = &""
## Optional: action started by a heavy_attack press from neutral (empty = disabled).
var neutral_heavy_id: StringName = &""
var validation_errors: Array[Dictionary] = []
var current_action: CombatAction
var current_action_id: StringName = &""
var elapsed_ticks := 0
var instance_id := 0
var queued_destination: StringName = &""
var last_decision: Dictionary = {"action": &"", "decision": "neutral", "reason": "idle", "sequence": -1}
var _index: Dictionary = {}
var _configured := false

func configure(action_set: Array[CombatAction], library: AnimationLibrary, opener: StringName) -> Array[Dictionary]:
	actions = action_set.duplicate()
	animation_library = library
	opener_id = opener
	_index.clear()
	validation_errors = CombatActionValidator.new().validate(actions, library)
	for action in actions:
		if action != null and not _index.has(action.action_id):
			_index[action.action_id] = action
	_configured = validation_errors.is_empty() and _index.has(opener)
	if not _index.has(opener):
		validation_errors.append({"action_index": -1, "action_id": opener, "field": &"opener_id", "reason": "opener action is unresolved"})
	_configured = validation_errors.is_empty()
	reset("configure")
	return validation_errors.duplicate(true)

func step(simulation_tick: int, grounded: bool, collector: Node, target_available := false) -> Dictionary:
	if last_decision.is_empty():
		last_decision = {"action": &"", "decision": "none", "reason": "no_owned_input", "sequence": -1}
	if not _configured or collector == null:
		last_decision.reason = "not_configured"
		return snapshot()
	var queued_started := false
	if current_action != null:
		elapsed_ticks += 1
		if _at_or_after_end():
			queued_started = _resolve_queue(simulation_tick, grounded, target_available)
			if not queued_started:
				current_action = null
				current_action_id = &""
				elapsed_ticks = 0
				queued_destination = &""
				if last_decision.get("decision") != "drop":
					last_decision = {"action": &"", "decision": "natural_end", "reason": "completed", "sequence": -1}
	_process_owned_edges(simulation_tick, grounded, target_available, collector, queued_started)
	return snapshot()

func reset(reason := "reset", collector: Node = null) -> void:
	current_action = null
	current_action_id = &""
	elapsed_ticks = 0
	queued_destination = &""
	last_decision = {"action": &"", "decision": "reset", "reason": reason, "sequence": -1}
	_discard_owned_edges(collector)

func interrupt(reason := "interrupted", collector: Node = null) -> void:
	reset(reason, collector)

func _discard_owned_edges(collector: Node) -> void:
	if collector != null and collector.has_method("consume_edge"):
		while true:
			var attack: Dictionary = collector.consume_edge(&"attack", "pressed", -2147483647, 2147483647)
			var heavy: Dictionary = collector.consume_edge(&"heavy_attack", "pressed", -2147483647, 2147483647)
			if attack.is_empty() and heavy.is_empty():
				break

func snapshot() -> Dictionary:
	var phase := "neutral"
	var total := 0.0
	var active_end := 0.0
	var startup_end := 0.0
	if current_action != null:
		startup_end = current_action.startup_seconds
		active_end = startup_end + current_action.active_seconds
		total = active_end + current_action.recovery_seconds
		var t := float(elapsed_ticks) / float(TICKS_PER_SECOND)
		if t < startup_end - TIME_EPSILON and current_action.startup_seconds > 0.0:
			phase = "startup"
		elif t < active_end - TIME_EPSILON:
			phase = "active"
		elif t < total - TIME_EPSILON and current_action.recovery_seconds > 0.0:
			phase = "recovery"
		else:
			phase = "terminal"
	return {"action_id": current_action_id, "phase": phase, "elapsed_seconds": float(elapsed_ticks) / TICKS_PER_SECOND, "action_time_bounds": {"startup_end": startup_end, "active_end": active_end, "total": total}, "instance_id": instance_id if current_action != null else 0, "queued_destination": queued_destination, "destination_constraint": current_action.destination_constraint if current_action != null else CombatAction.DestinationConstraint.PRESERVE, "last_decision": last_decision.duplicate(true)}

func _process_owned_edges(simulation_tick: int, grounded: bool, target_available: bool, collector: Node, already_accepted := false) -> void:
	var accepted := already_accepted
	for pending in collector.peek_edges():
		if pending["edge"] != "pressed" or pending["action"] not in ["attack", "heavy_attack"]:
			continue
		var collector_tick := int(collector.get("collector_tick"))
		if int(pending["tick"]) < collector_tick - MAX_EDGE_AGE_TICKS or int(pending["tick"]) > collector_tick:
			continue
		var edge: Dictionary = collector.consume_edge(StringName(pending["action"]), "pressed", int(pending["tick"]), int(pending["tick"]))
		if edge.is_empty():
			continue
		if _process_edge(edge, grounded, target_available, accepted):
			accepted = true

func _process_edge(edge: Dictionary, grounded: bool, target_available: bool, already_accepted: bool) -> bool:
	var action := StringName(edge["action"])
	var sequence := int(edge["sequence"])
	if already_accepted:
		last_decision = {"action": action, "decision": "reject", "reason": "one_start_per_tick", "sequence": sequence}
		return false
	if current_action == null:
		if action == &"attack" and current_action == null and _eligible(_index.get(opener_id), grounded, target_available):
			_start(_index[opener_id])
			last_decision = {"action": action, "decision": "start", "reason": "opener", "sequence": sequence}
		elif action == &"heavy_attack" and neutral_heavy_id != &"" and _eligible(_index.get(neutral_heavy_id), grounded, target_available):
			_start(_index[neutral_heavy_id])
			last_decision = {"action": action, "decision": "start", "reason": "neutral_heavy", "sequence": sequence}
		else:
			last_decision = {"action": action, "decision": "reject", "reason": "neutral_ineligible", "sequence": sequence}
		return current_action != null
	if action == &"attack":
		if queued_destination != &"":
			last_decision = {"action": action, "decision": "reject", "reason": "queue_already_reserved", "sequence": sequence}
			return false
		for destination in current_action.follow_up_ids:
			var candidate: CombatAction = _index.get(destination)
			if _in_window(current_action.queue_windows) and _eligible(candidate, grounded, target_available):
				queued_destination = destination
				last_decision = {"action": action, "decision": "queue", "reason": "authored_follow_up", "sequence": sequence}
				return false
		last_decision = {"action": action, "decision": "reject", "reason": "queue_ineligible", "sequence": sequence}
		return false
	elif action == &"heavy_attack":
		for row in current_action.cancels:
			if _in_window([row[&"window"]]):
				var candidate: CombatAction = _index.get(row[&"destination_id"])
				if _eligible(candidate, grounded, target_available):
					_start(candidate)
					queued_destination = &""
					last_decision = {"action": action, "decision": "cancel", "reason": "authored_cancel", "sequence": sequence}
					return true
		last_decision = {"action": action, "decision": "reject", "reason": "cancel_ineligible", "sequence": sequence}
	return false

func _resolve_queue(_simulation_tick: int, grounded: bool, target_available: bool) -> bool:
	if queued_destination == &"":
		return false
	var candidate: CombatAction = _index.get(queued_destination)
	if _eligible(candidate, grounded, target_available):
		queued_destination = &""
		_start(candidate)
		last_decision = {"action": &"attack", "decision": "start", "reason": "queued_follow_up", "sequence": -1}
		return true
	last_decision = {"action": &"attack", "decision": "drop", "reason": "queued_destination_ineligible", "sequence": -1}
	queued_destination = &""
	return false

func has_action(action_id: StringName) -> bool:
	return _configured and _index.has(action_id)

## Starts an action directly (used by the player for dash attacks). Replaces any current action.
func force_start(action_id: StringName) -> bool:
	var action: CombatAction = _index.get(action_id)
	if not _configured or action == null:
		return false
	_start(action)
	queued_destination = &""
	last_decision = {"action": action_id, "decision": "start", "reason": "forced", "sequence": -1}
	return true

func _start(action: CombatAction) -> void:
	if action == null:
		return
	current_action = action
	current_action_id = action.action_id
	elapsed_ticks = 0
	instance_id += 1

func _at_or_after_end() -> bool:
	var t := float(elapsed_ticks) / float(TICKS_PER_SECOND)
	var total := float(current_action.startup_seconds) + float(current_action.active_seconds) + float(current_action.recovery_seconds)
	return t >= total - 1e-9

func _in_window(windows: Array[Vector2]) -> bool:
	var t := Vector2(float(elapsed_ticks) / TICKS_PER_SECOND, 0.0).x
	for window in windows:
		if t >= window.x and t < window.y:
			return true
	return false

func _eligible(action: CombatAction, grounded: bool, target_available: bool) -> bool:
	if action == null:
		return false
	if action.source_constraint == CombatAction.SourceConstraint.GROUND and not grounded:
		return false
	if action.source_constraint == CombatAction.SourceConstraint.AIR and grounded:
		return false
	return action.target_policy != CombatAction.TargetPolicy.REQUIRED or target_available
