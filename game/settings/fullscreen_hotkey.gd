extends Node
## Global F11 / Alt+Enter fullscreen toggle. Added once to the root by GameSettings.apply().

func _init() -> void:
	name = "FullscreenHotkey"
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		if GameSettings.is_embedded_in_editor():
			push_warning(GameSettings.EMBEDDED_NOTE)
			return
		GameSettings.toggle_fullscreen()
		get_viewport().set_input_as_handled()
