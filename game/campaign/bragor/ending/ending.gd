extends Control
## Paused over the foundry, or loaded as its own scene after an interrupted ending.
## Both watch and skip acknowledge the already-earned seal; neither can mint one.
signal finished
const STORY := "res://game/campaign/bragor/story/bragor_story.gd"
const ART := "res://game/campaign/bragor/art/ending.webp"
const SECONDS := 3.25
var _lines: Array[Dictionary] = []
var _line: Label
var skip_button: Button
var _index := 0
var _time := 0.0
var _age := 0.0
var _done := false
var _failed := false
var _mouse: Input.MouseMode

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color("#131016")
	_fill(bg)
	if ResourceLoader.exists(ART):
		var image := TextureRect.new()
		image.texture = load(ART) as Texture2D
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_fill(image)
	var shade := ColorRect.new()
	shade.color = Color(0.04,0.03,0.045,0.88)
	_fill(shade)
	shade.anchor_top = 0.73
	var title := Label.new()
	title.text = "SEAL IV    /    THE COLD FOUNDRY"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", AshUiTheme.GOLD)
	title.add_theme_constant_override("outline_size", 6)
	add_child(title)
	title.position = Vector2(32,24)
	_line = Label.new()
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 28)
	add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line.anchor_top = 0.73
	_line.offset_left = 30
	_line.offset_right = -30
	skip_button = Button.new()
	skip_button.text = "Skip"
	add_child(skip_button)
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_button.offset_left = -124
	skip_button.offset_right = -24
	skip_button.offset_top = 24
	skip_button.offset_bottom = 66
	skip_button.pressed.connect(finish)
	skip_button.grab_focus()
	if ResourceLoader.exists(STORY):
		var script := load(STORY) as GDScript
		for key: StringName in [&"yield", &"ending", &"nerissa_hook"]:
			_lines.append_array(script.call("lines", key))
	if not _lines.is_empty():
		_show_line()

func _fill(node: Control) -> void:
	add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _show_line() -> void:
	var row: Dictionary = _lines[_index]
	_line.text = "%s    ·    %s" % [row.speaker, row.text]
	_time = 0.0

func _process(delta: float) -> void:
	_age += delta
	if _done or _failed:
		return
	_time += delta
	if _time >= SECONDS:
		_index += 1
		if _index >= _lines.size():
			finish()
		else:
			_show_line()

func _input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed("ui_cancel") and _age >= 0.6:
		get_viewport().set_input_as_handled()
		finish()

func finish() -> void:
	if _done or _age < 0.6:
		return
	var run := BragorChapter.run
	if run == null or not run.chapter_complete or not run.ending_pending:
		_leave()
		return
	if not run.finish_ending():
		_failed = true
		_line.text = "Save failed. Retry to keep this ending; quit and Continue to see it again."
		skip_button.text = "Retry"
		return
	_leave()

func _leave() -> void:
	_done = true
	Input.mouse_mode = _mouse
	if get_tree().current_scene == self:
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred(PlaytestSession.MENU_SCENE)
	finished.emit()
