extends SceneTree

const KeyboardProbe = preload("res://tests/integration/keyboard_probe.gd")

const ACTIONS := {
	"move_up": {"key": KEY_W, "deadzone": 0.20},
	"move_down": {"key": KEY_S, "deadzone": 0.20},
	"move_left": {"key": KEY_A, "deadzone": 0.20},
	"move_right": {"key": KEY_D, "deadzone": 0.20},
	"attack": {"key": KEY_J, "deadzone": 0.50},
	"heavy_attack": {"key": KEY_K, "deadzone": 0.50},
	"dodge": {"key": KEY_F, "deadzone": 0.50},
	"guard": {"key": KEY_L, "deadzone": 0.50},
	"jump": {"key": KEY_SPACE, "deadzone": 0.50},
	"launcher": {"key": KEY_O, "deadzone": 0.50},
	"slam": {"key": KEY_I, "deadzone": 0.50},
	"absorb_souls": {"key": KEY_C, "deadzone": 0.50},
	"target_lock": {"key": KEY_Q, "deadzone": 0.50},
	"target_switch": {"key": KEY_E, "deadzone": 0.50},
	"restart": {"key": KEY_R, "deadzone": 0.50},
	"weapon_switch": {"key": KEY_TAB, "deadzone": 0.50},
	"character_ability": {"key": KEY_U, "deadzone": 0.50},
}

const COLLISION_LAYERS := {
	1: "world", 2: "player_body", 3: "enemy_body", 4: "player_hurtbox",
	5: "enemy_hurtbox", 6: "player_hitbox", 7: "enemy_hitbox",
}

const DEFAULT_SEED := 20261202
const ALTERNATE_SEED := 20261203
const SEED_MIN := 1
const SEED_MAX := 2147483647

var _failed_cases := 0


func _init() -> void:
	InputMap.load_from_project_settings()
	_run_case("P0-F03-T01", _test_input_map())
	_run_case("P0-F03-T02", _test_binding_behavior())
	_run_case("P0-F03-T03", _test_deadzone_policy())
	_run_case("P0-F03-T04", _test_collision_layers())
	_run_case("P0-F03-T05", _test_debug_gate())
	_run_case("P0-F03-T06", _test_reference_config())
	_run_case("P0-F03-T07", _test_seed_policy())
	if _failed_cases == 0:
		print("AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7")
		quit(0)
	else:
		print("AR_P0_F03_AUTOMATED_SUMMARY FAIL cases=%d" % _failed_cases)
		quit(1)


func _run_case(case_id: String, issues: Array) -> void:
	if issues.is_empty():
		print("%s PASS" % case_id)
		return
	_failed_cases += 1
	for issue in issues:
		push_error("%s FAIL %s" % [case_id, issue])


func _test_input_map() -> Array:
	var issues: Array = []
	var expected_names: Array = ACTIONS.keys()
	expected_names.sort()
	var observed_custom: Array = []
	for action in InputMap.get_actions():
		var action_name := String(action)
		if not action_name.begins_with("ui_"):
			observed_custom.append(action_name)
	observed_custom.sort()
	if observed_custom != expected_names:
		issues.append("custom actions expected=%s actual=%s" % [expected_names, observed_custom])
	for action_name in expected_names:
		if not InputMap.has_action(action_name):
			issues.append("missing action %s" % action_name)
			continue
		var expected: Dictionary = ACTIONS[action_name]
		var actual_deadzone := InputMap.action_get_deadzone(action_name)
		if not is_equal_approx(actual_deadzone, float(expected["deadzone"])):
			issues.append("%s deadzone expected=%s actual=%s" % [action_name, expected["deadzone"], actual_deadzone])
		var events := InputMap.action_get_events(action_name)
		var key_events := events.filter(func(candidate: InputEvent) -> bool: return candidate is InputEventKey)
		if key_events.size() != 1:
			issues.append("%s expected exactly one physical keyboard event, found %d" % [action_name, key_events.size()])
			continue
		var event: InputEvent = key_events[0]
		if not (event is InputEventKey):
			issues.append("%s event must be InputEventKey" % action_name)
			continue
		var key_event := event as InputEventKey
		if key_event.physical_keycode != int(expected["key"]):
			issues.append("%s physical key expected=%d actual=%d" % [action_name, int(expected["key"]), key_event.physical_keycode])
		if key_event.keycode != 0 or key_event.unicode != 0:
			issues.append("%s must not set logical keycode/unicode" % action_name)
		if key_event.location != 0:
			issues.append("%s key location must be unspecified" % action_name)
		if key_event.alt_pressed or key_event.shift_pressed or key_event.ctrl_pressed or key_event.meta_pressed:
			issues.append("%s mapping must not include modifiers" % action_name)
	return issues


func _test_binding_behavior() -> Array:
	var issues: Array = []
	var names: Array = ACTIONS.keys()
	names.sort()
	for action_name in names:
		var key_code := int(ACTIONS[action_name]["key"])
		var press := _make_key_event(key_code, true)
		if not InputMap.event_is_action(press, action_name, true):
			issues.append("%s physical press did not exact-match" % action_name)
		for other_action in names:
			if other_action != action_name and InputMap.event_is_action(press, other_action, true):
				issues.append("%s physical press also matched %s" % [action_name, other_action])
		var release := _make_key_event(key_code, false)
		if not InputMap.event_is_action(release, action_name, true):
			issues.append("%s physical release did not match" % action_name)
		var shifted := _make_key_event(key_code, true)
		shifted.shift_pressed = true
		if InputMap.event_is_action(shifted, action_name, true):
			issues.append("%s shifted press must not exact-match" % action_name)
		var logical_only := InputEventKey.new()
		logical_only.keycode = key_code
		logical_only.pressed = true
		if InputMap.event_is_action(logical_only, action_name, true):
			issues.append("%s logical-only key must not match physical binding" % action_name)
	var unrelated := _make_key_event(KEY_Z, true)
	for action_name in names:
		if InputMap.event_is_action(unrelated, action_name, true):
			issues.append("unrelated Z matched %s" % action_name)
	var observed_down: Dictionary = {}
	var first_marker := KeyboardProbe.process_key_event(_make_key_event(KEY_W, true), observed_down)
	if first_marker != "move_up DOWN":
		issues.append("probe press marker expected=move_up DOWN actual=%s" % first_marker)
	observed_down.clear()
	if not KeyboardProbe.process_key_event(_make_key_event(KEY_W, false), observed_down).is_empty():
		issues.append("probe emitted unmatched release after focus-epoch reset")
	var post_reset_marker := KeyboardProbe.process_key_event(_make_key_event(KEY_W, true), observed_down)
	if post_reset_marker != "move_up DOWN":
		issues.append("probe press marker after focus reset expected=move_up DOWN actual=%s" % post_reset_marker)
	var shifted_release := _make_key_event(KEY_W, false)
	shifted_release.shift_pressed = true
	var release_marker := KeyboardProbe.process_key_event(shifted_release, observed_down)
	if release_marker != "move_up UP":
		issues.append("probe release marker expected=move_up UP actual=%s" % release_marker)
	if not KeyboardProbe.process_key_event(shifted_release, observed_down).is_empty():
		issues.append("probe emitted unmatched modified release")
	var next_press_marker := KeyboardProbe.process_key_event(_make_key_event(KEY_W, true), observed_down)
	if next_press_marker != "move_up DOWN":
		issues.append("probe did not accept clean press after modified release: %s" % next_press_marker)
	var next_release_marker := KeyboardProbe.process_key_event(_make_key_event(KEY_W, false), observed_down)
	if next_release_marker != "move_up UP":
		issues.append("probe did not release next clean press: %s" % next_release_marker)
	return issues


func _test_deadzone_policy() -> Array:
	var issues: Array = []
	for action_name in ACTIONS.keys():
		var expected_deadzone := float(ACTIONS[action_name]["deadzone"])
		if not is_equal_approx(InputMap.action_get_deadzone(action_name), expected_deadzone):
			issues.append("%s deadzone mismatch" % action_name)
	var samples := [
		[Vector2(0.19, 0.0), 0.0],
		[Vector2(0.20, 0.0), 0.0],
		[Vector2(0.21, 0.0), 0.0125],
		[Vector2(0.60, 0.0), 0.50],
		[Vector2(1.00, 0.0), 1.0],
	]
	for sample in samples:
		var actual := _apply_radial_deadzone(sample[0]).length()
		if not is_equal_approx(actual, float(sample[1])):
			issues.append("radial sample raw=%s expected=%s actual=%s" % [sample[0], sample[1], actual])
	if not is_equal_approx(_apply_radial_deadzone(Vector2(1.0, 1.0)).length(), 1.0):
		issues.append("over-range diagonal must clamp to unit magnitude")
	if _apply_radial_deadzone(Vector2.RIGHT + Vector2.LEFT) != Vector2.ZERO:
		issues.append("opposed directions must cancel")
	return issues


func _test_collision_layers() -> Array:
	var issues: Array = []
	for layer_number in range(1, 33):
		var actual := String(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % layer_number, ""))
		if COLLISION_LAYERS.has(layer_number):
			var expected := String(COLLISION_LAYERS[layer_number])
			if actual != expected:
				issues.append("3D layer %d expected=%s actual=%s" % [layer_number, expected, actual])
			if (1 << (layer_number - 1)) != int(pow(2, layer_number - 1)):
				issues.append("3D layer %d bit calculation mismatch" % layer_number)
		elif not actual.is_empty():
			issues.append("3D layer %d must remain unnamed" % layer_number)
		var two_d := String(ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % layer_number, ""))
		if not two_d.is_empty():
			issues.append("2D layer %d must remain untouched" % layer_number)
	return issues


func _test_debug_gate() -> Array:
	var issues: Array = []
	var none := PackedStringArray()
	var master_only := PackedStringArray(["--ar-debug"])
	var input_only := PackedStringArray(["--ar-debug-input"])
	var both := PackedStringArray(["--ar-debug", "--ar-debug-input"])
	if KeyboardProbe.debug_flags_enabled(none, true):
		issues.append("no flags must be disabled")
	if KeyboardProbe.debug_flags_enabled(master_only, true):
		issues.append("master-only must be disabled")
	if KeyboardProbe.debug_flags_enabled(input_only, true):
		issues.append("input-only must be disabled")
	if not KeyboardProbe.debug_flags_enabled(both, true):
		issues.append("both flags in debug build must be enabled")
	if KeyboardProbe.debug_flags_enabled(both, false):
		issues.append("non-debug build must remain disabled")
	return issues


func _test_reference_config() -> Array:
	var issues: Array = []
	var version := Engine.get_version_info()
	if int(version.get("major", -1)) != 4 or int(version.get("minor", -1)) != 8 or int(version.get("patch", -1)) != 0:
		issues.append("engine version expected 4.8.0 actual=%s" % version.get("string", "unknown"))
	if String(version.get("status", "")) != "stable" or String(version.get("build", "")) != "official":
		issues.append("engine build expected stable official actual=%s" % version.get("string", "unknown"))
	if not String(version.get("hash", "")).begins_with("6b1d9928d"):
		issues.append("engine hash expected prefix 6b1d9928d actual=%s" % version.get("hash", ""))
	_expect_setting(issues, "application/run/main_scene", "res://game/ui/main_menu.tscn")
	_expect_setting(issues, "application/run/max_fps", 60)
	_expect_setting(issues, "display/window/size/viewport_width", 1280)
	_expect_setting(issues, "display/window/size/viewport_height", 720)
	_expect_setting(issues, "display/window/size/window_width_override", 1280)
	_expect_setting(issues, "display/window/size/window_height_override", 720)
	_expect_setting(issues, "display/window/stretch/mode", "canvas_items")
	_expect_setting(issues, "physics/common/physics_ticks_per_second", 60)
	_expect_setting(issues, "physics/3d/physics_engine", "Jolt Physics")
	_expect_setting(issues, "rendering/renderer/rendering_method", "forward_plus")
	var export_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	if export_text.is_empty():
		issues.append("export_presets.cfg missing or unreadable")
	else:
		for required_text in [
			"name=\"Windows Release\"",
			"platform=\"Windows Desktop\"",
			"binary_format/architecture=\"x86_64\"",
			"export_path=\"build/windows/AshRequiem.exe\"",
		]:
			if not export_text.contains(required_text):
				issues.append("export preset missing %s" % required_text)
	return issues


func _test_seed_policy() -> Array:
	var issues: Array = []
	for valid_seed in [SEED_MIN, DEFAULT_SEED, ALTERNATE_SEED, SEED_MAX]:
		if not _is_valid_seed(valid_seed):
			issues.append("valid seed rejected: %d" % valid_seed)
	for invalid_seed in [0, -1, 2147483648]:
		if _is_valid_seed(invalid_seed):
			issues.append("invalid seed accepted: %s" % invalid_seed)
	var first := _rng_sequence(DEFAULT_SEED)
	if first != _rng_sequence(DEFAULT_SEED) or first != _rng_sequence(DEFAULT_SEED):
		issues.append("same seed/reset sequence did not reproduce")
	if first == _rng_sequence(ALTERNATE_SEED):
		issues.append("alternate seed sequence unexpectedly matched default")
	return issues


func _make_key_event(physical_keycode: int, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	event.pressed = pressed
	return event


func _apply_radial_deadzone(raw: Vector2) -> Vector2:
	var magnitude := raw.length()
	if magnitude <= 0.20:
		return Vector2.ZERO
	var direction := raw / magnitude
	var clamped_magnitude := minf(magnitude, 1.0)
	return direction * clampf((clamped_magnitude - 0.20) / 0.80, 0.0, 1.0)


func _expect_setting(issues: Array, key: String, expected: Variant) -> void:
	var actual: Variant = ProjectSettings.get_setting(key, null)
	if actual != expected:
		issues.append("%s expected=%s actual=%s" % [key, expected, actual])


func _is_valid_seed(seed_value: int) -> bool:
	return seed_value >= SEED_MIN and seed_value <= SEED_MAX


func _rng_sequence(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var values: Array = []
	for _index in range(16):
		values.append(rng.randi())
	return values
