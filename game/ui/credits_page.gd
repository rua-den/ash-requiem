class_name AshCreditsPage
extends Control
## Who made what. The CC BY 4.0 music must be attributed in the game itself; the facts here mirror
## THIRD_PARTY_NOTICES.md and game/audio/PROVENANCE.md, which stay the full record. Opened from CONTROLS & SETTINGS;
## that screen routes its input here.

signal closed

const MenuKit := preload("res://game/ui/menu_kit.gd")
const PANEL_WIDTH := 860.0
const SCROLL_STEP := 60
const LICENCE := "Creative Commons Attribution 4.0  (CC BY 4.0)  -  https://creativecommons.org/licenses/by/4.0/"
const EDITED := "Edited for the game: trimmed or cut to a loop with a crossfade, level-matched and re-encoded as Ogg Vorbis."
## [heading, lines]. Headings are drawn in ember.
const SECTIONS := [
	["MUSIC  -  CC BY 4.0", [
		"\"Lightless Dawn\", \"Five Armies\", \"Mountain Emperor\", \"Halls of the Undead\"  by Kevin MacLeod",
		"Source: https://incompetech.com/music/royalty-free/music.html",
		"\"Song Of The Forge\"  by Scott Buckley",
		"Source: https://www.scottbuckley.com.au/library/song-of-the-forge/",
		"Licence: " + LICENCE,
		EDITED,
	]],
	["MUSIC  -  CC0", [
		"\"Epic Endgame Cinematic\" by cynicmusic  -  \"Determined Pursuit\" by Emma_MA  -  \"Production Theme Intro\" by nene  (OpenGameArt)",
	]],
	["SOUND EFFECTS  -  CC0, mixed with project synthesis", [
		"artisticdude, StarNinjas, Jan Schupke (Vehicle), rubberduck, Fantozzi / qubodup, Zane Little Music, ezduzziteh, Jordan Irwin (AntumDeluge)",
	]],
	["MODELS, ANIMATIONS AND MATERIALS  -  CC0", [
		"Quaternius, KayKit by Kay Lousberg, ambientCG by Lennart Demes, Poly Haven (Rico Cilliers, colormass)",
	]],
	["VISUAL EFFECT TEXTURES  -  MIT", [
		"XSXB-Slash by sparklecatta-lang; modified Mars/Jupiter trail textures.",
		"Source: https://github.com/sparklecatta-lang/XSXB-Slash",
		"Full MIT license: THIRD_PARTY_NOTICES.md, shipped with the game.",
	]],
	["ENGINE", [
		"Made with Godot Engine (MIT licence), https://godotengine.org. Full notices: THIRD_PARTY_NOTICES.md, shipped with the game.",
	]],
]

var back_button: Button
var _scroll: ScrollContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.03, 0.04, 1.0)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	centre.add_child(outer)
	var title := _label(outer, "C R E D I T S", 26, AshUiTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(PANEL_WIDTH, 540.0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	_scroll.add_child(list)
	for section: Array in SECTIONS:
		var head := _label(list, section[0], 16, AshUiTheme.EMBER)
		head.custom_minimum_size.y = 30.0
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		for line: String in section[1]:
			_label(list, line, 15, AshUiTheme.INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	back_button = MenuKit.make_button("BACK", "", &"back")
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_button.custom_minimum_size.x = 260.0
	back_button.pressed.connect(close)
	outer.add_child(back_button)
	visible = false

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func open() -> void:
	visible = true
	_scroll.scroll_vertical = 0
	back_button.grab_focus.call_deferred()

func close() -> void:
	visible = false
	closed.emit()

## Pad B or Esc goes back, accept presses BACK, up and down scroll. Nothing reaches the screen underneath.
func handle_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	var esc := event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE
	if event.is_pressed() and not event.is_echo():
		if esc or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or (event is InputEventKey and event.is_action_pressed("attack")):
			close()
		else:
			_scroll.scroll_vertical += InputSettings.nav_direction(event) * SCROLL_STEP
	get_viewport().set_input_as_handled()
