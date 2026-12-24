extends Control
## The end of chapter III over the B03 plates. The boss write already holds `ending_pending`; watching and skipping
## both end in the one `run.finish_ending()` write, so quitting halfway only replays this scene.
## As the current scene it leaves for the title menu. As a child of another scene (the route plays it over the
## paused arena) it puts the music and mouse mode back and only emits `finished`.

signal finished

const MenuKit := preload("res://game/ui/menu_kit.gd")
const STREET := preload("res://game/campaign/plates/AR1_B03A_r02.webp")
const WELL := preload("res://game/campaign/plates/AR1_B03C_r01.webp")
const TITLE := "SEAL III"
## {plate, speaker, line, seconds}; the first beat is the title card.
const BEATS: Array[Dictionary] = [
	{"plate": STREET, "speaker": "", "line": "The dead lie down", "seconds": 4.5},
	{"plate": STREET, "speaker": "MORTHIS", "line": "No one came for them. I could not leave them lying.", "seconds": 4.5},
	{"plate": STREET, "speaker": "KANE", "line": "I came late.", "seconds": 3.0},
	{"plate": STREET, "speaker": "MORTHIS", "line": "Take the seal. I have graves to dig.", "seconds": 4.0},
	{"plate": WELL, "speaker": "KAGARI", "line": "That is a number, not a name.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KANE", "line": "He never got to choose one.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KAGARI", "line": "And you?", "seconds": 3.0},
	{"plate": WELL, "speaker": "KANE", "line": "Someone should answer to it.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KAGARI", "line": "Something is beating down there.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KANE", "line": "Not a heart. A hammer.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KANE", "line": "His plate and my sword bear the same mark.", "seconds": 4.0},
	{"plate": WELL, "speaker": "KAGARI", "line": "Then I want to know who made it.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KANE", "line": "You said the road ended here.", "seconds": 3.5},
	{"plate": WELL, "speaker": "KAGARI", "line": "Mine did. I am choosing another.", "seconds": 4.5},
]
const FADE_SECONDS := 0.5
## A press in flight from the fight cannot skip the scene.
const INPUT_GRACE := 0.6
## Accept skips only after this long without an accept press (the scene's start counts as one), so a player
## still tapping attack does not skip by accident. Esc and B skip directly.
const ACCEPT_QUIET := 1.0

var beat := 0
var beat_time := 0.0
var failed := false
var done := false
var skip_button: Button
var menu_button: Button
var status_label: Label
var line_label: Label
var title_label: Label
var _picture: TextureRect
var _age := 0.0
var _accept_at := 0.0
var _theme_before := ""
var _mouse_before := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_theme_before = AudioDirector.theme
	AudioDirector.set_theme("", 1.0)
	_build()
	_show_beat(0)
	skip_button.grab_focus.call_deferred()

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("0c090b")
	_fill(backdrop)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fill(_picture)

	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.02, 0.03, 0.0))
	gradient.set_color(1, Color(0.03, 0.02, 0.03, 0.94))
	gradient.add_point(0.5, Color(0.03, 0.02, 0.03, 0.62))
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_to = Vector2(0.0, 1.0)
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.66

	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_theme_constant_override("separation", 4)
	add_child(copy)
	copy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	copy.grow_vertical = Control.GROW_DIRECTION_BEGIN
	copy.offset_bottom = -30.0
	title_label = _label(copy, 46, AshUiTheme.GOLD)
	line_label = _label(copy, 30, AshUiTheme.INK)
	status_label = _label(copy, 18, AshUiTheme.EMBER)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -24.0
	bar.offset_top = 18.0
	menu_button = MenuKit.make_button("MAIN MENU", "Leave. This scene plays again next time.", &"exit", 16)
	menu_button.pressed.connect(_to_menu)
	menu_button.hide()
	bar.add_child(menu_button)
	skip_button = MenuKit.make_button("SKIP", "Skip the scene. Esc or B also skips.", &"sword", 16)
	skip_button.pressed.connect(_on_skip)
	bar.add_child(skip_button)
	menu_button.focus_neighbor_right = menu_button.get_path_to(skip_button)
	skip_button.focus_neighbor_left = skip_button.get_path_to(menu_button)

func _fill(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(parent: Node, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", AshUiTheme.serif())
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02))
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label

func _show_beat(index: int) -> void:
	beat = index
	beat_time = 0.0
	var entry: Dictionary = BEATS[index]
	_picture.texture = entry.plate
	title_label.text = AshUiTheme.spaced(TITLE)
	title_label.visible = index == 0
	line_label.text = entry.line if String(entry.speaker).is_empty() else "%s:  \"%s\"" % [entry.speaker, entry.line]
	status_label.hide()
	_present()

func _process(delta: float) -> void:
	advance(delta)

## The scene's clock. A failed save freezes it on the beat shown.
func advance(delta: float) -> void:
	if done:
		return
	_age += delta
	if failed:
		return
	beat_time += delta
	_present()
	if beat_time < float(BEATS[beat].seconds):
		return
	if beat < BEATS.size() - 1:
		_show_beat(beat + 1)
	else:
		finish()

## The picture fades in when it changes; a new line on the same picture does not blink it.
func _present() -> void:
	var fresh: bool = beat == 0 or BEATS[beat - 1].plate != BEATS[beat].plate
	_picture.modulate.a = clampf(beat_time / FADE_SECONDS, 0.0, 1.0) if fresh else 1.0

## SKIP by mouse or accept, and RETRY after a failed write, which has no grace to wait out.
func _on_skip() -> void:
	if failed or _age >= INPUT_GRACE:
		finish()

## Keys and pad buttons: Esc or B skips, a deliberate accept presses the focused button. Only a fresh press acts.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var cancel := event.is_action_pressed("ui_cancel")
	var target := get_viewport().gui_get_focus_owner() as Button
	var accept := InputSettings.is_accept(event) and target in [skip_button, menu_button]
	if not cancel and not accept:
		return
	get_viewport().set_input_as_handled()
	var quiet := _age - _accept_at >= ACCEPT_QUIET
	if accept:
		_accept_at = _age
	if done or _age < INPUT_GRACE or (not cancel and not quiet):
		return
	if cancel:
		finish()
	else:
		target.pressed.emit()

## Watched or skipped (also RETRY): one write. On failure the scene stays and the same button tries again.
func finish() -> void:
	if done:
		return
	var run := MorthisChapter.run
	if run != null and run.ending_pending and not run.finish_ending():
		failed = true
		status_label.text = "SAVE FAILED  (%s)  /  RETRY, OR LEAVE AND SEE THIS AGAIN LATER" % error_string(run.save_error)
		status_label.show()
		_picture.modulate.a = 1.0
		skip_button.text = "RETRY"
		skip_button.tooltip_text = "Save again."
		menu_button.show()
		skip_button.grab_focus()
		return
	done = true
	if get_tree().current_scene == self:
		finished.emit()
		_to_menu()
		return
	Input.mouse_mode = _mouse_before
	AudioDirector.set_theme(_theme_before)
	finished.emit()

func _to_menu() -> void:
	done = true
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(PlaytestSession.MENU_SCENE)
