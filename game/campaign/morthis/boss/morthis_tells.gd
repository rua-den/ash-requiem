extends Node3D
## Morthis' warnings on the floor, in the Garden's colours: solid red is damage. The same shapes answer the hit test
## (`contains`), so what is drawn is what hurts. Presentation apart from that.

const LINGER := 0.18
const TOLL_CONTACT_SECONDS := 0.035
const TOLL_RIPPLE_WIDTH_M := 0.11
const TOLL_RIPPLE_COLOR := Color("#AB875D")

var _lanes: Array = [] # [from, direction, length]
var _half := 0.0
var _ring_at := Vector3.ZERO
var _ring := 0.0
var _root: Node3D
var _fills: Array[Node3D] = []
var _fill_mats: Array[StandardMaterial3D] = []
var _linger := 0.0
var _ripple: MeshInstance3D
var _ripple_mat: StandardMaterial3D

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY

func clear() -> void:
	_lanes.clear()
	_ring = 0.0
	_drop()

func _drop() -> void:
	_fills.clear()
	_fill_mats.clear()
	_linger = 0.0
	if _root != null:
		_root.queue_free()
		_root = null
	if _ripple != null:
		_ripple.hide()
		_ripple.queue_free()
		_ripple = null

func _fresh() -> void:
	clear()
	_root = Node3D.new()
	add_child(_root)

func _mat(color: Color, priority: int) -> StandardMaterial3D:
	return AshGardenShape.material(color, priority)

func show_lanes(origin: Vector3, aim: Vector3, spacing: float, half: float, longest: float, floor_area: Rect2,
		rim := PackedVector2Array()) -> void:
	_fresh()
	_half = half
	var look := AshGardenShape.LOOK
	var side := aim.cross(Vector3.UP).normalized()
	for offset in [-spacing, 0.0, spacing]:
		var from: Vector3 = origin + side * offset
		var length := minf(longest, _to_edge(from, aim, floor_area))
		if not rim.is_empty():
			# Both outer rails of the damage strip stop at the same physical cliff as the lane mesh.
			length = minf(_inside_length(from + side * half, aim, longest, rim),
				_inside_length(from - side * half, aim, longest, rim))
			if length < 0.01:
				continue
		_lanes.append([from, aim, length])
		var fill_mat := _mat(Color(look.damage, look.warn_fill_alpha_from), 2)
		var lane := AshGardenShape.lane(length, half, _mat(Color(look.damage, look.warn_fill_alpha_from), 1))
		AshGardenShape.add_lane_border(lane, half, look.outline_width_m, _mat(look.damage, 3), "Edge", 0.005)
		AshGardenShape.add_lane_border(lane, half, look.hazard_rim_width_m, _mat(look.hazard_rim, 4), "Rim", 0.01)
		AshGardenShape.set_lane_length(lane, length)
		var fill := AshGardenShape.lane(length, half, fill_mat)
		for node: Node3D in [lane, fill]:
			_root.add_child(node)
			node.position = from + Vector3.UP * (0.05 if node == lane else 0.055)
			node.rotation.y = AshGardenShape.yaw_of(aim)
		AshGardenShape.set_lane_length(fill, 0.001)
		_fills.append(fill)
		_fill_mats.append(fill_mat)

## How far a lane runs before it leaves the floor.
func _to_edge(from: Vector3, aim: Vector3, area: Rect2) -> float:
	var out := INF
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var flat := 0 if axis == Vector3.AXIS_X else 1
		if absf(aim[axis]) > 0.001:
			out = minf(out, ((area.end[flat] if aim[axis] > 0.0 else area.position[flat]) - from[axis]) / aim[axis])
	return maxf(out, 0.5)

func _inside_length(from: Vector3, aim: Vector3, distance_m: float, rim: PackedVector2Array) -> float:
	var a := Vector2(from.x, from.z)
	if not Geometry2D.is_point_in_polygon(a, rim):
		return 0.0
	var b := a + Vector2(aim.x, aim.z) * distance_m
	var length := distance_m
	for i: int in rim.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(a, b, rim[i], rim[(i + 1) % rim.size()])
		if hit != null:
			length = minf(length, a.distance_to(hit))
	return length

func show_ring(center: Vector3, radius: float) -> void:
	_fresh()
	_ring = radius
	_ring_at = center
	var look := AshGardenShape.LOOK
	var parts := [[0.0, radius, Color(look.damage, look.warn_fill_alpha_from), 1, 0.05],
		[radius - look.outline_width_m, radius, look.damage, 3, 0.055],
		[radius - look.hazard_rim_width_m, radius, look.hazard_rim, 4, 0.06]]
	for p: Array in parts:
		var mesh := AshGardenShape.instance(AshGardenShape.band_mesh(p[0], p[1], 0.0, 360.0), _mat(p[2], p[3]))
		_root.add_child(mesh)
		mesh.position = center + Vector3.UP * float(p[4])
	var fill_mat := _mat(Color(look.damage, look.warn_fill_alpha_from), 2)
	var fill := AshGardenShape.instance(AshGardenShape.band_mesh(0.0, radius, 0.0, 360.0), fill_mat)
	_root.add_child(fill)
	fill.position = center + Vector3.UP * 0.052
	fill.scale = Vector3(0.001, 1.0, 0.001)
	_fills.append(fill)
	_fill_mats.append(fill_mat)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 4:
		var start: float = float(i) * 90.0 + 10.0
		AshGardenShape.add_band(surface, maxf(radius - TOLL_RIPPLE_WIDTH_M, 0.0), radius, start, start + 68.0)
	_ripple_mat = _mat(Color(TOLL_RIPPLE_COLOR, 0.0), 2)
	_ripple = AshGardenShape.instance(surface.commit(), _ripple_mat)
	_ripple.name = "BellRipple"
	_ripple.position = center + Vector3.UP * 0.055
	_ripple.hide()
	add_child(_ripple)

## The fill runs out from his end: full means now.
func fill(progress: float) -> void:
	var p := clampf(progress, 0.001, 1.0)
	var look := AshGardenShape.LOOK
	for i in _fills.size():
		if _ring > 0.0:
			_fills[i].scale = Vector3(p, 1.0, p)
		else:
			AshGardenShape.set_lane_length(_fills[i], _lanes[i][2] * p)
		_fill_mats[i].albedo_color.a = lerpf(look.warn_fill_alpha_from, look.warn_fill_alpha_to, p)

## One flash, then gone.
func strike() -> void:
	for mat in _fill_mats:
		mat.albedo_color.a = AshGardenShape.LOOK.strike_fill_alpha
	_linger = LINGER

func contains(point: Vector3) -> bool:
	if _ring > 0.0:
		return Vector2(point.x - _ring_at.x, point.z - _ring_at.z).length() <= _ring
	for lane: Array in _lanes:
		var from := AshGardenShape.flat(lane[0])
		var to := from + AshGardenShape.flat(lane[1]) * float(lane[2])
		if AshGardenShape.distance_to_segment(AshGardenShape.flat(point), from, to) <= _half:
			return true
	return false

func _process(delta: float) -> void:
	if _linger > 0.0:
		_linger -= delta
		if _linger <= 0.0:
			_drop()
		elif _ripple != null and LINGER - _linger >= TOLL_CONTACT_SECONDS:
			# The red hit frame reads first. This spaced, dim edge is the sound's aftermath.
			_root.hide()
			var progress: float = 1.0 - _linger / (LINGER - TOLL_CONTACT_SECONDS)
			var scale_m: float = lerpf(0.42, 1.0, clampf(progress, 0.0, 1.0))
			_ripple.scale = Vector3(scale_m, 1.0, scale_m)
			_ripple_mat.albedo_color.a = (0.43 if GameSettings.effects_level() == 0 else 0.54) * (1.0 - progress)
			_ripple.show()
