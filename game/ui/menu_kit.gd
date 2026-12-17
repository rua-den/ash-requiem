extends RefCounted
## Shared look of the title, pause and intro screens: icon-tile buttons that light up on focus/hover, icon tiles and
## key-cap hint pills. Presentation only; preload it (`const MenuKit := preload("res://game/ui/menu_kit.gd")`).

const INK := AshUiTheme.INK
const MUTED := AshUiTheme.MUTED
const EMBER := AshUiTheme.EMBER
const ROW_HEIGHT := 44.0
const FONT_SIZE := 20
const TILE := 30.0
const TILE_INSET := 6
const TILE_MARGIN := 9.0
const TEXT_INDENT := 54.0
const CHEVRON := 18.0
const CHEVRON_MARGIN := 12.0
const GLOW_SIZE := 9
const ICON_REST := Color(0.78, 0.52, 0.42)
const ICON_LIT := Color(1.0, 0.88, 0.74)
const REST_FILL := Color(0.07, 0.05, 0.06, 0.55)
const REST_EDGE := Color(0.45, 0.32, 0.29, 0.4)
const LIT_FILL := Color(0.3, 0.14, 0.11, 0.9)
const PRESSED_FILL := Color(0.42, 0.18, 0.12, 0.95)
const BRIGHT_EDGE := Color(1.0, 0.6, 0.42)
const GLOW := Color(0.9, 0.42, 0.26, 0.3)
const CAP_FILL := Color(0.13, 0.1, 0.11, 0.92)
const CAP_EDGE := Color(0.55, 0.4, 0.35, 0.85)
const CAP_FONT_SIZE := 12
const TILE_META := &"menu_kit_tile"
const CHEVRON_META := &"menu_kit_chevron"

static func _button_style(fill: Color, edge: Color, bar: int, glow: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.border_width_left = bar
	style.border_width_top = 1 if bar > 1 else 0
	style.border_width_right = 1 if bar > 1 else 0
	style.border_width_bottom = 1 if bar > 1 else 0
	style.set_corner_radius_all(3)
	style.content_margin_left = TEXT_INDENT
	style.content_margin_right = CHEVRON + CHEVRON_MARGIN * 2.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	if glow:
		style.shadow_color = GLOW
		style.shadow_size = GLOW_SIZE
	return style

static func _tile_style(lit: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.5, 0.2, 0.13, 0.95) if lit else Color(0.04, 0.03, 0.04, 0.7)
	style.border_color = BRIGHT_EDGE if lit else REST_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style

## A small square plate with a glyph on it. `AshIcon` is the plate's only child.
static func tile(kind: StringName, px: float = TILE, tint: Color = ICON_REST) -> Panel:
	var plate := Panel.new()
	plate.custom_minimum_size = Vector2(px, px)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", _tile_style(false))
	var icon := AshIcon.make(kind, px - TILE_INSET * 2.0, tint)
	plate.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, TILE_INSET)
	return plate

static func set_tile_lit(plate: Panel, lit: bool) -> void:
	plate.add_theme_stylebox_override("panel", _tile_style(lit))
	var icon := plate.get_child(0) as AshIcon
	icon.tint = ICON_LIT if lit else ICON_REST

## A menu row: glyph tile on the left, short label, a chevron when focused or hovered.
static func make_button(text: String, tooltip: String, kind: StringName, font_size: int = FONT_SIZE) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", MUTED)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_stylebox_override("normal", _button_style(REST_FILL, REST_EDGE, 1, false))
	b.add_theme_stylebox_override("hover", _button_style(LIT_FILL, BRIGHT_EDGE, 4, true))
	b.add_theme_stylebox_override("hover_pressed", _button_style(PRESSED_FILL, BRIGHT_EDGE, 5, true))
	b.add_theme_stylebox_override("pressed", _button_style(PRESSED_FILL, BRIGHT_EDGE, 5, true))
	b.add_theme_stylebox_override("focus", _button_style(LIT_FILL, BRIGHT_EDGE, 4, true))
	var plate := tile(kind)
	b.add_child(plate)
	plate.anchor_top = 0.5
	plate.anchor_bottom = 0.5
	plate.offset_left = TILE_MARGIN
	plate.offset_right = TILE_MARGIN + TILE
	plate.offset_top = -TILE * 0.5
	plate.offset_bottom = TILE * 0.5
	var chevron := AshIcon.make(&"chevron_right", CHEVRON, ICON_LIT)
	chevron.visible = false
	b.add_child(chevron)
	chevron.anchor_left = 1.0
	chevron.anchor_right = 1.0
	chevron.anchor_top = 0.5
	chevron.anchor_bottom = 0.5
	chevron.offset_left = -(CHEVRON + CHEVRON_MARGIN)
	chevron.offset_right = -CHEVRON_MARGIN
	chevron.offset_top = -CHEVRON * 0.5
	chevron.offset_bottom = CHEVRON * 0.5
	b.set_meta(TILE_META, plate)
	b.set_meta(CHEVRON_META, chevron)
	var refresh := func() -> void: sync_lit(b)
	b.focus_entered.connect(refresh)
	b.focus_exited.connect(refresh)
	b.mouse_entered.connect(refresh)
	b.mouse_exited.connect(refresh)
	return b

## Tile and chevron follow the button's focus/hover state.
static func sync_lit(b: Button) -> void:
	if not is_instance_valid(b) or not b.has_meta(TILE_META):
		return
	var lit := b.has_focus() or b.is_hovered()
	set_tile_lit(b.get_meta(TILE_META) as Panel, lit)
	(b.get_meta(CHEVRON_META) as AshIcon).visible = lit

## One key-cap pill ("J", "Enter", "Esc").
static func keycap(key_text: String) -> Label:
	var cap := Label.new()
	cap.text = key_text
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.custom_minimum_size = Vector2(22.0, 0.0)
	cap.add_theme_font_size_override("font_size", CAP_FONT_SIZE)
	cap.add_theme_color_override("font_color", INK)
	var plate := StyleBoxFlat.new()
	plate.bg_color = CAP_FILL
	plate.border_color = CAP_EDGE
	plate.set_border_width_all(1)
	plate.border_width_bottom = 3
	plate.set_corner_radius_all(4)
	plate.content_margin_left = 7.0
	plate.content_margin_right = 7.0
	plate.content_margin_top = 1.0
	plate.content_margin_bottom = 1.0
	cap.add_theme_stylebox_override("normal", plate)
	return cap

## Key caps followed by a one-word action, added to `parent` as a single group.
static func hint(parent: Node, keys: Array[String], word: String) -> void:
	var group := HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 4)
	for key_text in keys:
		group.add_child(keycap(key_text))
	var label := Label.new()
	label.text = word
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", CAP_FONT_SIZE)
	label.add_theme_color_override("font_color", MUTED)
	group.add_child(label)
	parent.add_child(group)
