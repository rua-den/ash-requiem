class_name AshSoulPickup
extends Node3D
## Placeholder soul visual. Reads rules state, writes nothing back.

const BASE_COLOR := Color(0.55, 0.85, 1.0)

var soul_id := 0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _trail: CPUParticles3D

func _init() -> void:
	_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.36
	_mesh.mesh = sphere
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = BASE_COLOR
	_mesh.material_override = _mat
	_mesh.position.y = 0.6
	add_child(_mesh)
	_trail = _make_trail()
	add_child(_trail)

## remaining: 0..1 of lifetime left; absorbing: 0..1 commit progress (0 when idle).
func present(remaining: float, absorbing: float, bob_tick: int) -> void:
	_mesh.position.y = 0.6 + sin(float(bob_tick) * 0.08 + float(soul_id)) * 0.08
	var fade := clampf(remaining * 4.0, 0.25, 1.0)
	_mat.albedo_color = BASE_COLOR.lerp(Color.WHITE, absorbing)
	_mesh.scale = Vector3.ONE * (fade * (1.0 + absorbing * 0.6))

## In flight: bows along a curve from `origin` to `target` (t 0..1) and leaves a glowing trail. Lands exactly at t = 1.
func fly(origin: Vector3, target: Vector3, t: float, curve: float) -> void:
	var from := origin + Vector3(0, 0.6, 0)
	var to := target + Vector3(0, 1.0, 0)
	var side := (to - from).cross(Vector3.UP).normalized() * (to - from).length() * curve * (1.0 if soul_id % 2 == 0 else -1.0)
	var ctrl := (from + to) * 0.5 + side + Vector3(0, (to - from).length() * 0.25, 0)
	var u := t * t * (3.0 - 2.0 * t)
	var pos := from.lerp(ctrl, u).lerp(ctrl.lerp(to, u), u)
	global_position = pos
	_mesh.position.y = 0.0
	_mesh.scale = Vector3.ONE * (1.1 - 0.5 * t)
	_mat.albedo_color = BASE_COLOR.lerp(Color.WHITE, 0.5 + 0.5 * t)
	_trail.emitting = t < 1.0

func _make_trail() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 20
	p.lifetime = 0.45
	p.local_coords = false
	p.direction = Vector3.ZERO
	p.spread = 180.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.25
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.8, 0.95, 1.0, 0.9))
	ramp.set_color(1, Color(0.3, 0.6, 1.0, 0.0))
	p.color_ramp = ramp
	var quad := SphereMesh.new()
	quad.radius = 0.07
	quad.height = 0.14
	quad.radial_segments = 6
	quad.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	quad.material = m
	p.mesh = quad
	return p
