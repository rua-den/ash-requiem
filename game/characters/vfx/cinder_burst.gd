class_name AshCinderBurst
extends Node3D
## Cinder Step visuals: a smoke-and-ember pop where the wraith leaves, a dark streak along the
## blink path, and a crimson cut flash where it arrives. Frees itself.

const LIFETIME := 0.55

var _age := 0.0
var _streak: MeshInstance3D
var _streak_mat: StandardMaterial3D
var _flash: MeshInstance3D
var _flash_mat: StandardMaterial3D
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D

## from/to are the player's body-centre positions (ground is ~0.9 below).
static func spawn(parent: Node, from: Vector3, to: Vector3) -> AshCinderBurst:
	var fx := AshCinderBurst.new()
	parent.add_child(fx)
	fx._build(from, to)
	return fx

func _unshaded(color: Color, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

func _puff(pos: Vector3, color: Color, amount: int, speed: float, size: float, gravity: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = _unshaded(Color(1, 1, 1, 1), false)
	(mesh.material as StandardMaterial3D).vertex_color_use_as_albedo = true
	p.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	add_child(p)
	p.global_position = pos
	p.emitting = true

func _build(from: Vector3, to: Vector3) -> void:
	var ground := Vector3(from.x, from.y - 0.85, from.z)
	var landing := Vector3(to.x, to.y - 0.85, to.z)
	# Departure: heavy ash smoke, a few embers.
	_puff(ground + Vector3(0, 0.5, 0), Color(0.42, 0.4, 0.44, 0.9), 40, 3.4, 0.36, -1.0)
	_puff(ground + Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.12, 1.0), 22, 5.0, 0.07, -4.0)
	# Arrival: embers kick up.
	_puff(landing + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.15, 1.0), 26, 5.5, 0.08, -4.0)
	_puff(landing + Vector3(0, 0.5, 0), Color(0.42, 0.4, 0.44, 0.8), 24, 2.6, 0.28, -1.0)
	# Streak along the path.
	var path := landing - ground
	path.y = 0.0
	var length := maxf(path.length(), 0.1)
	var mid := (ground + landing) * 0.5 + Vector3(0, 0.85, 0)
	_streak = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(length, 1.5, 0.4)
	_streak.mesh = box
	_streak_mat = _unshaded(Color(0.08, 0.04, 0.06, 0.75), false)
	_streak.material_override = _streak_mat
	add_child(_streak)
	_streak.global_position = mid
	_streak.rotation.y = -atan2(path.z, path.x)
	# Thin ember core inside the streak.
	var core := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(length, 0.07, 0.07)
	core.mesh = cbox
	core.material_override = _unshaded(Color(1.0, 0.35, 0.12, 1.0), true)
	_streak.add_child(core)
	core.position = Vector3(0, 0.05, 0)
	# Arrival cut flash: a crimson slash plane crossing the landing spot.
	_flash = MeshInstance3D.new()
	var slash := BoxMesh.new()
	slash.size = Vector3(2.6, 0.05, 0.1)
	_flash.mesh = slash
	_flash_mat = _unshaded(Color(1.0, 0.25, 0.2, 1.0), true)
	_flash.material_override = _flash_mat
	add_child(_flash)
	_flash.global_position = landing + Vector3(0, 1.0, 0)
	_flash.rotation = Vector3(0, -atan2(path.z, path.x) + 0.5, deg_to_rad(-28.0))
	# Ghost silhouette left at the start.
	_ghost = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.7
	_ghost.mesh = cap
	_ghost_mat = _unshaded(Color(0.05, 0.03, 0.06, 0.6), false)
	_ghost.material_override = _ghost_mat
	add_child(_ghost)
	_ghost.global_position = ground + Vector3(0, 0.85, 0)

func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / LIFETIME, 0.0, 1.0)
	if _streak_mat != null:
		_streak_mat.albedo_color.a = 0.75 * (1.0 - k) * (1.0 - k)
		_streak.scale = Vector3(1.0, 1.0 - k * 0.7, 1.0)
	if _flash_mat != null:
		_flash_mat.albedo_color.a = 1.0 - k
		_flash.scale = Vector3(1.0 + k * 0.6, 1.0, 1.0 + k * 2.0)
	if _ghost_mat != null:
		_ghost_mat.albedo_color.a = 0.6 * (1.0 - k) * (1.0 - k)
		_ghost.scale = Vector3(1.0 + k * 0.5, 1.0 + k * 0.15, 1.0 + k * 0.5)
	if _age >= 1.0:
		queue_free()
