extends Control
## One place controls playback, fallback, skipping and handoff; Retry stays in the arena.

const MenuKit := preload("res://game/ui/menu_kit.gd")
const VIDEO_PATH := "res://game/campaign/media/veyr_intro.ogv"
const PANEL_SECONDS := 6.0
const VIDEO_STALL_SECONDS := 2.0
const PANELS: Array[String] = [
	"AR1_I01_r01.webp", "AR1_I02_r01.webp", "AR1_I03_r01.webp",
	"AR1_I04_r01.webp", "AR1_I05_r03.webp", "AR1_I06_r01.webp",
	"AR1_I07_r02.webp", "AR1_I08_r02.webp", "AR1_I09_r01.webp",
	"AR1_I10_r01.webp", "AR1_I11_r01.webp", "AR1_I12_r01.webp",
]
const CAPTIONS: Array[String] = [
	"Tur: I saw tens of thousands like you at Veyr.",
	"Tur: They made you in batches and sent you to war.",
	"Command: Hold your position. Do not retreat.",
	"Command: Reinforcements are on their way.",
	"Kane: Why are they targeting their own?",
	"Holy light sweeps the battlefield.",
	"Kane: Can anyone hear me?",
	"Tur: A survivor, after all.",
	"Tur: Do you want to live?",
	"Tur offers Requiem.",
	"Kane: I want this war to end.",
	"Tur: Then live.",
]

var skip_button: Button
var replay_button: Button
var panel_index: int = 0
var using_video: bool = false
var _closing: bool = false
var _panel_time: float = 0.0
var _video_time: float = 0.0
var _stalled_for: float = 0.0
var _hold_for_key_release: bool = false
var _video: VideoStreamPlayer
var _panel: TextureRect
var _caption: Label
var _bar_frame: MarginContainer

func _ready() -> void:
	AudioDirector.set_theme("", 0.2) # leave room for the voiced mix, not the menu music
	_build()
	_replay()
	skip_button.grab_focus.call_deferred()

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("101013")
	_fill_screen(backdrop)
	_panel = TextureRect.new()
	_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fill_screen(_panel)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.finished.connect(_enter_chapter)
	_fill_screen(_video)
	_bar_frame = MarginContainer.new()
	add_child(_bar_frame)
	_bar_frame.add_theme_constant_override("margin_left", 24)
	_bar_frame.add_theme_constant_override("margin_right", 24)
	_bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	_bar_frame.add_child(bar)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(copy)
	var chapter := Label.new()
	chapter.text = "CHAPTER I   /   VEYR"
	chapter.add_theme_color_override("font_color", AshUiTheme.GOLD)
	chapter.add_theme_constant_override("outline_size", 5)
	copy.add_child(chapter)
	_caption = Label.new()
	_caption.add_theme_color_override("font_color", AshUiTheme.INK)
	_caption.add_theme_constant_override("outline_size", 6)
	copy.add_child(_caption)
	replay_button = MenuKit.make_button("REPLAY INTRO", "Restart the Veyr prologue.", &"play", 16)
	replay_button.pressed.connect(_replay)
	bar.add_child(replay_button)
	skip_button = MenuKit.make_button("SKIP", "Skip to the chapter. Esc also skips.", &"sword", 16)
	skip_button.pressed.connect(_enter_chapter)
	bar.add_child(skip_button)
	replay_button.focus_neighbor_right = replay_button.get_path_to(skip_button)
	skip_button.focus_neighbor_left = skip_button.get_path_to(replay_button)

func _fill_screen(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## The voiced source has its own lower-third captions; don't cover them with controls.
func _place_bar(top: bool) -> void:
	_bar_frame.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
	_bar_frame.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	_bar_frame.add_theme_constant_override("margin_top", 14 if top else 0)
	_bar_frame.add_theme_constant_override("margin_bottom", 0 if top else 22)

func _replay() -> void:
	if _closing:
		return
	_video.stop()
	if _video.stream == null and ResourceLoader.exists(VIDEO_PATH):
		_video.stream = ResourceLoader.load(VIDEO_PATH) as VideoStream
	if _video.stream == null:
		_start_panels()
		return
	using_video = true
	_place_bar(true)
	_video_time = 0.0
	_stalled_for = 0.0
	_panel.hide()
	_caption.text = ""
	_video.show()
	_video.play()

func _start_panels() -> void:
	using_video = false
	_place_bar(false)
	_video.stop()
	_video.hide()
	_panel.show()
	panel_index = 0
	_panel_time = 0.0
	_show_panel()

func _show_panel() -> void:
	var path := "res://game/campaign/plates/" + PANELS[panel_index]
	_panel.texture = ResourceLoader.load(path) as Texture2D if ResourceLoader.exists(path) else null
	_caption.text = CAPTIONS[panel_index]

func _process(delta: float) -> void:
	if _closing:
		return
	if using_video:
		var position := _video.stream_position
		if position > _video_time:
			_video_time = position
			_stalled_for = 0.0
		else:
			_stalled_for += delta
			if _stalled_for >= VIDEO_STALL_SECONDS:
				_start_panels()
		return
	_panel_time += delta
	while _panel_time >= PANEL_SECONDS:
		_panel_time -= PANEL_SECONDS
		panel_index += 1
		if panel_index >= PANELS.size():
			_enter_chapter()
			return
		_show_panel()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	if not event.is_pressed():
		_hold_for_key_release = false
		return
	if event.is_echo() or _closing or _hold_for_key_release:
		return
	var target := get_viewport().gui_get_focus_owner() as Button
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_enter_chapter()
	elif InputSettings.is_accept(event) and target in [skip_button, replay_button]:
		_hold_for_key_release = true
		get_viewport().set_input_as_handled()
		target.pressed.emit()

func _enter_chapter() -> void:
	if _closing:
		return
	_closing = true
	_video.stop()
	AshLoadingScreen.enter_arena(get_tree())
