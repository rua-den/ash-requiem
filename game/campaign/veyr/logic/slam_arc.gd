extends MeshInstance3D
## The projected fan and the hit test use the same locked heading and sector.

const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const ARC_SEGMENTS := 18
const ARM_COLOR := Color("#D07737")
const HIT_COLOR := Color("#FFCF83")
const FORGE_CONTACT_M := 1.35
const EMBER_SECONDS := 0.18
const EMBER_COLOR := Color("#D48645")

var _heading: Vector3 = Vector3.FORWARD
var _radius: float = 0.0
var _from_angle: float = 0.0
var _to_angle: float = 0.0
var forge_embers: bool = false
var _material: StandardMaterial3D
var _embers: MeshInstance3D
var _ember_mesh: ImmediateMesh
var _ember_age: float = EMBER_SECONDS

func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _material
	if forge_embers:
		_ember_mesh = ImmediateMesh.new()
		var ember_material: StandardMaterial3D = AshGardenShape.material(Color.WHITE, 1)
		ember_material.vertex_color_use_as_albedo = true
		_embers = AshGardenShape.instance(_ember_mesh, ember_material)
		_embers.name = "ForgeEmbers"
		_embers.hide()
		add_child(_embers)
	set_process(false)
	hide()

## Positive side is UP-axis rotation of the aim. The opening safe side is the
## one this camera projects farther left, then the next slam mirrors it.
func camera_left(aim: Vector3) -> int:
	var view: Camera3D = get_viewport().get_camera_3d()
	var right: Vector3 = view.global_transform.basis.x if view != null else Vector3.RIGHT
	return 1 if aim.rotated(Vector3.UP, PI * 0.5).dot(right) <= 0.0 else -1

func arm(origin: Vector3, aim: Vector3, radius: float, safe_side: int) -> void:
	if _embers != null:
		_clear_embers()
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
	if _embers == null:
		return
	# The blade pins on the floor ahead of Varkhan, even when Kane is outside the fan.
	_embers.position = _heading * minf(FORGE_CONTACT_M, _radius)
	_embers.rotation.y = AshGardenShape.yaw_of(_heading)
	_ember_age = 0.0
	_draw_embers()
	_embers.show()
	set_process(true)

func _process(delta: float) -> void:
	_ember_age += delta
	if _ember_age >= EMBER_SECONDS or not is_visible_in_tree():
		_clear_embers()
		return
	_draw_embers()

func _clear_embers() -> void:
	_embers.hide()
	_ember_mesh.clear_surfaces()
	set_process(false)

## One small deterministic spray. No particles enter the camera or combat feedback paths.
func _draw_embers() -> void:
	var progress: float = _ember_age / EMBER_SECONDS
	var count: int = 5 if GameSettings.effects_level() == 0 else 9
	_ember_mesh.clear_surfaces()
	_ember_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in count:
		var side: float = float(i % 3 - 1)
		var lane: float = float(i) / float(count - 1)
		var at := Vector3(side * (0.09 + progress * (0.24 + lane * 0.34)), (0.10 + lane * 0.25) * sin(progress * PI),
			-lane * (0.12 + progress * 0.48))
		_ember_mesh.surface_set_color(Color(EMBER_COLOR, 0.72 * (1.0 - progress)))
		_ember_mesh.surface_add_vertex(at + Vector3(-0.035, 0.0, 0.04))
		_ember_mesh.surface_add_vertex(at + Vector3(0.035, 0.0, 0.02))
		_ember_mesh.surface_add_vertex(at + Vector3(side * 0.025, 0.065, -0.055))
	_ember_mesh.surface_end()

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
