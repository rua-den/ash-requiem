class_name AshTutorialKeys
extends RefCounted
## Labels for the key caps and the tutorial text, read live from the InputMap. Nothing here caches a binding:
## every call re-reads, so a rebind (even mid-tutorial) shows up the next time a prompt is drawn.

const CONNECTORS: Array[String] = ["then", "or", "x3"]
const FACE_COLORS := {"A": Color(0.45, 0.78, 0.42), "B": Color(0.86, 0.32, 0.30), "X": Color(0.38, 0.6, 0.95), "Y": Color(0.95, 0.8, 0.3)}
const MOVE_ACTIONS: Array[String] = ["move_up", "move_left", "move_down", "move_right"]
const UNBOUND := "(unbound)"
const UNBOUND_HELP := "not bound (set it in CONTROLS & SETTINGS)"

static func is_connector(item: String) -> bool:
	return CONNECTORS.has(item)

## First keyboard key of an action, "" when it has none ("move" gives the four move keys joined).
static func key_text(action: String) -> String:
	if action == "move":
		var parts: PackedStringArray = []
		for a in MOVE_ACTIONS:
			var t := key_text(a)
			if t == "":
				return ""
			parts.append(t)
		return " ".join(parts)
	var text := InputSettings.get_binding_text(action)
	return "" if text == UNBOUND else text

## First gamepad button of an action without the "Pad " prefix, "" when it has none.
static func pad_text(action: String) -> String:
	if action == "move":
		return "L-Stick"
	var id := InputSettings.current_pad(action)
	if id == "":
		return ""
	var short := InputSettings.pad_text(id).trim_prefix("Pad ")
	return "D-Pad " + short if short in ["Up", "Down", "Left", "Right"] else short

## True when the action has neither a keyboard key nor a gamepad button.
static func is_unbound(action: String) -> bool:
	return key_text(action) == "" and pad_text(action) == ""

## Glyph kind of a gamepad label: face | pill | stick | dpad.
static func pad_kind(label: String) -> String:
	if FACE_COLORS.has(label):
		return "face"
	if label.begins_with("D-Pad"):
		return "dpad"
	if label in ["L3", "R3", "L-Stick", "R-Stick"] or label.begins_with("Stick"):
		return "stick"
	return "pill"

## "J or pad A" for running text; says so when the action is not bound.
static func both(action: String) -> String:
	var pad := pad_text(action)
	var key := key_text(action)
	if key == "" and pad == "":
		return UNBOUND_HELP
	if pad == "":
		return key
	if key == "":
		return "pad " + pad
	return "%s or pad %s" % [key, pad]

## Replaces every {action} token in `text` with the live "key or pad button".
static func resolve(text: String) -> String:
	if not text.contains("{"):
		return text
	var out := text
	var names: Array[String] = ["move", "target_switch"]
	names.append_array(InputSettings.tracked_actions())
	names.append_array(["camera_zoom_in", "camera_zoom_out"])
	for action in names:
		var token := "{%s}" % action
		if out.contains(token):
			out = out.replace(token, both(action))
	return out

## Names of the actions a step list item needs that are currently unbound (connectors skipped).
static func unbound_in(keys: Array) -> Array[String]:
	var out: Array[String] = []
	for item in keys:
		var name := String(item)
		if not is_connector(name) and is_unbound(name) and not out.has(name):
			out.append(name)
	return out

## True when any gameplay action currently uses this keyboard key.
static func key_in_use(keycode: int) -> bool:
	var names: Array[String] = InputSettings.tracked_actions()
	names.append_array(["target_switch", "camera_zoom_in", "camera_zoom_out"])
	for a in names:
		if InputSettings.current_key(a) == keycode:
			return true
	return false

## First candidate key that no action uses right now (falls back to the first candidate).
static func free_key(candidates: Array[Key]) -> int:
	for c in candidates:
		if not key_in_use(c):
			return c
	return candidates[0]

static func pad_in_use(button: int) -> bool:
	for a in InputSettings.tracked_actions():
		if InputSettings.current_pad(a) == "b%d" % button:
			return true
	return InputSettings.current_pad("target_switch") == "b%d" % button or InputSettings.current_pad("camera_zoom_in") == "b%d" % button
