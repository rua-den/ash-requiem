class_name AshR2TrainingPicker
extends Control
## A separate RAM-only Training draft. Normal fighter/loadout pickers persist their choices; never reuse them here.

signal closed
signal confirmed

const MenuKit := preload("res://game/ui/menu_kit.gd")

var ids: Array[StringName] = []
var choices: Dictionary = {}
var weapon_buttons: Array[Dictionary] = [{}, {}]
var skill_lines: Array[Label] = []
var heading: Label
var notice: Label
var confirm_button: Button
var back_button: Button

var _slot_titles: Array[Label] = []
var _alternate_buttons: Array[Button] = []
var _status: Label
var _ring: Array[Button] = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = AshUiTheme.make_theme()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.035, 0.96)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 870
	var frame := AshUiTheme.panel_style()
	frame.bg_color = Color(0.05, 0.035, 0.05, 0.98)
	frame.set_content_margin_all(24.0)
	panel.add_theme_stylebox_override("panel", frame)
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	heading = _label(outer, "SKILL TRAINING · PROTOTYPE", 30, AshUiTheme.GOLD)
	notice = _label(outer, "No rewards / choices last for this training session. Kane · clean profile.", 16, AshUiTheme.INK)
	_label(outer, "Choose one or two distinct weapons. An available alternate replaces its A or B.", 15, AshUiTheme.MUTED)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 16)
	outer.add_child(cards)
	for slot: int in range(2):
		_build_slot(cards, slot)
	_status = _label(outer, "", 15, AshUiTheme.EMBER)
	_status.custom_minimum_size.y = 24.0
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	outer.add_child(footer)
	back_button = MenuKit.make_button("BACK", "", &"chevron_right", 17)
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_button.pressed.connect(close)
	footer.add_child(back_button)
	confirm_button = MenuKit.make_button("START SKILL TRAINING", "", &"sword", 17)
	confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_button.pressed.connect(confirm)
	footer.add_child(confirm_button)
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 12)
	outer.add_child(hints)
	MenuKit.hint(hints, [InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down"), "D-pad"], "MOVE")
	MenuKit.hint(hints, [InputSettings.get_binding_text("attack"), "Enter", "Pad A"], "SELECT")
	MenuKit.hint(hints, ["Esc", "Pad B"], "BACK")

func _label(parent: Node, text_: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _build_slot(parent: Control, slot: int) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := AshUiTheme.panel_style()
	style.set_content_margin_all(12.0)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	_label(column, "WEAPON %d%s" % [slot + 1, "  ·  OPTIONAL" if slot == 1 else ""], 15, AshUiTheme.EMBER)
	var title := _label(column, "", 19, AshUiTheme.INK)
	_slot_titles.append(title)
	for id: StringName in WeaponRegistry.available_ids():
		var def: WeaponDef = WeaponRegistry.get_def(id)
		if def != null:
			_add_weapon_button(column, slot, id, def.display_name)
	if slot == 1:
		_add_weapon_button(column, slot, &"", "No second weapon")
	else:
		# Match the two columns even when the optional row is shown only in the second card.
		var spacer := Control.new()
		spacer.custom_minimum_size.y = 31.0
		column.add_child(spacer)
	var skills := _label(column, "", 16, AshUiTheme.GOLD)
	skills.custom_minimum_size.y = 48.0
	skill_lines.append(skills)
	var alternate := Button.new()
	alternate.custom_minimum_size.y = 31.0
	AshUiTheme.style_button(alternate, 16)
	alternate.pressed.connect(_on_alternate_pressed.bind(slot))
	alternate.hide()
	column.add_child(alternate)
	_alternate_buttons.append(alternate)

func _add_weapon_button(parent: Control, slot: int, id: StringName, name_: String) -> void:
	var button := Button.new()
	button.text = name_
	button.custom_minimum_size.y = 31.0
	button.toggle_mode = true
	AshUiTheme.style_button(button, 17)
	button.pressed.connect(_on_weapon_pressed.bind(slot, id))
	parent.add_child(button)
	weapon_buttons[slot][id] = button

func _on_weapon_pressed(slot: int, id: StringName) -> void:
	if not choose_weapon(slot, id):
		_refresh()

func open() -> void:
	ids = [&"", &""]
	choices.clear()
	var available: Array[StringName] = WeaponRegistry.available_ids()
	for slot: int in range(mini(2, available.size())):
		var suggested: StringName = WeaponRegistry.DEFAULT_SLOTS[slot]
		if not available.has(suggested) or ids.has(suggested):
			for id: StringName in available:
				if not ids.has(id):
					suggested = id
					break
		ids[slot] = suggested
	_status.text = ""
	show()
	_refresh()
	if not _ring.is_empty():
		var selected: Button = weapon_buttons[0].get(ids[0]) as Button
		(selected if selected != null and not selected.disabled else _ring[0]).grab_focus()

## Slot one is mandatory; slot two may be empty. Never silently swap or mutate the other slot.
func choose_weapon(slot: int, id: StringName) -> bool:
	if not visible or slot < 0 or slot >= 2 or (slot == 0 and id == &""):
		return false
	if id != &"" and (id == ids[1 - slot] or not WeaponRegistry.is_available(id) or not weapon_buttons[slot].has(id)):
		return false
	if ids[slot] != id:
		choices.erase(ids[slot])
		ids[slot] = id
	_refresh()
	return true

## Only the exact authored alternate of a selected weapon is eligible.
## Empty means the original for that slot, not a third skill.
func choose_alternate(weapon_id: StringName, id: StringName) -> bool:
	if not visible or weapon_id == &"" or not ids.has(weapon_id):
		return false
	if id == &"":
		choices.erase(weapon_id)
	else:
		var alternate := AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(weapon_id))
		if alternate == null or alternate.id != id or id != AshR2SkillCatalog.alternate_id(weapon_id):
			return false
		choices[weapon_id] = id
	_refresh()
	return true

func _on_alternate_pressed(slot: int) -> void:
	var weapon_id: StringName = ids[slot]
	var id := AshR2SkillCatalog.alternate_id(weapon_id)
	choose_alternate(weapon_id, &"" if choices.get(weapon_id, &"") == id else id)

func _selected_ids() -> Array[StringName]:
	var selected: Array[StringName] = []
	for id: StringName in ids:
		if id != &"":
			selected.append(id)
	return selected

func confirm() -> bool:
	if not visible or not WeaponRegistry.is_valid_loadout_ids(_selected_ids()):
		return false
	if not AshR2TrainingSession.begin(_selected_ids(), choices.duplicate()):
		_status.text = "That draft is unavailable. Choose weapons again."
		return false
	hide()
	ids.clear()
	choices.clear()
	confirmed.emit()
	return true

func close() -> void:
	if not visible:
		return
	hide()
	ids.clear()
	choices.clear()
	closed.emit()

func _refresh() -> void:
	for slot: int in range(2):
		var selected: StringName = ids[slot]
		for id: StringName in weapon_buttons[slot]:
			var button: Button = weapon_buttons[slot][id] as Button
			button.disabled = id != &"" and (id == ids[1 - slot] or not WeaponRegistry.is_available(id))
			button.set_pressed_no_signal(id == selected)
		var def: WeaponDef = WeaponRegistry.get_def(selected)
		_slot_titles[slot].text = def.display_name if def != null else "—"
		var alternate := AshR2SkillCatalog.load_alternate(def)
		var toggle: Button = _alternate_buttons[slot]
		toggle.visible = alternate != null
		toggle.disabled = alternate == null
		if alternate == null:
			choices.erase(selected)
		var chosen := StringName(choices.get(selected, &""))
		var a := AshR2SkillCatalog.resolve(def, 0, chosen)
		var b := AshR2SkillCatalog.resolve(def, 1, chosen)
		skill_lines[slot].text = "A  ·  %s\nB  ·  %s" % [a.display_name if a != null else "—", b.display_name if b != null else "—"]
		if alternate != null:
			var index := AshR2SkillCatalog.alternate_slot(selected)
			var original := AshR2SkillCatalog.resolve(def, index, &"")
			toggle.text = "Use %s: %s" % ["A" if index == 0 else "B",
				original.display_name if chosen == alternate.id else alternate.display_name]
	confirm_button.disabled = not WeaponRegistry.is_valid_loadout_ids(_selected_ids())
	_link_focus()

func _options(slot: int) -> Array[Button]:
	var out: Array[Button] = []
	for button: Button in weapon_buttons[slot].values():
		if not button.disabled:
			out.append(button)
	var alternate: Button = _alternate_buttons[slot]
	if alternate.visible and not alternate.disabled:
		out.append(alternate)
	return out

## A two-column focus graph uses only enabled buttons. Stick motion can use normal GUI navigation;
## the remappable keyboard/pad button path below calls these same explicit neighbours.
func _link_focus() -> void:
	var left: Array[Button] = _options(0)
	var right: Array[Button] = _options(1)
	for slot: int in range(2):
		var column: Array[Button] = left if slot == 0 else right
		var other: Array[Button] = right if slot == 0 else left
		for i: int in range(column.size()):
			var button: Button = column[i]
			var above: Button = column[i - 1] if i > 0 else back_button
			var below: Button = column[i + 1] if i + 1 < column.size() else (confirm_button if not confirm_button.disabled else back_button)
			var across: Button = other[mini(i, other.size() - 1)] if not other.is_empty() else button
			button.focus_neighbor_top = button.get_path_to(above)
			button.focus_neighbor_bottom = button.get_path_to(below)
			button.focus_neighbor_left = button.get_path_to(across if slot == 1 else button)
			button.focus_neighbor_right = button.get_path_to(across if slot == 0 else button)
	back_button.focus_neighbor_left = back_button.get_path_to(confirm_button if not confirm_button.disabled else back_button)
	back_button.focus_neighbor_right = back_button.focus_neighbor_left
	confirm_button.focus_neighbor_left = confirm_button.get_path_to(back_button)
	confirm_button.focus_neighbor_right = confirm_button.focus_neighbor_left
	for button: Button in [back_button, confirm_button]:
		var from: Array[Button] = right if button == confirm_button else left
		var top: Button = from.back() if not from.is_empty() else back_button
		var bottom: Button = from.front() if not from.is_empty() else back_button
		button.focus_neighbor_top = button.get_path_to(top)
		button.focus_neighbor_bottom = button.get_path_to(bottom)
	_ring = []
	_ring.append_array(left)
	_ring.append_array(right)
	_ring.append(back_button)
	if not confirm_button.disabled:
		_ring.append(confirm_button)
	for i: int in range(_ring.size()):
		var button: Button = _ring[i]
		button.focus_previous = button.get_path_to(_ring[posmod(i - 1, _ring.size())])
		button.focus_next = button.get_path_to(_ring[(i + 1) % _ring.size()])

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		return
	var focus: Button = get_viewport().gui_get_focus_owner() as Button
	if focus == null or not _ring.has(focus):
		_ring[0].grab_focus()
		return
	var path: NodePath
	var vertical: int = InputSettings.nav_direction(event)
	if vertical != 0:
		path = focus.focus_neighbor_top if vertical < 0 else focus.focus_neighbor_bottom
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		path = focus.focus_neighbor_left
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		path = focus.focus_neighbor_right
	elif event.is_action_pressed("ui_focus_next"):
		path = focus.focus_next
	elif event.is_action_pressed("ui_focus_prev"):
		path = focus.focus_previous
	else:
		var enter: bool = event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]
		if (enter or InputSettings.is_accept(event)) and not focus.disabled:
			focus.pressed.emit()
		return
	var destination: Button = focus.get_node_or_null(path) as Button
	if destination != null and not destination.disabled:
		destination.grab_focus()
