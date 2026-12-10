class_name AshTargetMarker
extends Node3D
## Hard-lock presentation: a pulsing red ring on the ground plus a floating chevron above the locked enemy, and
## soft camera framing toward it. Reads the selector snapshot only; never writes combat state.

const RING_RADIUS := 0.8
const CHEVRON_HEIGHT := 2.6

var _selector: AshTargetSelector
var _camera: Node
var _resolver: Callable
var _ring: MeshInstance3D
var _chevron: MeshInstance3D
var _clock := 0.0
var _framed: Node3D

func bind(selector: AshTargetSelector, camera: Node, resolver: Callable) -> void:
	_selector = selector
	_camera = camera
	_resolver = resolver

func is_showing() -> bool:
	return visible

func _ready() -> void:
	top_level = true
	visible = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.18, 0.12, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	var torus := TorusMesh.new()
	torus.inner_radius = RING_RADIUS * 0.82
	torus.outer_radius = RING_RADIUS
	torus.rings = 28
	torus.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = mat
	_ring.scale = Vector3(1.0, 0.04, 1.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.28
	cone.height = 0.5
	_chevron = MeshInstance3D.new()
	_chevron.mesh = cone
	_chevron.material_override = mat
	_chevron.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	_chevron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chevron)

func _process(delta: float) -> void:
	var target: Node3D = null
	if _selector != null and _resolver.is_valid():
		var locked_id := _selector.get_locked_id()
		if locked_id > 0:
			target = _resolver.call(locked_id) as Node3D
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		visible = false
		_frame(null)
		return
	_clock += delta
	visible = true
	var base := target.global_position
	global_position = Vector3(base.x, 0.0, base.z)
	var pulse := 1.0 + 0.12 * sin(_clock * 8.0)
	_ring.position = Vector3(0.0, 0.05, 0.0)
	_ring.scale = Vector3(pulse, 0.04, pulse)
	_chevron.position = Vector3(0.0, CHEVRON_HEIGHT + 0.12 * sin(_clock * 6.0), 0.0)
	_frame(target)

func _frame(target: Node3D) -> void:
	if target == _framed:
		return
	_framed = target
	if _camera != null and _camera.has_method("set_subject"):
		_camera.call("set_subject", target)
