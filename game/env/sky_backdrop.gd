class_name AshSkyBackdrop
extends Control
## Screen-space backdrop drawn behind the 3D world (Environment canvas background):
## sky shader + layered silhouettes of a ruined castle, pagoda, torii and a dead maple.
## It shows through wherever the arena ground ends, so the world reads beyond the edge.

const SKY_SHADER := preload("res://game/vfx/shaders/sky_backdrop.gdshader")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SKY_SHADER
	sky.material = m
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sil := _Silhouettes.new()
	sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sil)
	sil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

class _Silhouettes extends Control:
	var _w := 1.0
	var _h := 1.0

	func _p(x: float, y: float) -> Vector2:
		return Vector2(x * _w, y * _h)

	func _ridge(seed_v: float, base: float, amp: float, color: Color, bottom: float) -> void:
		var pts := PackedVector2Array()
		var n := 48
		for i in n + 1:
			var x := float(i) / n
			var y := base - amp * (0.5 + 0.28 * sin(x * 9.0 + seed_v) + 0.2 * sin(x * 21.0 + seed_v * 2.3) + 0.12 * sin(x * 47.0 + seed_v * 4.1))
			pts.append(_p(x, y))
		pts.append(_p(1.0, bottom))
		pts.append(_p(0.0, bottom))
		draw_colored_polygon(pts, color)

	func _roof(cx: float, y0: float, w: float, rh: float, color: Color) -> void:
		var up := 0.007
		draw_colored_polygon(PackedVector2Array([
			_p(cx - w * 0.64, y0 - up), _p(cx - w * 0.5, y0), _p(cx - w * 0.3, y0 - rh), _p(cx + w * 0.3, y0 - rh),
			_p(cx + w * 0.5, y0), _p(cx + w * 0.64, y0 - up), _p(cx + w * 0.55, y0 + 0.004), _p(cx - w * 0.55, y0 + 0.004)]), color)

	## Stacked tiers: wide base, each tier narrower, with an upturned roof.
	func _tower(cx: float, base_y: float, w: float, tiers: int, tier_h: float, color: Color) -> void:
		var y := base_y
		var ww := w
		for i in tiers:
			draw_rect(Rect2(_p(cx - ww * 0.36, y - tier_h), Vector2(ww * 0.72 * _w, tier_h * _h)), color)
			_roof(cx, y - tier_h, ww, tier_h * 0.55, color)
			y -= tier_h + tier_h * 0.5
			ww *= 0.8
		draw_line(_p(cx, y + tier_h * 0.3), _p(cx, y - tier_h * 1.2), color, 2.0)

	func _lights(color: Color, spots: Array) -> void:
		for s in spots:
			var c := _p(s.x, s.y)
			draw_circle(c, 7.0, Color(color, 0.12))
			draw_circle(c, 3.0, Color(color, 0.3))
			draw_circle(c, 1.5, Color(1.0, 0.8, 0.5, 0.95))

	func _band(y0: float, y1: float, color: Color, a0: float, a1: float) -> void:
		var c0 := Color(color, a0)
		var c1 := Color(color, a1)
		draw_polygon(PackedVector2Array([_p(0, y0), _p(1, y0), _p(1, y1), _p(0, y1)]), PackedColorArray([c0, c0, c1, c1]))

	func _draw() -> void:
		_w = maxf(size.x, 1.0)
		_h = maxf(size.y, 1.0)
		var far := Color(0.15, 0.14, 0.18)
		var mid := Color(0.1, 0.09, 0.125)
		var near := Color(0.055, 0.05, 0.07)
		var mist := Color(0.2, 0.2, 0.235)
		var hz := 0.4
		_ridge(1.3, hz - 0.01, 0.15, far, hz + 0.3)
		_band(hz - 0.2, hz + 0.02, mist, 0.0, 0.5)
		# the ruined fortress on its hill (mid layer)
		var hill := PackedVector2Array([_p(0.4, hz + 0.1), _p(0.46, hz - 0.03), _p(0.56, hz - 0.075), _p(0.72, hz - 0.1), _p(0.9, hz - 0.075), _p(1.0, hz - 0.03), _p(1.0, hz + 0.3), _p(0.4, hz + 0.3)])
		draw_colored_polygon(hill, mid)
		draw_rect(Rect2(_p(0.48, hz - 0.085), Vector2(0.5 * _w, 0.05 * _h)), mid)
		for i in 18:
			draw_rect(Rect2(_p(0.48 + i * 0.0285, hz - 0.098), Vector2(0.016 * _w, 0.014 * _h)), mid)
		_tower(0.74, hz - 0.085, 0.16, 3, 0.04, mid)
		_tower(0.89, hz - 0.075, 0.09, 4, 0.03, mid)
		# broken keep: jagged top
		draw_colored_polygon(PackedVector2Array([_p(0.55, hz - 0.075), _p(0.55, hz - 0.2), _p(0.565, hz - 0.215), _p(0.572, hz - 0.185), _p(0.585, hz - 0.23), _p(0.6, hz - 0.17), _p(0.612, hz - 0.075)]), mid)
		_lights(Color(1.0, 0.45, 0.15), [Vector2(0.72, hz - 0.115), Vector2(0.75, hz - 0.092), Vector2(0.9, hz - 0.1), Vector2(0.69, hz - 0.075), Vector2(0.585, hz - 0.12), Vector2(0.8, hz - 0.075)])
		_band(hz - 0.1, hz + 0.1, mist, 0.0, 0.55)
		# left ruins: arches and a leaning torii (near layer)
		_ridge(4.2, hz + 0.04, 0.07, near, hz + 0.4)
		for ax in [0.07, 0.19]:
			draw_rect(Rect2(_p(ax, hz - 0.14), Vector2(0.018 * _w, 0.2 * _h)), near)
			draw_rect(Rect2(_p(ax + 0.09, hz - 0.14), Vector2(0.018 * _w, 0.2 * _h)), near)
			draw_arc(_p(ax + 0.054, hz - 0.1), 0.054 * _w, PI, TAU, 18, near, 0.018 * _w)
		var tx := 0.38
		draw_rect(Rect2(_p(tx - 0.045, hz - 0.12), Vector2(0.01 * _w, 0.17 * _h)), near)
		draw_rect(Rect2(_p(tx + 0.035, hz - 0.12), Vector2(0.01 * _w, 0.17 * _h)), near)
		draw_rect(Rect2(_p(tx - 0.06, hz - 0.125), Vector2(0.12 * _w, 0.012 * _h)), near)
		draw_rect(Rect2(_p(tx - 0.05, hz - 0.095), Vector2(0.1 * _w, 0.008 * _h)), near)
		# dead maple, crimson leaf specks
		var trunk := PackedVector2Array([_p(0.935, hz + 0.3), _p(0.945, hz + 0.05), _p(0.95, hz - 0.1), _p(0.965, hz - 0.1), _p(0.965, hz + 0.05), _p(0.985, hz + 0.3)])
		draw_colored_polygon(trunk, near)
		for b in [[0.95, hz - 0.1, 0.9, hz - 0.2], [0.95, hz - 0.1, 0.99, hz - 0.22], [0.945, hz - 0.03, 0.89, hz - 0.1], [0.96, hz - 0.05, 1.0, hz - 0.12]]:
			draw_line(_p(b[0], b[1]), _p(b[2], b[3]), near, 3.0)
		var leaf := Color(0.62, 0.07, 0.08, 0.85)
		for i in 26:
			var a := float(i) * 2.4
			draw_circle(_p(0.945 + sin(a) * 0.045, hz - 0.15 + cos(a * 1.7) * 0.06), 2.2 + fmod(a, 2.0), leaf)
		_band(hz + 0.0, hz + 0.25, mist, 0.0, 0.75)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
