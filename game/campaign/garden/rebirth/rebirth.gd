extends Control
## R01-R04: what happens after Kagari yields. The boss write already holds `rebirth_pending`; watching and skipping
## both end in the one `run.finish_rebirth()` write, so quitting halfway only replays this scene.
## As the current scene it leaves for the title menu. As a child of another scene (the route plays it over the
## paused arena) it puts the music and mouse mode back and only emits `finished`.

signal finished

const MenuKit := preload("res://game/ui/menu_kit.gd")
const REACH_SHADER := preload("res://game/campaign/garden/rebirth/reach.gdshader")
const PLATES: Array[Texture2D] = [
	preload("res://game/campaign/plates/AR1_R01_r02.webp"),
	preload("res://game/campaign/plates/AR1_R02_r01.webp"),
	preload("res://game/campaign/plates/AR1_R03_r02.webp"),
	preload("res://game/campaign/plates/AR1_R04_r01.webp"),
]
const TITLES: Array[String] = ["SEAL II", "", "", ""]
const LINES: Array[String] = [
	"The garden moves again. So does the arch.",
	"KAGARI:  \"If I let go, they fall.\"",
	"KANE:  \"Do you want to live?\"",
	"KAGARI:  \"Will it always do this?\"",
]
const SECONDS: Array[float] = [5.5, 5.5, 7.5, 7.5]
const HAND_BEAT := 2
const HEART_BEAT := 3
## Kane's hand is held out alone this long before hers starts to come.
const HAND_WAIT := 2.2
const REACH_SECONDS := 2.0
## When each of the two heartbeats lands; her question follows the second.
const HEARTS: Array[float] = [0.7, 1.8]
const LINE_AFTER_HEARTS := 2.7
const DUB_DELAY := 0.24
const FADE_SECONDS := 0.5
## A press in flight from the fight cannot skip the scene.
const INPUT_GRACE := 0.6
## Accept skips only after this long without an accept press (the scene's start counts as one), so a player
## still tapping attack does not skip by accident. Esc and B skip directly.
const ACCEPT_QUIET := 1.0

var beat := 0
var beat_time := 0.0
## 0: only Kane's hand; 1: hers is in it.
var reach := 0.0
var failed := false
var done := false
var skip_button: Button
var menu_button: Button
var status_label: Label
var line_label: Label
var title_label: Label
var _picture: TextureRect
var _reach_material: ShaderMaterial
var _age := 0.0
var _accept_at := 0.0
var _thumps := 0
var _pulse := 0.0
var _theme_before := ""
var _mouse_before := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_theme_before = AudioDirector.theme
	AudioDirector.set_theme("", 1.0) # the heartbeats need quiet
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
	_reach_material = ShaderMaterial.new()
	_reach_material.shader = REACH_SHADER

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
	_thumps = 0
	_pulse = 0.0
	_picture.texture = PLATES[index]
	_picture.material = _reach_material if index == HAND_BEAT else null
	title_label.text = AshUiTheme.spaced(TITLES[index])
	title_label.visible = not TITLES[index].is_empty()
	line_label.text = LINES[index]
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
	if beat == HEART_BEAT:
		_beat_heart()
	_pulse = move_toward(_pulse, 0.0, delta * 4.0)
	_present()
	if beat_time < SECONDS[beat]:
		return
	if beat < PLATES.size() - 1:
		_show_beat(beat + 1)
	else:
		finish()

func _beat_heart() -> void:
	# Even thumps are the "lub", odd ones the softer "dub" just after it.
	while _thumps < HEARTS.size() * 2:
		var lub := _thumps % 2 == 0
		if beat_time < HEARTS[floori(_thumps * 0.5)] + (0.0 if lub else DUB_DELAY):
			return
		AudioDirector.play("footstep", {"pitch": 0.45, "db": 10.0 if lub else 6.0})
		if lub and GameSettings.screen_shake_enabled():
			_pulse = 1.0
		_thumps += 1

func _present() -> void:
	_picture.modulate.a = clampf(beat_time / FADE_SECONDS, 0.0, 1.0)
	_picture.pivot_offset = _picture.size * 0.5
	_picture.scale = Vector2.ONE * (1.0 + 0.012 * _pulse)
	if beat == HAND_BEAT:
		reach = smoothstep(0.0, 1.0, clampf((beat_time - HAND_WAIT) / REACH_SECONDS, 0.0, 1.0))
		_reach_material.set_shader_parameter(&"reach", reach)
	line_label.modulate.a = 1.0 if beat != HEART_BEAT \
		else clampf((beat_time - LINE_AFTER_HEARTS) / FADE_SECONDS, 0.0, 1.0)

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
	var run := GardenChapter.run
	if run != null and run.rebirth_pending and not run.finish_rebirth():
		failed = true
		status_label.text = "SAVE FAILED  (%s)  /  RETRY, OR LEAVE AND SEE THIS AGAIN LATER" % error_string(run.save_error)
		status_label.show()
		line_label.modulate.a = 1.0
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
