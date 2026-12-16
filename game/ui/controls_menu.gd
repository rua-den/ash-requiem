class_name ControlsMenu
extends Control
## Controls / settings screen: view and rebind keys, how to play, display options,
## camera shake / effects / damage numbers. Built in code. Emits `closed` when the player goes back.

signal closed

var _rows: Dictionary = {}  # action -> {key: Label, button: Button}
var _focusables: Array[Control] = []
var _status: Label
var _howto: Label
var _mode_opt: OptionButton
var _res_opt: OptionButton
var _scale_opt: OptionButton
var _vsync_opt: OptionButton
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
const CONFIRM_SECONDS := 10.0
var shake_slider: HSlider
var _effects_opt: OptionButton
var _numbers_button: Button
var _rumble_button: Button
var _rumble_slider: HSlider
var _reset_button: Button
var _back_button: Button
var _listening_action := ""
var _listening_pad := false
## Both the Rebind and the Pad button; equal width so neither reads as clipped next to the scrollbar.
const BIND_BUTTON_WIDTH := 110.0

## Sub-headings inside "Key bindings" so the main keys are found at a glance (rows keep InputSettings.ACTIONS order).
const KEY_GROUPS := {
	"move_up": "Movement", "move_down": "Movement", "move_left": "Movement", "move_right": "Movement",
	"attack": "Combat", "heavy_attack": "Combat", "jump": "Combat", "launcher": "Combat", "slam": "Combat",
	"dodge": "Combat", "guard": "Combat", "weapon_switch": "Combat", "character_ability": "Combat", "absorb_souls": "Combat",
	"target_lock": "Targeting", "target_switch": "Targeting",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = AshUiTheme.make_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.03, 0.04, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var outer := VBoxContainer.new()
	outer.custom_minimum_size = Vector2(700, 0)
	outer.add_theme_constant_override("separation", 8)
	center.add_child(outer)
	var title := Label.new()
	title.text = "C O N T R O L S   &   S E T T I N G S"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	outer.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	outer.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	_section(list, "Visuals & Motion")
	shake_slider = _add_slider(list, "Camera shake", GameSettings.shake_percent(), func(v: float) -> void: GameSettings.set_shake_percent(int(v)))
	_effects_opt = _add_option(list, "Effects intensity")
	for n in GameSettings.EFFECTS_NAMES:
		_effects_opt.add_item(n)
	_effects_opt.item_selected.connect(func(i: int) -> void: GameSettings.set_effects_level(i))
	_numbers_button = _add_button(list, "", _toggle_numbers)
	_rumble_button = _add_button(list, "", _toggle_rumble)
	_rumble_slider = _add_slider(list, "Rumble intensity", GameSettings.rumble_percent(), func(v: float) -> void: GameSettings.set_rumble_percent(int(v)))

	_section(list, "Display")
	_show_fps_button = _add_button(list, "", _toggle_show_fps)
	_show_fps_button.name = "ShowFps"
	_mode_opt = _add_option(list, "Window mode")
	for n in GameSettings.MODE_NAMES:
		_mode_opt.add_item(n)
	_res_opt = _add_option(list, "Resolution (windowed)")
	_scale_opt = _add_option(list, "3D render scale")
	for sc in GameSettings.RENDER_SCALES:
		_scale_opt.add_item("%d%%" % roundi(sc * 100.0))
	_vsync_opt = _add_option(list, "VSync")
	_vsync_opt.add_item("On")
	_vsync_opt.add_item("Off")
	_fps_opt = _add_option(list, "Max FPS")
	for f in GameSettings.FPS_OPTIONS:
		_fps_opt.add_item("Unlimited" if f == 0 else str(f))
	_mode_opt.item_selected.connect(func(_i: int) -> void: _update_res_enabled())
	_apply_button = _add_button(list, "Apply display settings", _on_apply_display)
	_render_label = Label.new()
	_render_label.modulate = AshUiTheme.MUTED
	list.add_child(_render_label)
	_confirm_box = HBoxContainer.new()
	_confirm_box.add_theme_constant_override("separation", 10)
	_confirm_box.visible = false
	list.add_child(_confirm_box)
	_confirm_label = Label.new()
	_confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_box.add_child(_confirm_label)
	_keep_button = _add_button(_confirm_box, "Keep", _on_keep)
	_revert_button = _add_button(_confirm_box, "Revert", _on_revert)

	_section(list, "Key bindings")
	_add_column_heads(list)
	var group := ""
	for a in InputSettings.ACTIONS:
		var wanted := String(KEY_GROUPS.get(a[0], "Other"))
		if wanted != group:
			group = wanted
			var head := Label.new()
			head.text = AshUiTheme.spaced(group)
			head.add_theme_font_size_override("font_size", 12)
			head.add_theme_color_override("font_color", AshUiTheme.EMBER)
			list.add_child(head)
		_add_row(list, a[0], a[1])

	_section(list, "Audio")
	for bus in [["master", "Master volume"], ["music", "Music"], ["sfx", "Sound effects"]]:
		_add_volume(list, StringName(bus[0]), bus[1])

	_section(list, "How to play")
	_howto = Label.new()
	_howto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_howto.custom_minimum_size = Vector2(580, 0)
	list.add_child(_howto)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.modulate = AshUiTheme.GOLD
	outer.add_child(_status)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	outer.add_child(bottom)
	_reset_button = _add_button(bottom, "Reset to defaults", _on_reset)
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_button = _add_button(bottom, "Back", close)
	_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh()

func _section(parent: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.modulate = AshUiTheme.EMBER
	parent.add_child(l)

func _add_button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 36)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	parent.add_child(b)
	_focusables.append(b)
	return b

## Volume slider bound to AudioSettings (0..100 %), saved on change.
func _add_volume(parent: Node, bus: StringName, label: String) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.custom_minimum_size = Vector2(0, 32)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_ALL
	s.value = roundf(AudioSettings.get_volume(bus) * 100.0)
	row.add_child(s)
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(52, 0)
	pct.text = "%d%%" % int(s.value)
	row.add_child(pct)
	s.value_changed.connect(func(v: float) -> void:
		AudioSettings.set_volume(bus, v / 100.0)
		pct.text = "%d%%" % int(v))
	_focusables.append(s)
	return s

## 0..100 % slider; `on_change` gets the new value (saved by the caller's setter).
func _add_slider(parent: Node, label: String, value: int, on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 10
	s.custom_minimum_size = Vector2(0, 32)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_ALL
	s.value = value
	row.add_child(s)
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(52, 0)
	pct.text = "%d%%" % value
	row.add_child(pct)
	s.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		pct.text = "%d%%" % int(v))
	_focusables.append(s)
	return s

func _add_option(parent: Node, label: String) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(0, 36)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.focus_mode = Control.FOCUS_ALL
	row.add_child(o)
	_focusables.append(o)
	return o

func _add_row(parent: Node, action: String, friendly: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var name_label := Label.new()
	name_label.text = friendly
	name_label.custom_minimum_size = Vector2(190, 0)
	row.add_child(name_label)
	var key_label := Label.new()
	key_label.custom_minimum_size = Vector2(70, 0)
	row.add_child(key_label)
	var btn := _add_button(row, "Rebind", _start_listening.bind(action))
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.x = BIND_BUTTON_WIDTH
	var pad_label := Label.new()
	pad_label.custom_minimum_size = Vector2(120, 0)
	pad_label.modulate = AshUiTheme.MUTED
	row.add_child(pad_label)
	var pad_btn := _add_button(row, "Pad", _start_listening.bind(action, true))
	pad_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad_btn.custom_minimum_size.x = BIND_BUTTON_WIDTH
	_rows[action] = {"key": key_label, "button": btn, "pad": pad_label, "pad_button": pad_btn}

## Column captions above the binding rows; the spacers copy the row's column widths so the captions line up.
func _add_column_heads(parent: Node) -> void:
	var row := HBoxContainer.new()
	row.name = "ColumnHeads"
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for col in [["", 190.0, false], ["KEY", 70.0, false], ["", BIND_BUTTON_WIDTH, true], ["PAD", 120.0, false], ["", BIND_BUTTON_WIDTH, true]]:
		var l := Label.new()
		l.text = String(col[0])
		l.custom_minimum_size = Vector2(float(col[1]), 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL if col[2] else Control.SIZE_FILL
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", AshUiTheme.MUTED)
		row.add_child(l)

func is_listening() -> bool:
	return _listening_action != ""

func open() -> void:
	visible = true
	_listening_action = ""
	_status.text = ""
	refresh()
	_focusables[0].grab_focus.call_deferred()

func close() -> void:
	_listening_action = ""
	visible = false
	closed.emit()

func refresh() -> void:
	for action in _rows:
		var r: Dictionary = _rows[action]
		(r["key"] as Label).text = InputSettings.get_binding_text(action)
		var key_wait: bool = action == _listening_action and not _listening_pad
		var pad_wait: bool = action == _listening_action and _listening_pad
		(r["button"] as Button).text = "Press a key..." if key_wait else "Rebind"
		(r["pad"] as Label).text = InputSettings.get_pad_text(action)
		var pad_button := r["pad_button"] as Button
		pad_button.text = "Press..." if pad_wait else "Pad"
		pad_button.disabled = not InputSettings.is_pad_rebindable(action)
	_refresh_display()
	_refresh_show_fps()
	shake_slider.set_value_no_signal(GameSettings.shake_percent())
	_effects_opt.select(GameSettings.effects_level())
	_numbers_button.text = "Damage numbers: %s (click to change)" % ("On" if GameSettings.damage_numbers_enabled() else "Off")
	_rumble_button.text = "Gamepad rumble: %s (click to change)" % ("On" if GameSettings.rumble_enabled() else "Off")
	_rumble_slider.set_value_no_signal(GameSettings.rumble_percent())
	_howto.text = how_to_text()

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
		"Tap %s as the ground warning gains a gold double edge for a perfect guard that staggers the enemy." % l,
		"ISSEN: press %s at the gold edge for a True Issen counter. Roll out of the warning earlier for an ordinary dodge." % f,
		"After a perfect guard, press %s quickly = Deflect Issen counter." % j,
		"The outlined ground warning marks the strike area. A pulsing red-and-white ring with !! marks an unblockable strike. Dodge or Issen it.",
		"Elites have a posture bar: fill it to BREAK them; an Issen on a broken elite executes it.",
		"WEAPONS: you carry 2 (pick them in Pause > Loadout). %s switches instantly; switching right after a hit keeps the combo going." % InputSettings.get_binding_text("weapon_switch"),
		"Radiant Fists: hold %s to charge (3 levels). Ember & Rime: fire burns, ice chills, mixing them shatters. Gravechain: neutral %s grapples (pulls grunts in, pulls you to elites)." % [k, k],
		"CHARACTERS: %s uses Kagari's Sigil Ward to slow enemies. Her perfect guards heal. Kane has no active ability; his execution slow-motion lasts longer." % InputSettings.get_binding_text("character_ability"),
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
	_scale_opt.select(maxi(GameSettings.RENDER_SCALES.find(float(d["render_scale"])), 0))
	_vsync_opt.select(0 if bool(d["vsync"]) else 1)
	_fps_opt.select(maxi(GameSettings.FPS_OPTIONS.find(int(d["max_fps"])), 0))
	_update_res_enabled()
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
		"render_scale": GameSettings.RENDER_SCALES[_scale_opt.selected],
		"vsync": _vsync_opt.selected == 0,
		"max_fps": GameSettings.FPS_OPTIONS[_fps_opt.selected],
	}

func _on_apply_display() -> void:
	var before := GameSettings.get_display()
	var after := pending_display()
	GameSettings.set_display(after)
	var window_changed: bool = before["window_mode"] != after["window_mode"] or (after["window_mode"] == GameSettings.MODE_WINDOWED and before["resolution"] != after["resolution"])
	if window_changed:
		_previous_display = before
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
	_apply_button.grab_focus()

func _on_keep() -> void:
	_status.text = "Display settings kept"
	_end_confirm()

func _on_revert() -> void:
	GameSettings.set_display(_previous_display)
	_status.text = "Display settings reverted"
	_end_confirm()
	_refresh_display()

func _process(delta: float) -> void:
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
	_show_fps_button.text = "Show FPS: %s" % ("On" if GameSettings.show_fps_enabled() else "Off")

func _toggle_show_fps() -> void:
	GameSettings.set_show_fps_enabled(not GameSettings.show_fps_enabled())
	_refresh_show_fps()

func _toggle_rumble() -> void:
	GameSettings.set_rumble_enabled(not GameSettings.rumble_enabled())
	refresh()

## Apply a captured key to the action being rebound (also used by tests). A key that another
## action already uses is rejected with an inline message; nothing changes.
func apply_rebind(keycode: int) -> void:
	var action := _listening_action
	_listening_action = ""
	_listening_pad = false
	var key_name := OS.get_keycode_string(keycode)
	var owner := InputSettings.set_binding(action, keycode)
	if owner != "":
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
	if visible and is_listening() and _listening_pad and event is InputEventJoypadButton and event.pressed:
		apply_pad_rebind((event as InputEventJoypadButton).button_index)
		get_viewport().set_input_as_handled()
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
