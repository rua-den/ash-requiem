extends Control

var play_button: Button
var buttons: Array[Button] = []
var controls_menu: ControlsMenu
var _box: VBoxContainer
var _controls_button: Button

func _ready() -> void:
	InputSettings.apply_saved()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	_box = box
	var title := Label.new()
	title.text = "ASH REQUIEM — Playtest"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	box.add_child(title)
	play_button = _add_button(box, "Play", _on_play)
	_add_button(box, "Training", _on_training)
	_controls_button = _add_button(box, "Controls", _on_controls)
	_add_button(box, "Quit", _on_quit)
	controls_menu = ControlsMenu.new()
	controls_menu.visible = false
	controls_menu.closed.connect(_on_controls_closed)
	add_child(controls_menu)
	play_button.grab_focus.call_deferred()

func _add_button(parent: Node, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(callback)
	parent.add_child(b)
	buttons.append(b)
	return b

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or controls_menu.visible:
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused == null:
		play_button.grab_focus()
		return
	var idx := buttons.find(focused)
	var dir := InputSettings.nav_direction(event)
	if dir != 0:
		buttons[(idx + dir + buttons.size()) % buttons.size()].grab_focus()
	elif InputSettings.is_accept(event):
		focused.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()

func _on_play() -> void:
	_start(PlaytestSession.Mode.PLAY)

func _on_training() -> void:
	_start(PlaytestSession.Mode.TRAINING)

func _start(mode: int) -> void:
	PlaytestSession.mode = mode
	get_tree().change_scene_to_file(PlaytestSession.ARENA_SCENE)

func _on_controls() -> void:
	_box.visible = false
	controls_menu.open()

func _on_controls_closed() -> void:
	_box.visible = true
	_controls_button.grab_focus()

func _on_quit() -> void:
	get_tree().quit()
