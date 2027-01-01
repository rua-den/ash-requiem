class_name AshArmory
extends Control
## Armory: inspect every weapon and character up close. Left picture list, centre preview stage (the weapon in the
## fighter's hands or as an object), right card in player language (AshWeaponSheet), compared with the equipped weapon.
## Data-driven from WeaponRegistry / CharacterRegistry and AshWeaponStats / AshCharacterStats. The card can be turned
## to the weapon's skills, Mastery and upgrade (AshArmoryProgress); buying an upgrade is the only thing it changes.

signal closed

enum Tab { WEAPONS, CHARACTERS }

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const INK := AshUiTheme.INK
const MUTED := AshUiTheme.MUTED
const EMBER := AshUiTheme.EMBER
const CHILL := Color("7fb7d6")
const RATING_LABELS := {
	"power": "Power", "speed": "Speed", "reach": "Melee reach", "control": "Control", "difficulty": "Difficulty",
	"vitality": "Vitality", "mobility": "Mobility", "defense": "Defense", "offense": "Offense", "complexity": "Complexity",
}
const RATING_ICONS := {
	"power": &"sword", "speed": &"bolt", "reach": &"reach", "control": &"target", "difficulty": &"skull",
	"vitality": &"heart", "mobility": &"chevrons", "defense": &"shield", "offense": &"sword", "complexity": &"gear",
}
const LIST_WIDTH := 250.0
const SHEET_WIDTH := 400.0
const ENTRY_HEIGHT := 68.0
const THUMB_SIZE := 60.0
const THUMB_INSET := 8.0
const FLAVOUR_MAX_CHARS := 92
const ABILITY_MAX_CHARS := 120
const SECTION_GAP := 8
const FADE_SECONDS := 0.15
## Hint bar: key caps and the one word each does.
const HINTS: Array = [
	[["↑", "↓"], "Pick"], [["←", "→"], "Tab"], [["Enter"], "Skills"], [["V"], "View"], [["Drag"], "Rotate"], [["Wheel"], "Zoom"], [["R"], "Reset"], [["Esc"], "Back"],
]
const PAD_HINTS: Array = [
	[["D-Pad ↑↓"], "Pick"], [["D-Pad ←→"], "Tab"], [["A"], "Skills"], [["X"], "View"], [["R-Stick"], "Rotate"], [["LT", "RT"], "Zoom"], [["Y"], "Reset"], [["B"], "Back"],
]

var tab: int = Tab.WEAPONS
var selected_id: StringName = &""
var entry_buttons: Array[Button] = []
var entry_ids: Array[StringName] = []
var stage: AshArmoryStage
var preview: AshPreviewPanel
var tab_buttons: Array[Button] = []
var name_label: Label
## Skills, Mastery and upgrade of the selected weapon; shown instead of the card while `progress_button` is on.
var progress: AshArmoryProgress
var progress_button: Button
var _progress_scroll: ScrollContainer
## The card shown now: a cached weapon page or the character page.
var sheet: VBoxContainer
var _pages: AshSheetPages
var _list: VBoxContainer
var _sheet_scroll: ScrollContainer
var _equipped: Array[WeaponDef] = []
var _building: VBoxContainer
var _hint_bar: HBoxContainer
var _pad_hints := false
var _built := false
var _syncing := false

func _init() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func open(p_tab: int = Tab.WEAPONS) -> void:
	_build_ui()
	visible = true
	_equipped = WeaponRegistry.load_loadout().slots.duplicate()
	_pages.clear()  # the comparison follows the loadout saved now
	sheet = null
	progress.profile = SkillProfile.load_profile()
	SkillRuntime.profile = progress.profile
	AshWeaponPower.invalidate()
	show_progress(false)
	preview.sync_view()
	set_tab(p_tab)

func close() -> void:
	if not visible:
		return
	visible = false
	if stage != null:
		stage.release()
	closed.emit()

# ------------------------------------------------------------------ layout

func _build_ui() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.color = Color(0.03, 0.025, 0.035, 1.0)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 16)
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
	gap.custom_minimum_size = Vector2(24, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gap)
	for t in [Tab.WEAPONS, Tab.CHARACTERS]:
		var b := Button.new()
		b.text = "WEAPONS" if t == Tab.WEAPONS else "CHARACTERS"
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		AshStatWidgets.style_action_button(b, 16)
		AshStatWidgets.icon_button(b, &"swords" if t == Tab.WEAPONS else &"fighter", 20.0)
		b.pressed.connect(set_tab.bind(t))
		header.add_child(b)
		tab_buttons.append(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)
	progress_button = Button.new()
	progress_button.text = "SKILLS & UPGRADE"
	progress_button.focus_mode = Control.FOCUS_NONE
	progress_button.toggle_mode = true
	AshStatWidgets.style_action_button(progress_button, 16)
	AshStatWidgets.icon_button(progress_button, &"star", 20.0)
	progress_button.toggled.connect(show_progress)
	header.add_child(progress_button)
	var back := Button.new()
	back.text = "BACK"
	back.focus_mode = Control.FOCUS_NONE
	AshStatWidgets.style_action_button(back, 16)
	AshStatWidgets.icon_button(back, &"back", 20.0)
	back.pressed.connect(close)
	header.add_child(back)

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	list_scroll.add_child(_list)

	preview = AshPreviewPanel.new()
	stage = preview.stage
	body.add_child(preview)

	var sheet_panel := PanelContainer.new()
	sheet_panel.custom_minimum_size = Vector2(SHEET_WIDTH, 0)
	sheet_panel.add_theme_stylebox_override("panel", AshStatWidgets.card_style())
	body.add_child(sheet_panel)
	_sheet_scroll = ScrollContainer.new()
	_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_panel.add_child(_sheet_scroll)
	_pages = AshSheetPages.new()
	_sheet_scroll.add_child(_pages)
	_progress_scroll = ScrollContainer.new()
	_progress_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_progress_scroll.follow_focus = true
	_progress_scroll.visible = false
	sheet_panel.add_child(_progress_scroll)
	progress = AshArmoryProgress.new()
	_progress_scroll.add_child(progress)

	root.add_child(_build_hint_bar())

## Turns the right card over: skills, Mastery and upgrade (weapons only) or the stat card.
func show_progress(on: bool) -> void:
	var shown := on and tab == Tab.WEAPONS and selected_id != &""
	progress_button.set_pressed_no_signal(shown)
	_progress_scroll.visible = shown
	_sheet_scroll.visible = not shown
	if shown:
		progress.show_weapon(WeaponRegistry.get_def(selected_id))
		_progress_scroll.scroll_vertical = 0
		_link_upgrade()
	else:
		progress.disarm()

## Up and down from the buy button go back to the weapon it belongs to.
func _link_upgrade() -> void:
	var at := entry_ids.find(selected_id)
	if at < 0:
		return
	var b := progress.upgrade_button
	var entry := b.get_path_to(entry_buttons[at])
	b.focus_neighbor_top = entry
	b.focus_neighbor_bottom = entry
	b.focus_neighbor_left = b.get_path_to(b)
	b.focus_neighbor_right = b.get_path_to(b)

## Accept on a weapon row opens its skills (and reaches the buy button when it can be pressed); accept again with
## nothing to buy turns the card back.
func _accept_entry() -> bool:
	if tab != Tab.WEAPONS or not entry_buttons.has(get_viewport().gui_get_focus_owner()):
		return false
	if not _progress_scroll.visible:
		show_progress(true)
		if not progress.upgrade_button.disabled:
			progress.upgrade_button.grab_focus()
	elif not progress.upgrade_button.disabled:
		progress.upgrade_button.grab_focus()
	else:
		show_progress(false)
	return true

## Cancel steps back: the armed purchase, then the skills card, then the Armory itself.
func _back() -> void:
	if not _progress_scroll.visible:
		close()
	elif progress.is_armed():
		progress.disarm()
	else:
		show_progress(false)
		var at := entry_ids.find(selected_id)
		if at >= 0:
			entry_buttons[at].grab_focus()

## Shows the weapon in the fighter's hands (AshArmoryStage.View.HAND) or as an object (OBJECT).
func set_view(view: int) -> void:
	preview.set_view(view)

func _build_hint_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 22)
	_hint_bar = bar
	return bar

## Key hints follow the device in use.
func _fill_hints() -> void:
	for child in _hint_bar.get_children():
		_hint_bar.remove_child(child)
		child.queue_free()
	_pad_hints = AshTutorialKeys.pad_mode()
	for hint in PAD_HINTS if _pad_hints else HINTS:
		if hint[1] in ["View", "Skills"] and tab != Tab.WEAPONS:
			continue
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", 5)
		for key in hint[0]:
			item.add_child(AshStatWidgets.keycap(String(key), 12))
		var word := AshStatWidgets.label(String(hint[1]), 12, MUTED)
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(word)
		_hint_bar.add_child(item)

# ------------------------------------------------------------------ entries

func set_tab(p_tab: int) -> void:
	tab = p_tab
	_fill_hints()
	for i in tab_buttons.size():
		tab_buttons[i].set_pressed_no_signal(i == tab)
	for b in entry_buttons:
		_list.remove_child(b)
		b.free()
	entry_buttons.clear()
	entry_ids.clear()
	selected_id = &""
	progress_button.visible = tab == Tab.WEAPONS
	show_progress(false)
	var ids: Array[StringName] = []
	if tab == Tab.WEAPONS:
		for id in WeaponRegistry.owned_ids():
			if WeaponRegistry.get_def(id) != null:
				ids.append(id)
	else:
		for id in CharacterRegistry.ids():
			if CharacterRegistry.is_unlocked(id):
				ids.append(id)
	for id in ids:
		var b := _make_entry(id)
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
		_pages.clear()
		sheet = null
		stage.release()
		return
	select(entry_ids[0])
	if tab == Tab.WEAPONS:
		for id in entry_ids:
			_pages.queue_page(String(id), _fill_weapon.bind(WeaponRegistry.get_def(id)))
	if is_visible_in_tree():
		entry_buttons[0].grab_focus()

## One list row: thumbnail tile on the left, the name (Button.text) beside it.
func _make_entry(id: StringName) -> Button:
	var b := Button.new()
	b.name = "Entry_%s" % id
	b.text = _entry_title(id).to_upper()
	b.custom_minimum_size = Vector2(0, ENTRY_HEIGHT)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	AshUiTheme.style_button(b, 18)
	b.add_theme_color_override("font_color", MUTED)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _entry_style(state))
	var tile := PanelContainer.new()
	tile.name = "Thumb"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _tile_style())
	tile.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	tile.offset_left = THUMB_INSET
	tile.offset_right = THUMB_INSET + THUMB_SIZE
	tile.offset_top = -THUMB_SIZE * 0.5
	tile.offset_bottom = THUMB_SIZE * 0.5
	tile.grow_vertical = Control.GROW_DIRECTION_BOTH
	b.add_child(tile)
	tile.add_child(_thumb_content(id))
	var slot := _equipped_slot(id) if tab == Tab.WEAPONS else -1
	if slot >= 0:
		b.add_child(_slot_badge(slot))
	b.pressed.connect(select.bind(id))
	b.focus_entered.connect(select.bind(id))
	return b

func _thumb_content(id: StringName) -> Control:
	if tab == Tab.WEAPONS:
		var art := TextureRect.new()
		art.texture = AshWeaponArt.texture(id)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.custom_minimum_size = Vector2(THUMB_SIZE, THUMB_SIZE)
		return art
	var tint := EMBER
	var cdef := CharacterRegistry.get_def(id)
	if cdef != null and cdef.palette.size() > 2:
		tint = cdef.palette[1]
	var icon := AshIcon.make(&"fighter", THUMB_SIZE * 0.62, tint)
	icon.custom_minimum_size = Vector2(THUMB_SIZE, THUMB_SIZE)
	return icon

func _tile_style() -> StyleBoxFlat:
	var s := AshStatWidgets.chip_style()
	s.bg_color = Color(0.03, 0.024, 0.036, 0.95)
	s.set_content_margin_all(0.0)
	return s

func _entry_style(state: String, selected := false) -> StyleBoxFlat:
	var s := AshStatWidgets.chip_style()
	s.content_margin_left = THUMB_INSET * 2.0 + THUMB_SIZE
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	if selected:
		s.bg_color = Color(0.22, 0.11, 0.095, 0.9)
		s.border_color = EMBER
		s.set_border_width_all(2)
	elif state == "hover" or state == "focus":
		s.bg_color = Color(0.17, 0.095, 0.09, 0.85)
		s.border_color = Color(EMBER, 0.7)
	elif state == "pressed":
		s.bg_color = Color(0.26, 0.12, 0.1, 0.95)
		s.border_color = EMBER
	return s

## Index of the saved loadout slot holding `id`, or -1.
func _equipped_slot(id: StringName) -> int:
	for i in _equipped.size():
		if _equipped[i] != null and _equipped[i].id == id:
			return i
	return -1

## Small numbered plate on the row of an equipped weapon (1 = main, 2 = second).
func _slot_badge(slot: int) -> PanelContainer:
	var badge := AshStatWidgets.keycap(str(slot + 1), 11)
	badge.name = "EquippedBadge"
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -26.0
	badge.offset_right = -6.0
	badge.offset_top = 6.0
	return badge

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
		entry_buttons[i].add_theme_stylebox_override("normal", _entry_style("normal", current))
	if tab == Tab.WEAPONS:
		_show_weapon(WeaponRegistry.get_def(id))
	else:
		_show_character(CharacterRegistry.get_def(id))
	_sheet_scroll.scroll_vertical = 0
	preview.content_changed(tab == Tab.WEAPONS)
	if _progress_scroll.visible:
		progress.show_weapon(WeaponRegistry.get_def(id))
		_link_upgrade()
	_fade_in()
	_syncing = false

## Short, non-blocking transition when the selection changes.
func _fade_in() -> void:
	preview.fade_in()
	if is_inside_tree():
		sheet.modulate.a = 0.25
		create_tween().tween_property(sheet, "modulate:a", 1.0, FADE_SECONDS)

# ------------------------------------------------------------------ 3D models

func _show_weapon(def: WeaponDef) -> void:
	stage.show_weapon(def)
	sheet = _pages.show_page(String(def.id), _fill_weapon.bind(def))
	name_label = sheet.get_node("NameLabel") as Label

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
	stage.release()
	stage.set_demo_weapon(null)
	stage.set_accent(EMBER)
	stage.show_pieces(pieces, false)
	if anim_root != null:
		# The preview player is disabled; let the model (skeleton animator, weapon mounting) still tick.
		anim_root.process_mode = Node.PROCESS_MODE_ALWAYS
		stage.play_idle(anim_root)
	var key := "character/%s" % def.id
	sheet = _pages.show_page(key, _fill_character.bind(AshCharacterStats.for_character(def)))
	name_label = sheet.get_node("NameLabel") as Label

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

## First sentence of `text`, cut on a word boundary at `max_chars` with an ellipsis. Display only; data is untouched.
static func short_text(text: String, max_chars: int, first_sentence := true) -> String:
	var clean := text.strip_edges().replace("\n", " ")
	var stop := clean.find(". ") if first_sentence else -1
	if stop >= 0:
		clean = clean.substr(0, stop + 1)
	if clean.length() <= max_chars:
		return clean
	var cut := clean.rfind(" ", max_chars)
	return clean.substr(0, cut if cut > 0 else max_chars).rstrip(" ,;:.") + "…"

func _head(stats: Dictionary) -> void:
	name_label = AshStatWidgets.label(String(stats.get("display_name", "")), 36, INK, true)
	name_label.name = "NameLabel"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_building.add_child(name_label)
	var tags := HFlowContainer.new()
	tags.name = "Tags"
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_theme_constant_override("h_separation", 10)
	tags.add_theme_constant_override("v_separation", 6)
	var epithet := String(stats.get("epithet", ""))
	if epithet != "":
		var e := AshStatWidgets.label(epithet.to_upper(), 12, EMBER)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tags.add_child(e)
	var element := String(stats.get("element", "none"))
	if element != "" and element != "none":
		var cold := element.contains("ice")
		tags.add_child(AshStatWidgets.tag(&"flame" if element.contains("fire") else &"sparkle", element.replace("_", " / ").to_upper(), "Element", CHILL if cold and not element.contains("fire") else EMBER))
	_building.add_child(tags)

func _flavour(text: String, full: String, first_sentence := true) -> void:
	if text == "":
		return
	var l := AshStatWidgets.label(short_text(text, FLAVOUR_MAX_CHARS, first_sentence), 15, MUTED, true)
	l.name = "Flavour"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = 2
	l.custom_minimum_size = Vector2(SHEET_WIDTH - 60.0, 0)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.tooltip_text = full
	_building.add_child(l)

func _divider() -> void:
	var line := ColorRect.new()
	line.color = AshUiTheme.PANEL_EDGE
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_building.add_child(line)

func _ratings(ratings: Dictionary, keys: Array[String]) -> void:
	_building.add_child(AshStatWidgets.icon_rating_grid(ratings, keys, RATING_ICONS, RATING_LABELS))

func _chips(rows: Array) -> void:
	var grid := GridContainer.new()
	grid.name = "Chips"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for row in rows:
		grid.add_child(AshStatWidgets.chip(StringName(row[0]), String(row[1]), String(row[2]), String(row[3]) if row.size() > 3 else ""))
	_building.add_child(grid)

func _fill_weapon(page: VBoxContainer, def: WeaponDef) -> void:
	var main: WeaponDef = _equipped[0] if not _equipped.is_empty() else null
	var slot := _equipped_slot(def.id) if def != null else -1
	var status := ""
	if slot >= 0:
		status = "Equipped as %s weapon" % ("main" if slot == 0 else "second")
	AshWeaponSheet.fill(page, def, main if slot != 0 else null, status, SHEET_WIDTH - 40.0)

## Character rows go to `page`; the helpers below write to `_building`.
func _fill_character(page: VBoxContainer, stats: Dictionary) -> void:
	page.add_theme_constant_override("separation", SECTION_GAP)
	_building = page
	_head(stats)
	var personality := String(stats.get("personality", ""))
	var lore := String(stats.get("lore", ""))
	_flavour(personality if personality != "" else lore, lore if lore != "" else personality, personality == "")
	_divider()
	_ratings(stats.get("ratings", {}), AshCharacterStats.RATING_KEYS)
	_divider()
	var dodge: Dictionary = stats.get("dodge", {})
	var guard: Dictionary = stats.get("guard", {})
	var iframes := int(dodge.get("invuln_ticks", 0))
	var perfect := int(guard.get("perfect_ticks", 0))
	_chips([
		[&"heart", "%.0f" % float(stats.get("max_health", 0.0)), "Max HP"],
		[&"chevrons", "%.1f m/s" % float(stats.get("move_speed_mps", 0.0)), "Move speed"],
		[&"reach", "%.1f m · x%d" % [float(dodge.get("distance_m", 0.0)), int(dodge.get("charges", 0))], "Dodge", "Dodge: %.1f m, %d charges" % [float(dodge.get("distance_m", 0.0)), int(dodge.get("charges", 0))]],
		[&"clock", "%d ticks" % iframes, "I-frames", "%d i-frames (%d ms)" % [iframes, _ms(iframes)]],
		[&"shield", "%d ticks" % perfect, "Perfect guard", "Perfect guard window: %d ticks (%d ms)" % [perfect, _ms(perfect)]],
		[&"sword", "x%.1f" % float(stats.get("damage_mult", 1.0)), "Damage"],
	])
	var ability: Dictionary = stats.get("ability", {})
	var passive: Dictionary = stats.get("passive", {})
	if bool(ability.get("has_ability", false)):
		_skill_card(&"flame", "%s · %.0f s" % [String(ability.get("name", "")), float(ability.get("cooldown", 0.0))], AshUiTheme.glue_units(String(ability.get("text", ""))))
	else:
		_skill_card(&"lock", "No active ability", "")
	if String(passive.get("name", "")) != "":
		_skill_card(&"star", String(passive.get("name", "")), String(passive.get("text", "")))

## Ability / passive row: icon, name, one short line (full text in the tooltip).
func _skill_card(kind: StringName, title: String, text: String) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = text if text != "" else title
	panel.add_theme_stylebox_override("panel", AshStatWidgets.chip_style())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var icon := AshIcon.make(kind, 26.0, EMBER if text != "" else MUTED)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(AshStatWidgets.label(title, 16, INK if text != "" else MUTED))
	if text != "":
		var body := AshStatWidgets.label(short_text(text, ABILITY_MAX_CHARS), 12, MUTED)
		body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(body)
	_building.add_child(panel)

# ------------------------------------------------------------------ input

func switch_tab(direction: int) -> void:
	set_tab((tab + direction + 2) % 2)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	AshTutorialKeys.note_event(event)
	var handled := true
	if event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action_pressed("ui_left") and not event.is_echo():
		switch_tab(-1)
	elif event.is_action_pressed("ui_right") and not event.is_echo():
		switch_tab(1)
	elif event.is_action_pressed("ui_accept") and not event.is_echo() and _accept_entry():
		pass
	elif preview.handle_input(event):
		pass
	elif event.is_action_pressed("ui_page_down"):
		_sheet_scroll.scroll_vertical += 160
	elif event.is_action_pressed("ui_page_up"):
		_sheet_scroll.scroll_vertical -= 160
	else:
		handled = false
	if visible and AshTutorialKeys.pad_mode() != _pad_hints:
		_fill_hints()
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()
