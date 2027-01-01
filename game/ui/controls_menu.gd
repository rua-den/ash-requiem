class_name ControlsMenu
extends Control
## Controls / settings screen: view and rebind keys, how to play, display options,
## difficulty, camera shake / effects / damage numbers. Built in code. Emits `closed` when the player goes back.
## Image-led: section cards with icons, ON/OFF switches, ember sliders, key-cap bindings.

signal closed

const CONFIRM_SECONDS := 10.0
const PANEL_WIDTH := 1010.0
const LABEL_WIDTH := 128.0
const PCT_WIDTH := 50.0
const KEY_WIDTH := 84.0
const PAD_WIDTH := 96.0
const SWITCH_SIZE := Vector2(84.0, 32.0)
const SWITCH_PAD := 12.0
const SWITCH_KNOB_INSET := 4.0
const SLIDER_TRACK_PAD := 4.0
const SLIDER_RADIUS := 4
const SLIDER_HOT_LIGHTEN := 0.2
const KNOB_PX := 22
const ROW_HEIGHT := 34.0
const CELL_GAP := 30
const HOWTO_COLUMNS := 3
const DASH := "—"

var _rows: Dictionary = {}  # action -> {button: Button, pad_button: Button}
var _focusables: Array[Control] = []
var _scroll: ScrollContainer
var _status: Label
## Newer actions standing on a spare input because the player's own binding holds their default.
var _moved_note: Label
var _howto_head: Control
var _howto_grid: GridContainer
var _mode_opt: OptionButton
var _res_opt: OptionButton
var _scale_opt: OptionButton
var _vsync_switch: Button
var _fps_opt: OptionButton
var _show_fps_button: Button
var _apply_button: Button
var _render_label: Label
var _confirm_box: HBoxContainer
var _confirm_label: Label
var _keep_button: Button
var _revert_button: Button
var _confirm_left := 0.0
var _previous_display: Dictionary = {}
## Set before the menu enters the tree (the pause menu does): a run keeps the difficulty it started with.
var difficulty_locked := false
var difficulty_buttons: Array[Button] = []
var difficulty_line: Label
var shake_slider: HSlider
var _effects_buttons: Array[Button] = []
var _numbers_button: Button
var _rumble_button: Button
var _rumble_slider: HSlider
var _pad_status: Label
var _pad_test: Label
var _rumble_test_button: Button
var _reset_button: Button
var _back_button: Button
var credits_button: Button
var credits: AshCreditsPage
var _listening_action := ""
var _listening_pad := false

## Sub-headings inside "Key bindings" so the main keys are found at a glance (rows keep InputSettings.ACTIONS order).
const KEY_GROUPS := {
	"move_up": "Movement", "move_down": "Movement", "move_left": "Movement", "move_right": "Movement",
	"attack": "Combat", "heavy_attack": "Combat", "jump": "Combat", "launcher": "Combat", "slam": "Combat",
	"dodge": "Combat", "guard": "Combat", "weapon_switch": "Combat", "character_ability": "Combat", "ultimate": "Combat", "skill_1": "Combat", "skill_2": "Combat", "absorb_souls": "Combat",
	"target_lock": "Targeting", "target_switch": "Targeting",
}

## Cheat sheet tiles: icon, small lead word, key-cap actions, caption. Keys follow the player's current bindings.
const CHEAT_SHEET: Array = [
	[&"sword", "", ["attack", "attack", "attack"], "Light chain"],
	[&"slash", "", ["heavy_attack"], "Heavy attack"],
	[&"chevrons", "", ["dodge"], "Dodge, then attack = dash attack"],
	[&"combo", "", ["jump"], "Tap to hop, hold for a full jump"],
	[&"shield", "hold", ["guard"], "Guard"],
	[&"star", "tap", ["guard"], "Just before impact for perfect guard"],
	[&"focus", "", ["dodge"], "Just before impact for Issen"],
	[&"bolt", "then", ["attack"], "After a perfect guard: Deflect counter"],
	[&"swords", "", ["weapon_switch"], "Swap weapon, keep the combo"],
	[&"flame", "", ["character_ability"], "Character ability"],
	[&"star", "", ["ultimate"], "Ultimate when Demon Energy is full"],
	[&"bolt", "", ["skill_1", "skill_2"], "Weapon skills (change with the weapon)"],
	[&"target", "", ["target_lock"], "Lock on"],
	[&"skull", "", [], "Fill an elite's posture, Issen to execute"],
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _make_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.03, 0.04, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	add_child(margin)
	var across := HBoxContainer.new()
	margin.add_child(across)
	var left_gap := Control.new()
	left_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(left_gap)
	var outer := VBoxContainer.new()
	outer.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	outer.add_theme_constant_override("separation", 10)
	across.add_child(outer)
	var right_gap := Control.new()
	right_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(right_gap)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 14)
	outer.add_child(title_row)
	title_row.add_child(AshIcon.make(&"gear", 28.0))
	var title := Label.new()
	title.text = "C O N T R O L S   &   S E T T I N G S"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	title_row.add_child(title)

	_scroll = ScrollContainer.new()
	var scroll := _scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	outer.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)

	_build_difficulty(list)
	_build_visuals(list)
	_build_display(list)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 14)
	list.add_child(pair)
	_build_audio(pair)
	_build_controller(pair)
	_build_bindings(list)
	_build_howto(list)

	_moved_note = AshStatWidgets.label("", 14, AshUiTheme.GOLD)
	_moved_note.name = "MovedBindings"
	_moved_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(_moved_note)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", AshUiTheme.GOLD)
	outer.add_child(_status)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	outer.add_child(bottom)
	_reset_button = _add_button(bottom, "Reset key bindings", _on_reset, &"gear")
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_button = _add_button(bottom, "Credits", _open_credits, &"scroll")
	credits_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_button = _add_button(bottom, "Back", close, &"back")
	_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits = AshCreditsPage.new()
	credits.closed.connect(func() -> void: credits_button.grab_focus())
	add_child(credits)
	refresh()

func _open_credits() -> void:
	credits.open()

## Stock theme plus ember sliders (filled track, round grabber).
func _make_theme() -> Theme:
	var t := AshUiTheme.make_theme()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.17, 0.125, 0.13)
	track.set_corner_radius_all(SLIDER_RADIUS)
	track.content_margin_top = SLIDER_TRACK_PAD
	track.content_margin_bottom = SLIDER_TRACK_PAD
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = AshUiTheme.EMBER
	var fill_hot := fill.duplicate() as StyleBoxFlat
	fill_hot.bg_color = AshUiTheme.EMBER.lightened(SLIDER_HOT_LIGHTEN)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill_hot)
	var knob := AshStatWidgets.knob_texture(KNOB_PX, AshUiTheme.INK, AshUiTheme.EMBER)
	var knob_hot := AshStatWidgets.knob_texture(KNOB_PX, Color.WHITE, AshUiTheme.GOLD)
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob_hot)
	t.set_icon("grabber_disabled", "HSlider", knob)
	return t

# ------------------------------------------------------------------ sections

## Card with an icon + title header; returns the body box that follows the header.
func _card(parent: Node, kind: StringName, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", AshStatWidgets.card_style())
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 10)
	body.add_child(head)
	head.add_child(AshIcon.make(kind, 24.0))
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", AshUiTheme.INK)
	head.add_child(l)
	return body

func _grid(parent: Node, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", CELL_GAP)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	return grid

## One setting: icon + short label, the control is added to the returned row by the caller.
func _cell(grid: Node, kind: StringName, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.add_theme_constant_override("separation", 10)
	grid.add_child(row)
	var icon := AshIcon.make(kind, 20.0, AshUiTheme.MUTED)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_color_override("font_color", AshUiTheme.INK)
	row.add_child(l)
	return row

func _build_difficulty(list: Node) -> void:
	var body := _card(list, &"skull", "Difficulty")
	if not difficulty_locked:
		var names: Array[String] = []
		for level in AshDifficulty.levels():
			names.append(level.title)
		var row := HBoxContainer.new()
		body.add_child(row)
		difficulty_buttons = _add_segmented(row, names, func(i: int) -> void:
			GameSettings.set_difficulty(AshDifficulty.levels()[i].id)
			_refresh_difficulty())
	difficulty_line = AshStatWidgets.label("", 14, AshUiTheme.MUTED)
	difficulty_line.name = "DifficultyLine"
	difficulty_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(difficulty_line)

func _refresh_difficulty() -> void:
	var at := AshDifficulty.index()
	var level := AshDifficulty.levels()[at]
	for i in difficulty_buttons.size():
		difficulty_buttons[i].set_pressed_no_signal(i == at)
	difficulty_line.text = "%s. Change it from the main menu." % level.title if difficulty_locked else level.description

func _build_visuals(list: Node) -> void:
	var grid := _grid(_card(list, &"sparkle", "Visuals"), 2)
	shake_slider = _add_slider(_cell(grid, &"waves", "Camera shake"), GameSettings.shake_percent(), func(v: float) -> void: GameSettings.set_shake_percent(int(v)), 10)
	var effects_row := _cell(grid, &"sparkle", "Effects")
	_effects_buttons = _add_segmented(effects_row, GameSettings.EFFECTS_NAMES, func(i: int) -> void:
		GameSettings.set_effects_level(i)
		AshArenaEnvironment.refresh_live(get_tree()))
	_numbers_button = _add_switch(_cell(grid, &"combo", "Damage numbers"), _toggle_numbers)

func _build_display(list: Node) -> void:
	var body := _card(list, &"monitor", "Display")
	var grid := _grid(body, 2)
	_show_fps_button = _add_switch(_cell(grid, &"clock", "Show FPS"), _toggle_show_fps)
	_show_fps_button.name = "ShowFps"
	_mode_opt = _add_option(_cell(grid, &"monitor", "Window"))
	for n in GameSettings.MODE_NAMES:
		_mode_opt.add_item(n)
	_res_opt = _add_option(_cell(grid, &"focus", "Resolution"))
	_scale_opt = _add_option(_cell(grid, &"reach", "Render scale"))
	_scale_opt.add_item(auto_scale_text())  # item 0; item i is RENDER_SCALES[i - 1]
	for sc in GameSettings.RENDER_SCALES:
		_scale_opt.add_item("%d%%" % roundi(sc * 100.0))
	_vsync_switch = _add_switch(_cell(grid, &"check", "VSync"), func() -> void: _set_switch(_vsync_switch, not bool(_vsync_switch.get_meta("on", false))))
	_fps_opt = _add_option(_cell(grid, &"bolt", "Max FPS"))
	for f in GameSettings.FPS_OPTIONS:
		_fps_opt.add_item("Unlimited" if f == 0 else str(f))
	_mode_opt.item_selected.connect(func(_i: int) -> void: _update_res_enabled())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	body.add_child(footer)
	_apply_button = _add_button(footer, "Apply", _on_apply_display, &"check")
	_apply_button.custom_minimum_size.x = 150.0
	_render_label = Label.new()
	_render_label.add_theme_color_override("font_color", AshUiTheme.MUTED)
	_render_label.add_theme_font_size_override("font_size", 14)
	_render_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_render_label)
	_confirm_box = HBoxContainer.new()
	_confirm_box.add_theme_constant_override("separation", 10)
	_confirm_box.visible = false
	body.add_child(_confirm_box)
	_confirm_label = Label.new()
	_confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_label.add_theme_color_override("font_color", AshUiTheme.GOLD)
	_confirm_box.add_child(_confirm_label)
	_keep_button = _add_button(_confirm_box, "Keep", _on_keep, &"check")
	_revert_button = _add_button(_confirm_box, "Revert", _on_revert, &"back")

func _build_audio(parent: Node) -> void:
	var grid := _grid(_card(parent, &"waves", "Audio"), 1)
	for bus in [[&"master", "Master", &"ember"], [&"music", "Music", &"sparkle"], [&"sfx", "SFX", &"star"]]:
		_add_volume(_cell(grid, bus[2], bus[1]), bus[0])

func _build_controller(parent: Node) -> void:
	var grid := _grid(_card(parent, &"gamepad", "Controller"), 1)
	_rumble_button = _add_switch(_cell(grid, &"bolt", "Rumble"), _toggle_rumble)
	_rumble_slider = _add_slider(_cell(grid, &"gear", "Strength"), GameSettings.rumble_percent(), func(v: float) -> void: GameSettings.set_rumble_percent(int(v)), 10)
	_pad_status = AshStatWidgets.label("", 15, AshUiTheme.INK)
	_pad_status.name = "GamepadStatus"
	_pad_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pad_status.custom_minimum_size = Vector2(240.0, 0)
	_cell(grid, &"gamepad", "Gamepad").add_child(_pad_status)
	_pad_test = AshStatWidgets.label("", 14, AshUiTheme.MUTED)
	_pad_test.name = "GamepadTest"
	_pad_test.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pad_test.custom_minimum_size = Vector2(240.0, 0)
	_cell(grid, &"check", "Test").add_child(_pad_test)
	_rumble_test_button = _add_button(grid, "Test rumble", _on_rumble_test, &"bolt")
	_rumble_test_button.name = "RumbleTest"
	Input.joy_connection_changed.connect(_on_joy_connection_changed)

# ------------------------------------------------------------------ gamepad check

const PAD_AXIS_NAMES: Array[String] = ["Left stick X", "Left stick Y", "Right stick X", "Right stick Y", "LT", "RT"]
const PAD_AXIS_THRESHOLD := 0.25
const NO_PAD_TEXT := "No gamepad detected"

## Row text: "Connected: <name>" for the first pad, or "No gamepad detected".
static func gamepad_status_text(devices: Array[int]) -> String:
	if devices.is_empty():
		return NO_PAD_TEXT
	var pad_name := Input.get_joy_name(devices[0])
	return "Connected: %s" % (pad_name if pad_name != "" else "Gamepad %d" % devices[0])

## "Press a button or move a stick" when idle, else the pressed buttons and deflected axes of `device`.
static func pad_test_text(device: int) -> String:
	if device < 0:
		return "Connect a gamepad to test it"
	var parts: Array[String] = []
	for b in JOY_BUTTON_SDL_MAX:
		if Input.is_joy_button_pressed(device, b as JoyButton):
			parts.append(InputSettings.pad_text("b%d" % b).trim_prefix("Pad "))
	for a in PAD_AXIS_NAMES.size():
		var v := Input.get_joy_axis(device, a as JoyAxis)
		if absf(v) >= PAD_AXIS_THRESHOLD:
			parts.append("%s %+.2f" % [PAD_AXIS_NAMES[a], v])
	return "Press a button or move a stick" if parts.is_empty() else ", ".join(parts)

func _first_pad() -> int:
	var pads: Array[int] = []
	pads.assign(Input.get_connected_joypads())
	return pads[0] if not pads.is_empty() else -1

func _refresh_gamepad() -> void:
	var pads: Array[int] = []
	pads.assign(Input.get_connected_joypads())
	_pad_status.text = gamepad_status_text(pads)
	_pad_test.text = pad_test_text(pads[0] if not pads.is_empty() else -1)
	_rumble_test_button.disabled = pads.is_empty()

func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_refresh_gamepad()

## Short pulse on the first pad, scaled by the saved rumble switch and strength.
func _on_rumble_test() -> void:
	var device := _first_pad()
	if device < 0:
		_status.text = NO_PAD_TEXT
		return
	if not GameSettings.rumble_enabled() or GameSettings.rumble_percent() <= 0:
		_status.text = "Rumble is off"
		return
	var k := float(GameSettings.rumble_percent()) / 100.0
	Input.start_joy_vibration(device, 0.6 * k, 0.8 * k, 0.4)
	_status.text = "Rumble test sent"

func _build_bindings(list: Node) -> void:
	var body := _card(list, &"keyboard", "Key bindings")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", CELL_GAP)
	body.add_child(columns)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for col: VBoxContainer in [left, right]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		columns.add_child(col)
	# Groups keep their order and go to whichever column is shorter so the two stay even.
	var groups: Array[String] = []
	var members: Dictionary = {}
	for a in InputSettings.ACTIONS:
		var wanted := String(KEY_GROUPS.get(a[0], "Other"))
		if not members.has(wanted):
			members[wanted] = []
			groups.append(wanted)
		(members[wanted] as Array).append(a)
	var left_rows := 0
	var right_rows := 0
	for g in groups:
		var into_left := left_rows <= right_rows
		var col := left if into_left else right
		var count: int = (members[g] as Array).size()
		_add_group_head(col, g)
		for a in members[g]:
			_add_row(col, a[0], a[1])
		if into_left:
			left_rows += count
		else:
			right_rows += count

func _add_group_head(parent: Node, group: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var head := Label.new()
	head.text = AshUiTheme.spaced(group)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", AshUiTheme.EMBER)
	row.add_child(head)
	for pair in [[&"keyboard", KEY_WIDTH], [&"gamepad", PAD_WIDTH]]:
		var holder := CenterContainer.new()
		holder.custom_minimum_size = Vector2(float(pair[1]), 0)
		holder.add_child(AshIcon.make(pair[0], 18.0, AshUiTheme.MUTED))
		row.add_child(holder)

func _build_howto(list: Node) -> void:
	var body := _card(list, &"book", "How to play")
	_howto_head = body.get_node("Head") as Control
	_howto_grid = _grid(body, HOWTO_COLUMNS)
	_howto_grid.add_theme_constant_override("h_separation", 10)

# ------------------------------------------------------------------ controls

func _add_button(parent: Node, text: String, cb: Callable, kind: StringName = &"") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	b.focus_mode = Control.FOCUS_ALL
	AshStatWidgets.style_action_button(b, 17)
	if kind != &"":
		AshStatWidgets.icon_button(b, kind, 20.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	_focusables.append(b)
	return b

func _pct_label(value: int) -> Label:
	var pct := AshStatWidgets.label("%d%%" % value, 15, AshUiTheme.INK)
	pct.custom_minimum_size = Vector2(PCT_WIDTH, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pct

func _make_slider(value: int, step: int) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = step
	s.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_ALL
	s.value = value
	_focusables.append(s)
	return s

## Volume slider bound to AudioSettings (0..100 %), saved on change.
func _add_volume(row: HBoxContainer, bus: StringName) -> HSlider:
	var s := _make_slider(int(roundf(AudioSettings.get_volume(bus) * 100.0)), 5)
	row.add_child(s)
	var pct := _pct_label(int(s.value))
	row.add_child(pct)
	s.value_changed.connect(func(v: float) -> void:
		AudioSettings.set_volume(bus, v / 100.0)
		pct.text = "%d%%" % int(v))
	return s

## 0..100 % slider; `on_change` gets the new value (saved by the caller's setter).
func _add_slider(row: HBoxContainer, value: int, on_change: Callable, step: int) -> HSlider:
	var s := _make_slider(value, step)
	row.add_child(s)
	var pct := _pct_label(value)
	row.add_child(pct)
	s.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		pct.text = "%d%%" % int(v))
	return s

func _add_option(row: HBoxContainer) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.focus_mode = Control.FOCUS_ALL
	row.add_child(o)
	_focusables.append(o)
	return o

## Segmented pill group (one focusable button per choice); `on_pick` gets the chosen index.
func _add_segmented(row: HBoxContainer, names: Array[String], on_pick: Callable) -> Array[Button]:
	var group := HBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation", 0)
	row.add_child(group)
	var buttons: Array[Button] = []
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, ROW_HEIGHT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_ALL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_color_override("font_pressed_color", AshUiTheme.INK)
		b.add_theme_color_override("font_hover_pressed_color", AshUiTheme.INK)
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(state, _segment_style(state, i, names.size()))
		# The lit segment is always the picked one: keyboard confirm emits `pressed` without toggling,
		# and a toggle button pressed again would switch itself off.
		b.pressed.connect(func() -> void:
			on_pick.call(i)
			for j in buttons.size():
				buttons[j].set_pressed_no_signal(j == i))
		group.add_child(b)
		buttons.append(b)
		_focusables.append(b)
	return buttons

func _segment_style(state: String, index: int, count: int) -> StyleBoxFlat:
	var s := AshStatWidgets.chip_style()
	s.set_corner_radius_all(0)
	s.corner_radius_top_left = AshStatWidgets.CHIP_RADIUS if index == 0 else 0
	s.corner_radius_bottom_left = s.corner_radius_top_left
	s.corner_radius_top_right = AshStatWidgets.CHIP_RADIUS if index == count - 1 else 0
	s.corner_radius_bottom_right = s.corner_radius_top_right
	s.content_margin_top = 2.0
	s.content_margin_bottom = 2.0
	s.set_border_width_all(1)
	if state == "pressed" or state == "hover_pressed":
		s.bg_color = Color(0.5, 0.22, 0.15)
		s.border_color = AshUiTheme.EMBER
	elif state == "hover" or state == "focus":
		s.bg_color = Color(0.2, 0.11, 0.1)
		s.border_color = AshUiTheme.EMBER
	return s

## ON/OFF pill switch: text on one side, knob on the other. State lives in meta "on"; `_set_switch` redraws it.
func _add_switch(row: HBoxContainer, on_press: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = SWITCH_SIZE
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 13)
	var knob := Control.new()
	knob.name = "Knob"
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	knob.draw.connect(_draw_knob.bind(b, knob))
	b.add_child(knob)
	b.pressed.connect(on_press)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(b)
	_focusables.append(b)
	_set_switch(b, false)
	return b

func _set_switch(b: Button, on: bool) -> void:
	b.set_meta("on", on)
	b.text = "ON" if on else "OFF"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_RIGHT
	b.add_theme_color_override("font_color", AshUiTheme.INK if on else AshUiTheme.MUTED)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _switch_style(state, on))
	var knob := b.get_node_or_null("Knob") as Control
	if knob != null:
		knob.queue_redraw()

func _switch_style(state: String, on: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(int(SWITCH_SIZE.y * 0.5))
	s.set_border_width_all(1)
	s.content_margin_left = SWITCH_PAD
	s.content_margin_right = SWITCH_PAD
	s.content_margin_top = 0.0
	s.content_margin_bottom = 0.0
	s.bg_color = Color(0.5, 0.22, 0.15) if on else Color(0.1, 0.08, 0.09)
	s.border_color = AshUiTheme.EMBER if on else AshUiTheme.PANEL_EDGE
	if state == "hover":
		s.bg_color = s.bg_color.lightened(0.15)
	elif state == "focus":
		s.border_color = AshUiTheme.GOLD
		s.set_border_width_all(2)
	return s

func _draw_knob(b: Button, knob: Control) -> void:
	var on: bool = bool(b.get_meta("on", false))
	var d := knob.size.y - SWITCH_KNOB_INSET * 2.0
	var x := knob.size.x - SWITCH_KNOB_INSET - d * 0.5 if on else SWITCH_KNOB_INSET + d * 0.5
	knob.draw_circle(Vector2(x, knob.size.y * 0.5), d * 0.5, AshUiTheme.INK if on else AshUiTheme.MUTED)

func _add_row(parent: Node, action: String, friendly: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var name_label := Label.new()
	name_label.text = friendly
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.add_theme_color_override("font_color", AshUiTheme.INK)
	row.add_child(name_label)
	var btn := _add_cap(row, KEY_WIDTH, _start_listening.bind(action), "Click, then press a key")
	var pad_btn := _add_cap(row, PAD_WIDTH, _start_listening.bind(action, true), "Click, then press a gamepad button")
	_rows[action] = {"button": btn, "pad_button": pad_btn}

## Rebind button drawn as a key cap; its text is the current binding.
func _add_cap(row: Node, width: float, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(width, ROW_HEIGHT - 4.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = tip
	b.clip_text = true
	AshStatWidgets.style_keycap_button(b, 15)
	b.pressed.connect(cb)
	row.add_child(b)
	_focusables.append(b)
	return b

## Leaving the screen any way (Back, resume, scene change, quit) without Keep reverts.
func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()) or what == NOTIFICATION_EXIT_TREE:
		if is_confirming():
			_on_revert()

func is_listening() -> bool:
	return _listening_action != ""

func open() -> void:
	visible = true
	_listening_action = ""
	_status.text = ""
	refresh()
	_focus_first.call_deferred()

## Focus the first control and show the top of the list (follow_focus would otherwise leave it scrolled mid-way).
func _focus_first() -> void:
	_scroll.follow_focus = false
	_focusables[0].grab_focus()
	_scroll.scroll_vertical = 0
	await get_tree().process_frame
	_scroll.scroll_vertical = 0
	_scroll.follow_focus = true

func close() -> void:
	_listening_action = ""
	credits.visible = false
	visible = false
	closed.emit()

func refresh() -> void:
	for action in _rows:
		var r: Dictionary = _rows[action]
		var key_wait: bool = action == _listening_action and not _listening_pad
		var pad_wait: bool = action == _listening_action and _listening_pad
		var key_text := InputSettings.get_binding_text(action)
		(r["button"] as Button).text = "..." if key_wait else (DASH if key_text.begins_with("(") else key_text)
		var pad_text := InputSettings.get_pad_text(action).trim_prefix("Pad ")
		var pad_button := r["pad_button"] as Button
		pad_button.text = "..." if pad_wait else (DASH if pad_text.begins_with("(") else pad_text)
		pad_button.disabled = not InputSettings.is_pad_rebindable(action)
	_moved_note.text = "\n".join(InputSettings.moved_notes())
	_moved_note.visible = not _moved_note.text.is_empty()
	_refresh_difficulty()
	_refresh_display()
	_refresh_show_fps()
	shake_slider.set_value_no_signal(GameSettings.shake_percent())
	for i in _effects_buttons.size():
		_effects_buttons[i].set_pressed_no_signal(i == GameSettings.effects_level())
	_set_switch(_numbers_button, GameSettings.damage_numbers_enabled())
	_set_switch(_rumble_button, GameSettings.rumble_enabled())
	_rumble_slider.set_value_no_signal(GameSettings.rumble_percent())
	_refresh_gamepad()
	_rebuild_howto()

## Cheat-sheet tiles (icon, key caps, short caption); rebuilt on refresh so the caps follow rebinds.
func _rebuild_howto() -> void:
	for child in _howto_grid.get_children():
		_howto_grid.remove_child(child)
		child.free()
	_howto_head.tooltip_text = how_to_text()
	for tile: Array in CHEAT_SHEET:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", AshStatWidgets.chip_style())
		_howto_grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		var icon := AshIcon.make(tile[0], 26.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)
		var caps := HBoxContainer.new()
		caps.add_theme_constant_override("separation", 4)
		if not (tile[2] as Array).is_empty():
			col.add_child(caps)
		if String(tile[1]) != "":
			var lead := AshStatWidgets.label(String(tile[1]), 12, AshUiTheme.MUTED)
			lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			caps.add_child(lead)
		for action in tile[2]:
			caps.add_child(AshStatWidgets.keycap(InputSettings.get_binding_text(action), 13))
		var caption := AshStatWidgets.label(String(tile[3]), 13, AshUiTheme.MUTED)
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.custom_minimum_size = Vector2(120.0, 0)
		col.add_child(caption)
		if (tile[2] as Array).is_empty():
			caps.free()

static func how_to_text() -> String:
	var j := InputSettings.get_binding_text("attack")
	var k := InputSettings.get_binding_text("heavy_attack")
	var f := InputSettings.get_binding_text("dodge")
	var l := InputSettings.get_binding_text("guard")
	return "\n".join([
		"Light chain: %s %s %s." % [j, j, j],
		"%s heavy attack, after a light or from neutral." % k,
		"%s dodge. Attack during or right after a dodge = dash attack." % f,
		"%s jump (tap = hop, hold = full jump; one jump). Attack, slam and the air chain work in the air." % InputSettings.get_binding_text("jump"),
		"Hold %s to guard (you auto-face the enemy)." % l,
		"Watch the enemy swing. Tap %s just before impact for a perfect guard." % l,
		"Press %s just before the enemy strike lands for True Issen. Roll earlier to dodge." % f,
		"After a perfect guard, press %s quickly = Deflect Issen counter." % j,
		"Read reach from the attacker's stance. Dodge or Issen the elite's spinning sweep.",
		"Elites have a posture bar: fill it to BREAK them; an Issen on a broken elite executes it.",
		"WEAPONS: you carry 2 (pick them in Pause > Loadout). %s switches instantly; switching right after a hit keeps the combo going." % InputSettings.get_binding_text("weapon_switch"),
		"SKILLS: %s and %s (gamepad: right stick left / right) use the weapon's two skills. Each has its own cooldown, which runs on while the weapon is put away." % [InputSettings.get_binding_text("skill_1"), InputSettings.get_binding_text("skill_2")],
		"MOON: hold %s to charge (3 levels). Ember & Rime: fire burns, ice chills, mixing them shatters. Mars: neutral %s grapples (pulls grunts in, pulls you to elites)." % [k, k],
		"CHARACTERS: %s uses Kagari's Sigil Ward to slow enemies. Her perfect guards heal. Kane has no active ability; his execution slow-motion lasts longer." % InputSettings.get_binding_text("character_ability"),
		"In Morthis, press %s to stop time in a circle. Press again while it holds to pull one target inside." % InputSettings.get_binding_text("character_ability"),
		"Tap %s to heal with souls. Hold during Kagari’s recharge to give her the souls instead." % InputSettings.get_binding_text("absorb_souls"),
		"Esc pauses.",
	])


func _start_listening(action: String, pad := false) -> void:
	_listening_action = action
	_listening_pad = pad
	_status.text = "Press a %s for %s (Esc cancels)" % ["gamepad button" if pad else "key", InputSettings.friendly_name(action)]
	refresh()

func _on_reset() -> void:
	InputSettings.reset_to_defaults()
	_listening_action = ""
	_status.text = "Bindings reset to defaults"
	refresh()

## Fill the option buttons from saved settings.
func _refresh_display() -> void:
	var d := GameSettings.get_display()
	_mode_opt.select(int(d["window_mode"]))
	_res_opt.clear()
	var native := GameSettings.screen_size()
	var sel := 0
	var cur: Variant = GameSettings.resolution()
	var i := 0
	for r in GameSettings.available_resolutions():
		_res_opt.add_item(GameSettings.resolution_text(r))
		if cur is Vector2i and cur == r:
			sel = i
		i += 1
	_res_opt.add_item("Native (%s)" % GameSettings.resolution_text(native))
	if cur is String:
		sel = i
	_res_opt.select(sel)
	_scale_opt.set_item_text(0, auto_scale_text())
	_scale_opt.select(GameSettings.RENDER_SCALES.find(float(d["render_scale"])) + 1)  # Auto is not in the list: item 0
	_set_switch(_vsync_switch, bool(d["vsync"]))
	_fps_opt.select(maxi(GameSettings.FPS_OPTIONS.find(int(d["max_fps"])), 0))
	_update_res_enabled()
	_render_label.text = GameSettings.rendering_text()

## "Auto (85%)": the step Auto uses at this window size and Effects level.
static func auto_scale_text() -> String:
	return "Auto (%d%%)" % roundi(GameSettings.auto_scale() * 100.0)

## An Effects or window change restarts Auto while the screen is open; keep the shown step true.
func _refresh_auto_scale() -> void:
	var text := auto_scale_text()
	if _scale_opt.get_item_text(0) == text:
		return
	_scale_opt.set_item_text(0, text)
	_render_label.text = GameSettings.rendering_text()

func _update_res_enabled() -> void:
	_res_opt.disabled = _mode_opt.selected != GameSettings.MODE_WINDOWED

## Display dictionary described by the option buttons' current selection.
func pending_display() -> Dictionary:
	var res := GameSettings.NATIVE
	var fixed := GameSettings.available_resolutions()
	if _res_opt.selected < fixed.size():
		res = GameSettings.resolution_text(fixed[_res_opt.selected])
	return {
		"window_mode": _mode_opt.selected,
		"resolution": res,
		"render_scale": GameSettings.SCALE_AUTO if _scale_opt.selected == 0 else GameSettings.RENDER_SCALES[_scale_opt.selected - 1],
		"vsync": bool(_vsync_switch.get_meta("on", false)),
		"max_fps": GameSettings.FPS_OPTIONS[_fps_opt.selected],
	}

func _on_apply_display() -> void:
	var before := GameSettings.get_display()
	var after := pending_display()
	var window_changed: bool = before["window_mode"] != after["window_mode"] or (after["window_mode"] == GameSettings.MODE_WINDOWED and before["resolution"] != after["resolution"])
	if window_changed or is_confirming():
		GameSettings.preview_display(after) # saved only by Keep
	else:
		GameSettings.set_display(after)
	if window_changed:
		if not is_confirming():
			_previous_display = before # the last kept settings, not an earlier unkept Apply
		_confirm_left = CONFIRM_SECONDS
		_confirm_box.visible = true
		_update_confirm_text()
		_keep_button.grab_focus.call_deferred()
	_status.text = "Display settings applied"
	_refresh_display()

func _update_confirm_text() -> void:
	_confirm_label.text = "Keep these settings? Reverting in %d s" % ceili(_confirm_left)

func is_confirming() -> bool:
	return _confirm_left > 0.0

func _end_confirm() -> void:
	_confirm_left = 0.0
	_confirm_box.visible = false
	if _apply_button.is_visible_in_tree():
		_apply_button.grab_focus()

func _on_keep() -> void:
	GameSettings.keep_display()
	_status.text = "Display settings kept"
	_end_confirm()

func _on_revert() -> void:
	GameSettings.set_display(_previous_display)
	_status.text = "Display settings reverted"
	_end_confirm()
	_refresh_display()

func _process(delta: float) -> void:
	if visible:
		_pad_test.text = pad_test_text(_first_pad())
		_refresh_auto_scale()
	if _confirm_left > 0.0:
		_confirm_left -= delta
		if _confirm_left <= 0.0:
			_on_revert()
		else:
			_update_confirm_text()

func _toggle_numbers() -> void:
	GameSettings.set_damage_numbers_enabled(not GameSettings.damage_numbers_enabled())
	refresh()

func _refresh_show_fps() -> void:
	_set_switch(_show_fps_button, GameSettings.show_fps_enabled())

func _toggle_show_fps() -> void:
	GameSettings.set_show_fps_enabled(not GameSettings.show_fps_enabled())
	_refresh_show_fps()

func _toggle_rumble() -> void:
	GameSettings.set_rumble_enabled(not GameSettings.rumble_enabled())
	refresh()

## Apply a captured key to the action being rebound (also used by tests). A key that another
## action already uses or Quick Help reserves is rejected with an inline message.
func apply_rebind(keycode: int) -> void:
	var action := _listening_action
	_listening_action = ""
	_listening_pad = false
	var key_name := OS.get_keycode_string(keycode)
	var owner := InputSettings.set_binding(action, keycode)
	if owner == InputSettings.QUICK_HELP_KEY_OWNER:
		_status.text = "%s is reserved for Quick Help" % key_name
	elif owner != "":
		_status.text = "%s is already bound to %s" % [key_name, InputSettings.friendly_name(owner)]
	else:
		_status.text = "%s is now %s" % [InputSettings.friendly_name(action), key_name]
	refresh()
	(_rows[action]["button"] as Button).grab_focus()

## Gamepad counterpart of apply_rebind().
func apply_pad_rebind(button: int) -> void:
	var action := _listening_action
	_listening_action = ""
	_listening_pad = false
	var pad_name := InputSettings.pad_text("b%d" % button)
	var owner := InputSettings.set_pad_binding(action, button)
	if owner != "":
		_status.text = "%s is already bound to %s" % [pad_name, InputSettings.friendly_name(owner)]
	else:
		_status.text = "%s is now %s" % [InputSettings.friendly_name(action), pad_name]
	refresh()
	(_rows[action]["pad_button"] as Button).grab_focus()

func _input(event: InputEvent) -> void:
	if visible and credits.visible:
		credits.handle_input(event)
		return
	if visible and is_listening() and _listening_pad and event is InputEventJoypadButton and event.pressed:
		apply_pad_rebind((event as InputEventJoypadButton).button_index)
		get_viewport().set_input_as_handled()
		return
	# Pad B: undo a pending change, stop waiting for a key, or leave the screen.
	if visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_confirming():
			_on_revert()
		elif is_listening():
			_listening_action = ""
			_status.text = "Rebind cancelled"
			refresh()
		else:
			close()
		return
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if is_confirming() and key.keycode == KEY_ESCAPE:
		_on_revert()
		get_viewport().set_input_as_handled()
		return
	if is_listening():
		if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			_listening_action = ""
			_listening_pad = false
			_status.text = "Rebind cancelled"
			refresh()
		else:
			var kc: int = key.physical_keycode if key.physical_keycode != 0 else key.keycode
			if kc != 0 and not _listening_pad:
				apply_rebind(kc)
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
		return
	var dir := InputSettings.nav_direction(event)
	var focused := get_viewport().gui_get_focus_owner()
	var idx := _focusables.find(focused)
	if dir != 0 and not event.is_action_pressed("ui_up") and not event.is_action_pressed("ui_down"):
		var n := _focusables.size()
		var j := maxi(idx, 0)
		for _t in n:
			j = (j + dir + n) % n
			var c := _focusables[j]
			if c.is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
				c.grab_focus()
				break
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack") and focused is OptionButton and idx >= 0:
		(focused as OptionButton).show_popup()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack") and focused is Button and idx >= 0:
		(focused as Button).pressed.emit()
		get_viewport().set_input_as_handled()
