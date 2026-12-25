extends MeshInstance3D
## One world-space, depth-tested stroke per confirmed Issen. Snapshot the target at impact:
## the presenter never follows a target node and stays at the hit even if the enemy is pooled.

const PEAK_SECONDS: float = 1.0 / 60.0
const STROKE_SECONDS: float = 8.0 / 60.0
const SPARK_SECONDS: float = 12.0 / 60.0
const EDGE_WIDTH_PIXELS: float = 5.0
const CORE_WIDTH_PIXELS: float = 3.3
const MIN_DIAGONAL_RATIO: float = 0.65
const CONTACT_HEIGHT: float = 1.05
const DEPTH_BIAS: float = 1.35
const TRUE_REACH: float = 2.15
const DEFLECT_REACH: float = 1.95
const IVORY: Color = Color(0.97, 0.93, 0.84)
const EDGE: Color = Color(0.14, 0.10, 0.09)

var _ribbon: ImmediateMesh = ImmediateMesh.new()
var _surface: StandardMaterial3D = StandardMaterial3D.new()
var _motor: Node3D
var _contact: Vector3
var _direction: Vector3
var _deflect: bool
var _spark_count: int
var _age: float
var _drew_since_impact: bool
var _impact_tick: int
var _target_id: int

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = Node.PROCESS_MODE_ALWAYS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _ribbon
	# The mesh is rebuilt per frame. Keep its culling bound centred on the captured hit.
	custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	_surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface.vertex_color_use_as_albedo = true
	_surface.render_priority = 1
	var player: Node = get_parent()
	_motor = player.get_node("Motor") as Node3D
	player.connect("issen_performed", _on_impact)
	player.connect("issen_chain", _on_chain)
	player.connect("died", _clear)
	_clear()

func _on_impact(kind: String, target: Node) -> void:
	if not is_instance_valid(target) or not target is Node3D or not target.is_inside_tree():
		return
	var position_at_hit: Vector3 = (target as Node3D).global_position
	if not position_at_hit.is_finite():
		return
	_deflect = kind == "deflect"
	_contact = position_at_hit + Vector3.UP * CONTACT_HEIGHT
	global_position = _contact
	var facing: Vector3 = _motor.get("facing")
	facing.y = 0.0
	# At True impact, the motor has already turned to face back along the travel path.
	_direction = facing.normalized() if _deflect else -facing.normalized()
	if _direction.is_zero_approx():
		_direction = Vector3.FORWARD
	_impact_tick = Engine.get_physics_frames()
	_drew_since_impact = false
	_target_id = target.get_instance_id()
	_spark_count = mini(6, GameSettings.effects_level() * 2 + (2 if _deflect else 0))
	_age = 0.0
	set_process(true)

func _on_chain(count: int, kind: String, target: Node) -> void:
	# The player emits performed then chain synchronously for a link. Enrich that
	# stroke within the same particle budget, with no second onset or clock reset.
	if count < 2 or not is_processing() or _impact_tick != Engine.get_physics_frames():
		return
	if not is_instance_valid(target) or target.get_instance_id() != _target_id or (kind == "deflect") != _deflect:
		return
	if GameSettings.effects_level() > 0:
		_spark_count = mini(6, _spark_count + 1)

func _clear() -> void:
	set_process(false)
	_ribbon.clear_surfaces()
	_target_id = 0

func _process(delta: float) -> void:
	if _drew_since_impact:
		_age += delta / maxf(Engine.time_scale, 0.001)
	_drew_since_impact = true
	var duration: float = SPARK_SECONDS if _spark_count > 0 else STROKE_SECONDS
	if _age >= duration:
		_clear()
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	_ribbon.clear_surfaces()
	if camera == null:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var pixels: float = viewport_size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else viewport_size.x
	if pixels <= 0.0:
		return
	var pixel_size: float = camera.size / pixels
	var camera_axis: Vector3 = camera.global_basis.z.normalized()
	var travel: Vector3 = _stroke_axis(camera)
	var perpendicular: Vector3 = camera_axis.cross(travel).normalized()
	var centre: Vector3 = camera_axis * DEPTH_BIAS
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _surface)
	if _age < STROKE_SECONDS:
		var fade: float = 1.0 - smoothstep(PEAK_SECONDS, STROKE_SECONDS, _age)
		var reach: float = DEFLECT_REACH if _deflect else TRUE_REACH
		var exit_reach: float = 0.29 if _deflect else TRUE_REACH
		var start: Vector3 = centre - travel * reach
		var end: Vector3 = centre + travel * exit_reach
		# A single bordered cut: the slim dark edge separates ivory from a lit
		# enemy and disappears into the floor where the ivory is already visible.
		_tapered_stroke(start, end,
			perpendicular * pixel_size * EDGE_WIDTH_PIXELS * 0.5, Color(EDGE, fade))
		_tapered_stroke(start.lerp(end, 0.035), end.lerp(start, 0.035),
			perpendicular * pixel_size * CORE_WIDTH_PIXELS * 0.5, Color(IVORY, fade))
	for i in _spark_count:
		var angle: float = -0.9 + float(i) * 0.34
		var direction: Vector3 = (-_direction + camera.global_basis.y * 0.65).rotated(camera_axis, angle).normalized()
		var tip: Vector3 = centre + direction * (0.12 + _age * (2.0 + float(i % 3) * 0.8))
		var alpha: float = 0.55 * (1.0 - _age / SPARK_SECONDS)
		_diamond(tip - direction * 0.07, tip, tip + direction * 0.035,
			camera_axis.cross(direction).normalized() * pixel_size * 0.65, Color(IVORY, alpha))
	_ribbon.surface_end()

func _stroke_axis(camera: Camera3D) -> Vector3:
	var right: Vector3 = camera.global_basis.x.normalized()
	var up: Vector3 = camera.global_basis.y.normalized()
	var across: float = _direction.dot(right)
	var rise: float = _direction.dot(up)
	# The near-vertical view of an approach can hide the cut inside the two
	# silhouettes. Cant that projected angle enough to expose the tips.
	var side: float = signf(across) if not is_zero_approx(across) else 1.0
	across = side * maxf(absf(across), absf(rise) * MIN_DIAGONAL_RATIO)
	return (right * across + up * rise).normalized()

func _tapered_stroke(start: Vector3, end: Vector3, width: Vector3, ink: Color) -> void:
	var left: Vector3 = start.lerp(end, 0.22)
	var right: Vector3 = start.lerp(end, 0.82)
	var narrow: Vector3 = width * (0.58 if _deflect else 0.82)
	var tip: Color = Color(ink, ink.a * 0.22)
	_triangle(start, left + narrow, left - narrow, tip, ink, ink)
	_triangle(left + narrow, right + width, left - narrow, ink, ink, ink)
	_triangle(left - narrow, right + width, right - width, ink, ink, ink)
	_triangle(end, right - width, right + width, tip, ink, ink)

func _triangle(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	_vertex(a, ca)
	_vertex(b, cb)
	_vertex(c, cc)

func _diamond(start: Vector3, middle: Vector3, end: Vector3, width: Vector3, ink: Color) -> void:
	var tip: Color = Color(ink, 0.0)
	_triangle(start, middle + width, middle - width, tip, ink, ink)
	_triangle(end, middle - width, middle + width, tip, ink, ink)

func _vertex(at: Vector3, ink: Color) -> void:
	_ribbon.surface_set_color(ink)
	_ribbon.surface_add_vertex(at)
