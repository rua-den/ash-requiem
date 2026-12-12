class_name AshTargetMarker
extends Node3D
## Hard-lock presentation: four cool cyan-white corner brackets on the ground at the locked enemy's feet
## (wider than the red attack sector, a different shape and colour from the warm "!" above the head), and soft
## camera framing toward it. Reads the selector snapshot only; never writes combat state.

const RING_RADIUS := 1.15
const BRACKET_LENGTH := 0.34
const BRACKET_WIDTH := 0.09
const CHEVRON_HEIGHT := 2.35
const LOCK_COLOR := Color(0.6, 0.95, 1.0, 1.0)
const SPIN_SPEED := 0.9
const FEET_Y := 0.07

var _selector: AshTargetSelector
var _camera: Node
var _resolver: Callable
var _brackets: Node3D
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
	mat.albedo_color = LOCK_COLOR
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_brackets = Node3D.new()
	add_child(_brackets)
	for i in 4:
		var yaw := float(i) * PI * 0.5
		for leg in 2:
			var box := BoxMesh.new()
			box.size = Vector3(BRACKET_LENGTH, 0.02, BRACKET_WIDTH) if leg == 0 else Vector3(BRACKET_WIDTH, 0.02, BRACKET_LENGTH)
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var corner := Vector3(RING_RADIUS, 0.0, RING_RADIUS).rotated(Vector3.UP, yaw)
			var inward := Vector3(-1.0, 0.0, 0.0) if leg == 0 else Vector3(0.0, 0.0, -1.0)
			mi.position = corner + inward.rotated(Vector3.UP, yaw) * (BRACKET_LENGTH * 0.5 - BRACKET_WIDTH * 0.5)
			mi.rotation.y = yaw
			_brackets.add_child(mi)

	# Shape cues that do not depend on colour: a thin full ring under the feet (brackets alone vanish when two
	# enemies stand shoulder to shoulder) and a white down-pointing chevron over the head, drawn on top of bodies.
	var ring := TorusMesh.new()
	ring.inner_radius = RING_RADIUS - 0.16
	ring.outer_radius = RING_RADIUS - 0.08
	ring.rings = 32
	ring.ring_segments = 4
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.scale = Vector3(1.0, 0.05, 1.0)
	ring_mi.material_override = mat
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brackets.add_child(ring_mi)
	var chev_mat := StandardMaterial3D.new()
	chev_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chev_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.95)
	chev_mat.no_depth_test = true
	chev_mat.render_priority = 10
	chev_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var prism := PrismMesh.new()
	prism.size = Vector3(0.42, 0.34, 0.04)
	_chevron = MeshInstance3D.new()
	_chevron.mesh = prism
	_chevron.rotation.z = PI
	_chevron.material_override = chev_mat
	_chevron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chevron)

## The pause overlay must be the only readable layer: the marker hides while paused and _process re-shows it on resume.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		visible = false

## World position of the lock brackets' centre (test hook). Always at the target's feet.
func ring_anchor() -> Vector3:
	return _brackets.global_position if _brackets != null else global_position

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
	var pulse := 1.0 + 0.06 * sin(_clock * 5.0)
	_brackets.position = Vector3(0.0, FEET_Y, 0.0)
	_brackets.rotation.y = _clock * SPIN_SPEED
	_brackets.scale = Vector3(pulse, 1.0, pulse)
	_chevron.position = Vector3(0.0, CHEVRON_HEIGHT + 0.08 * sin(_clock * 4.0), 0.0)
	_frame(target)

func _frame(target: Node3D) -> void:
	if target == _framed:
		return
	_framed = target
	if _camera != null and _camera.has_method("set_subject"):
		_camera.call("set_subject", target)
