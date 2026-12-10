class_name AshSkyBackdrop
extends Control
## Screen-space backdrop drawn behind the 3D world (Environment canvas background):
## sky shader + layered silhouettes of a burned gothic capital: cathedral spires, broken towers,
## flying buttresses, crenellated walls, a gallows and a bare dead tree.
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

	## Pointed spire: shaft, steep cone, four corner pinnacles.
	func _spire(cx: float, base_y: float, w: float, shaft_h: float, cone_h: float, color: Color) -> void:
		draw_rect(Rect2(_p(cx - w * 0.5, base_y - shaft_h), Vector2(w * _w, shaft_h * _h + 2.0)), color)
		draw_colored_polygon(PackedVector2Array([_p(cx - w * 0.6, base_y - shaft_h), _p(cx, base_y - shaft_h - cone_h), _p(cx + w * 0.6, base_y - shaft_h)]), color)
		for sx in [-0.5, 0.5]:
			var px: float = cx + sx * w * 1.15
			draw_rect(Rect2(_p(px - w * 0.09, base_y - shaft_h * 0.7), Vector2(w * 0.18 * _w, shaft_h * 0.7 * _h)), color)
			draw_colored_polygon(PackedVector2Array([_p(px - w * 0.14, base_y - shaft_h * 0.7), _p(px, base_y - shaft_h * 0.7 - cone_h * 0.28), _p(px + w * 0.14, base_y - shaft_h * 0.7)]), color)
		draw_line(_p(cx, base_y - shaft_h - cone_h), _p(cx, base_y - shaft_h - cone_h - 0.025), color, 2.0)

	## Broken tower: straight shaft with a jagged, collapsed top.
	func _broken_tower(cx: float, base_y: float, w: float, h: float, color: Color) -> void:
		var l := cx - w * 0.5
		var r := cx + w * 0.5
		draw_colored_polygon(PackedVector2Array([
			_p(l, base_y), _p(l, base_y - h), _p(l + w * 0.2, base_y - h * 1.08), _p(l + w * 0.34, base_y - h * 0.9),
			_p(l + w * 0.55, base_y - h * 1.02), _p(l + w * 0.7, base_y - h * 0.78), _p(r, base_y - h * 0.86), _p(r, base_y)]), color)

	## Row of merlons along a wall top.
	func _crenels(x0: float, x1: float, y: float, color: Color, step: float) -> void:
		var x := x0
		while x < x1:
			draw_rect(Rect2(_p(x, y - 0.012), Vector2(step * 0.55 * _w, 0.014 * _h)), color)
			x += step

	## Flying buttress: a pier and a sloped strut leaning on the wall.
	func _buttress(px: float, base_y: float, h: float, reach: float, color: Color) -> void:
		draw_rect(Rect2(_p(px - 0.006, base_y - h), Vector2(0.012 * _w, h * _h)), color)
		var d := signf(reach)
		draw_colored_polygon(PackedVector2Array([_p(px, base_y - h), _p(px + reach, base_y - h * 0.62), _p(px + reach, base_y - h * 0.5), _p(px, base_y - h * 0.78)]), color)
		draw_colored_polygon(PackedVector2Array([_p(px - 0.006, base_y - h), _p(px, base_y - h - 0.014), _p(px + 0.006, base_y - h)]), color)
		draw_rect(Rect2(_p(px - 0.008 * d - 0.004, base_y - h * 0.3), Vector2(0.016 * _w, h * 0.3 * _h)), color)

	## Pointed (gothic) arch outline from two arcs, optionally broken on one side.
	func _pointed_arch(cx: float, base_y: float, span: float, color: Color, width: float, broken := false) -> void:
		var r := span * _w
		var c_l := _p(cx + span * 0.5, base_y)
		var c_r := _p(cx - span * 0.5, base_y)
		draw_arc(c_l, r, PI, PI + 1.05, 14, color, width)
		if not broken:
			draw_arc(c_r, r, TAU - 1.05, TAU, 14, color, width)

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
		# distant broken spires on the far ridge
		_spire(0.3, hz - 0.04, 0.012, 0.07, 0.07, far)
		_broken_tower(0.46, hz - 0.03, 0.03, 0.09, far)
		_band(hz - 0.2, hz + 0.02, mist, 0.0, 0.5)
		# the burned cathedral and its fortress wall on the hill (mid layer)
		var hill := PackedVector2Array([_p(0.4, hz + 0.1), _p(0.46, hz - 0.03), _p(0.56, hz - 0.075), _p(0.72, hz - 0.1), _p(0.9, hz - 0.075), _p(1.0, hz - 0.03), _p(1.0, hz + 0.3), _p(0.4, hz + 0.3)])
		draw_colored_polygon(hill, mid)
		draw_rect(Rect2(_p(0.48, hz - 0.085), Vector2(0.5 * _w, 0.05 * _h)), mid)
		_crenels(0.48, 0.98, hz - 0.085, mid, 0.0285)
		# nave with a steep gable, west towers with spires (one collapsed), central flèche
		draw_rect(Rect2(_p(0.64, hz - 0.19), Vector2(0.17 * _w, 0.1 * _h)), mid)
		draw_colored_polygon(PackedVector2Array([_p(0.63, hz - 0.19), _p(0.725, hz - 0.255), _p(0.82, hz - 0.19)]), mid)
		_spire(0.655, hz - 0.085, 0.026, 0.17, 0.12, mid)
		_broken_tower(0.805, hz - 0.085, 0.03, 0.2, mid)
		_spire(0.725, hz - 0.2, 0.008, 0.045, 0.085, mid)
		_buttress(0.605, hz - 0.085, 0.1, 0.035, mid)
		_buttress(0.845, hz - 0.085, 0.1, -0.03, mid)
		_buttress(0.62, hz - 0.085, 0.07, 0.025, mid)
		# crenellated round tower on the right, collapsed keep on the left
		draw_rect(Rect2(_p(0.875, hz - 0.2), Vector2(0.045 * _w, 0.13 * _h)), mid)
		_crenels(0.875, 0.92, hz - 0.2, mid, 0.0115)
		_broken_tower(0.575, hz - 0.075, 0.05, 0.14, mid)
		# lit lancet windows and fires inside the nave
		for wx in [0.685, 0.715, 0.745, 0.775]:
			draw_colored_polygon(PackedVector2Array([_p(wx - 0.005, hz - 0.1), _p(wx - 0.005, hz - 0.14), _p(wx, hz - 0.155), _p(wx + 0.005, hz - 0.14), _p(wx + 0.005, hz - 0.1)]), Color(1.0, 0.5, 0.18, 0.55))
		_lights(Color(1.0, 0.45, 0.15), [Vector2(0.72, hz - 0.215), Vector2(0.655, hz - 0.2), Vector2(0.9, hz - 0.2), Vector2(0.69, hz - 0.075), Vector2(0.585, hz - 0.12), Vector2(0.8, hz - 0.075)])
		_band(hz - 0.1, hz + 0.1, mist, 0.0, 0.55)
		# left ruins: pointed arcade with a collapsed bay, and a gallows (near layer)
		_ridge(4.2, hz + 0.04, 0.07, near, hz + 0.4)
		for ax in [0.07, 0.19]:
			draw_rect(Rect2(_p(ax, hz - 0.14), Vector2(0.018 * _w, 0.2 * _h)), near)
			draw_rect(Rect2(_p(ax + 0.09, hz - 0.14), Vector2(0.018 * _w, 0.2 * _h)), near)
			_pointed_arch(ax + 0.054, hz - 0.1, 0.07, near, 0.016 * _w, ax > 0.1)
		var tx := 0.38
		draw_rect(Rect2(_p(tx - 0.004, hz - 0.14), Vector2(0.008 * _w, 0.19 * _h)), near)
		draw_rect(Rect2(_p(tx - 0.004, hz - 0.14), Vector2(0.07 * _w, 0.007 * _h)), near)
		draw_line(_p(tx, hz - 0.095), _p(tx + 0.03, hz - 0.134), near, 3.0)
		draw_line(_p(tx + 0.06, hz - 0.133), _p(tx + 0.06, hz - 0.075), near, 1.5)
		draw_rect(Rect2(_p(tx + 0.052, hz - 0.075), Vector2(0.016 * _w, 0.02 * _h)), near)
		# dead tree: bare branches only
		var trunk := PackedVector2Array([_p(0.935, hz + 0.3), _p(0.945, hz + 0.05), _p(0.95, hz - 0.1), _p(0.965, hz - 0.1), _p(0.965, hz + 0.05), _p(0.985, hz + 0.3)])
		draw_colored_polygon(trunk, near)
		for b in [[0.95, hz - 0.1, 0.9, hz - 0.2], [0.95, hz - 0.1, 0.99, hz - 0.22], [0.945, hz - 0.03, 0.89, hz - 0.1], [0.96, hz - 0.05, 1.0, hz - 0.12], [0.9, hz - 0.2, 0.875, hz - 0.215], [0.9, hz - 0.2, 0.905, hz - 0.235], [0.99, hz - 0.22, 0.975, hz - 0.25], [0.89, hz - 0.1, 0.865, hz - 0.105]]:
			draw_line(_p(b[0], b[1]), _p(b[2], b[3]), near, 2.0)
		_band(hz + 0.0, hz + 0.25, mist, 0.0, 0.75)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
