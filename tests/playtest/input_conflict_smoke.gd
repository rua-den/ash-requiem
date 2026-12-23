extends SceneTree
## Keyboard and gamepad rebinding rejects duplicates (no silent swap) and a saved config with
## duplicates falls back to defaults for the conflicting action.
##   godot --headless --path . --script res://tests/playtest/input_conflict_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _write_cfg(keys: Dictionary, pads: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for a in keys:
		cfg.set_value(InputSettings.SECTION, a, keys[a])
	for a in pads:
		cfg.set_value(InputSettings.PAD_SECTION, a, pads[a])
	cfg.save(InputSettings.config_path)

func _press_key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = true
	Input.parse_input_event(e)

func _run() -> void:
	InputSettings.config_path = "user://test_input_conflict.cfg"
	var cfg_abs := ProjectSettings.globalize_path(InputSettings.config_path)
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	InputSettings.apply_saved()
	InputSettings.reset_to_defaults()

	# Keyboard: Target Lock owns Q by default; binding Light Attack to Q is rejected.
	var owner_name := InputSettings.set_binding("attack", KEY_Q)
	_check(owner_name == "target_lock", "key conflict reports the owner (%s)" % owner_name)
	_check(InputSettings.get_binding_text("attack") == "J" and InputSettings.get_binding_text("target_lock") == "Q", "rejected key changes nothing")
	_check(InputSettings.set_binding("attack", KEY_Y) == "" and InputSettings.get_binding_text("attack") == "Y", "free key is accepted")

	# Controls menu shows the inline message.
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	menu._start_listening("heavy_attack")
	menu.apply_rebind(KEY_Y)
	_check(menu._status.text == "Y is already bound to Light Attack", "inline message: " + menu._status.text)
	_check(InputSettings.get_binding_text("heavy_attack") == "K", "heavy attack kept its key")
	menu._start_listening("heavy_attack", true)
	menu.apply_pad_rebind(JOY_BUTTON_B)
	_check(menu._status.text.ends_with("is already bound to Dodge / Dash") and InputSettings.current_pad("heavy_attack") == "b2", "pad conflict message: " + menu._status.text)
	# Switch Target (E): Esc cancels a pending rebind, a taken key is rejected, a free key sticks and the F1 list follows.
	_check(menu._rows.has("target_switch") and InputSettings.get_binding_text("target_switch") == "E", "switch target row exists, default E")
	menu._start_listening("target_switch")
	_press_key(KEY_ESCAPE)
	await process_frame
	_check(not menu.is_listening() and menu._status.text == "Rebind cancelled" and InputSettings.get_binding_text("target_switch") == "E", "Esc cancels the switch target rebind")
	menu._start_listening("target_switch")
	_press_key(KEY_Q)
	await process_frame
	_check(menu._status.text == "Q is already bound to Lock Target" and InputSettings.get_binding_text("target_switch") == "E", "switch target refuses Lock Target's key: " + menu._status.text)
	menu._start_listening("target_switch")
	_press_key(KEY_T)
	await process_frame
	var f1: String = (load("res://game/ui/playtest_hud.gd") as GDScript).call("controls_text")
	_check(InputSettings.get_binding_text("target_switch") == "T" and f1.contains("T switch target") and f1.contains("Q lock target"), "F1 list shows lock + switch target after rebind")
	InputSettings.reset_to_defaults()
	menu.queue_free()

	# Gamepad: Dodge is on B (button 1); Guard cannot take it, but can take a free button.
	_check(InputSettings.set_pad_binding("guard", JOY_BUTTON_B) == "dodge", "pad conflict reports the owner")
	_check(InputSettings.current_pad("guard") == "b9" and InputSettings.current_pad("dodge") == "b1", "rejected pad button changes nothing")
	_check(InputSettings.set_pad_binding("guard", JOY_BUTTON_DPAD_DOWN) == "" and InputSettings.current_pad("guard") == "b12", "free pad button is accepted")
	InputSettings.reset_to_defaults()
	_check(InputSettings.get_binding_text("attack") == "J" and InputSettings.current_pad("guard") == "b9", "reset restores defaults")

	# Load validation: a duplicated key and a duplicated pad button fall back to defaults.
	_write_cfg({"attack": KEY_Q, "jump": KEY_X}, {"guard": "b1"})
	InputSettings.apply_saved()
	_check(InputSettings.get_binding_text("attack") == "J", "duplicate key on load -> default")
	_check(InputSettings.get_binding_text("jump") == "X", "non-conflicting saved key still applied")
	_check(InputSettings.current_pad("guard") == "b9", "duplicate pad button on load -> default")
	_check(InputSettings.last_load_conflicts.has("attack") and InputSettings.last_load_conflicts.has("guard"), "conflicts recorded: %s" % str(InputSettings.last_load_conflicts))

	# Two saved actions on the same new key: the file cannot leave both on it.
	_write_cfg({"attack": KEY_Z, "heavy_attack": KEY_Z}, {})
	InputSettings.apply_saved()
	var seen := {}
	var unique := true
	for act in InputSettings.tracked_actions():
		var k := InputSettings.current_key(act)
		if seen.has(k):
			unique = false
		seen[k] = true
	_check(unique, "all key bindings unique after loading a duplicated file")

	# Hand-edited values: a bad binding falls back alone, the good ones survive.
	for bad_pad: Variant in ["b00", "b0x", "b", "b-1", "b999", [1]]:
		InputSettings.reset_to_defaults()
		_write_cfg({"jump": KEY_X}, {"guard": bad_pad, "heavy_attack": "b12"})
		InputSettings.apply_saved()
		_check(InputSettings.current_pad("guard") == "b9" and InputSettings.current_pad("heavy_attack") == "b12" and InputSettings.get_binding_text("jump") == "X", "bad pad value %s -> default alone" % str(bad_pad))
	InputSettings.reset_to_defaults()
	var attack_pad := InputSettings.current_pad("attack")
	_write_cfg({}, {"guard": attack_pad.replace("b", "b0")})
	InputSettings.apply_saved()
	_check(InputSettings.current_pad("guard") == "b9" and InputSettings.current_pad("attack") == attack_pad, "aliased pad id cannot share a button")
	var launcher_events := InputMap.action_get_events("launcher").size()
	_write_cfg({}, {"launcher": "b12"})
	InputSettings.apply_saved()
	_check(InputMap.action_get_events("launcher").size() == launcher_events, "a fixed trigger action takes no saved button")
	for bad_key: Variant in [[1], "abc", -5, 1.5, true]:
		InputSettings.reset_to_defaults()
		_check(InputSettings.set_binding("attack", KEY_Y) == "", "rebind before bad value")
		_write_cfg({"attack": bad_key, "jump": KEY_X}, {})
		InputSettings.apply_saved()
		_check(InputSettings.get_binding_text("attack") == "J" and InputSettings.get_binding_text("jump") == "X", "bad key value %s -> default alone" % str(bad_key))
	_write_cfg({"attack": str(KEY_Y)}, {})
	InputSettings.apply_saved()
	_check(InputSettings.get_binding_text("attack") == "Y", "a numeric string key still loads")

	InputSettings.reset_to_defaults()
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	InputSettings.config_path = "user://input_settings.cfg"
	print("INPUT_CONFLICT_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
