class_name LoadoutPicker
extends Control
## Pause-menu screen: pick two different weapons among the owned ones available in this build.
## Emits `applied(ids)` after saving to WeaponRegistry; `closed` when the player goes back.

signal applied(ids: Array)
signal closed

var ids: Array[StringName] = [&"", &""]
var _slot_buttons: Array[Button] = []
var _confirm: Button
var _back: Button
var _hint: Label
var _ratings_row: HBoxContainer

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(380, 0)
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	var title := Label.new()
	title.text = "L O A D O U T"
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	box.add_child(title)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", AshUiTheme.MUTED)
	box.add_child(_hint)
	for i in 2:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		AshUiTheme.style_button(b)
		b.pressed.connect(cycle.bind(i))
		box.add_child(b)
		_slot_buttons.append(b)
	_confirm = Button.new()
	_confirm.text = "APPLY"
	_confirm.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(_confirm)
	_confirm.pressed.connect(func() -> void:
		if confirm():
			_close())
	box.add_child(_confirm)
	_back = Button.new()
	_back.text = "BACK"
	_back.custom_minimum_size = Vector2(0, 46)
	AshUiTheme.style_button(_back)
	_back.pressed.connect(_close)
	box.add_child(_back)
	_ratings_row = HBoxContainer.new()
	_ratings_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ratings_row.add_theme_constant_override("separation", 24)
	box.add_child(_ratings_row)

func open() -> void:
	var saved := WeaponRegistry.load_loadout()
	ids = [&"", &""]
	for i in 2:
		if saved.slots[i] != null:
			ids[i] = saved.slots[i].id
	_refresh()
	visible = true
	_slot_buttons[0].grab_focus()

func _close() -> void:
	visible = false
	closed.emit()

func _display_name(id: StringName) -> String:
	var def := WeaponRegistry.get_def(id)
	return def.display_name if def != null and def.display_name != "" else String(id)

func _refresh() -> void:
	var pool := WeaponRegistry.available_ids()
	for i in 2:
		var label := _display_name(ids[i]).to_upper() if ids[i] != &"" else "EMPTY"
		_slot_buttons[i].text = "SLOT %d   %s" % [i + 1, label]
		_slot_buttons[i].disabled = pool.size() < 2
	_confirm.disabled = not is_choice_valid()
	_refresh_ratings()
	if pool.size() < 2:
		_hint.text = "Only one weapon is available in this build."
	else:
		_hint.text = "Select a slot to cycle its weapon. Two different weapons required."

## Compact rating bars of the weapons currently in the two slots.
func _refresh_ratings() -> void:
	for child in _ratings_row.get_children():
		_ratings_row.remove_child(child)
		child.free()
	for i in 2:
		var def := WeaponRegistry.get_def(ids[i]) if ids[i] != &"" else null
		if def == null:
			continue
		var stats := AshWeaponStats.for_weapon(def)
		_ratings_row.add_child(AshStatWidgets.compact_ratings(String(stats["display_name"]), stats["ratings"], AshWeaponStats.RATING_KEYS))

func is_choice_valid() -> bool:
	return ids[0] != &"" and ids[1] != &"" and ids[0] != ids[1] and WeaponRegistry.is_available(ids[0]) and WeaponRegistry.is_available(ids[1])

## Sets a slot to a specific weapon. Duplicates of the other slot and unavailable ids are rejected.
func choose(slot: int, id: StringName) -> bool:
	if slot < 0 or slot > 1 or not WeaponRegistry.is_available(id) or ids[1 - slot] == id:
		return false
	ids[slot] = id
	_refresh()
	return true

## Cycles a slot to the next available weapon that the other slot does not hold.
func cycle(slot: int) -> void:
	var pool := WeaponRegistry.available_ids()
	if pool.is_empty():
		return
	var start := pool.find(ids[slot])
	for step in range(1, pool.size() + 1):
		var candidate := pool[(start + step) % pool.size()]
		if candidate != ids[1 - slot]:
			choose(slot, candidate)
			return

## Saves the choice (WeaponRegistry.save_loadout) and emits `applied`. False when the pick is invalid.
func confirm() -> bool:
	if not is_choice_valid():
		return false
	var picked: Array = [String(ids[0]), String(ids[1])]
	if not WeaponRegistry.save_loadout(picked):
		return false
	applied.emit(picked)
	return true

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()
		return
	var focus := get_viewport().gui_get_focus_owner() as Button
	if focus == null:
		return
	var buttons: Array[Button] = [_slot_buttons[0], _slot_buttons[1], _confirm, _back]
	var dir := InputSettings.nav_direction(event)
	if dir != 0 and not event.is_action_pressed("ui_up") and not event.is_action_pressed("ui_down"):
		buttons[(maxi(buttons.find(focus), 0) + dir + buttons.size()) % buttons.size()].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack") and not focus.disabled:
		focus.pressed.emit()
		get_viewport().set_input_as_handled()
