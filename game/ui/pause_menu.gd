extends CanvasLayer

var _root: Control
var _resume: Button
var enabled := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(260, 0)
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_resume = _btn(box, "Resume", resume)
	_btn(box, "Restart", _restart)
	_btn(box, "Main Menu", _menu)
	_btn(box, "Quit", func(): get_tree().quit())

func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func is_open() -> bool:
	return _root.visible

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and enabled:
			if is_open():
				resume()
			else:
				open()
			get_viewport().set_input_as_handled()
		elif is_open() and event.keycode == KEY_J:
			var f := get_viewport().gui_get_focus_owner() as Button
			if f != null:
				f.pressed.emit()
				get_viewport().set_input_as_handled()

func open() -> void:
	_root.visible = true
	get_tree().paused = true
	_resume.grab_focus()

func resume() -> void:
	_root.visible = false
	get_tree().paused = false

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)
