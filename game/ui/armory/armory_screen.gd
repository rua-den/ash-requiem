class_name AshArmory
extends Control
## Armory: inspect every weapon and character up close. Left list, centre 3D turntable, right stat sheet.
## Data-driven from WeaponRegistry / CharacterRegistry and AshWeaponStats / AshCharacterStats; presentation only.

signal closed

enum Tab { WEAPONS, CHARACTERS }

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const INK := AshUiTheme.INK
const MUTED := AshUiTheme.MUTED
const EMBER := AshUiTheme.EMBER
const RATING_LABELS := {
	"power": "Power", "speed": "Speed", "reach": "Reach", "control": "Control", "difficulty": "Difficulty",
	"vitality": "Vitality", "mobility": "Mobility", "defense": "Defense", "offense": "Offense", "complexity": "Complexity",
}

var tab: int = Tab.WEAPONS
var selected_id: StringName = &""
var entry_buttons: Array[Button] = []
var entry_ids: Array[StringName] = []
var stage: AshArmoryStage
var tab_buttons: Array[Button] = []
var name_label: Label
var sheet: VBoxContainer
var _list: VBoxContainer
var _sheet_scroll: ScrollContainer
var _hint: Label
var _built := false
var _syncing := false

func _init() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func open(p_tab: int = Tab.WEAPONS) -> void:
	_build_ui()
	visible = true
	set_tab(p_tab)

func close() -> void:
	if not visible:
		return
	visible = false
	if stage != null:
		stage.clear()
	closed.emit()

# ------------------------------------------------------------------ layout

func _build_ui() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.color = Color(0.03, 0.025, 0.035, 0.96)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 10)
	root.add_child(header)
	var title := AshStatWidgets.label("A R M O R Y", 30, INK, true)
	header.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(28, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gap)
	for t in [Tab.WEAPONS, Tab.CHARACTERS]:
		var b := Button.new()
		b.text = "WEAPONS" if t == Tab.WEAPONS else "CHARACTERS"
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		AshUiTheme.style_button(b, 16)
		b.add_theme_stylebox_override("pressed", AshUiTheme.style(Color(0.3, 0.14, 0.11, 0.85), EMBER, 4))
		b.pressed.connect(set_tab.bind(t))
		header.add_child(b)
		tab_buttons.append(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)
	var back := Button.new()
	back.text = "BACK"
	back.focus_mode = Control.FOCUS_NONE
	AshUiTheme.style_button(back, 16)
	back.pressed.connect(close)
	header.add_child(back)

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)

	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(230, 0)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	list_scroll.add_child(_list)

	stage = AshArmoryStage.new()
	stage.name = "Stage"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(300, 300)
	body.add_child(stage)

	_sheet_scroll = ScrollContainer.new()
	_sheet_scroll.custom_minimum_size = Vector2(410, 0)
	_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_sheet_scroll)
	sheet = VBoxContainer.new()
	sheet.name = "Sheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_constant_override("separation", 4)
	_sheet_scroll.add_child(sheet)

	_hint = AshStatWidgets.label("", 12, MUTED)
	_hint.text = "Up / Down  choose     Left / Right  tab     Drag  rotate     Wheel / triggers  zoom     R  reset view     Esc  back"
	root.add_child(_hint)

# ------------------------------------------------------------------ entries

func set_tab(p_tab: int) -> void:
	tab = p_tab
	for i in tab_buttons.size():
		tab_buttons[i].set_pressed_no_signal(i == tab)
	for b in entry_buttons:
		_list.remove_child(b)
		b.free()
	entry_buttons.clear()
	entry_ids.clear()
	selected_id = &""
	var ids: Array[StringName] = []
	if tab == Tab.WEAPONS:
		for id in WeaponRegistry.owned_ids():
			if WeaponRegistry.get_def(id) != null:
				ids.append(id)
	else:
		ids = CharacterRegistry.ids()
	for id in ids:
		var b := Button.new()
		b.name = "Entry_%s" % id
		b.text = _entry_title(id).to_upper()
		b.custom_minimum_size = Vector2(0, 44)
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		AshUiTheme.style_button(b, 18)
		b.add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.08, 0.06, 0.07, 0.3), Color(0.45, 0.32, 0.29, 0.35)))
		b.pressed.connect(select.bind(id))
		b.focus_entered.connect(select.bind(id))
		_list.add_child(b)
		entry_buttons.append(b)
		entry_ids.append(id)
	for i in entry_buttons.size():
		var b := entry_buttons[i]
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(entry_buttons[(i - 1 + entry_buttons.size()) % entry_buttons.size()])
		b.focus_neighbor_bottom = b.get_path_to(entry_buttons[(i + 1) % entry_buttons.size()])
	if entry_ids.is_empty():
		selected_id = &""
		_clear_sheet()
		stage.clear()
		return
	select(entry_ids[0])
	if is_visible_in_tree():
		entry_buttons[0].grab_focus()

func _entry_title(id: StringName) -> String:
	if tab == Tab.WEAPONS:
		var def := WeaponRegistry.get_def(id)
		return def.display_name if def != null and def.display_name != "" else String(id)
	var cdef := CharacterRegistry.get_def(id)
	return cdef.display_name if cdef != null else String(id)

## Shows `id` (of the current tab) on the stage and fills the stat sheet.
func select(id: StringName) -> void:
	if _syncing or not entry_ids.has(id) or id == selected_id:
		return
	_syncing = true
	selected_id = id
	for i in entry_buttons.size():
		var current := entry_ids[i] == id
		entry_buttons[i].add_theme_color_override("font_color", INK if current else MUTED)
		entry_buttons[i].add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.2, 0.1, 0.09, 0.6), EMBER, 3) if current else AshUiTheme.style(Color(0.08, 0.06, 0.07, 0.3), Color(0.45, 0.32, 0.29, 0.35)))
	_clear_sheet()
	if tab == Tab.WEAPONS:
		_show_weapon(WeaponRegistry.get_def(id))
	else:
		_show_character(CharacterRegistry.get_def(id))
	_sheet_scroll.scroll_vertical = 0
	_syncing = false

func _clear_sheet() -> void:
	for child in sheet.get_children():
		sheet.remove_child(child)
		child.free()

# ------------------------------------------------------------------ 3D models

func _show_weapon(def: WeaponDef) -> void:
	var pieces: Array[Node3D] = []
	if def != null:
		if def.rig_scene != null:
			var rig := def.rig_scene.instantiate() as Node3D
			if rig != null:
				pieces.append(rig)
		else:
			var sword := _builtin_sword()
			if sword != null:
				pieces.append(sword)
		if def.offhand_rig_scene != null:
			var off := def.offhand_rig_scene.instantiate() as Node3D
			if off != null:
				pieces.append(off)
	stage.show_pieces(pieces, true)
	_fill_weapon(AshWeaponStats.for_weapon(def))

## The katana (and any def without a rig scene) uses the sword mesh that ships on the player's arm rig.
func _builtin_sword() -> Node3D:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate()
	var sword := player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if sword == null:
		player.free()
		return null
	sword.get_parent().remove_child(sword)
	player.free()
	sword.position = Vector3.ZERO
	sword.rotation = Vector3.ZERO
	return sword

func _show_character(def: CharacterDef) -> void:
	var pieces: Array[Node3D] = []
	var anim_root: Node = null
	if def != null:
		var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Node3D
		player.process_mode = Node.PROCESS_MODE_DISABLED
		CharacterRegistry.apply_visual(player, def)
		_pose_rest(player, SkinRegistry.resolve(def))
		for hidden in ["SwordTrail", "Motor/GuardShield"]:
			var n := player.get_node_or_null(hidden) as Node3D
			if n != null:
				n.visible = false
		var motor := player.get_node_or_null("Motor") as Node3D
		if motor != null:
			motor.position = Vector3.ZERO
			motor.rotation = Vector3.ZERO
		pieces.append(player)
		anim_root = player.get_node_or_null("Motor/Body/" + CharacterRegistry.MODEL_NODE)
	stage.show_pieces(pieces, false)
	if anim_root != null:
		# The preview player is disabled; let the model (skeleton animator, weapon mounting) still tick.
		anim_root.process_mode = Node.PROCESS_MODE_ALWAYS
		stage.play_idle(anim_root)
	_fill_character(AshCharacterStats.for_character(def))

func _pose_rest(player: Node, skin: SkinDef) -> void:
	AshPreviewKit.mount_weapon(player, skin != null and skin.model_family == SkinDef.FAMILY_KAYKIT)
	var values := WeaponPresenter.to_values(WeaponPresenter.POSES["rest"])
	var arm := player.get_node_or_null("Motor/ArmRig") as Node3D
	var fore := player.get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	var sword := player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if arm == null or fore == null or sword == null:
		return
	arm.rotation = values.arm_rot
	arm.position = values.arm_pos
	fore.rotation = values.fore_rot
	sword.rotation = values.sword_rot

# ------------------------------------------------------------------ stat sheet

func _ms(ticks: int) -> int:
	return int(round(float(ticks) * 1000.0 / AshWeaponStats.TICKS_PER_SECOND))

func _head(stats: Dictionary) -> void:
	name_label = AshStatWidgets.label(String(stats.get("display_name", "")), 34, INK, true)
	name_label.name = "NameLabel"
	sheet.add_child(name_label)
	var epithet := String(stats.get("epithet", ""))
	if epithet != "":
		sheet.add_child(AshStatWidgets.label(epithet.to_upper(), 12, EMBER))

func _wrapped(text: String, size: int, color: Color, serif := false) -> Label:
	var l := AshStatWidgets.label(text, size, color, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380, 0)
	return l

func _section(text: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(spacer)
	sheet.add_child(AshStatWidgets.label(AshUiTheme.spaced(text), 11, EMBER))

func _ratings(ratings: Dictionary, keys: Array[String]) -> void:
	var grid := AshStatWidgets.rating_grid(ratings, keys, 13, 16.0, 96.0)
	for key in keys:
		(grid.get_node("Name_%s" % key) as Label).text = String(RATING_LABELS.get(key, key)).to_upper()
	sheet.add_child(grid)

func _rows(rows: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	for row in rows:
		var key := AshStatWidgets.label(String(row[0]), 13, MUTED)
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		key.custom_minimum_size = Vector2(112, 0)
		grid.add_child(key)
		var value := _wrapped(String(row[1]), 13, INK)
		value.custom_minimum_size = Vector2(254, 0)
		grid.add_child(value)
	sheet.add_child(grid)

func _fill_weapon(stats: Dictionary) -> void:
	_head(stats)
	var element := String(stats.get("element", "none"))
	if element != "" and element != "none":
		sheet.add_child(AshStatWidgets.label("ELEMENT   %s" % element.to_upper(), 12, MUTED))
	var lore := String(stats.get("lore", ""))
	if lore != "":
		sheet.add_child(_wrapped(lore, 14, MUTED, true))
	_section("Ratings")
	_ratings(stats.get("ratings", {}), AshWeaponStats.RATING_KEYS)
	_section("Combat")
	var dmg: Dictionary = stats.get("damage", {})
	var chain: Dictionary = stats.get("light_chain", {})
	var reach: Dictionary = stats.get("reach", {})
	var posture: Dictionary = stats.get("posture", {})
	var ticks := int(stats.get("attack_speed_ticks", 0))
	var statuses: Array = stats.get("statuses", [])
	var status_text: Array[String] = []
	for s in statuses:
		status_text.append(String((s as Dictionary).get("text", "")))
	var special: Array = stats.get("special", [])
	var special_text: Array[String] = []
	for s in special:
		special_text.append(String(s))
	_rows([
		["Damage", "light %.0f   heavy %.0f   finisher %.0f" % [float(dmg.get("light", 0.0)), float(dmg.get("heavy", 0.0)), float(dmg.get("finisher", 0.0))]],
		["Light chain", "%d hits, %.0f damage, %.1f DPS" % [int(chain.get("hits", 0)), float(chain.get("damage_total", 0.0)), float(chain.get("dps", 0.0))]],
		["Attack speed", "%d ticks (%d ms) to first hit" % [ticks, _ms(ticks)]],
		["Reach", "light %.1f m   heavy %.1f m   max %.1f m   %s" % [float(reach.get("light_m", 0.0)), float(reach.get("heavy_m", 0.0)), float(reach.get("max_m", 0.0)), ("arc %.0f deg" % (float(reach.get("arc_half_angle_deg", 0.0)) * 2.0)) if float(reach.get("arc_half_angle_deg", 0.0)) > 0.0 else "all-round"]],
		["Posture", "light %.0f   heavy %.0f   finisher %.0f   chain %.0f" % [float(posture.get("light", 0.0)), float(posture.get("heavy", 0.0)), float(posture.get("finisher", 0.0)), float(posture.get("per_chain", 0.0))]],
		["Statuses", ", ".join(status_text) if not status_text.is_empty() else "None"],
		["Special", ", ".join(special_text) if not special_text.is_empty() else "None"],
	])

func _fill_character(stats: Dictionary) -> void:
	_head(stats)
	var personality := String(stats.get("personality", ""))
	if personality != "":
		sheet.add_child(_wrapped(personality, 14, MUTED, true))
	var lore := String(stats.get("lore", ""))
	if lore != "":
		sheet.add_child(_wrapped(lore, 13, MUTED))
	_section("Ratings")
	_ratings(stats.get("ratings", {}), AshCharacterStats.RATING_KEYS)
	_section("Vitals")
	var dodge: Dictionary = stats.get("dodge", {})
	var guard: Dictionary = stats.get("guard", {})
	var ability: Dictionary = stats.get("ability", {})
	var passive: Dictionary = stats.get("passive", {})
	var iframes := int(dodge.get("invuln_ticks", 0))
	var ability_text := "None"
	if bool(ability.get("has_ability", false)):
		ability_text = "%s (%.0f s cooldown)\n%s" % [String(ability.get("name", "")), float(ability.get("cooldown", 0.0)), AshUiTheme.glue_units(String(ability.get("text", "")))]
	var passive_text := "None"
	if String(passive.get("name", "")) != "":
		passive_text = "%s\n%s" % [String(passive.get("name", "")), String(passive.get("text", ""))]
	_rows([
		["Max HP", "%.0f" % float(stats.get("max_health", 0.0))],
		["Move speed", "%.1f m/s" % float(stats.get("move_speed_mps", 0.0))],
		["Dodge", "%.1f m, %d i-frames (%d ms), %d charges" % [float(dodge.get("distance_m", 0.0)), iframes, _ms(iframes), int(dodge.get("charges", 0))]],
		["Perfect guard", "%d ticks (%d ms)" % [int(guard.get("perfect_ticks", 0)), _ms(int(guard.get("perfect_ticks", 0)))]],
	])
	_section("Ability")
	sheet.add_child(_wrapped(ability_text, 13, INK))
	_section("Passive")
	sheet.add_child(_wrapped(passive_text, 13, INK))

# ------------------------------------------------------------------ input

func switch_tab(direction: int) -> void:
	set_tab((tab + direction + 2) % 2)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var handled := true
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_left") and not event.is_echo():
		switch_tab(-1)
	elif event.is_action_pressed("ui_right") and not event.is_echo():
		switch_tab(1)
	elif event.is_action_pressed("ui_page_down"):
		_sheet_scroll.scroll_vertical += 160
	elif event.is_action_pressed("ui_page_up"):
		_sheet_scroll.scroll_vertical -= 160
	elif (event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_R) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y):
		stage.reset_view()
	else:
		handled = false
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()
