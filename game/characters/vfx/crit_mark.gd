class_name AshCritMark
extends Node3D
## Crimson reticle hovering over the marked enemy during the Cinder Step crit window.

var target: Node3D
var window := 2.5
var remaining := 2.5
var _ring: MeshInstance3D
var _mat: StandardMaterial3D
var _chevrons: Node3D
var _age := 0.0

static func spawn(parent: Node, p_target: Node3D, seconds: float) -> AshCritMark:
	var mark := AshCritMark.new()
	mark.target = p_target
	mark.window = seconds
	mark.remaining = seconds
	parent.add_child(mark)
	return mark

func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = true
	_mat.render_priority = 5
	_mat.albedo_color = Color(1.0, 0.2, 0.16, 1.0)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.56
	torus.outer_radius = 0.64
	torus.rings = 32
	torus.ring_segments = 4
	_ring.mesh = torus
	_ring.material_override = _mat
	_ring.rotation.x = deg_to_rad(90.0)
	add_child(_ring)
	_chevrons = Node3D.new()
	add_child(_chevrons)
	for i in 4:
		var tick := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.1, 0.34, 0.03)
		tick.mesh = box
		tick.material_override = _mat
		var a := TAU * float(i) / 4.0 + PI * 0.25
		tick.position = Vector3(cos(a) * 0.78, sin(a) * 0.78, 0)
		tick.rotation.z = a + PI * 0.5
		_chevrons.add_child(tick)

func _physics_process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0 or not is_instance_valid(target):
		queue_free()

func _process(delta: float) -> void:
	_age += delta
	if is_instance_valid(target):
		global_position = target.global_position + Vector3(0, 1.15, 0)
	var k := clampf(remaining / window, 0.0, 1.0)
	var pop := 1.0 + maxf(0.0, 1.0 - _age * 6.0) * 1.2
	scale = Vector3.ONE * pop * (0.7 + 0.3 * k)
	_chevrons.rotation.z -= delta * 2.5
	_mat.albedo_color.a = clampf(k * 3.0, 0.0, 1.0) * (0.75 + 0.25 * sin(_age * 14.0))
	# Billboard toward the camera.
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		global_transform.basis = cam.global_transform.basis.scaled(scale)
