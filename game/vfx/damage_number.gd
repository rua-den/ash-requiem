class_name AshDamageNumber
extends Label3D
## Floating billboard damage number: rises and fades over LIFETIME seconds.
## Lining numerals (shared serif with lnum). Tiers: normal (white), big (orange, heavy/broken),
## crit (bonus and Issen hits pop in). Labels use billboard-space side lanes to leave the
## enemy bars and threat markers clear. Live labels reserve their current visible footprint.

const LIFETIME := 0.6
const CRIT_LIFETIME := 0.85
const LABEL_GROUP: StringName = &"ash_damage_numbers"
const BAR_HALF_WIDTH: float = 1.05 # widest enemy HP bar (elite), in world metres
const BAR_GAP: float = 0.25
const FIRST_ROW: float = 0.45
const ROW_COUNT: int = 6
const ROW_GAP: float = 0.15
const RISE_SPEED: float = 1.45
const DRIFT_SPEED: float = 0.16
static var _bold: FontVariation

var _age: float = 0.0
var _life: float = LIFETIME
var _pop: float = 0.0
var _motion: Vector3 = Vector3.ZERO
var _size: Vector2 = Vector2.ZERO

static func number_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = AshUiTheme.serif()
		_bold.variation_embolden = 0.45
		_bold.opentype_features = {"lnum": 1}
	return _bold

## crit = bonus hit (largest, bold, pop). big = heavy/broken hit. `word` follows the number (a weakness or resistance).
static func spawn(parent: Node, pos: Vector3, amount: float, big := false, color := Color(0, 0, 0, 0), crit := false, word := "") -> AshDamageNumber:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree() or not GameSettings.damage_numbers_enabled():
		return null
	var n: AshDamageNumber = AshDamageNumber.new()
	n.text = str(int(round(amount))) + word
	n.font = number_font()
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	n.shaded = false
	n.double_sided = true
	n.fixed_size = false
	n.render_priority = 10
	n.outline_render_priority = 9
	n.font_size = 128 if crit else (96 if big else 64)
	n.pixel_size = 0.0125 if crit else (0.014 if big else 0.01)
	n.outline_size = 32 if crit else 24
	n.modulate = Color(1.0, 0.55, 0.1) if big else Color(1.0, 1.0, 1.0)
	if crit:
		n.modulate = Color(1.0, 0.82, 0.25)
	if color.a > 0.0:
		n.modulate = color
	n.outline_modulate = Color(0.1, 0.05, 0.0, 1.0)
	if crit:
		n._life = CRIT_LIFETIME
		n._pop = 0.6
		n.scale = Vector3.ONE * (1.0 + n._pop)
	var glyph_size: Vector2 = n.font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.font_size)
	var outline_margin: float = float(n.outline_size) * n.pixel_size
	n._size = (glyph_size * n.pixel_size + Vector2.ONE * outline_margin) * (1.0 + n._pop)
	parent.add_child(n)
	n._place(pos)
	n.add_to_group(LABEL_GROUP)
	return n


func _place(anchor: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var right: Vector3 = camera.global_basis.x.normalized() if camera != null else Vector3.RIGHT
	var up: Vector3 = camera.global_basis.y.normalized() if camera != null else Vector3.UP
	var bars: Array[Rect2] = []
	for node: Node in get_tree().get_nodes_in_group(AshEnemyBar.LAYOUT_GROUP):
		var bar: AshEnemyBar = node as AshEnemyBar
		if bar != null and bar.get_viewport() == get_viewport() and not bar.is_queued_for_deletion():
			bar.append_layout_bounds(bars, right, up)
	var occupied: Array[Rect2] = []
	for node: Node in get_tree().get_nodes_in_group(LABEL_GROUP):
		var label: AshDamageNumber = node as AshDamageNumber
		if label != null and label.get_viewport() == get_viewport() and label.is_visible_in_tree() and not label.is_queued_for_deletion():
			occupied.append(_bounds(label.global_position, label._size, right, up))
	var screen: Rect2 = _camera_bounds(camera, anchor, right, up)
	var row_start: float = -FIRST_ROW
	var row_step: float = maxf(_size.y + ROW_GAP, 0.85)
	if screen.has_area():
		var half_height: float = _size.y * 0.5 + ROW_GAP * 0.4
		var anchor_height: float = anchor.dot(up)
		var top_row: float = screen.end.y - anchor_height - half_height - RISE_SPEED * _life
		var bottom_row: float = screen.position.y - anchor_height + half_height
		if bottom_row <= top_row:
			row_start = clampf(row_start, bottom_row, top_row)
			if row_start + row_step > top_row:
				row_step = -row_step
	var best_offset: Vector2 = Vector2.ZERO
	var best_cost: Vector3 = Vector3.INF
	for row: int in ROW_COUNT:
		for side: float in [1.0, -1.0]:
			var offset: Vector2 = Vector2(side * (BAR_HALF_WIDTH + BAR_GAP + _size.x * 0.5), row_start + float(row) * row_step)
			var point: Vector3 = anchor + right * offset.x + up * offset.y
			var candidate: Rect2 = _bounds(point, _size, right, up)
			var drift: Vector2 = Vector2(side * DRIFT_SPEED, RISE_SPEED) * _life
			var path: Rect2 = candidate.merge(Rect2(candidate.position + drift, candidate.size))
			var bar_overlap: float = 0.0
			for bar_area: Rect2 in bars:
				bar_overlap += bar_area.intersection(path).get_area()
			var overlap: float = 0.0
			for area: Rect2 in occupied:
				overlap += area.intersection(candidate).get_area()
			var clipped: float = maxf(path.get_area() - screen.intersection(path).get_area(), 0.0) if screen.has_area() else 0.0
			# Keep the lane on-screen, then avoid bars and other numbers in that order.
			var cost: Vector3 = Vector3(clipped, bar_overlap, overlap)
			if cost < best_cost:
				best_cost = cost
				best_offset = offset
			if best_cost.is_zero_approx():
				break
		if best_cost.is_zero_approx():
			break
	global_position = anchor + right * best_offset.x + up * best_offset.y
	_motion = up * RISE_SPEED + right * signf(best_offset.x) * DRIFT_SPEED


static func _camera_bounds(camera: Camera3D, anchor: Vector3, right: Vector3, up: Vector3) -> Rect2:
	if camera == null or camera.is_position_behind(anchor):
		return Rect2()
	var viewport: Rect2 = camera.get_viewport().get_visible_rect()
	var depth: float = (camera.global_position - anchor).dot(camera.global_basis.z.normalized())
	var lower: Vector3 = camera.project_position(Vector2(viewport.position.x, viewport.end.y), depth)
	var upper: Vector3 = camera.project_position(Vector2(viewport.end.x, viewport.position.y), depth)
	var minimum: Vector2 = Vector2(lower.dot(right), lower.dot(up))
	var maximum: Vector2 = Vector2(upper.dot(right), upper.dot(up))
	return Rect2(minimum, maximum - minimum)


static func _bounds(at: Vector3, size: Vector2, right: Vector3, up: Vector3) -> Rect2:
	var center: Vector2 = Vector2(at.dot(right), at.dot(up))
	return Rect2(center - size * 0.5, size).grow(ROW_GAP * 0.4)


func _process(delta: float) -> void:
	_age += delta
	var k: float = clampf(_age / _life, 0.0, 1.0)
	global_position += _motion * delta
	if _pop > 0.0:
		scale = Vector3.ONE * (1.0 + _pop * maxf(0.0, 1.0 - _age / 0.18))
	var a := 1.0 - k * k
	modulate.a = a
	outline_modulate.a = a
	if k >= 1.0:
		queue_free()
