class_name P1F04IssenRules
extends RefCounted

const CONTACT_TICK := 36
const FREEZE_STEPS := 3
const FOLLOWUP_TICKS := 12
const COMMITMENT_TICKS := 18
const ATTACK_COOLDOWN_TICKS := 12

var width_ms: int = 120
var input_tick: int = 0
var action_tick: int = 0
var round_active: bool = false
var target_valid: bool = true
var guard_held: bool = false
var guard_press_tick: int = -999
var guard_release_tick: int = -999
var last_attack_tick: int = -999
var commitment_remaining: int = 0
var guard_blocked_by_commitment: bool = false
var true_issen_eligible: bool = false
var freeze_remaining: int = 0
var token_open_tick: int = -1
var token_action_tick: int = -1
var followup_tick: int = -1
var contact_resolved: bool = false
var contact_input_tick: int = -1
var result: String = "IDLE"
var events: Array[Dictionary] = []

func reset() -> void:
	input_tick = 0
	action_tick = 0
	round_active = false
	target_valid = true
	guard_held = false
	guard_press_tick = -999
	guard_release_tick = -999
	last_attack_tick = -999
	commitment_remaining = 0
	guard_blocked_by_commitment = false
	true_issen_eligible = false
	freeze_remaining = 0
	token_open_tick = -1
	token_action_tick = -1
	followup_tick = -1
	contact_resolved = false
	contact_input_tick = -1
	result = "IDLE"
	events.clear()

func select_width(milliseconds: int) -> void:
	if milliseconds in [80, 120, 160]:
		width_ms = milliseconds

func begin_round() -> bool:
	if round_active or freeze_remaining > 0:
		return false
	reset()
	round_active = true
	true_issen_eligible = true
	result = "OVERHEAD"
	_emit("ROUND_START")
	return true

func invalidate_target() -> void:
	target_valid = false
	true_issen_eligible = false
	if round_active or token_open_tick >= 0:
		result = "INVALIDATED"
		round_active = false
		_emit("TARGET_INVALIDATED")
	_cancel_token()

func press_guard() -> void:
	if not guard_held:
		guard_held = true
		guard_press_tick = input_tick
		guard_blocked_by_commitment = commitment_remaining > 0
		_emit("GUARD_DOWN", {"input_tick": input_tick, "action_tick": action_tick})

func release_guard() -> void:
	if guard_held:
		guard_held = false
		guard_release_tick = input_tick
		_emit("GUARD_UP", {"input_tick": input_tick, "action_tick": action_tick})

func press_attack() -> void:
	# Every genuine edge is stamped, including rejected/echo-resistant attempts.
	var edge_tick := input_tick
	_emit("ATTACK_DOWN", {"input_tick": edge_tick, "action_tick": action_tick})
	if not round_active or result in ["TRUE_ISSEN", "DEFLECT_ISSEN", "RECEIVED_HIT", "INVALIDATED"]:
		return
	if freeze_remaining > 0:
		if followup_tick < 0 and token_open_tick >= 0 and target_valid and edge_tick > contact_input_tick:
			followup_tick = edge_tick
			_emit("FOLLOWUP_CAPTURED", {"input_tick": edge_tick, "action_tick": action_tick})
		return
	var previous_attack_tick := last_attack_tick
	last_attack_tick = edge_tick
	var attack_is_fresh := previous_attack_tick < 0 or edge_tick - previous_attack_tick >= ATTACK_COOLDOWN_TICKS
	if token_open_tick >= 0 and target_valid and edge_tick > token_open_tick and action_tick - token_action_tick <= FOLLOWUP_TICKS:
		followup_tick = edge_tick
		_emit("FOLLOWUP_CAPTURED", {"input_tick": edge_tick, "action_tick": action_tick, "post_freeze": true})
		return
	if commitment_remaining > 0:
		if result in ["OVERHEAD", "ORDINARY_ATTACK"] and target_valid:
			true_issen_eligible = false
		_emit("ATTACK_REJECTED_COMMITMENT", {"input_tick": edge_tick, "action_tick": action_tick})
		return
	var remaining := CONTACT_TICK - action_tick
	var width_ticks := _width_ticks()
	var same_tick_guard := guard_press_tick == edge_tick
	if result in ["OVERHEAD", "ORDINARY_ATTACK"] and target_valid and true_issen_eligible and commitment_remaining <= 0 and attack_is_fresh and remaining > 0 and remaining * 1000 <= width_ms * 60 and not guard_held and not same_tick_guard:
		result = "TRUE_ISSEN"
		round_active = false
		true_issen_eligible = false
		freeze_remaining = FREEZE_STEPS
		_emit("TRUE_ISSEN", {"input_tick": edge_tick, "action_tick": action_tick, "remaining": remaining})
		return
	commitment_remaining = COMMITMENT_TICKS
	result = "ORDINARY_ATTACK"
	_emit("ATTACK_COMMITMENT", {"input_tick": edge_tick, "action_tick": action_tick})

func step() -> void:
	# Input time always advances; action time pauses only for participant-local freeze.
	input_tick += 1
	if freeze_remaining > 0:
		freeze_remaining -= 1
		return
	if followup_tick >= 0 and token_open_tick >= 0 and target_valid:
		result = "DEFLECT_ISSEN"
		round_active = false
		true_issen_eligible = false
		freeze_remaining = FREEZE_STEPS
		_emit("DEFLECT_ISSEN", {"input_tick": input_tick, "action_tick": action_tick, "followup_tick": followup_tick})
		_cancel_token()
		return
	if not round_active:
		return
	if commitment_remaining > 0:
		commitment_remaining -= 1
	if token_open_tick >= 0 and action_tick - token_action_tick >= FOLLOWUP_TICKS:
		_cancel_token()
		if result == "PERFECT_GUARD":
			result = "TOKEN_EXPIRED"
			round_active = false
	if action_tick == CONTACT_TICK and not contact_resolved:
		_resolve_contact()
	if round_active:
		action_tick += 1

func snapshot() -> Dictionary:
	return {
		"input_tick": input_tick, "action_tick": action_tick, "round_active": round_active,
		"guard_held": guard_held, "commitment_remaining": commitment_remaining,
		"freeze_remaining": freeze_remaining, "token_open_tick": token_open_tick,
		"followup_tick": followup_tick, "target_valid": target_valid, "result": result,
	}

func normalized_trace() -> Array[Dictionary]:
	var trace: Array[Dictionary] = []
	for event_record in events:
		var copy := event_record.duplicate(true)
		copy.erase("wall_time")
		trace.append(copy)
	return trace

func _resolve_contact() -> void:
	if result in ["TRUE_ISSEN", "DEFLECT_ISSEN", "RECEIVED_HIT", "INVALIDATED"]:
		return
	true_issen_eligible = false
	var guard_offset := CONTACT_TICK - guard_press_tick
	var guard_timed := guard_held and guard_offset >= 1 and guard_offset <= 6
	if guard_timed and target_valid and commitment_remaining <= 0 and not guard_blocked_by_commitment:
		result = "PERFECT_GUARD"
		var contact_eval_input_tick := input_tick - 1
		token_open_tick = contact_eval_input_tick
		token_action_tick = action_tick
		contact_input_tick = contact_eval_input_tick
		freeze_remaining = FREEZE_STEPS
		contact_resolved = true
		_emit("PERFECT_GUARD", {"input_tick": contact_eval_input_tick, "action_tick": action_tick, "guard_offset": guard_offset})
		return
	if guard_held:
		result = "ORDINARY_GUARD"
	else:
		result = "RECEIVED_HIT"
	round_active = false
	contact_resolved = true
	_emit(result, {"input_tick": input_tick, "action_tick": action_tick})

func _cancel_token() -> void:
	token_open_tick = -1
	token_action_tick = -1
	followup_tick = -1

func _width_ticks() -> int:
	# Integer form of ticks * 1000 <= milliseconds * 60, with positive offsets.
	return int(floor(float(width_ms * 60) / 1000.0))

func _emit(kind: String, extra: Dictionary = {}) -> void:
	if events.size() >= 256:
		return
	var record := {"kind": kind, "input_tick": input_tick, "action_tick": action_tick}
	for key in extra:
		record[key] = extra[key]
	events.append(record)
