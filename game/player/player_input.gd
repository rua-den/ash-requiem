extends Node

const MAX_EDGES := 32
const MAX_EDGE_AGE_TICKS := 8
const STICK_DEADZONE := 0.20

@export var auto_advance := true

## While true, device events are ignored (intro card open). Set through set_input_gated().
var input_gated := false

var collector_tick := 0
var _sequence := 0
var _edges: Array[Dictionary] = []
var _dropped_edges := 0
var _held_sources: Dictionary = {}
var _paused_lock_sources: Dictionary = {}
var _source_metadata: Dictionary = {}
var _origins: Dictionary = {}
var _joy_vectors: Dictionary = {}
## Right stick per device: its horizontal push casts the weapon skills, its vertical one belongs to camera zoom.
var _right_sticks: Dictionary = {}
var _selected_direction := Vector2.ZERO
var _selected_device_kind := "none"
var _selected_device_id := -1

func _ready() -> void:
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)

func _input(event: InputEvent) -> void:
	accept_input_event(event)

func _physics_process(_delta: float) -> void:
	if auto_advance:
		advance_collector_ticks()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		handle_focus_lost()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		# Focus loss clears every held source; without this a key still down (e.g. W) stays dead until re-pressed.
		resync_from_devices()

func set_input_gated(gated: bool) -> void:
	input_gated = gated
	if gated:
		reset_input()
	else:
		# Gate released (intro card, tutorial step): a movement key already down must keep moving the player.
		resync_from_devices(true)

func accept_input_event(event: InputEvent) -> void:
	if input_gated:
		return
	if event is InputEventKey:
		_handle_key(event as InputEventKey)
	elif event is InputEventJoypadButton:
		_handle_button(event as InputEventJoypadButton)
	elif event is InputEventJoypadMotion:
		_handle_motion(event as InputEventJoypadMotion)

func advance_collector_ticks(count: int = 1) -> void:
	collector_tick += maxi(count, 0)
	_prune_expired()

func reset_input() -> void:
	_dropped_edges = 0
	_edges.clear()
	_held_sources.clear()
	_source_metadata.clear()
	_origins.clear()
	_joy_vectors.clear()
	_right_sticks.clear()
	_selected_direction = Vector2.ZERO
	_selected_device_kind = "none"
	_selected_device_id = -1

func handle_focus_lost() -> void:
	reset_input()

## Track only Lock sources that were already down when Pause opened. A key released and
## re-pressed in a menu is a new hold, not permission to keep the old target locked.
func begin_pause_input() -> void:
	_paused_lock_sources = (_held_sources.get(&"target_lock", {}) as Dictionary).duplicate()

func observe_pause_input(event: InputEvent) -> void:
	if event.is_pressed():
		return
	if event is InputEventKey:
		_paused_lock_sources.erase(_keyboard_source((event as InputEventKey).physical_keycode))
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		_paused_lock_sources.erase(_joy_button_source(button.device, button.button_index))

func resync_after_pause(quick_help: bool, had_lock: bool) -> bool:
	# A new source held in the menu must not sustain the old lock or swallow a later fresh press.
	_resync_from_devices(quick_help, true, _paused_lock_sources if had_lock else {})
	_paused_lock_sources.clear()
	return get_held(&"target_lock")

## Rebuilds the held state from the physical devices. Events that arrive while the tree is paused never
## reach this node, so a key released during the pause menu would otherwise stay "held" after Resume.
## Pending edges are dropped on purpose: a key still down (e.g. the one that clicked Resume) must not fire.
## `movement_only` rebuilds just move actions, so a key that dismissed a card cannot start a charge.
func resync_from_devices(movement_only: bool = false) -> void:
	_resync_from_devices(movement_only, false, {})

## Pause only restores physically held Lock sources that stayed held since the menu opened.
func _resync_from_devices(movement_only: bool, from_pause: bool, lock_sources: Dictionary) -> void:
	reset_input()
	if input_gated:
		return
	var pads := Input.get_connected_joypads()
	for item in InputMap.get_actions():
		var action := StringName(item)
		if String(action).begins_with("ui_"):
			continue
		var pause_lock := from_pause and action == &"target_lock"
		if movement_only and not String(action).begins_with("move_") and not pause_lock:
			continue
		if pause_lock and lock_sources.is_empty():
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var code: int = (ev as InputEventKey).physical_keycode if (ev as InputEventKey).physical_keycode != 0 else (ev as InputEventKey).keycode
				if pause_lock and not lock_sources.has(_keyboard_source(code)):
					continue
				if code != 0 and Input.is_physical_key_pressed(code as Key):
					var press := InputEventKey.new()
					press.physical_keycode = code as Key
					press.keycode = code as Key
					press.pressed = true
					_handle_key(press)
			elif ev is InputEventJoypadButton:
				var index := (ev as InputEventJoypadButton).button_index
				for device in pads:
					if pause_lock and not lock_sources.has(_joy_button_source(device, index)):
						continue
					if Input.is_joy_button_pressed(device, index):
						var button := InputEventJoypadButton.new()
						button.device = device
						button.button_index = index
						button.pressed = true
						_handle_button(button)
	for device in pads:
		for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			var motion := InputEventJoypadMotion.new()
			motion.device = device
			motion.axis = axis
			motion.axis_value = Input.get_joy_axis(device, axis)
			_handle_motion(motion)
	_edges.clear()

func get_held(action: StringName) -> bool:
	return _held_sources.has(action) and not (_held_sources[action] as Dictionary).is_empty()

func get_direction() -> Vector2:
	return _selected_direction

## Names of every action that currently has a held source (diagnostics: playtest `move_blocked`).
func get_held_actions() -> Array[String]:
	var out: Array[String] = []
	for action in _held_sources:
		if not (_held_sources[action] as Dictionary).is_empty():
			out.append(String(action))
	out.sort()
	return out

func get_device_kind(action: StringName) -> String:
	return String((_origins.get(action, {}) as Dictionary).get("kind", "none"))

func get_device_id(action: StringName) -> int:
	return int((_origins.get(action, {}) as Dictionary).get("id", -1))

func get_pending_edges() -> Array[Dictionary]:
	_prune_expired()
	return _edges.duplicate(true)

func peek_edges() -> Array[Dictionary]:
	return get_pending_edges()

func consume_edge(action: StringName, edge_type: String, min_tick: int, max_tick: int) -> Dictionary:
	_prune_expired()
	for index in _edges.size():
		var edge := _edges[index]
		if edge["action"] == String(action) and edge["edge"] == edge_type \
			and int(edge["tick"]) >= min_tick and int(edge["tick"]) <= max_tick:
			_edges.remove_at(index)
			return edge
	return {}

func get_dropped_edge_count() -> int:
	return _dropped_edges

func get_selected_device() -> Dictionary:
	return {"kind": _selected_device_kind, "id": _selected_device_id}

func _handle_key(event: InputEventKey) -> void:
	if event.echo:
		return
	var action := _action_for_event(event)
	if not event.pressed and action == &"":
		action = _held_keyboard_action(event.physical_keycode)
	if action == &"":
		return
	var source := _keyboard_source(event.physical_keycode)
	var sources: Dictionary = _held_sources.get(action, {})
	if event.pressed and sources.has(source):
		return
	if not event.pressed and not sources.has(source):
		return
	_set_source(action, source, event.pressed, "keyboard", 0, _selected_direction)
	if action in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		_selected_direction = _keyboard_vector()
		_selected_device_kind = "keyboard"
		_selected_device_id = 0
		# The last movement key is up: a stick still deflected sends no new event, so hand back to it here.
		# Opposing keys held together are not "no keys" and keep the player still.
		if not (_keyboard_action_held(&"move_up") or _keyboard_action_held(&"move_down") or _keyboard_action_held(&"move_left") or _keyboard_action_held(&"move_right")):
			_set_fallback_direction()

func _handle_button(event: InputEventJoypadButton) -> void:
	var action := _action_for_event(event)
	if action == &"":
		return
	var source := _joy_button_source(event.device, event.button_index)
	_set_source(action, source, event.pressed, "gamepad", event.device, _selected_direction)

func _handle_motion(event: InputEventJoypadMotion) -> void:
	if event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT:
		_handle_trigger(event)
		return
	if event.axis == JOY_AXIS_RIGHT_X or event.axis == JOY_AXIS_RIGHT_Y:
		_handle_right_stick(event)
		return
	if event.axis < 0 or event.axis > 1:
		return
	var device_key := "joy:%d" % event.device
	var previous_raw: Vector2 = _joy_vectors.get(device_key, Vector2.ZERO)
	var current_raw := previous_raw
	if event.axis == JOY_AXIS_LEFT_X:
		current_raw.x = event.axis_value
	else:
		current_raw.y = event.axis_value
	_joy_vectors[device_key] = current_raw
	var previous := _apply_radial_deadzone(previous_raw)
	var current := _apply_radial_deadzone(current_raw)
	if previous == Vector2.ZERO and current == Vector2.ZERO:
		return
	if previous == current:
		return
	var directions := _direction_flags(current)
	var previous_directions := _direction_flags(previous)
	for action in directions:
		if directions[action] != previous_directions[action]:
			var source := "joy:%d:%s" % [event.device, String(action)]
			_set_source(action, source, directions[action], "gamepad", event.device, current)
	if current != Vector2.ZERO:
		_selected_direction = current
		_selected_device_kind = "gamepad"
		_selected_device_id = event.device
	elif _selected_device_kind == "gamepad" and _selected_device_id == event.device:
		_set_fallback_direction()

## A sideways push past the action's deadzone, while it outweighs the vertical one, holds that action.
func _handle_right_stick(event: InputEventJoypadMotion) -> void:
	var device_key := "joy:%d" % event.device
	var stick: Vector2 = _right_sticks.get(device_key, Vector2.ZERO)
	if event.axis == JOY_AXIS_RIGHT_X:
		stick.x = event.axis_value
	else:
		stick.y = event.axis_value
	_right_sticks[device_key] = stick
	for item in InputMap.get_actions():
		var action := StringName(item)
		for bound in InputMap.action_get_events(action):
			var motion := bound as InputEventJoypadMotion
			if motion == null or motion.axis != JOY_AXIS_RIGHT_X:
				continue
			var source := "joy:%d:right_stick:%s" % [event.device, action]
			var pushed := stick.x * signf(motion.axis_value) >= InputMap.action_get_deadzone(action)
			# Only a new push has to be sideways: drifting toward the diagonal does not re-press a held one.
			if pushed and (_held_sources.get(action, {}) as Dictionary).has(source):
				continue
			_set_source(action, source, pushed and absf(stick.x) > absf(stick.y), "gamepad", event.device, _selected_direction)

## Analog triggers (launcher / slam on a pad): pressed once past the action deadzone, released below it.
func _handle_trigger(event: InputEventJoypadMotion) -> void:
	var action := _action_for_event(event)
	if action == &"":
		return
	var source := "joy:%d:trigger:%d" % [event.device, event.axis]
	var pressed := absf(event.axis_value) >= InputMap.action_get_deadzone(action)
	_set_source(action, source, pressed, "gamepad", event.device, _selected_direction)

func _set_source(action: StringName, source: String, pressed: bool, kind: String, device_id: int, direction: Vector2) -> void:
	var sources: Dictionary = _held_sources.get(action, {})
	var was_held := not sources.is_empty()
	var edge_direction := direction
	if pressed:
		if sources.has(source):
			return
		sources[source] = true
		_source_metadata[source] = {"kind": kind, "id": device_id}
		_held_sources[action] = sources
		if not was_held:
			_origins[action] = {"kind": kind, "id": device_id}
			if kind == "keyboard" and action in [&"move_up", &"move_down", &"move_left", &"move_right"]:
				edge_direction = _keyboard_vector()
			_append_edge(action, "pressed", kind, device_id, edge_direction)
	else:
		if not sources.has(source):
			return
		sources.erase(source)
		_source_metadata.erase(source)
		if sources.is_empty():
			_held_sources.erase(action)
			_origins.erase(action)
			if kind == "keyboard" and action in [&"move_up", &"move_down", &"move_left", &"move_right"]:
				edge_direction = _keyboard_vector()
			_append_edge(action, "released", kind, device_id, edge_direction)
		else:
			_held_sources[action] = sources
			_update_origin(action, sources)

func _update_origin(action: StringName, sources: Dictionary) -> void:
	for source in sources:
		if _source_metadata.has(source):
			_origins[action] = (_source_metadata[source] as Dictionary).duplicate()
			return

func _append_edge(action: StringName, edge_type: String, kind: String, device_id: int, direction: Vector2) -> void:
	_prune_expired()
	_sequence += 1
	_edges.append({"action": String(action), "edge": edge_type, "tick": collector_tick, "sequence": _sequence, "device_kind": kind, "device_id": device_id, "direction": direction})
	if _edges.size() > MAX_EDGES:
		_edges.pop_front()
		_dropped_edges += 1

func _prune_expired() -> void:
	var live: Array[Dictionary] = []
	for edge in _edges:
		if collector_tick - int(edge["tick"]) < MAX_EDGE_AGE_TICKS:
			live.append(edge)
	_edges = live

func _action_for_event(event: InputEvent) -> StringName:
	for item in InputMap.get_actions():
		var action := StringName(item)
		if not String(action).begins_with("ui_") and InputMap.event_is_action(event, action, false):  # not exact: a held Shift/Ctrl/Alt must not drop the press
			return action
	return &""

static func _keyboard_source(physical_keycode: int) -> String:
	return "keyboard:%d" % physical_keycode

static func _joy_button_source(device: int, index: int) -> String:
	return "joy:%d:button:%d" % [device, index]

func _held_keyboard_action(physical_keycode: int) -> StringName:
	var source := _keyboard_source(physical_keycode)
	for item in _held_sources.keys():
		if (_held_sources[item] as Dictionary).has(source):
			return StringName(item)
	return &""

func _keyboard_vector() -> Vector2:
	var value := Vector2(float(_keyboard_action_held(&"move_right")) - float(_keyboard_action_held(&"move_left")), float(_keyboard_action_held(&"move_down")) - float(_keyboard_action_held(&"move_up")))
	return value.normalized() if value.length_squared() > 1.0 else value

func _keyboard_action_held(action: StringName) -> bool:
	if not _held_sources.has(action):
		return false
	for source in (_held_sources[action] as Dictionary):
		if String(source).begins_with("keyboard:"):
			return true
	return false

func _direction_flags(value: Vector2) -> Dictionary:
	return {&"move_left": value.x < -0.00001, &"move_right": value.x > 0.00001, &"move_up": value.y < -0.00001, &"move_down": value.y > 0.00001}

func _apply_radial_deadzone(raw: Vector2) -> Vector2:
	var magnitude := raw.length()
	if magnitude <= STICK_DEADZONE + 0.000001:
		return Vector2.ZERO
	return raw / magnitude * clampf((minf(magnitude, 1.0) - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)

func _on_joy_connection_changed(device_id: int, connected: bool) -> void:
	if connected:
		return
	var prefix := "joy:%d:" % device_id
	for item in _held_sources.keys():
		var action := StringName(item)
		var sources: Dictionary = _held_sources[action]
		for source in sources.keys():
			if String(source).begins_with(prefix):
				sources.erase(source)
				_source_metadata.erase(source)
		if sources.is_empty():
			_held_sources.erase(action)
			_origins.erase(action)
		else:
			_held_sources[action] = sources
			_update_origin(action, sources)
	_edges = _edges.filter(func(edge: Dictionary) -> bool: return edge["device_kind"] != "gamepad" or int(edge["device_id"]) != device_id)
	_joy_vectors.erase("joy:%d" % device_id)
	_right_sticks.erase("joy:%d" % device_id)
	if _selected_device_kind == "gamepad" and _selected_device_id == device_id:
		_set_fallback_direction()

func _set_fallback_direction() -> void:
	var keyboard := _keyboard_vector()
	if keyboard != Vector2.ZERO:
		_selected_direction = keyboard
		_selected_device_kind = "keyboard"
		_selected_device_id = 0
		return
	var devices: Array[int] = []
	for key in _joy_vectors:
		var device_id := int(String(key).trim_prefix("joy:"))
		if _apply_radial_deadzone(_joy_vectors[key]) != Vector2.ZERO:
			devices.append(device_id)
	devices.sort()
	if not devices.is_empty():
		_selected_direction = _apply_radial_deadzone(_joy_vectors["joy:%d" % devices[0]])
		_selected_device_kind = "gamepad"
		_selected_device_id = devices[0]
	else:
		_selected_direction = Vector2.ZERO
		_selected_device_kind = "none"
		_selected_device_id = -1
