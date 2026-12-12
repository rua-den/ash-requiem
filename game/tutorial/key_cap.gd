class_name AshKeyCap
extends Control
## One drawn key cap: a keyboard key, or a gamepad glyph (face button, shoulder/trigger pill, stick, D-pad).
## Presentation only; the tutorial overlay builds these from the InputMap.

enum Kind { KEY, FACE, PILL, STICK, DPAD }

const GOLD := AshUiTheme.GOLD
const INK := AshUiTheme.INK
const EMBER := AshUiTheme.EMBER
const HEIGHT := 64.0

var label := ""
var kind: Kind = Kind.KEY
var tint := GOLD
var font_size := 30

static func make(p_label: String, p_kind: Kind, p_tint: Color = GOLD) -> AshKeyCap:
	var cap := AshKeyCap.new()
	cap.label = p_label
	cap.kind = p_kind
	cap.tint = p_tint
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.custom_minimum_size = cap._measure()
	return cap

func _measure() -> Vector2:
	var font := AshUiTheme.serif()
	var text_w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, _size()).x
	match kind:
		Kind.FACE:
			return Vector2(HEIGHT, HEIGHT)
		Kind.STICK:
			return Vector2(maxf(HEIGHT, text_w + 30.0), HEIGHT)
		_:
			return Vector2(maxf(HEIGHT, text_w + 34.0), HEIGHT)

func _size() -> int:
	return font_size if label.length() <= 5 else font_size - 6

func _draw() -> void:
	var font := AshUiTheme.serif()
	var rect := Rect2(Vector2.ZERO, size)
	match kind:
		Kind.FACE, Kind.STICK:
			var center := size * 0.5
			var radius := minf(size.x, size.y) * 0.5 - 2.0
			if kind == Kind.STICK and size.x > size.y + 4.0:
				_draw_plate(Rect2(2, 2, size.x - 4, size.y - 4), 28.0)
			else:
				draw_circle(center + Vector2(0, 3), radius, Color(0.02, 0.015, 0.02, 0.9))
				draw_circle(center, radius, Color(0.11, 0.085, 0.09, 0.96))
				draw_arc(center, radius - 1.5, 0.0, TAU, 40, tint, 3.5, true)
		Kind.PILL:
			_draw_plate(Rect2(2, 2, size.x - 4, size.y - 4), 22.0)
		Kind.DPAD:
			_draw_plate(Rect2(2, 2, size.x - 4, size.y - 4), 14.0)
		_:
			_draw_plate(Rect2(2, 2, size.x - 4, size.y - 4), 11.0)
	var fs := _size()
	var ascent := font.get_ascent(fs)
	var text_h := font.get_height(fs)
	draw_string(font, Vector2(0, (size.y - text_h) * 0.5 + ascent - (2.0 if kind == Kind.KEY else 0.0)), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, tint if kind == Kind.FACE else INK)

## Raised plate: dark top face, thicker lower edge, tinted rim.
func _draw_plate(r: Rect2, corner: float) -> void:
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0.03, 0.02, 0.025, 0.95)
	base.set_corner_radius_all(int(corner))
	draw_style_box(base, Rect2(r.position + Vector2(0, 4), r.size - Vector2(0, 4)))
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.13, 0.1, 0.1, 0.97)
	face.border_color = tint
	face.set_border_width_all(3)
	face.set_corner_radius_all(int(corner))
	draw_style_box(face, Rect2(r.position, r.size - Vector2(0, 5)))
