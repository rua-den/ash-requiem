class_name PlayerAnimationDriver
extends Node

const IDLE_KEY := &"idle_anim"
const MOVE_KEY := &"move_anim"

var animation_player: AnimationPlayer
var animation_library: AnimationLibrary
var actions: Array[CombatAction] = []
var presentation_rate := 1.0
var current_animation_key: StringName = &""
var current_pose_position := 0.0
var last_instance_id := 0
var last_sample: Dictionary = {"normalized_progress": 0.0, "open_hit_window_indices": []}
var last_diagnostic: Dictionary = {}
var _action_index: Dictionary = {}
var _diagnostic_binding := ""

func configure(player: AnimationPlayer, library: AnimationLibrary, action_set: Array[CombatAction]) -> void:
	animation_player = player
	animation_library = library
	actions = action_set.duplicate()
	_action_index.clear()
	for action in actions:
		if action != null:
			_action_index[action.action_id] = action
	current_animation_key = &""
	current_pose_position = 0.0
	last_instance_id = 0
	last_sample = {"normalized_progress": 0.0, "open_hit_window_indices": []}
	last_diagnostic = {}
	_diagnostic_binding = ""

func rebind(player: AnimationPlayer, library: AnimationLibrary = null, action_set: Array[CombatAction] = []) -> void:
	configure(player, library if library != null else animation_library, action_set if not action_set.is_empty() else actions)


func set_presentation_rate(rate: float) -> bool:
	if not is_finite(rate) or rate <= 0.0:
		last_diagnostic = {"reason": "invalid_presentation_rate", "rate": rate}
		return false
	presentation_rate = rate
	return true

func update(snapshot: Dictionary, horizontal_speed: float) -> Dictionary:
	var action_id := StringName(snapshot.get("action_id", &""))
	var action: CombatAction = _action_index.get(action_id)
	var key := IDLE_KEY if action == null and absf(horizontal_speed) <= 0.05 else MOVE_KEY if action == null else action.animation_key
	if action == null:
		last_sample = {"normalized_progress": 0.0, "open_hit_window_indices": []}
	else:
		last_sample = ActionWindows.sample(action, float(snapshot.get("elapsed_seconds", 0.0)))
	last_instance_id = int(snapshot.get("instance_id", 0))
	if not _has_clip(key):
		_report_missing(key)
		return last_sample.duplicate(true)
	var clip := animation_player.get_animation(key)
	if clip == null or not is_finite(clip.length) or clip.length <= 0.0:
		_report_missing(key, "empty_clip")
		return last_sample.duplicate(true)
	_clear_diagnostic()
	var normalized := float(last_sample.get("normalized_progress", 0.0))
	var position := 0.0
	if action != null:
		position = clampf(clip.length * normalized * presentation_rate, 0.0, clip.length)
	if current_animation_key != key:
		animation_player.play(key, -1.0, presentation_rate, false)
		current_animation_key = key
	if action != null:
		animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		animation_player.play(key, -1.0, presentation_rate, false)
		animation_player.seek(position, true, true)
		animation_player.pause()
	else:
		animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		position = animation_player.current_animation_position
	current_pose_position = position
	return last_sample.duplicate(true)

func _has_clip(key: StringName) -> bool:
	return animation_player != null and animation_player.has_animation(key)

func _report_missing(key: StringName, reason := "missing_clip") -> void:
	var binding := "%s:%s" % [String(key), reason]
	if binding == _diagnostic_binding:
		return
	_diagnostic_binding = binding
	last_diagnostic = {"key": String(key), "reason": reason}

func _clear_diagnostic() -> void:
	_diagnostic_binding = ""
	last_diagnostic = {}

