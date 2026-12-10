class_name AshStatWidgets
extends RefCounted
## Small shared builders for stat sheets: 1..5 rating bars, compact rating grids, labels.
## Used by the Armory and by the pre-run pickers.

const SEGMENTS := 5

class RatingBar extends Control:
	var value := 0
	var seg_w := 10.0
	var seg_h := 7.0
	var gap := 3.0

	func _init(p_value: int = 0, p_seg_w: float = 10.0, p_seg_h: float = 7.0) -> void:
		value = p_value
		seg_w = p_seg_w
		seg_h = p_seg_h
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(float(SEGMENTS) * (seg_w + gap) - gap, seg_h + 2.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		for i in SEGMENTS:
			var rect := Rect2(float(i) * (seg_w + gap), 1.0, seg_w, seg_h)
			if i < value:
				draw_rect(rect, AshUiTheme.EMBER)
			else:
				draw_rect(rect, Color(0.45, 0.32, 0.29, 0.28))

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
