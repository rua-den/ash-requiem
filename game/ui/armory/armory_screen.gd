class_name AshArmory
extends Control
## Armory: inspect every weapon and character up close. Left picture list, centre 3D stage, right stat card.
## Image-led: rows are thumbnail + name, ratings are icon + pips, numbers sit in small icon chips.
## Data-driven from WeaponRegistry / CharacterRegistry and AshWeaponStats / AshCharacterStats; presentation only.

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
const WEAPON_ART_DIR := "res://game/ui/art/loadout/%s.png"
const LIST_WIDTH := 250.0
const SHEET_WIDTH := 440.0
const ENTRY_HEIGHT := 68.0
const THUMB_SIZE := 54.0
const THUMB_INSET := 8.0
const FLAVOUR_MAX_CHARS := 92
const ABILITY_MAX_CHARS := 120
const SECTION_GAP := 8
const GLOW_SIZE := 256
## Hint bar: key caps and the one word each does.
const HINTS: Array = [
	[["↑", "↓"], "Pick"], [["←", "→"], "Tab"], [["Drag"], "Rotate"], [["Wheel"], "Zoom"], [["R"], "Reset"], [["Esc"], "Back"],
]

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
var _art_cache: Dictionary[StringName, Texture2D] = {}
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

	body.add_child(_build_stage_panel())

	var sheet_panel := PanelContainer.new()
	sheet_panel.custom_minimum_size = Vector2(SHEET_WIDTH, 0)
	sheet_panel.add_theme_stylebox_override("panel", AshStatWidgets.card_style())
	body.add_child(sheet_panel)
	_sheet_scroll = ScrollContainer.new()
	_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_panel.add_child(_sheet_scroll)
	sheet = VBoxContainer.new()
	sheet.name = "Sheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_constant_override("separation", SECTION_GAP)
	_sheet_scroll.add_child(sheet)

	root.add_child(_build_hint_bar())

## Framed stage: an ember glow painted behind the transparent 3D viewport.
func _build_stage_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var frame := AshStatWidgets.card_style()
	frame.bg_color = Color(0.03, 0.024, 0.036, 1.0)
	frame.set_content_margin_all(0.0)
	panel.add_theme_stylebox_override("panel", frame)
	var glow := GradientTexture2D.new()
	glow.width = GLOW_SIZE
	glow.height = GLOW_SIZE
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.52)
	glow.fill_to = Vector2(0.5, 1.02)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(EMBER, 0.2), Color(EMBER, 0.06), Color(EMBER, 0.0)])
	glow.gradient = ramp
	var backdrop := TextureRect.new()
	backdrop.texture = glow
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(backdrop)
	stage = AshArmoryStage.new()
	stage.name = "Stage"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(300, 300)
	panel.add_child(stage)
	return panel

func _build_hint_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 22)
	for hint in HINTS:
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", 5)
		for key in hint[0]:
			item.add_child(AshStatWidgets.keycap(String(key), 12))
		var word := AshStatWidgets.label(String(hint[1]), 12, MUTED)
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(word)
		bar.add_child(item)
	return bar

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
		_clear_sheet()
		stage.clear()
		return
	select(entry_ids[0])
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
	tile.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if tab == Tab.WEAPONS else _tile_style())  # weapons: art only, no box
	tile.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	tile.offset_left = THUMB_INSET
	tile.offset_right = THUMB_INSET + THUMB_SIZE
	tile.offset_top = -THUMB_SIZE * 0.5
	tile.offset_bottom = THUMB_SIZE * 0.5
	tile.grow_vertical = Control.GROW_DIRECTION_BOTH
	b.add_child(tile)
	tile.add_child(_thumb_content(id))
	b.pressed.connect(select.bind(id))
	b.focus_entered.connect(select.bind(id))
	return b

func _thumb_content(id: StringName) -> Control:
	if tab == Tab.WEAPONS:
		var art := TextureRect.new()
		art.texture = _weapon_art(id)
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

## Cropped to the painted area; falls back to the def's own icon. Null when a weapon ships neither.
func _weapon_art(id: StringName) -> Texture2D:
	if _art_cache.has(id):
		return _art_cache[id]
	var def := WeaponRegistry.get_def(id)
	var path := WEAPON_ART_DIR % String(id)
	var art := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if art == null and def != null:
		art = def.icon
	if art != null:
		var source := art.get_image()
		var region := source.get_used_rect() if source != null else Rect2i()
		if region.has_area():
			var cropped := AtlasTexture.new()
			cropped.atlas = art
			cropped.region = Rect2(region)
			cropped.filter_clip = true
			art = cropped
	_art_cache[id] = art
	return art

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
	_fill_weapon(AshWeaponStats.for_weapon(def), def != null and def.is_ranged())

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
	sheet.add_child(name_label)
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
	sheet.add_child(tags)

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
	sheet.add_child(l)

func _divider() -> void:
	var line := ColorRect.new()
	line.color = AshUiTheme.PANEL_EDGE
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(line)

func _ratings(ratings: Dictionary, keys: Array[String]) -> void:
	sheet.add_child(AshStatWidgets.icon_rating_grid(ratings, keys, RATING_ICONS, RATING_LABELS))

func _chips(rows: Array) -> void:
	var grid := GridContainer.new()
	grid.name = "Chips"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for row in rows:
		grid.add_child(AshStatWidgets.chip(StringName(row[0]), String(row[1]), String(row[2]), String(row[3]) if row.size() > 3 else ""))
	sheet.add_child(grid)

func _fill_weapon(stats: Dictionary, ranged: bool) -> void:
	_head(stats)
	var lore := String(stats.get("lore", ""))
	_flavour(lore, lore)
	_divider()
	var rating_keys: Array[String] = AshWeaponStats.RATING_KEYS.duplicate()
	# Projectile flight is not represented by the melee hit-volume rating.
	if ranged:
		rating_keys.erase("reach")
	_ratings(stats.get("ratings", {}), rating_keys)
	_divider()
	var dmg: Dictionary = stats.get("damage", {})
	var chain: Dictionary = stats.get("light_chain", {})
	var reach: Dictionary = stats.get("reach", {})
	var posture: Dictionary = stats.get("posture", {})
	var ticks := int(stats.get("attack_speed_ticks", 0))
	var arc := float(reach.get("arc_half_angle_deg", 0.0)) * 2.0
	var reach_chip: Array = [&"reach", "%.1f m" % float(reach.get("max_m", 0.0)), "Melee reach",
		"Melee reach: light %.1f m, heavy %.1f m, max %.1f m" % [float(reach.get("light_m", 0.0)), float(reach.get("heavy_m", 0.0)), float(reach.get("max_m", 0.0))]]
	var arc_chip: Array = [&"slash", ("%.0f°" % arc) if arc > 0.0 else "All-round", "Arc", "Swing arc"]
	if ranged:
		reach_chip = [&"reach", "Projectile", "Ranged attack", "Projectile flight depends on the shot and trajectory; not a melee reach limit."]
		arc_chip = [&"slash", "Ballistic", "Trajectory", "Shots travel along a projectile trajectory."]
	_chips([
		[&"sword", "%.0f / %.0f / %.0f" % [float(dmg.get("light", 0.0)), float(dmg.get("heavy", 0.0)), float(dmg.get("finisher", 0.0))], "Light/heavy/finish",
			"Damage: light %.0f, heavy %.0f, finisher %.0f" % [float(dmg.get("light", 0.0)), float(dmg.get("heavy", 0.0)), float(dmg.get("finisher", 0.0))]],
		[&"combo", "%d %s · %.0f DPS" % [int(chain.get("hits", 0)), "hit" if int(chain.get("hits", 0)) == 1 else "hits", float(chain.get("dps", 0.0))], "Light chain",
			"Light chain: %d hits, %.0f damage, %.1f DPS" % [int(chain.get("hits", 0)), float(chain.get("damage_total", 0.0)), float(chain.get("dps", 0.0))]],
		[&"clock", "%d ticks" % ticks, "First hit", "%d ticks (%d ms) to first hit" % [ticks, _ms(ticks)]],
		reach_chip,
		arc_chip,
		[&"focus", "%.0f / %.0f / %.0f" % [float(posture.get("light", 0.0)), float(posture.get("heavy", 0.0)), float(posture.get("finisher", 0.0))], "Posture",
			"Posture damage: light %.0f, heavy %.0f, finisher %.0f, full chain %.0f" % [float(posture.get("light", 0.0)), float(posture.get("heavy", 0.0)), float(posture.get("finisher", 0.0)), float(posture.get("per_chain", 0.0))]],
	])
	var tags := HFlowContainer.new()
	tags.name = "Specials"
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_theme_constant_override("h_separation", 8)
	tags.add_theme_constant_override("v_separation", 8)
	for status: Dictionary in stats.get("statuses", []):
		var kind := String(status.get("kind", ""))
		tags.add_child(AshStatWidgets.tag(&"flame" if kind == "burn" else (&"drop" if kind == "chill" else &"lock"), kind.capitalize(), String(status.get("text", "")), CHILL if kind == "chill" else EMBER))
	for special in stats.get("special", []):
		tags.add_child(AshStatWidgets.tag(_special_icon(String(special)), String(special), String(special)))
	if tags.get_child_count() > 0:
		sheet.add_child(tags)

func _special_icon(text: String) -> StringName:
	if text.begins_with("Projectile"):
		return &"reach"
	if text.begins_with("Pierce"):
		return &"slash"
	if text.begins_with("Charge"):
		return &"bolt"
	if text.begins_with("Grapple"):
		return &"lock"
	if text.begins_with("Counter") or text.begins_with("Guard"):
		return &"shield"
	return &"sparkle"

func _fill_character(stats: Dictionary) -> void:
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
	sheet.add_child(panel)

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
