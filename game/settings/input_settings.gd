class_name InputSettings
extends RefCounted
## Keyboard and gamepad-button rebinding on top of the project InputMap. Only the keyboard
## (or the joypad button) event of an action is replaced. A key or pad input can belong to one
## action only. Campaign Interact moves to a free input when another tracked action claims its binding, and so does
## an unsaved zoom or late-action default when a saved binding already holds it.

static var config_path := "user://input_settings.cfg"
## Bumped whenever bindings change so UI can refresh live key names.
static var revision := 0

const SECTION := "keys"
const PAD_SECTION := "pad"
const QUICK_HELP_KEY := KEY_F1
const QUICK_HELP_KEY_OWNER := "quick_help"

## Actions shown in the controls screen (action, friendly name).
## Gamepad: jump = L3, launcher = RT, slam = LT, camera zoom = right stick up/down, weapon skills = right stick
## left/right (analog inputs, not rebindable here).
const ACTIONS: Array = [
	["move_up", "Move Up"],
	["move_down", "Move Down"],
	["move_left", "Move Left"],
	["move_right", "Move Right"],
	["attack", "Light Attack"],
	["heavy_attack", "Heavy Attack"],
	["jump", "Jump"],
	["launcher", "Launcher"],
	["slam", "Air Slam"],
	["dodge", "Dodge / Dash"],
	["guard", "Guard"],
	["weapon_switch", "Switch Weapon"],
	["character_ability", "Character Ability"],
	["ultimate", "Ultimate"],
	["skill_1", "Weapon Skill 1"],
	["skill_2", "Weapon Skill 2"],
	["absorb_souls", "Absorb Souls"],
	["target_lock", "Lock Target"],
	["target_switch", "Switch Target"],
	["camera_zoom_in", "Camera Zoom In"],
	["camera_zoom_out", "Camera Zoom Out"],
	["ui_campaign_interact", "Campaign Interact"],
]

const ZOOM_IN_ACTION := "camera_zoom_in"
const ZOOM_OUT_ACTION := "camera_zoom_out"
const CAMPAIGN_INTERACT_ACTION := "ui_campaign_interact"
const INTERACT_KEYS: Array[int] = [KEY_G, KEY_E, KEY_F, KEY_Y, KEY_U, KEY_O, KEY_P, KEY_BRACKETRIGHT]
const INTERACT_BUTTONS: Array[int] = [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_MISC1]
## Actions added after players had already saved bindings. Their default never takes an input the saved file gave
## to another action: they move to a spare one instead, and Controls says so.
const LATE_ACTIONS: Array[String] = ["skill_1", "skill_2", "ultimate"]
const SPARE_KEYS: Array[int] = [KEY_Z, KEY_X, KEY_T, KEY_N, KEY_M, KEY_B, KEY_Y, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_APOSTROPHE, KEY_COMMA, KEY_PERIOD, KEY_SLASH]
const SPARE_BUTTONS: Array[int] = [JOY_BUTTON_BACK, JOY_BUTTON_MISC1, JOY_BUTTON_PADDLE1, JOY_BUTTON_PADDLE2, JOY_BUTTON_PADDLE3, JOY_BUTTON_PADDLE4, JOY_BUTTON_TOUCHPAD]
## Actions registered at runtime (kept out of project.godot): action -> [key, pad button or pad axis id].
const RUNTIME_ACTIONS := {
	"camera_zoom_in": [KEY_MINUS, "a3-"],
	"camera_zoom_out": [KEY_EQUAL, "a3+"],
	CAMPAIGN_INTERACT_ACTION: [KEY_G, JOY_BUTTON_DPAD_DOWN],
}

static var _defaults: Dictionary = {}
static var _pad_defaults: Dictionary = {}
## Actions whose saved binding was dropped on the last apply_saved() as invalid, reserved or duplicate.
static var last_load_conflicts: Array[String] = []
## Late actions the last apply_saved() put on a spare input: action -> {"key"/"gamepad": {value, wanted, owner}}.
## Never saved, so the default comes back once the player frees it.
static var _moved: Dictionary = {}

static func tracked_actions() -> Array[String]:
	var out: Array[String] = []
	for a in ACTIONS:
		out.append(a[0])
	return out

static func friendly_name(action: String) -> String:
	if action == QUICK_HELP_KEY_OWNER:
		return "Quick Help"
	for a in ACTIONS:
		if a[0] == action:
			return a[1]
	return action

## Adds the runtime-only actions (with their default key and pad button) when missing. Idempotent.
static func register_runtime_actions() -> void:
	for action in RUNTIME_ACTIONS:
		if InputMap.has_action(action):
			continue
		var pad: Variant = RUNTIME_ACTIONS[action][1]
		InputMap.add_action(action, 0.5 if pad is String else 0.2) # a stick needs a real push
		var k := InputEventKey.new()
		k.physical_keycode = int(RUNTIME_ACTIONS[action][0]) as Key
		InputMap.action_add_event(action, k)
		if pad is String:
			var m := InputEventJoypadMotion.new()
			m.axis = int((pad as String).substr(1)) as JoyAxis
			m.axis_value = 1.0 if (pad as String).ends_with("+") else -1.0
			InputMap.action_add_event(action, m)
		else:
			var b := InputEventJoypadButton.new()
			b.button_index = int(pad) as JoyButton
			InputMap.action_add_event(action, b)

static func _ensure_defaults() -> void:
	register_runtime_actions()
	if not _defaults.is_empty():
		return
	for action in tracked_actions():
		_defaults[action] = current_key(action)
		_pad_defaults[action] = current_pad(action)

static func current_key(action: String) -> int:
	if not InputMap.has_action(action):
		return 0
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			return k.physical_keycode if k.physical_keycode != 0 else k.keycode
	return 0

static func default_key(action: String) -> int:
	_ensure_defaults()
	return int(_defaults.get(action, 0))

static func get_binding_text(action: String) -> String:
	return key_text(current_key(action))

static func key_text(kc: int) -> String:
	if kc == 0:
		return "(unbound)"
	if kc == KEY_SEMICOLON:
		return ";" # the word does not fit a key cap
	var label := OS.get_keycode_string(kc)
	return label if label != "" else "Key %d" % kc

static func _set_event(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	if action == CAMPAIGN_INTERACT_ACTION and current_key(action) != keycode:
		Input.action_release(action)
	for ev in InputMap.action_get_events(action).duplicate():
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	if keycode == 0:
		return
	var nk := InputEventKey.new()
	nk.physical_keycode = keycode as Key
	InputMap.action_add_event(action, nk)

## Gamepad input id of a joypad event: "b<button>" for buttons, "a<axis><+|->" for axes/triggers,
## "" otherwise. Used for display, persistence and duplicate detection.
static func pad_id(ev: InputEvent) -> String:
	if ev is InputEventJoypadButton:
		return "b%d" % (ev as InputEventJoypadButton).button_index
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		return "a%d%s" % [m.axis, "+" if m.axis_value > 0.0 else "-"]
	return ""

static func current_pad(action: String) -> String:
	if not InputMap.has_action(action):
		return ""
	for ev in InputMap.action_get_events(action):
		var id := pad_id(ev)
		if id != "":
			return id
	return ""

static func default_pad(action: String) -> String:
	_ensure_defaults()
	return String(_pad_defaults.get(action, ""))

## Only button bindings can be remapped; stick and trigger axes are fixed.
static func is_pad_rebindable(action: String) -> bool:
	return default_pad(action).begins_with("b")

static func pad_text(id: String) -> String:
	if id == "":
		return "(none)"
	if id.begins_with("b"):
		var names := ["A", "B", "X", "Y", "Back", "Guide", "Start", "L3", "R3", "LB", "RB", "Up", "Down", "Left", "Right"]
		var idx := int(id.substr(1))
		return "Pad " + (String(names[idx]) if idx < names.size() else "Btn %d" % idx)
	var axes := {"a4+": "LT", "a5+": "RT", "a0-": "Stick Left", "a0+": "Stick Right", "a1-": "Stick Up", "a1+": "Stick Down", "a2-": "R-Stick Left", "a2+": "R-Stick Right", "a3-": "R-Stick Up", "a3+": "R-Stick Down"}
	return "Pad " + String(axes.get(id, id))

static func get_pad_text(action: String) -> String:
	return pad_text(current_pad(action))

static func _set_pad_event(action: String, id: String) -> void:
	if not InputMap.has_action(action) or (not id.is_empty() and not id.begins_with("b") and action != CAMPAIGN_INTERACT_ACTION):
		return
	if action == CAMPAIGN_INTERACT_ACTION and current_pad(action) != id:
		Input.action_release(action)
	for ev in InputMap.action_get_events(action).duplicate():
		if ev is InputEventJoypadButton:
			InputMap.action_erase_event(action, ev)
	if id.is_empty():
		return
	var nb := InputEventJoypadButton.new()
	nb.button_index = int(id.substr(1)) as JoyButton
	InputMap.action_add_event(action, nb)

## Owner of a reserved or occupied key, or "" when it is free.
static func key_conflict(action: String, keycode: int) -> String:
	if keycode == QUICK_HELP_KEY:
		return QUICK_HELP_KEY_OWNER
	var actions: Array[String] = tracked_actions()
	var can_move_interact: bool = action != CAMPAIGN_INTERACT_ACTION and actions.has(action)
	for other: String in actions:
		if other == CAMPAIGN_INTERACT_ACTION and can_move_interact:
			continue
		if other != action and current_key(other) == keycode:
			return other
	if action == CAMPAIGN_INTERACT_ACTION and keycode != 0:
		var key := InputEventKey.new()
		key.physical_keycode = keycode as Key
		key.keycode = keycode as Key
		return _interact_menu_conflict(key)
	return ""

static func pad_conflict(action: String, id: String) -> String:
	if id == "b%d" % JOY_BUTTON_START:
		return "Pause" # the pause menu takes Start before any action sees it
	var actions: Array[String] = tracked_actions()
	var can_move_interact: bool = action != CAMPAIGN_INTERACT_ACTION and actions.has(action)
	for other: String in actions:
		if other == CAMPAIGN_INTERACT_ACTION and can_move_interact:
			continue
		if other != action and current_pad(other) == id:
			return other
	if action == CAMPAIGN_INTERACT_ACTION and id.begins_with("b"):
		var button := InputEventJoypadButton.new()
		button.button_index = int(id.substr(1)) as JoyButton
		return _interact_menu_conflict(button)
	return ""

static func _interact_menu_conflict(event: InputEvent) -> String:
	if InputMap.event_is_action(event, &"ui_accept"):
		return "Menu Confirm"
	if InputMap.event_is_action(event, &"ui_cancel"):
		return "Menu Cancel"
	return ""

## Saved key code, or -1 when the hand-editable value is not a whole non-negative number.
static func _parse_key(value: Variant) -> int:
	match typeof(value):
		TYPE_INT:
			return maxi(int(value), -1)
		TYPE_FLOAT:
			return int(value) if value >= 0.0 and value == floorf(value) else -1
		TYPE_STRING:
			return maxi((value as String).to_int(), -1) if (value as String).is_valid_int() else -1
	return -1

## Only the canonical spelling of a real button ("b0", never "b00"), so duplicates compare equal.
static func _is_pad_button_id(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var id := value as String
	var button := id.substr(1).to_int()
	return button >= 0 and button < JOY_BUTTON_MAX and id == "b%d" % button

## Drops saved overrides that duplicate another action's effective binding (the action falls back
## to its default, a warning is logged). Returns the effective map; `dropped` collects action names.
## When migrating a reserved key, remember any override displaced by a restored default too.
static func _resolve_saved(saved: Dictionary, defaults: Dictionary, dropped: Array[String], kind: String, migrated_keys: Dictionary = {}) -> Dictionary:
	var effective := defaults.duplicate()
	for action in saved:
		effective[action] = saved[action]
	for _pass in saved.size() + 1:
		var changed := false
		for action in saved:
			if effective[action] == defaults[action]:
				continue
			for other in effective:
				if other != action and effective[other] == effective[action]:
					push_warning("InputSettings: saved %s binding for '%s' duplicates '%s'; using the default" % [kind, action, other])
					print("InputSettings: duplicate %s binding for '%s' (also '%s'), reset to default" % [kind, action, other])
					effective[action] = defaults[action]
					if migrated_keys.has(other):
						migrated_keys[action] = true
					if not dropped.has(action):
						dropped.append(action)
					changed = true
					break
		if not changed:
			break
	return effective

static func _holder(effective: Dictionary, value: Variant) -> String:
	for action: String in effective:
		if effective[action] == value:
			return action
	return ""

## Gives each late action its saved or default input when no other binding holds it, else a spare one (or `none`).
## `effective` holds the resolved inputs of the other actions and gains the late ones.
static func _place_late(actions: Array[String], saved: Dictionary, defaults: Dictionary, effective: Dictionary,
		spares: Array, none: Variant, kind: String, dropped: Array[String], migrated_keys: Dictionary = {}) -> void:
	var displaced: Dictionary = {} # action -> [wanted, owner]
	for action in actions:
		var wanted: Variant = saved.get(action, defaults[action])
		var owner := _holder(effective, wanted) if wanted != none else ""
		if not owner.is_empty() and wanted != defaults[action]:
			push_warning("InputSettings: saved %s binding for '%s' duplicates '%s'; using the default" % [kind, action, owner])
			if migrated_keys.has(owner):
				migrated_keys[action] = true
			if not dropped.has(action):
				dropped.append(action)
			wanted = defaults[action]
			owner = _holder(effective, wanted)
		if owner.is_empty():
			effective[action] = wanted
		else:
			displaced[action] = [wanted, owner]
	# Only now pick spares, so none of them takes an input another late action keeps.
	for action: String in displaced:
		var value: Variant = none
		for spare: Variant in spares:
			if _holder(effective, spare).is_empty():
				value = spare
				break
		effective[action] = value
		var moves: Dictionary = _moved.get_or_add(action, {})
		moves[kind] = {"value": value, "wanted": displaced[action][0], "owner": displaced[action][1]}

static func _is_moved(action: String, kind: String, value: Variant) -> bool:
	var moves: Dictionary = _moved.get(action, {})
	return moves.has(kind) and moves[kind]["value"] == value

static func _forget_move(action: String, kind: String) -> void:
	var moves: Dictionary = _moved.get(action, {})
	moves.erase(kind)
	if moves.is_empty():
		_moved.erase(action)

## One line per late action still off its default because a player binding holds it, for the Controls screen.
static func moved_notes() -> Array[String]:
	var out: Array[String] = []
	for action: String in _moved:
		for kind: String in _moved[action]:
			var move: Dictionary = _moved[action][kind]
			var pad := kind == "gamepad"
			var owner: String = move["owner"]
			var held: Variant = current_pad(owner) if pad else current_key(owner)
			var now: Variant = current_pad(action) if pad else current_key(action)
			if held != move["wanted"] or now != move["value"]:
				continue
			var taken := pad_text(move["wanted"]) if pad else key_text(move["wanted"])
			var here := get_pad_text(action) if pad else get_binding_text(action)
			var where := "has no %s" % ("button" if pad else "key") if here.begins_with("(") else "is on %s" % here
			out.append("%s %s: %s stays on your %s binding." % [friendly_name(action), where, taken, friendly_name(owner)])
	return out

## Load saved overrides (safe to call repeatedly). Invalid, reserved and duplicate bindings fall back to defaults.
## Only the reserved F1 overrides and overrides displaced by their fallback are removed on load.
static func apply_saved() -> void:
	_ensure_defaults()
	last_load_conflicts = []
	var cfg := ConfigFile.new()
	var saved_keys := {}
	var saved_pads := {}
	var migrated_keys := {}
	if cfg.load(config_path) == OK:
		for action in tracked_actions():
			if cfg.has_section_key(SECTION, action):
				var key := _parse_key(cfg.get_value(SECTION, action))
				if key < 0:
					key = int(_defaults[action])
					last_load_conflicts.append(action)
					push_warning("InputSettings: saved key for '%s' is not a key code; using the default" % action)
				elif key == QUICK_HELP_KEY:
					key = int(_defaults[action])
					last_load_conflicts.append(action)
					migrated_keys[action] = true
					push_warning("InputSettings: F1 is reserved for Quick Help; restored default binding for '%s'" % action)
				saved_keys[action] = key
			if cfg.has_section_key(PAD_SECTION, action) and is_pad_rebindable(action):
				var pad: Variant = cfg.get_value(PAD_SECTION, action)
				if _is_pad_button_id(pad):
					saved_pads[action] = String(pad)
				else:
					saved_pads[action] = String(_pad_defaults[action])
					last_load_conflicts.append(action)
					push_warning("InputSettings: saved gamepad binding for '%s' is not a button; using the default" % action)
	var interact_key_saved := saved_keys.has(CAMPAIGN_INTERACT_ACTION)
	var interact_pad_saved := saved_pads.has(CAMPAIGN_INTERACT_ACTION)
	var interact_key: int = saved_keys.get(CAMPAIGN_INTERACT_ACTION, default_key(CAMPAIGN_INTERACT_ACTION))
	var interact_pad: String = saved_pads.get(CAMPAIGN_INTERACT_ACTION, default_pad(CAMPAIGN_INTERACT_ACTION))
	saved_keys.erase(CAMPAIGN_INTERACT_ACTION)
	saved_pads.erase(CAMPAIGN_INTERACT_ACTION)
	var late_keys: Array[String] = []
	var late_pads: Array[String] = []
	var spare_pads: Array[String] = []
	for action in LATE_ACTIONS:
		if saved_keys.has(action):
			late_keys.append(action)
		if is_pad_rebindable(action):
			late_pads.append(action)
	# Keep explicit zoom keys in normal duplicate validation. Only defer their unsaved defaults,
	# after all the player's late-action choices. The fixed zoom axes never take part in this pass.
	for action: String in LATE_ACTIONS + [ZOOM_IN_ACTION, ZOOM_OUT_ACTION]:
		if not saved_keys.has(action):
			late_keys.append(action)
	for button in SPARE_BUTTONS:
		spare_pads.append("b%d" % button)
	var keys := _resolve_saved(_without_late(saved_keys, late_keys), _without_late(_defaults, late_keys), last_load_conflicts, "key", migrated_keys)
	var pads := _resolve_saved(_without_late(saved_pads), _without_late(_pad_defaults), last_load_conflicts, "gamepad")
	# A saved Campaign Interact binding is the player's own too: late defaults step around it.
	if interact_key_saved:
		keys[CAMPAIGN_INTERACT_ACTION] = interact_key
	if interact_pad_saved:
		pads[CAMPAIGN_INTERACT_ACTION] = interact_pad
	_moved = {}
	_place_late(late_keys, saved_keys, _defaults, keys, SPARE_KEYS, 0, "key", last_load_conflicts, migrated_keys)
	_place_late(late_pads, saved_pads, _pad_defaults, pads, spare_pads, "", "gamepad", last_load_conflicts)
	for action in tracked_actions():
		if action == CAMPAIGN_INTERACT_ACTION:
			continue
		if (saved_keys.has(action) or late_keys.has(action)) and current_key(action) != int(keys[action]):
			_set_event(action, int(keys[action]))
		if (saved_pads.has(action) or late_pads.has(action)) and current_pad(action) != String(pads[action]):
			_set_pad_event(action, String(pads[action]))
	_apply_interact(interact_key, interact_pad)
	if not migrated_keys.is_empty():
		for action in migrated_keys:
			cfg.erase_section_key(SECTION, action)
		UserConfig.save(cfg, config_path)
	GameSettings.apply()
	revision += 1

## World interaction and late actions are placed after all other combat/menu bindings are restored.
static func _without_late(bindings: Dictionary, actions: Array[String] = LATE_ACTIONS) -> Dictionary:
	var existing: Dictionary = bindings.duplicate()
	existing.erase(CAMPAIGN_INTERACT_ACTION)
	for action in actions:
		existing.erase(action)
	return existing

static func _apply_interact(key: int, pad: String) -> void:
	if key != 0 and not key_conflict(CAMPAIGN_INTERACT_ACTION, key).is_empty():
		key = 0
		for candidate: int in INTERACT_KEYS:
			if key_conflict(CAMPAIGN_INTERACT_ACTION, candidate).is_empty():
				key = candidate
				break
		if key == 0:
			for candidate: int in range(KEY_A, KEY_Z + 1):
				if key_conflict(CAMPAIGN_INTERACT_ACTION, candidate).is_empty():
					key = candidate
					break
	if not pad.is_empty() and not pad_conflict(CAMPAIGN_INTERACT_ACTION, pad).is_empty():
		pad = ""
		for button: int in INTERACT_BUTTONS:
			var candidate: String = "b%d" % button
			if pad_conflict(CAMPAIGN_INTERACT_ACTION, candidate).is_empty():
				pad = candidate
				break
		if pad.is_empty():
			for button: int in JOY_BUTTON_MAX:
				var candidate: String = "b%d" % button
				if pad_conflict(CAMPAIGN_INTERACT_ACTION, candidate).is_empty():
					pad = candidate
					break
	if current_key(CAMPAIGN_INTERACT_ACTION) != key:
		_set_event(CAMPAIGN_INTERACT_ACTION, key)
	if current_pad(CAMPAIGN_INTERACT_ACTION) != pad:
		_set_pad_event(CAMPAIGN_INTERACT_ACTION, pad)

static func save() -> void:
	_ensure_defaults()
	var cfg := ConfigFile.new()
	cfg.load(config_path)  # keep the game section
	for section in [SECTION, PAD_SECTION]:
		if cfg.has_section(section):
			cfg.erase_section(section)
	for action in tracked_actions():
		var kc := current_key(action)
		if kc != default_key(action) and not _is_moved(action, "key", kc):
			cfg.set_value(SECTION, action, kc)
		var pad := current_pad(action)
		if pad != default_pad(action) and not _is_moved(action, "gamepad", pad):
			cfg.set_value(PAD_SECTION, action, pad)
	UserConfig.save(cfg, config_path)

## Rebind an action's key. Return the owner of a reserved or occupied key, or "" on success.
static func set_binding(action: String, keycode: int) -> String:
	_ensure_defaults()
	if current_key(action) == keycode and keycode != QUICK_HELP_KEY:
		return ""
	var owner := key_conflict(action, keycode)
	if owner != "":
		return owner
	_set_event(action, keycode)
	_forget_move(action, "key")
	if (action != CAMPAIGN_INTERACT_ACTION and keycode != 0
		and keycode == current_key(CAMPAIGN_INTERACT_ACTION) and keycode == current_key(action)):
		_apply_interact(keycode, current_pad(CAMPAIGN_INTERACT_ACTION))
	save()
	revision += 1
	return ""

## Rebind an action's gamepad button; same rejection rule as set_binding().
static func set_pad_binding(action: String, button: int) -> String:
	_ensure_defaults()
	var id := "b%d" % button
	if current_pad(action) == id:
		return ""
	var owner := pad_conflict(action, id)
	if owner != "":
		return owner
	_set_pad_event(action, id)
	_forget_move(action, "gamepad")
	if (action != CAMPAIGN_INTERACT_ACTION and id == current_pad(CAMPAIGN_INTERACT_ACTION)
		and id == current_pad(action)):
		_apply_interact(current_key(CAMPAIGN_INTERACT_ACTION), id)
	save()
	revision += 1
	return ""

static func reset_to_defaults() -> void:
	_ensure_defaults()
	_moved = {}
	for action in tracked_actions():
		_set_event(action, int(_defaults[action]))
		if String(_pad_defaults[action]).begins_with("b"):
			_set_pad_event(action, String(_pad_defaults[action]))
	save()
	revision += 1

## -1 for up, 1 for down, 0 otherwise (bound move actions plus ui_up/ui_down).
static func nav_direction(event: InputEvent) -> int:
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		return -1
	if event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		return 1
	return 0

static func is_accept(event: InputEvent) -> bool:
	return event.is_action_pressed("attack") or event.is_action_pressed("ui_accept")
