extends MeshInstance3D
## The projected fan and the hit test use the same locked heading and sector.

const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const ARC_SEGMENTS := 18
const ARM_COLOR := Color("#D07737")
const HIT_COLOR := Color("#FFCF83")

var _heading: Vector3 = Vector3.FORWARD
var _radius: float = 0.0
var _from_angle: float = 0.0
var _to_angle: float = 0.0
var _material: StandardMaterial3D

func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _material
	hide()

## Positive side is UP-axis rotation of the aim. The opening safe side is the
## one this camera projects farther left, then the next slam mirrors it.
func camera_left(aim: Vector3) -> int:
	var view: Camera3D = get_viewport().get_camera_3d()
	var right: Vector3 = view.global_transform.basis.x if view != null else Vector3.RIGHT
	return 1 if aim.rotated(Vector3.UP, PI * 0.5).dot(right) <= 0.0 else -1

func arm(origin: Vector3, aim: Vector3, radius: float, safe_side: int) -> void:
	_heading = aim
	_radius = radius
	_from_angle = -TUNING.slam_fan_angle if safe_side > 0 else -TUNING.slam_gap_angle
	_to_angle = TUNING.slam_gap_angle if safe_side > 0 else TUNING.slam_fan_angle
	global_position = origin + Vector3.UP * 0.055
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in ARC_SEGMENTS:
		var a: float = lerpf(_from_angle, _to_angle, float(i) / ARC_SEGMENTS)
		var b: float = lerpf(_from_angle, _to_angle, float(i + 1) / ARC_SEGMENTS)
		surface.add_vertex(Vector3.ZERO)
		surface.add_vertex(_heading.rotated(Vector3.UP, a) * radius)
		surface.add_vertex(_heading.rotated(Vector3.UP, b) * radius)
	mesh = surface.commit()
	_material.albedo_color = Color(ARM_COLOR, 0.57)
	show()

func strike() -> void:
	_material.albedo_color = Color(HIT_COLOR, 0.88)

func contains(target: Vector3) -> bool:
	if not visible or absf(target.y - global_position.y) > TUNING.strike_height:
		return false
	var offset: Vector3 = target - global_position
	offset.y = 0.0
	if offset.length_squared() > _radius * _radius:
		return false
	if offset.length_squared() <= 0.0001:
		return true
	var angle: float = _heading.signed_angle_to(offset, Vector3.UP)
	return angle >= _from_angle and angle <= _to_angle

func can_strike(target: Vector3) -> bool:
	if not contains(target):
		return false
	var start: Vector3 = global_position + Vector3.UP
	var end: Vector3 = Vector3(target.x, start.y, target.z)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, end, 1)
	return start.is_equal_approx(end) or get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func expose_hit(payload: Dictionary) -> Dictionary:
	var style: String = payload.get("style_event", "")
	if EnemyStatus.is_status_damage(style) or float(payload.get("damage", 0.0)) <= 0.0:
		return payload
	var hit: Dictionary = payload.duplicate(true)
	hit["damage"] = float(hit["damage"]) * TUNING.exposed_multiplier
	return hit
