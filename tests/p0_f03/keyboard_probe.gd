extends Node

const ACTION_NAMES := [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"attack", &"heavy_attack", &"dodge", &"guard",
	&"jump", &"launcher", &"slam", &"absorb_souls",
	&"target_lock", &"target_switch", &"restart",
]

var _enabled := false
var _observed_down: Dictionary = {}


static func debug_flags_enabled(user_args: PackedStringArray, debug_build: bool) -> bool:
	return debug_build and user_args.has("--ar-debug") and user_args.has("--ar-debug-input")


static func process_key_event(event: InputEventKey, observed_down: Dictionary) -> String:
	if event.echo or (event.pressed and _has_unbound_modifier(event)):
		return ""
	var action_name := _action_for_event(event)
	if action_name == &"":
		return ""
	if event.pressed:
		if observed_down.has(action_name):
			return ""
		observed_down[action_name] = true
		return "%s DOWN" % action_name
	if not observed_down.has(action_name):
		return ""
	observed_down.erase(action_name)
	return "%s UP" % action_name


static func _action_for_event(event: InputEventKey) -> StringName:
	for action_name in ACTION_NAMES:
		if InputMap.event_is_action(event, action_name, event.pressed):
			return action_name
	return &""


static func _has_unbound_modifier(event: InputEventKey) -> bool:
	return event.alt_pressed or event.shift_pressed or event.ctrl_pressed or event.meta_pressed


func _ready() -> void:
	InputMap.load_from_project_settings()
	_enabled = debug_flags_enabled(OS.get_cmdline_user_args(), OS.is_debug_build())
	if not _enabled:
		print("AR_P0_F03_PROBE_DISABLED")
		get_tree().quit(2)
		return
	print("AR_P0_F03_PROBE_READY")


func _input(event: InputEvent) -> void:
	if not _enabled or not (event is InputEventKey):
		return
	var marker := process_key_event(event as InputEventKey, _observed_down)
	if not marker.is_empty():
		print("AR_P0_F03_INPUT %s" % marker)


func _notification(what: int) -> void:
	if _enabled and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_observed_down.clear()
		print("AR_P0_F03_RESET focus_lost")
