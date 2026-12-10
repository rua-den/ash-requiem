class_name AshArrowTrail
extends MeshInstance3D
## Short additive ember ribbon behind a flying arrow. Presentation only: follows its arrow, keeps the last
## few world positions and fades them out; lingers a moment after the arrow is gone.

const MAX_POINTS := 9
const POINT_LIFE := 0.16
const WIDTH := 0.05
const SAMPLE_SPACING := 0.12

var glow := 1.0
var _arrow: Node3D
var _points: Array[Vector3] = []
var _ages: Array[float] = []
var _immediate := ImmediateMesh.new()
var _material: StandardMaterial3D

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _immediate
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.vertex_color_use_as_albedo = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _material

func bind(arrow: Node3D) -> void:
	_arrow = arrow

func _process(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > POINT_LIFE:
		_ages.remove_at(0)
		_points.remove_at(0)
	if _arrow != null and is_instance_valid(_arrow):
		var here := _arrow.global_position
		if _points.is_empty() or _points[_points.size() - 1].distance_to(here) >= SAMPLE_SPACING:
			_points.append(here)
			_ages.append(0.0)
			if _points.size() > MAX_POINTS:
				_points.remove_at(0)
				_ages.remove_at(0)
	elif _points.is_empty():
		queue_free()
		return
	_rebuild()

func _rebuild() -> void:
	_immediate.clear_surfaces()
	if _points.size() < 2:
		return
	var camera := get_viewport().get_camera_3d() if is_inside_tree() and get_viewport() != null else null
	var view_dir := -camera.global_basis.z if camera != null else Vector3.FORWARD
	_immediate.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		var prev := _points[maxi(i - 1, 0)]
		var next := _points[mini(i + 1, _points.size() - 1)]
		var along := (next - prev).normalized()
		var side := along.cross(view_dir)
		side = side.normalized() if side.length_squared() > 0.0001 else Vector3.UP
		var life := 1.0 - clampf(_ages[i] / POINT_LIFE, 0.0, 1.0)
		var width := WIDTH * glow * life
		var color := Color(1.0, 0.55 + 0.3 * life, 0.15 + 0.35 * life, life * 0.85)
		_immediate.surface_set_color(color)
		_immediate.surface_add_vertex(_points[i] + side * width)
		_immediate.surface_set_color(color)
		_immediate.surface_add_vertex(_points[i] - side * width)
	_immediate.surface_end()
