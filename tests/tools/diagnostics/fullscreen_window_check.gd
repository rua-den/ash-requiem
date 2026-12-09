extends SceneTree
# Windowed (non-headless) check of fullscreen toggling. Run without --headless:
#   godot --path . --script res://tests/tools/diagnostics/fullscreen_window_check.gd
var fails := 0
func _ok(c: bool, label: String) -> void:
	print(("PASS " if c else "FAIL ") + label)
	if not c: fails += 1
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	InputSettings.config_path = "user://test_fullscreen_check.cfg"
	print("has is_embedded_in_editor: ", Engine.has_method("is_embedded_in_editor"), " embedded=", GameSettings.is_embedded_in_editor())
	var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	GameSettings.apply()
	for i in 5: await process_frame
	var ev := InputEventKey.new()
	ev.keycode = KEY_F11
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 20: await process_frame
	_ok(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, "F11 -> borderless fullscreen (mode %d)" % DisplayServer.window_get_mode())
	_ok(DisplayServer.window_get_size() == screen, "fullscreen size %s == screen %s" % [DisplayServer.window_get_size(), screen])
	print(GameSettings.rendering_text())
	Input.parse_input_event(ev)
	for i in 20: await process_frame
	_ok(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED, "F11 again -> windowed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	print("FULLSCREEN_CHECK fails=%d" % fails)
	quit(1 if fails > 0 else 0)
