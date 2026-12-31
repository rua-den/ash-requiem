class_name AshStoryArsenalScreen
extends Control
## The campaign's weapon screen: pick a slot, then a weapon for it. Every unlocked weapon shows its Mastery XP.
## A pick is saved at once; the next campaign arena wields it. Built over the chapter chooser.

signal closed

const MenuKit := preload("res://game/ui/menu_kit.gd")
const COLUMN_WIDTH := 760.0
const NAME_WIDTH := 390.0
const BAR_HEIGHT := 6.0

## One button per slot, then one per weapon (locked ones are disabled and skipped by focus).
var slot_buttons: Array[Button] = []
var weapon_buttons: Dictionary[StringName, Button] = {}
var mastery_labels: Dictionary[StringName, Label] = {}
var default_button: Button
var back_button: Button

var _earned: Array[String] = []
var _ids: Array[StringName] = []
var _active_slot := 1
var _ring: Array[Button] = []
var _list: VBoxContainer
var _note: Label

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	var wash := ColorRect.new()
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.color = Color(0.03, 0.025, 0.035, 1.0)
	add_child(wash)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = COLUMN_WIDTH
	column.add_theme_constant_override("separation", 6)
	center.add_child(column)
	var title := AshStatWidgets.label("S T O R Y   W E A P O N S", 30, AshUiTheme.INK, true)
	column.add_child(title)
	column.add_child(AshStatWidgets.label("Two weapons go into a chapter. Choose a slot, then a weapon for it.", 14, AshUiTheme.MUTED))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	column.add_child(slots)
	for i in AshStoryArsenal.SLOTS:
		var slot := MenuKit.make_button("", "", &"swords")
		slot.toggle_mode = true
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(select_slot.bind(i))
		slots.add_child(slot)
		slot_buttons.append(slot)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	column.add_child(_list)
	for id in WeaponRegistry.available_ids():
		_add_weapon(id)
	_note = AshStatWidgets.label(" ", 14, AshUiTheme.CRIMSON)
	column.add_child(_note)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	column.add_child(actions)
	default_button = MenuKit.make_button("DEFAULT", "", &"flame")
	default_button.pressed.connect(restore_default)
	back_button = MenuKit.make_button("BACK", "", &"back")
	back_button.pressed.connect(close)
	for b: Button in [default_button, back_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(b)

func _add_weapon(id: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_list.add_child(row)
	var b := MenuKit.make_button("", "", &"sword")
	b.custom_minimum_size.x = NAME_WIDTH
	b.clip_text = true
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.pressed.connect(pick.bind(id))
	row.add_child(b)
	weapon_buttons[id] = b
	var mastery := VBoxContainer.new()
	mastery.alignment = BoxContainer.ALIGNMENT_CENTER
	mastery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mastery)
	var text := AshStatWidgets.label(" ", 13, AshUiTheme.MUTED)
	mastery.add_child(text)
	mastery_labels[id] = text
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.show_percentage = false
	bar.custom_minimum_size.y = BAR_HEIGHT
	bar.add_theme_stylebox_override("background", AshUiTheme.style(Color(0.16, 0.12, 0.12), AshUiTheme.PANEL_EDGE, 0))
	bar.add_theme_stylebox_override("fill", AshUiTheme.style(AshUiTheme.EMBER, AshUiTheme.EMBER, 0))
	mastery.add_child(bar)

func open() -> void:
	_earned = AshStoryArsenal.Gate.inspect().earned
	_note.text = " "
	_refresh()
	visible = true
	# The second slot is the one a new unlock changes, so it is the one offered first.
	_active_slot = mini(1, _ids.size())
	_refresh()
	slot_buttons[_active_slot].grab_focus()

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

## The slots as the next chapter will get them.
func ids() -> Array[StringName]:
	return _ids.duplicate()

func select_slot(slot: int) -> void:
	_active_slot = clampi(slot, 0, mini(_ids.size(), AshStoryArsenal.SLOTS - 1))
	_refresh()

## Puts `id` in the active slot. A weapon already in the other slot swaps places with it.
func pick(id: StringName) -> void:
	if not AshStoryArsenal.unlocked_weapons(_earned).has(id):
		return
	var next := _ids.duplicate()
	var held := next.find(id)
	if _active_slot >= next.size():
		if held < 0:
			next.append(id)
	elif held >= 0:
		next[held] = next[_active_slot]
		next[_active_slot] = id
	else:
		next[_active_slot] = id
	_store(next)

func restore_default() -> void:
	var none: Array[StringName] = []
	_store(none)

func _store(next: Array[StringName]) -> void:
	var error := AshStoryArsenal.save_choice(next, _earned)
	_note.text = " " if error == OK else "Your choice could not be saved: %s" % error_string(error)
	_refresh()

func _refresh() -> void:
	_ids = AshStoryArsenal.slot_ids(_earned, AshStoryArsenal.RULES, AshStoryArsenal.saved_choice())
	var unlocked := AshStoryArsenal.unlocked_weapons(_earned)
	var mastery := AshWeaponMastery.load_saved()
	for i in slot_buttons.size():
		var held := "empty"
		if i < _ids.size():
			held = WeaponRegistry.get_def(_ids[i]).display_name
		slot_buttons[i].text = "SLOT %d  ·  %s" % [i + 1, held]
		slot_buttons[i].set_pressed_no_signal(i == _active_slot)
		var open_slot := i <= _ids.size()
		slot_buttons[i].disabled = not open_slot
		slot_buttons[i].focus_mode = Control.FOCUS_ALL if open_slot else Control.FOCUS_NONE
	for id: StringName in weapon_buttons:
		var b := weapon_buttons[id]
		var def := WeaponRegistry.get_def(id)
		var usable := unlocked.has(id)
		var at := _ids.find(id)
		if usable:
			b.text = def.display_name + ("" if at < 0 else "   ·   SLOT %d" % (at + 1))
			b.tooltip_text = def.epithet
		else:
			b.text = "Locked  ·  earn %s" % _seal_name(id)
			b.tooltip_text = ""
		b.disabled = not usable
		b.focus_mode = Control.FOCUS_ALL if usable else Control.FOCUS_NONE
		b.modulate.a = 1.0 if usable else 0.45
		_show_mastery(id, mastery.xp_of(id), usable)
	_link()

func _show_mastery(id: StringName, xp: int, usable: bool) -> void:
	var rules := AshStoryArsenal.RULES
	var label := mastery_labels[id]
	var bar := label.get_parent().get_node("Bar") as ProgressBar
	label.get_parent().visible = usable
	var rank := rules.rank_for(xp)
	var ranks := rules.rank_thresholds.size()
	if rank >= ranks:
		label.text = "Mastery %d XP  ·  rank %d of %d  ·  highest" % [xp, rank, ranks]
		bar.max_value = 1
		bar.value = 1
		return
	var next := rules.rank_thresholds[rank]
	label.text = "Mastery %d / %d XP  ·  rank %d of %d" % [xp, next, rank, ranks]
	bar.max_value = next
	bar.value = xp

## "Seal III" for the weapon that seal unlocks.
static func _seal_name(id: StringName) -> String:
	for seal: String in AshStoryArsenal.RULES.seal_weapons:
		if AshStoryArsenal.RULES.seal_weapons[seal] == id:
			return "Seal " + seal.get_slice(".", 2)
	return "it later"

## One focus ring over everything usable; left and right also move between the two slots and the two actions.
func _link() -> void:
	_ring.clear()
	var order: Array[Button] = []
	order.append_array(slot_buttons)
	order.append_array(weapon_buttons.values())
	order.append(default_button)
	order.append(back_button)
	for b in order:
		if not b.disabled:
			_ring.append(b)
	for i in _ring.size():
		var b := _ring[i]
		var previous := _ring[(i - 1 + _ring.size()) % _ring.size()]
		var next := _ring[(i + 1) % _ring.size()]
		b.focus_neighbor_top = b.get_path_to(previous)
		b.focus_neighbor_bottom = b.get_path_to(next)
		b.focus_previous = b.get_path_to(previous)
		b.focus_next = b.get_path_to(next)
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
	for pair: Array in [[slot_buttons[0], slot_buttons[1]], [default_button, back_button]]:
		var left := pair[0] as Button
		var right := pair[1] as Button
		if not left.disabled and not right.disabled:
			left.focus_neighbor_right = left.get_path_to(right)
			right.focus_neighbor_left = right.get_path_to(left)

## Keys follow the game's bindings as on the title screen; the pad's D-pad and A use the focus graph above.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	var direction := InputSettings.nav_direction(event)
	var accept := InputSettings.is_accept(event)
	if direction == 0 and not accept:
		return
	get_viewport().set_input_as_handled()
	if focused == null or not _ring.has(focused):
		slot_buttons[0].grab_focus()
	elif direction != 0:
		_ring[(_ring.find(focused) + direction + _ring.size()) % _ring.size()].grab_focus()
	else:
		focused.pressed.emit()
