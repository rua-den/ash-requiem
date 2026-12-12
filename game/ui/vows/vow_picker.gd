class_name VowPicker
extends Control
## Pre-run screen (skill tree flag on, not Training): take up to three optional Vows, each a handicap that raises the
## end-of-run Cinder multiplier. Confirming stores the pick in VowRun; `closed` fires on Back. Same look as the loadout picker.
## Keyboard and gamepad: up / down moves, the attack or accept button toggles or confirms, cancel goes back.

signal confirmed(ids: Array)
signal closed

var selected: Array[StringName] = []
var _vow_buttons: Dictionary = {}
var _begin: Button
var _back: Button
var _hint: Label
var _total: Label
var _detail: Label
var _buttons: Array[Button] = []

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
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	var title := Label.new()
	title.text = "V O W S"
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	box.add_child(title)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", AshUiTheme.MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hint)
	for vow in VowSet.shared().vows:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		b.focus_mode = Control.FOCUS_ALL
		AshUiTheme.style_button(b)
		b.pressed.connect(toggle.bind(vow.id))
		b.focus_entered.connect(_show_detail.bind(vow.id))
		b.mouse_entered.connect(_show_detail.bind(vow.id))
		box.add_child(b)
		_vow_buttons[vow.id] = b
		_buttons.append(b)
	_detail = Label.new()
	_detail.custom_minimum_size = Vector2(0, 40)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_size_override("font_size", 15)
	_detail.add_theme_color_override("font_color", AshUiTheme.INK)
	box.add_child(_detail)
	_total = Label.new()
	_total.add_theme_font_size_override("font_size", 20)
	_total.add_theme_color_override("font_color", AshUiTheme.GOLD)
	box.add_child(_total)
	_begin = Button.new()
	_begin.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(_begin)
	_begin.pressed.connect(confirm)
	box.add_child(_begin)
	_back = Button.new()
	_back.text = "BACK"
	_back.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(_back)
	_back.pressed.connect(_close)
	box.add_child(_back)
	_buttons.append_array([_begin, _back])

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
		b.text = "%s  %s      +%.2f" % ["[X]" if on else "[  ]", vow.display_name.to_upper(), vow.cinder_step]
		b.add_theme_color_override("font_color", AshUiTheme.EMBER if on else AshUiTheme.MUTED)
	_total.text = "CINDERS  x%.2f      %d / %d VOWS" % [multiplier(), selected.size(), set.max_per_run]
	_begin.text = "BEGIN RUN" if selected.is_empty() else "BEGIN RUN WITH %d %s" % [selected.size(), "VOW" if selected.size() == 1 else "VOWS"]
	_hint.text = "Optional. Vows only make the run harder; each raises the Cinders you bank at the end (never above x%.2f)." % set.multiplier_cap

func _show_detail(id: StringName) -> void:
	var vow := VowSet.shared().find(id)
	_detail.text = vow.description if vow != null else ""

func _input(event: InputEvent) -> void:
	if not visible or event is InputEventMouse:
		return
	var focus := get_viewport().gui_get_focus_owner() as Button
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		_close()
	elif focus != null and InputSettings.nav_direction(event) != 0:
		_buttons[(maxi(_buttons.find(focus), 0) + InputSettings.nav_direction(event) + _buttons.size()) % _buttons.size()].grab_focus()
	elif focus != null and InputSettings.is_accept(event) and not focus.disabled:
		focus.pressed.emit()
	elif not ((event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed()):
		return
	get_viewport().set_input_as_handled()  # nothing behind the picker (fighter select, menu) reacts to a pressed button
