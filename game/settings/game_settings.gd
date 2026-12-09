class_name GameSettings
extends RefCounted
## Non-input player settings (window mode, screen shake) stored in the same
## config file as the key bindings (InputSettings.config_path).

const SECTION := "game"

static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(InputSettings.config_path)
	return cfg

static func _store(key: String, value: Variant) -> void:
	var cfg := _load()
	cfg.set_value(SECTION, key, value)
	cfg.save(InputSettings.config_path)

static func screen_shake_enabled() -> bool:
	return bool(_load().get_value(SECTION, "screen_shake", true))

static func set_screen_shake_enabled(on: bool) -> void:
	_store("screen_shake", on)

static func is_fullscreen() -> bool:
	return bool(_load().get_value(SECTION, "fullscreen", false))

static func set_fullscreen(on: bool) -> void:
	_store("fullscreen", on)
	_apply_window(on)

## Called at startup: only forces fullscreen if the player chose it.
static func apply() -> void:
	if is_fullscreen():
		_apply_window(true)

static func _apply_window(fullscreen: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
