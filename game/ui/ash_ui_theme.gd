class_name AshUiTheme
extends RefCounted
## Shared ink/ember visual language for the playtest HUD, pause and controls menus
## (same palette and serif approach as the main menu).

const INK := Color("e8dfd4")
const MUTED := Color("b3a7a1")
const EMBER := Color("e08b68")
const CRIMSON := Color("b3262b")
const GOLD := Color("d9b36a")
const PANEL := Color(0.04, 0.035, 0.05, 0.72)
const PANEL_EDGE := Color(0.45, 0.32, 0.29, 0.45)

static var _serif: FontVariation

## Serif with LINING figures (Georgia's old-style numerals make "1" read as "r" in HUD numbers).
## Cambria is first because it ships lining figures; "lnum" is requested for fonts that support it.
static func serif() -> Font:
	if _serif == null:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Cambria", "Times New Roman", "Liberation Serif", "DejaVu Serif", "Georgia"])
		_serif = FontVariation.new()
		_serif.base_font = base
		_serif.opentype_features = {"lnum": 1}
	return _serif

## Non-breaking space between a number and its unit ("3.2 m", "6 s", "4 HP") so a wrapped line never splits them.
static func glue_units(text: String) -> String:
	var re := RegEx.create_from_string("(\\d) (m/s|ms|m|s|HP|x)\\b")
	return re.sub(text, "$1\u00A0$2", true)

## Wide-spaced uppercase for a "small caps" look.
static func spaced(text: String) -> String:
	return " ".join(text.to_upper().split(""))

static func style(fill: Color, edge: Color, left_width: int = 1, border: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.border_width_left = left_width
	s.border_width_top = border
	s.border_width_right = border
	s.border_width_bottom = border
	s.content_margin_left = 16.0
	s.content_margin_right = 12.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s

static func panel_style() -> StyleBoxFlat:
	var s := style(PANEL, EMBER, 2)
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	return s

static func style_button(b: Button, size: int = 20) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", MUTED)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_stylebox_override("normal", style(Color(0.08, 0.06, 0.07, 0.3), Color(0.45, 0.32, 0.29, 0.35)))
	b.add_theme_stylebox_override("hover", style(Color(0.26, 0.13, 0.12, 0.75), EMBER, 3))
	b.add_theme_stylebox_override("pressed", style(Color(0.36, 0.16, 0.12, 0.9), EMBER, 4))
	b.add_theme_stylebox_override("focus", style(Color(0.25, 0.12, 0.11, 0.45), EMBER, 3))

## A Theme that restyles every stock control under a root (used by the controls menu).
static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_default_font(serif())
	t.set_color("font_color", "Label", INK)
	for type in ["Button", "OptionButton"]:
		t.set_color("font_color", type, MUTED)
		t.set_color("font_hover_color", type, INK)
		t.set_color("font_pressed_color", type, INK)
		t.set_color("font_focus_color", type, INK)
		t.set_color("font_hover_pressed_color", type, INK)
		t.set_stylebox("normal", type, style(Color(0.08, 0.06, 0.07, 0.45), Color(0.45, 0.32, 0.29, 0.4)))
		t.set_stylebox("hover", type, style(Color(0.26, 0.13, 0.12, 0.75), EMBER, 3))
		t.set_stylebox("pressed", type, style(Color(0.36, 0.16, 0.12, 0.9), EMBER, 4))
		t.set_stylebox("focus", type, style(Color(0.25, 0.12, 0.11, 0.55), EMBER, 3))
		t.set_stylebox("disabled", type, style(Color(0.08, 0.06, 0.07, 0.25), Color(0.3, 0.25, 0.25, 0.3)))
	var popup := style(Color(0.05, 0.04, 0.055, 0.97), EMBER, 1, 1)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", style(Color(0.26, 0.13, 0.12, 0.9), EMBER, 3))
	t.set_color("font_color", "PopupMenu", MUTED)
	t.set_color("font_hover_color", "PopupMenu", INK)
	return t
