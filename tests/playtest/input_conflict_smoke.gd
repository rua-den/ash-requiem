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

func _unique_keys() -> bool:
	var seen := {}
	for action in InputSettings.tracked_actions():
		var key := InputSettings.current_key(action)
		if key != 0 and seen.has(key):
			return false
		seen[key] = true
	return true

func _saved_keys() -> PackedStringArray:
	var cfg := ConfigFile.new()
	cfg.load(InputSettings.config_path)
	return cfg.get_section_keys(InputSettings.SECTION) if cfg.has_section(InputSettings.SECTION) else PackedStringArray()

## A binding saved before the Ultimate and the weapon skills existed keeps its input; the newer action moves.
func _check_late_actions() -> void:
	InputSettings.reset_to_defaults()
	_write_cfg({"attack": KEY_P, "guard": KEY_SEMICOLON, "jump": KEY_V}, {"guard": "b13"})
	for pass_name: String in ["first load", "second load"]:
		InputSettings.apply_saved()
		_check(InputSettings.current_key("attack") == KEY_P and InputSettings.current_key("guard") == KEY_SEMICOLON
			and InputSettings.current_key("jump") == KEY_V and InputSettings.current_pad("guard") == "b13",
			pass_name + ": the player's P, ;, V and D-pad left survive")
		_check(InputSettings.get_binding_text("skill_1") == "Z" and InputSettings.get_binding_text("skill_2") == "X"
			and InputSettings.get_binding_text("ultimate") == "T" and InputSettings.current_pad("ultimate") == "b4" and _unique_keys(),
			pass_name + ": newer actions take spare inputs (%s %s %s %s)" % [InputSettings.get_binding_text("skill_1"),
			InputSettings.get_binding_text("skill_2"), InputSettings.get_binding_text("ultimate"), InputSettings.current_pad("ultimate")])
		_check(InputSettings.last_load_conflicts.is_empty(), pass_name + ": nothing of the player's was dropped")

	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	var note: Label = menu._moved_note
	_check(note.visible and note.text.contains("Weapon Skill 2 is on X: P stays on your Light Attack binding.")
		and note.text.contains("Weapon Skill 1 is on Z: ; stays on your Guard binding.")
		and note.text.contains("Ultimate is on Pad Back: Pad Left stays on your Guard binding."), "Controls says what moved: " + note.text)
	InputSettings.set_binding("dodge", KEY_N) # any save
	var saved := _saved_keys()
	_check(not saved.has("skill_1") and not saved.has("skill_2") and not saved.has("ultimate"), "a spare input is not saved as the player's choice")
	menu._start_listening("ultimate")
	menu.apply_rebind(KEY_B)
	_check(not note.text.contains("Ultimate is on T") and _saved_keys().has("ultimate"), "a rebound newer action is the player's own")
	InputSettings.set_binding("attack", KEY_J)
	InputSettings.apply_saved()
	menu.refresh()
	_check(InputSettings.current_key("skill_2") == KEY_P and InputSettings.current_key("ultimate") == KEY_B
		and not note.text.contains("Weapon Skill 2"), "freeing P gives Weapon Skill 2 its default back")
	InputSettings.reset_to_defaults()
	menu.refresh()
	_check(not note.visible and InputSettings.current_key("skill_1") == KEY_SEMICOLON and InputSettings.current_pad("ultimate") == "b13", "reset restores the newer defaults")
	menu.queue_free()

	# Campaign Interact saved on P is the player's own too.
	_write_cfg({"ui_campaign_interact": KEY_P}, {})
	InputSettings.apply_saved()
	_check(InputSettings.current_key("ui_campaign_interact") == KEY_P and InputSettings.current_key("skill_2") != KEY_P and _unique_keys(), "saved Interact keeps P")

	# A file written while Restart existed loads cleanly, and R is an ordinary key.
	InputSettings.reset_to_defaults()
	_write_cfg({"restart": KEY_J, "attack": KEY_R}, {"restart": "b12"})
	InputSettings.apply_saved()
	_check(not InputMap.has_action("restart") and InputSettings.current_key("attack") == KEY_R
		and InputSettings.last_load_conflicts.is_empty(), "an old restart binding is ignored")
	_check(InputSettings.set_pad_binding("guard", JOY_BUTTON_START) == "Pause", "Start stays the pause button")

## The runtime zoom defaults are newer than some players' keyboard configs. No pad axis may move with a key.
func _check_zoom_migration() -> void:
	InputSettings.reset_to_defaults()
	_write_cfg({"attack": KEY_MINUS, "guard": KEY_EQUAL}, {"camera_zoom_in": "b4", "camera_zoom_out": "b12"})
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	for pass_name: String in ["first load", "after save/reload"]:
		InputSettings.apply_saved()
		menu.open()
		_check(InputSettings.current_key("attack") == KEY_MINUS and InputSettings.current_key("guard") == KEY_EQUAL
			and InputSettings.last_load_conflicts.is_empty(), pass_name + ": legacy attack/guard keep - and =")
		_check(InputSettings.current_key("camera_zoom_in") == KEY_Z and InputSettings.current_key("camera_zoom_out") == KEY_X
			and _unique_keys(), pass_name + ": both zooms get distinct spare keys")
		_check(menu._moved_note.visible and menu._moved_note.text.contains("Camera Zoom In is on Z: Minus stays on your Light Attack binding.")
			and menu._moved_note.text.contains("Camera Zoom Out is on X: Equal stays on your Guard binding."),
			pass_name + ": Controls explains both moved zoom keys")
		_check(InputSettings.current_pad("camera_zoom_in") == "a3-" and InputSettings.current_pad("camera_zoom_out") == "a3+"
			and not InputSettings.is_pad_rebindable("camera_zoom_in") and not InputSettings.is_pad_rebindable("camera_zoom_out"),
			pass_name + ": right-stick zoom axes stay fixed")
		InputSettings.save()
		var saved := _saved_keys()
		_check(saved.has("attack") and saved.has("guard") and not saved.has("camera_zoom_in") and not saved.has("camera_zoom_out"),
			pass_name + ": only the player's keyboard choices survive on disk")

	# Either action may be the older explicit choice. Swapping the two is also a valid pair.
	for fixture: Dictionary in [
		{"saved": {"camera_zoom_in": KEY_SEMICOLON}, "zoom": KEY_SEMICOLON, "skill": KEY_Z, "moved": "Weapon Skill 1 is on Z"},
		{"saved": {"skill_1": KEY_MINUS}, "zoom": KEY_Z, "skill": KEY_MINUS, "moved": "Camera Zoom In is on Z"},
		{"saved": {"camera_zoom_in": KEY_SEMICOLON, "skill_1": KEY_MINUS}, "zoom": KEY_SEMICOLON, "skill": KEY_MINUS, "moved": ""},
	]:
		InputSettings.reset_to_defaults()
		_write_cfg(fixture.saved, {})
		InputSettings.apply_saved()
		menu.refresh()
		_check(InputSettings.current_key("camera_zoom_in") == fixture.zoom and InputSettings.current_key("skill_1") == fixture.skill
			and _unique_keys() and InputSettings.last_load_conflicts.is_empty(), "saved zoom/skill intent wins: " + str(fixture.saved))
		_check((not menu._moved_note.visible if fixture.moved == "" else menu._moved_note.visible and menu._moved_note.text.contains(fixture.moved)),
			"Controls identifies only the displaced default: " + str(fixture.saved))

	# The same rule holds when a later-listed saved action wants an earlier skill's unsaved default.
	InputSettings.reset_to_defaults()
	_write_cfg({"ultimate": KEY_SEMICOLON, "skill_2": KEY_V}, {})
	InputSettings.apply_saved()
	_check(InputSettings.current_key("ultimate") == KEY_SEMICOLON and InputSettings.current_key("skill_2") == KEY_V
		and InputSettings.current_key("skill_1") == KEY_Z and InputSettings.last_load_conflicts.is_empty() and _unique_keys(),
		"two distinct explicit late bindings beat an earlier unsaved skill default")

	# This hand-edited pair really is invalid: keep the old duplicate-override resolution.
	InputSettings.reset_to_defaults()
	_write_cfg({"attack": KEY_Z, "camera_zoom_in": KEY_Z}, {})
	InputSettings.apply_saved()
	_check(InputSettings.current_key("camera_zoom_in") == KEY_Z and InputSettings.current_key("attack") == KEY_J
		and InputSettings.last_load_conflicts == ["attack"] and _unique_keys(), "explicit duplicate of saved zoom keeps the established fallback")

	# None of these thirteen spare keys can be reclaimed from an explicit binding.
	InputSettings.reset_to_defaults()
	_write_cfg({"attack": KEY_MINUS, "move_up": KEY_Z, "move_down": KEY_X, "move_left": KEY_T, "move_right": KEY_N,
		"heavy_attack": KEY_M, "jump": KEY_B, "launcher": KEY_Y, "slam": KEY_BRACKETLEFT, "dodge": KEY_BRACKETRIGHT,
		"guard": KEY_APOSTROPHE, "weapon_switch": KEY_COMMA, "character_ability": KEY_PERIOD, "absorb_souls": KEY_SLASH}, {})
	InputSettings.apply_saved()
	menu.refresh()
	_check(InputSettings.current_key("attack") == KEY_MINUS and InputSettings.current_key("camera_zoom_in") == 0
		and _unique_keys() and InputSettings.last_load_conflicts.is_empty(), "exhausted spares leave zoom unbound without stealing a key")
	_check(menu._moved_note.visible and menu._moved_note.text.contains("Camera Zoom In has no key: Minus stays on your Light Attack binding."),
		"Controls describes the unbound zoom, not a spare")
	InputSettings.save()
	_check(not _saved_keys().has("camera_zoom_in"), "an automatic unbind is not saved as a player override")
	menu.queue_free()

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

	await _check_late_actions()
	await _check_zoom_migration()

	InputSettings.reset_to_defaults()
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(cfg_abs)
	InputSettings.config_path = "user://input_settings.cfg"
	print("INPUT_CONFLICT_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
