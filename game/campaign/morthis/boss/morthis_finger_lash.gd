extends MeshInstance3D
## Three depth-tested strands crack along the locked lane centres and then curl away.
## Their source and reach are sampled at release, so a new pose cannot drag the strike around.

const INK: Color = Color(0.97, 0.91, 0.77)
const HOLD_SECONDS: float = 0.035
const LIFETIME_SECONDS: float = 0.22
const HALF_THICKNESS: float = 0.11
const SEGMENTS: int = 12

var _endpoints: PackedVector3Array
var _tips: PackedVector3Array
var _ribbon: ImmediateMesh = ImmediateMesh.new()
var _ink: StandardMaterial3D = StandardMaterial3D.new()
var _age: float = 0.0

static func spawn(parent: Node3D, endpoints: PackedVector3Array, left_tip: Vector3, right_tip: Vector3) -> void:
	if endpoints.is_empty():
		return
	var lash: MeshInstance3D = new()
	lash.name = "FingerLash"
	lash._endpoints = endpoints
	lash._tips = PackedVector3Array([left_tip, right_tip])
	parent.add_child(lash)

func _ready() -> void:
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, _endpoints[0])
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.albedo_color = INK
	mesh = _ribbon
	material_override = _ink
	_draw(0.0)

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME_SECONDS:
		queue_free()
		return
	var decay: float = smoothstep(HOLD_SECONDS, LIFETIME_SECONDS, _age)
	_ink.albedo_color = Color(INK, 1.0 - decay)
	_draw(decay)

func _draw(decay: float) -> void:
	_ribbon.clear_surfaces()
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, _endpoints.size(), 2):
		var start: Vector3 = _endpoints[i] - global_position
		var finish: Vector3 = _endpoints[i + 1] - global_position
		_draw_strand(start, finish, _hand(_endpoints[i]) - global_position, decay)
	_ribbon.surface_end()

func _hand(at: Vector3) -> Vector3:
	var head: Vector2 = AshGardenShape.flat(at)
	var left: float = AshGardenShape.flat(_tips[0]).distance_squared_to(head)
	var right: float = AshGardenShape.flat(_tips[1]).distance_squared_to(head)
	return _tips[0] if left <= right else _tips[1]

func _draw_strand(start: Vector3, finish: Vector3, hand: Vector3, decay: float) -> void:
	var side: Vector3 = Vector3.UP.cross(finish - start).normalized()
	var thickness: float = HALF_THICKNESS * lerpf(1.0, 0.4, decay)
	var head: Vector3 = start + Vector3.UP * 1.0
	var reach: Vector3 = start.lerp(finish, 1.0 - 0.38 * decay)
	var previous: PackedVector3Array = _section(head, side, thickness * 0.62)
	# The short length from his fingers to the lane lifts out of the hand before the free end recoils.
	_span(_section(hand, side, thickness * 0.26), previous)
	for i in range(1, SEGMENTS + 1):
		var t: float = float(i) / SEGMENTS
		var arc: float = sin(t * PI)
		var ripple: float = sin(t * TAU - decay * PI) * arc
		var at: Vector3 = start.lerp(reach, t)
		at += Vector3.UP * (lerpf(1.0, 0.67, t) + 0.27 * arc + 0.45 * t * decay)
		at += side * ripple * lerpf(0.10, 0.24, decay)
		var taper: float = (0.62 + 0.38 * arc) * (1.0 - smoothstep(0.73, 1.0, t))
		var next: PackedVector3Array = _section(at, side, thickness * taper)
		_span(previous, next)
		previous = next

func _section(at: Vector3, side: Vector3, width: float) -> PackedVector3Array:
	return PackedVector3Array([at + Vector3.UP * width, at + side * width,
		at - Vector3.UP * width, at - side * width])

func _span(from: PackedVector3Array, to: PackedVector3Array) -> void:
	for i in 4:
		var j: int = (i + 1) % 4
		for vertex: Vector3 in [from[i], from[j], to[i], from[j], to[j], to[i]]:
			_ribbon.surface_add_vertex(vertex)
