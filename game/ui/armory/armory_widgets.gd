class_name AshStatWidgets
extends RefCounted
## Small shared builders for stat sheets and image-led menus: 1..5 rating pips, icon chips, key-cap pills,
## icon buttons, labels. Used by the Armory, the Controls & Settings menu and the pre-run pickers.

const SEGMENTS := 5
const CARD_FILL := Color(0.055, 0.042, 0.058, 0.92)
const CHIP_FILL := Color(0.095, 0.07, 0.08, 0.9)
const CAP_FILL := Color(0.15, 0.11, 0.12, 1.0)
const CAP_EDGE := Color(0.55, 0.42, 0.38, 1.0)
const PIP_OFF := Color(0.45, 0.32, 0.29, 0.28)
const PIP_RADIUS := 2
const CARD_RADIUS := 8
const CHIP_RADIUS := 7
const CAP_RADIUS := 5
const ICON_INSET := 10.0
const ICON_GAP := 8.0

class RatingBar extends Control:
	var value := 0
	var seg_w := 10.0
	var seg_h := 7.0
	var gap := 3.0
	var _on := StyleBoxFlat.new()
	var _off := StyleBoxFlat.new()

	func _init(p_value: int = 0, p_seg_w: float = 10.0, p_seg_h: float = 7.0) -> void:
		value = p_value
		seg_w = p_seg_w
		seg_h = p_seg_h
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(float(SEGMENTS) * (seg_w + gap) - gap, seg_h + 2.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_on.bg_color = AshUiTheme.EMBER
		_off.bg_color = PIP_OFF
		_on.set_corner_radius_all(PIP_RADIUS)
		_off.set_corner_radius_all(PIP_RADIUS)

	func _draw() -> void:
		for i in SEGMENTS:
			draw_style_box(_on if i < value else _off, Rect2(float(i) * (seg_w + gap), 1.0, seg_w, seg_h))

static func label(text: String, font_size: int, color: Color, serif := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if serif:
		l.add_theme_font_override("font", AshUiTheme.serif())
	return l

## Two-column grid: rating name + bar for each key in `keys`. `ratings` is the "ratings" dictionary of a stat sheet.
static func rating_grid(ratings: Dictionary, keys: Array[String], font_size := 12, seg_w := 12.0, name_width := 84.0) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	for key in keys:
		var name_label := label(key.to_upper(), font_size, AshUiTheme.MUTED)
		name_label.custom_minimum_size = Vector2(name_width, 0.0)
		name_label.name = "Name_%s" % key
		grid.add_child(name_label)
		var bar := RatingBar.new(int(ratings.get(key, 0)), seg_w, float(font_size) * 0.6)
		bar.name = "Bar_%s" % key
		grid.add_child(bar)
	return grid

## Compact block: header line plus rating grid, for the pickers.
static func compact_ratings(title: String, ratings: Dictionary, keys: Array[String]) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	if title != "":
		box.add_child(label(title.to_upper(), 11, AshUiTheme.EMBER))
	box.add_child(rating_grid(ratings, keys, 10, 9.0, 66.0))
	return box

# ------------------------------------------------------------------ image-led builders

## Rating rows as icon + short name + pips (same two-cell-per-row layout as rating_grid, so `Bar_<key>` stays findable).
## `icons` maps rating key -> AshIcon kind, `names` maps key -> short display name.
static func icon_rating_grid(ratings: Dictionary, keys: Array[String], icons: Dictionary, names: Dictionary, pip_w := 34.0, pip_h := 10.0) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	for key in keys:
		var head := icon_text(StringName(icons.get(key, &"")), String(names.get(key, key)).to_upper(), 12, AshUiTheme.MUTED, 20.0)
		head.name = "Name_%s" % key
		head.custom_minimum_size = Vector2(132.0, 0.0)
		grid.add_child(head)
		var bar := RatingBar.new(int(ratings.get(key, 0)), pip_w, pip_h)
		bar.name = "Bar_%s" % key
		bar.tooltip_text = "%s %d / %d" % [String(names.get(key, key)), int(ratings.get(key, 0)), SEGMENTS]
		bar.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(bar)
	return grid

## Icon followed by a label, vertically centred.
static func icon_text(kind: StringName, text: String, font_size: int, color: Color, icon_px: float = 20.0, icon_tint: Color = AshUiTheme.EMBER) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var icon := AshIcon.make(kind, icon_px, icon_tint)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var l := label(text, font_size, color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row

static func chip_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = CHIP_FILL
	s.border_color = AshUiTheme.PANEL_EDGE
	s.set_border_width_all(1)
	s.set_corner_radius_all(CHIP_RADIUS)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 7.0
	s.content_margin_bottom = 7.0
	return s

static func card_style() -> StyleBoxFlat:
	var s := chip_style()
	s.bg_color = CARD_FILL
	s.set_corner_radius_all(CARD_RADIUS)
	s.content_margin_left = 18.0
	s.content_margin_right = 18.0
	s.content_margin_top = 14.0
	s.content_margin_bottom = 16.0
	return s

## Stat chip: icon, one value, one tiny caption. `tooltip` carries the full wording.
static func chip(kind: StringName, value: String, caption: String, tooltip := "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = tooltip if tooltip != "" else caption
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", chip_style())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var icon := AshIcon.make(kind, 26.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var v := label(value, 17, AshUiTheme.INK)
	v.name = "Value"
	v.clip_text = true
	col.add_child(v)
	var c := label(caption.to_upper(), 10, AshUiTheme.MUTED)
	c.name = "Caption"
	col.add_child(c)
	return panel

## Small rounded tag (icon + short text), for statuses / specials / element.
static func tag(kind: StringName, text: String, tooltip := "", tint: Color = AshUiTheme.EMBER) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = tooltip if tooltip != "" else text
	var style := chip_style()
	style.set_corner_radius_all(14)
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	style.content_margin_left = 9.0
	style.content_margin_right = 12.0
	style.border_color = Color(tint.r, tint.g, tint.b, 0.55)
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(icon_text(kind, text, 13, AshUiTheme.INK, 16.0, tint))
	return panel

static func keycap_style(fill: Color = CAP_FILL, edge: Color = CAP_EDGE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.border_width_bottom = 3
	s.set_corner_radius_all(CAP_RADIUS)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 3.0
	s.content_margin_bottom = 3.0
	return s

## Static key-cap pill (hint bars, cheat sheet).
static func keycap(text: String, font_size := 13) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := keycap_style()
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	panel.add_theme_stylebox_override("panel", style)
	var l := label(text, font_size, AshUiTheme.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	panel.custom_minimum_size = Vector2(float(font_size) * 1.9, 0.0)
	return panel

## Restyles a Button as an interactive key cap (rebind buttons).
static func style_keycap_button(b: Button, font_size := 15) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", AshUiTheme.INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", AshUiTheme.MUTED)
	b.add_theme_stylebox_override("normal", keycap_style())
	b.add_theme_stylebox_override("hover", keycap_style(Color(0.24, 0.13, 0.11), AshUiTheme.EMBER))
	b.add_theme_stylebox_override("pressed", keycap_style(Color(0.42, 0.2, 0.14), AshUiTheme.GOLD))
	b.add_theme_stylebox_override("focus", keycap_style(Color(0.22, 0.12, 0.1), AshUiTheme.GOLD))
	var off := keycap_style(Color(0.09, 0.07, 0.08, 0.7), Color(0.3, 0.25, 0.25, 0.5))
	off.border_width_bottom = 1
	b.add_theme_stylebox_override("disabled", off)

## Rounded action button (Apply, Back, tabs): dark fill, ember edge on hover, ember fill when pressed / toggled on.
static func style_action_button(b: Button, font_size := 16) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", AshUiTheme.MUTED)
	for color_name in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(color_name, AshUiTheme.INK)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var s := chip_style()
		s.content_margin_left = 16.0
		s.content_margin_right = 16.0
		s.content_margin_top = 8.0
		s.content_margin_bottom = 8.0
		s.bg_color = Color(0.12, 0.088, 0.095, 0.9)
		match state:
			"hover":
				s.bg_color = Color(0.22, 0.11, 0.1, 0.95)
				s.border_color = AshUiTheme.EMBER
			"pressed", "hover_pressed":
				s.bg_color = Color(0.4, 0.19, 0.13, 0.95)
				s.border_color = AshUiTheme.EMBER
			"focus":
				s.bg_color = Color(0.2, 0.1, 0.09, 0.95)
				s.border_color = AshUiTheme.GOLD
				s.set_border_width_all(2)
			"disabled":
				s.bg_color = Color(0.08, 0.06, 0.07, 0.5)
		b.add_theme_stylebox_override(state, s)

## Left-pads a styled Button and parks an AshIcon in the gap (text stays in Button.text).
static func icon_button(b: Button, kind: StringName, icon_px := 20.0, tint: Color = AshUiTheme.EMBER) -> AshIcon:
	var pad := ICON_INSET + icon_px + ICON_GAP
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var base := b.get_theme_stylebox(state) as StyleBoxFlat
		if base == null:
			continue
		var s := base.duplicate() as StyleBoxFlat
		s.content_margin_left = pad
		b.add_theme_stylebox_override(state, s)
	var icon := AshIcon.make(kind, icon_px, tint)
	icon.name = "Icon"
	icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	icon.offset_left = ICON_INSET
	icon.offset_right = ICON_INSET + icon_px
	icon.offset_top = -icon_px * 0.5
	icon.offset_bottom = icon_px * 0.5
	icon.grow_vertical = Control.GROW_DIRECTION_BOTH
	b.add_child(icon)
	return icon

## Round knob texture (generated, no image files) for slider grabbers.
static func knob_texture(px: int, fill: Color, ring: Color) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c := Vector2(float(px) * 0.5 - 0.5, float(px) * 0.5 - 0.5)
	var r := float(px) * 0.5 - 0.5
	for y in px:
		for x in px:
			var d := Vector2(float(x), float(y)).distance_to(c)
			var col := Color(0, 0, 0, 0)
			if d <= r - 2.5:
				col = fill
			elif d <= r:
				col = ring
			col.a *= clampf(r + 1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
