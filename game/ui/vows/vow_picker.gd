class_name VowPicker
extends Control
## Pre-run screen for normal combat: take up to three optional Vows, each a handicap that raises the
## end-of-run Cinder multiplier. Confirming stores the pick in VowRun; `closed` fires on Back. Same look as the loadout picker.
## Keyboard and gamepad: up / down moves, the attack or accept button toggles or confirms, cancel goes back.

signal confirmed(ids: Array)
signal closed

const ICON := preload("res://game/ui/icons/ash_icon.gd")
const PANEL_WIDTH := 560.0
const CARD_HEIGHT := 58.0
const CARD_ICON_SIZE := 30.0
const TOGGLE_SIZE := 28.0
const PIP_SIZE := 20.0
const OFF_RING := Color(0.45, 0.4, 0.4, 0.9)
const ON_FILL := Color(0.2, 0.1, 0.08, 0.85)
const ON_FILL_HOT := Color(0.3, 0.14, 0.1, 0.95)
const CHECK_INK := Color(0.07, 0.04, 0.04)
## Vow id -> glyph. A Vow with no entry gets a sword.
const VOW_ICONS: Dictionary = {
	&"hastened_dead": &"chevrons",
	&"fading_souls": &"clock",
	&"no_mercy": &"skull",
	&"early_elite": &"star",
	&"hard_guard": &"shield",
}

var selected: Array[StringName] = []
var _vow_buttons: Dictionary = {}
## Vow id -> {toggle: PanelContainer, check: Control, name: Label, chip: Label}.
var _cards: Dictionary = {}
var _pips: Array[Control] = []
var _begin: Button
var _back: Button
var _hint: Label
var _total: Label
var _detail: Label
var _buttons: Array[Button] = []

## Glyph shown for a Vow (also used by the results screen).
static func icon_for(id: StringName) -> StringName:
	return VOW_ICONS.get(id, &"sword")

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	var title := Label.new()
	title.text = "V O W S"
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for i in maxi(VowSet.shared().max_per_run, 0):
		var pip: Control = ICON.make(&"flame", PIP_SIZE)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(pip)
		_pips.append(pip)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", AshUiTheme.MUTED)
	box.add_child(_hint)
	for vow in VowSet.shared().vows:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, CARD_HEIGHT)
		b.focus_mode = Control.FOCUS_ALL
		b.accessibility_name = vow.display_name
		b.tooltip_text = vow.description
		AshUiTheme.style_button(b)
		b.pressed.connect(toggle.bind(vow.id))
		b.focus_entered.connect(_show_detail.bind(vow.id))
		b.mouse_entered.connect(_show_detail.bind(vow.id))
		box.add_child(b)
		_cards[vow.id] = _build_card(b, vow)
		_vow_buttons[vow.id] = b
		_buttons.append(b)
	_detail = Label.new()
	_detail.custom_minimum_size = Vector2(0, 26)
	_detail.add_theme_font_size_override("font_size", 16)
	_detail.add_theme_color_override("font_color", AshUiTheme.INK)
	box.add_child(_detail)
	var total_row := HBoxContainer.new()
	total_row.add_theme_constant_override("separation", 10)
	box.add_child(total_row)
	total_row.add_child(ICON.make(&"ember", 28.0, AshUiTheme.GOLD))
	_total = Label.new()
	_total.add_theme_font_size_override("font_size", 22)
	_total.add_theme_color_override("font_color", AshUiTheme.GOLD)
	total_row.add_child(_total)
	_begin = _action_button(box, "", &"play")
	_begin.pressed.connect(confirm)
	_back = _action_button(box, "BACK", &"back")
	_back.pressed.connect(_close)
	_buttons.append_array([_begin, _back])

## Row content of one Vow card: toggle, glyph, name and the "+0.10" Cinder chip.
func _build_card(button: Button, vow: Vow) -> Dictionary:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16.0
	row.offset_right = -16.0
	var toggle_ring := PanelContainer.new()
	toggle_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toggle_ring.custom_minimum_size = Vector2(TOGGLE_SIZE, TOGGLE_SIZE)
	toggle_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(toggle_ring)
	var check: Control = ICON.make(&"check", TOGGLE_SIZE - 8.0, CHECK_INK)
	toggle_ring.add_child(check)
	var glyph: Control = ICON.make(icon_for(vow.id), CARD_ICON_SIZE, AshUiTheme.EMBER)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var name_label := Label.new()
	name_label.text = vow.display_name.to_upper()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 22)
	row.add_child(name_label)
	var chip := Label.new()
	chip.text = "+%.2f" % vow.cinder_step
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_font_size_override("font_size", 18)
	chip.add_theme_color_override("font_color", AshUiTheme.GOLD)
	var chip_look := AshUiTheme.style(Color(AshUiTheme.GOLD.r, AshUiTheme.GOLD.g, AshUiTheme.GOLD.b, 0.14), AshUiTheme.GOLD, 1, 1)
	chip_look.set_corner_radius_all(12)
	chip_look.content_margin_left = 10.0
	chip_look.content_margin_right = 10.0
	chip_look.content_margin_top = 1.0
	chip_look.content_margin_bottom = 1.0
	chip.add_theme_stylebox_override("normal", chip_look)
	row.add_child(chip)
	return {"toggle": toggle_ring, "check": check, "name": name_label, "glyph": glyph}

func _action_button(parent: Node, text: String, kind: StringName) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(b)
	parent.add_child(b)
	var icon: Control = ICON.make(kind, 24.0, AshUiTheme.EMBER)
	b.add_child(icon)
	icon.anchor_left = 1.0
	icon.anchor_right = 1.0
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = -42.0
	icon.offset_right = -18.0
	icon.offset_top = -12.0
	icon.offset_bottom = 12.0
	return b

## Shows the screen with the previous pick (this session) preselected.
func open() -> void:
	selected.clear()
	for vow in VowSet.shared().pick(VowRun.picked):
		selected.append(vow.id)
	_refresh()
	if not VowSet.shared().vows.is_empty():
		_show_detail(VowSet.shared().vows[0].id)
	visible = true
	_begin.grab_focus()

func _close() -> void:
	visible = false
	closed.emit()

func is_selected(id: StringName) -> bool:
	return selected.has(id)

## Takes or drops one Vow. Taking a Vow beyond the run limit, or an unknown one, is refused (false).
func toggle(id: StringName) -> bool:
	if selected.has(id):
		selected.erase(id)
	elif VowSet.shared().find(id) == null or selected.size() >= VowSet.shared().max_per_run:
		_hint.text = "At most %d Vows per run. Drop one first." % VowSet.shared().max_per_run
		return false
	else:
		selected.append(id)
	_refresh()
	return true

## Cinder multiplier of the current pick (the same number the end-of-run bank uses).
func multiplier() -> float:
	return VowSet.shared().multiplier(VowSet.shared().pick(selected))

## Stores the pick in VowRun and emits `confirmed` with the ids.
func confirm() -> void:
	VowRun.set_picked(selected)
	var ids: Array = []
	for id in VowRun.picked:
		ids.append(String(id))
	visible = false
	confirmed.emit(ids)

func _refresh() -> void:
	var set := VowSet.shared()
	for vow in set.vows:
		var b := _vow_buttons[vow.id] as Button
		var on := selected.has(vow.id)
		_style_card(b, on)
		var card: Dictionary = _cards[vow.id]
		var ring := StyleBoxFlat.new()
		ring.set_corner_radius_all(int(TOGGLE_SIZE * 0.5))
		ring.set_border_width_all(2)
		ring.border_color = AshUiTheme.EMBER if on else OFF_RING
		ring.bg_color = AshUiTheme.EMBER if on else Color(0.0, 0.0, 0.0, 0.25)
		ring.set_content_margin_all(3.0)
		(card["toggle"] as PanelContainer).add_theme_stylebox_override("panel", ring)
		(card["check"] as Control).modulate.a = 1.0 if on else 0.0
		(card["name"] as Label).add_theme_color_override("font_color", AshUiTheme.INK if on else AshUiTheme.MUTED)
		(card["glyph"] as Control).set("tint", AshUiTheme.EMBER if on else Color(AshUiTheme.MUTED, 0.7))
	for i in _pips.size():
		_pips[i].set("tint", AshUiTheme.EMBER if i < selected.size() else Color(0.3, 0.26, 0.27, 0.8))
	_total.text = "CINDERS  x%.2f      %d / %d VOWS" % [multiplier(), selected.size(), set.max_per_run]
	_begin.text = "BEGIN RUN" if selected.is_empty() else "BEGIN RUN WITH %d %s" % [selected.size(), "VOW" if selected.size() == 1 else "VOWS"]
	_hint.text = "Optional. A harder run pays more Cinders."
	_hint.tooltip_text = "Vows only make the run harder; each raises the Cinders you bank at the end (never above x%.2f)." % set.multiplier_cap

## Selected cards glow ember; the rest keep the plain button look.
func _style_card(b: Button, on: bool) -> void:
	AshUiTheme.style_button(b)
	if not on:
		return
	b.add_theme_stylebox_override("normal", AshUiTheme.style(ON_FILL, AshUiTheme.EMBER, 4, 1))
	for state in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(state, AshUiTheme.style(ON_FILL_HOT, AshUiTheme.INK if state == "focus" else AshUiTheme.EMBER, 4, 1))

func _show_detail(id: StringName) -> void:
	var vow := VowSet.shared().find(id)
	_detail.text = vow.description if vow != null else ""

func _input(event: InputEvent) -> void:
	if not visible or event is InputEventMouse:
		return
	var viewport := get_viewport()
	var focus := viewport.gui_get_focus_owner() as Button
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		viewport.set_input_as_handled()
		_close()
		return
	if focus != null and InputSettings.nav_direction(event) != 0:
		_buttons[(maxi(_buttons.find(focus), 0) + InputSettings.nav_direction(event) + _buttons.size()) % _buttons.size()].grab_focus()
	elif focus != null and InputSettings.is_accept(event) and not focus.disabled:
		viewport.set_input_as_handled()  # Begin may remove this scene synchronously.
		focus.pressed.emit()
		return
	elif not ((event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed()):
		return
	viewport.set_input_as_handled()  # nothing behind the picker reacts to a pressed button
