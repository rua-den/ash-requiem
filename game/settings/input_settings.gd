class_name InputSettings
extends RefCounted
## Keyboard rebinding on top of the project InputMap. Only the keyboard event of
## each action is replaced; gamepad events are kept.

static var config_path := "user://input_settings.cfg"
## Bumped whenever bindings change so UI can refresh live key names.
static var revision := 0

const SECTION := "keys"

## Actions shown in the controls screen (action, friendly name).
## target_switch is not in this build. Gamepad: jump = L3, launcher = RT, slam = LT (analog triggers, not rebindable here).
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
	["absorb_souls", "Absorb Souls"],
	["target_lock", "Target Lock"],
	["restart", "Restart"],
]

static var _defaults: Dictionary = {}

static func tracked_actions() -> Array[String]:
	var out: Array[String] = []
	for a in ACTIONS:
		out.append(a[0])
	return out

static func friendly_name(action: String) -> String:
	for a in ACTIONS:
		if a[0] == action:
			return a[1]
	return action

static func _ensure_defaults() -> void:
	if not _defaults.is_empty():
		return
	for action in tracked_actions():
		_defaults[action] = current_key(action)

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
	var kc := current_key(action)
	if kc == 0:
		return "(unbound)"
	var label := OS.get_keycode_string(kc)
	return label if label != "" else "Key %d" % kc

static func _set_event(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action).duplicate():
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	if keycode == 0:
		return
	var nk := InputEventKey.new()
	nk.physical_keycode = keycode as Key
	InputMap.action_add_event(action, nk)

## Load saved overrides and apply them (safe to call repeatedly).
static func apply_saved() -> void:
	_ensure_defaults()
	var cfg := ConfigFile.new()
	if cfg.load(config_path) == OK:
		for action in tracked_actions():
			if cfg.has_section_key(SECTION, action):
				_set_event(action, int(cfg.get_value(SECTION, action)))
	GameSettings.apply()
	revision += 1

static func save() -> void:
	_ensure_defaults()
	var cfg := ConfigFile.new()
	cfg.load(config_path)  # keep the game section
	if cfg.has_section(SECTION):
		cfg.erase_section(SECTION)
	for action in tracked_actions():
		var kc := current_key(action)
		if kc != default_key(action):
			cfg.set_value(SECTION, action, kc)
	cfg.save(config_path)

## Rebind an action. If another tracked action already uses the key, the two
## swap. Returns the swapped action name, or "" if there was no conflict.
static func set_binding(action: String, keycode: int) -> String:
	_ensure_defaults()
	var old := current_key(action)
	if old == keycode:
		return ""
	var swapped := ""
	for other in tracked_actions():
		if other != action and current_key(other) == keycode:
			swapped = other
			break
	_set_event(action, keycode)
	if swapped != "":
		_set_event(swapped, old)
	save()
	revision += 1
	return swapped

static func reset_to_defaults() -> void:
	_ensure_defaults()
	for action in tracked_actions():
		_set_event(action, int(_defaults[action]))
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
