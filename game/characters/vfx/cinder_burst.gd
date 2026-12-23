class_name AshCinderBurst
extends Node3D
## Cinder Step visuals: ash smoke, embers and a burning silhouette where the wraith leaves, a tapered smoke
## streak with an ember core along the blink path, and a crimson crescent where it arrives. Frees itself.

const LIFETIME := 0.55
const SMOKE_COLOR := Color(0.12, 0.09, 0.11, 0.95)
const EMBER_HOT := Color(1.0, 0.62, 0.22, 1.0)
const EMBER_COOL := Color(0.6, 0.05, 0.01, 0.0)

var _age := 0.0
var _streak: MeshInstance3D
var _core: MeshInstance3D
var _flash: MeshInstance3D
var _ghost: MeshInstance3D

## from/to are the player's body-centre positions (ground is ~0.9 below).
static func spawn(parent: Node, from: Vector3, to: Vector3) -> AshCinderBurst:
	var fx := AshCinderBurst.new()
	# Placed once and animated per render frame: physics interpolation would only smear it in from the origin.
	fx.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(fx)
	fx._build(from, to)
	return fx

func _emitter(pos: Vector3, mesh: Mesh, amount: int, from: Color, to: Color, radius: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(roundi(float(amount) * GameSettings.effects_scale()), 4)
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.randomness = 0.5
	p.lifetime_randomness = 0.25
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 80.0
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Placed before it enters the tree and started by the caller: a world-space emitter moved after entering
	# emitted from the world origin instead of the blink ends.
	p.emitting = false
	var ramp := Gradient.new()
	ramp.set_color(0, from)
	ramp.set_color(1, to)
	p.color_ramp = ramp
	p.position = to_local(pos)
	add_child(p)
	return p

func _smoke(pos: Vector3, floor_y: float, amount: int, speed: float, size: float) -> void:
	var p := _emitter(pos, AshCinderFxLib.puff_mesh(size), amount, SMOKE_COLOR, Color(SMOKE_COLOR, 0.0), 0.3)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, 0.9, 0)
	p.angle_min = 0.0
	p.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(0.3, 0.95))
	grow.add_point(Vector2(1.0, 1.3), 0.0, 0.0)
	grow.max_value = 1.3
	p.scale_amount_curve = grow
	p.set_instance_shader_parameter(&"floor_y", floor_y)
	p.emitting = true

func _embers(pos: Vector3, amount: int, speed: float) -> void:
	var p := _emitter(pos, AshCinderFxLib.ember_mesh(0.15), amount, EMBER_HOT, EMBER_COOL, 0.25)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -3.5, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.emitting = true

func _build(from: Vector3, to: Vector3) -> void:
	var ground := Vector3(from.x, from.y - 0.85, from.z)
	var landing := Vector3(to.x, to.y - 0.85, to.z)
	var floor_y := ground.y - 0.08
	# Departure: heavy ash smoke, a few embers. Arrival: embers kick up through a lighter cloud.
	_smoke(ground + Vector3(0, 0.55, 0), floor_y, 18, 2.8, 1.15)
	_embers(ground + Vector3(0, 0.6, 0), 22, 4.6)
	_smoke(landing + Vector3(0, 0.4, 0), floor_y, 12, 2.4, 0.85)
	_embers(landing + Vector3(0, 0.45, 0), 26, 5.2)
	var path := landing - ground
	path.y = 0.0
	_build_streak(ground + Vector3(0, 0.85, 0), landing + Vector3(0, 0.85, 0), path)
	# Arrival cut: a crescent crossing the landing spot, leaning with the direction of travel on screen.
	_flash = AshCinderFxLib.instance(AshCinderFxLib.quad(Vector2(3.2, 3.2)), AshCinderFxLib.slash_material())
	add_child(_flash)
	_flash.global_position = landing + Vector3(0, 1.0, 0)
	var camera := get_viewport().get_camera_3d()
	var rightward := camera == null or camera.global_basis.x.dot(path) >= 0.0
	_flash.set_instance_shader_parameter(&"roll", -0.55 if rightward else 0.55)
	# The ash silhouette left at the start.
	_ghost = AshCinderFxLib.instance(AshCinderFxLib.quad(Vector2(1.7, 2.3)), AshCinderFxLib.wraith_material())
	add_child(_ghost)
	_ghost.global_position = ground + Vector3(0, 1.0, 0)
	_ghost.set_instance_shader_parameter(&"floor_y", floor_y)
	_animate(0.0)

## Two tapered, slightly bowed ribbons: wide dark ash smoke and a thin glowing core inside it.
func _build_streak(a: Vector3, b: Vector3, path: Vector3) -> void:
	var length := maxf(path.length(), 0.1)
	var side := path.cross(Vector3.UP).normalized()
	var points := PackedVector3Array()
	var smoke_w := PackedFloat32Array()
	var glow_w := PackedFloat32Array()
	var smoke_c := PackedColorArray()
	var glow_c := PackedColorArray()
	for i in AshCinderFxLib.RIBBON_POINTS:
		var t := float(i) / float(AshCinderFxLib.RIBBON_POINTS - 1)
		var bow := sin(PI * t)
		points.append(a.lerp(b, t) + side * bow * minf(length * 0.08, 0.45) + Vector3.UP * bow * 0.2)
		var taper := pow(maxf(sin(PI * clampf(t, 0.02, 0.98)), 0.0), 0.7) * (0.5 + 0.5 * t)
		smoke_w.append(0.85 * taper)
		glow_w.append(0.22 * taper)
		smoke_c.append(Color(0.035, 0.014, 0.028, 0.95))
		glow_c.append(Color(0.75, 0.05, 0.04).lerp(Color(1.0, 0.45, 0.1), t))
	_streak = _ribbon(points, smoke_w, smoke_c, AshCinderFxLib.streak_smoke_material(), length)
	_core = _ribbon(points, glow_w, glow_c, AshCinderFxLib.streak_glow_material(), length)

func _ribbon(points: PackedVector3Array, widths: PackedFloat32Array, colors: PackedColorArray, material: ShaderMaterial, length: float) -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	AshCinderFxLib.build_ribbon(mesh, points, widths, colors)
	var mi := AshCinderFxLib.instance(mesh, material)
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	mi.set_instance_shader_parameter(&"length_m", length)
	return mi

func _animate(k: float) -> void:
	var fade := 1.0 - k * k
	_streak.set_instance_shader_parameter(&"erase", k)
	_streak.set_instance_shader_parameter(&"opacity", fade)
	_core.set_instance_shader_parameter(&"erase", minf(k * 1.15, 1.0))
	_core.set_instance_shader_parameter(&"opacity", fade)
	_flash.set_instance_shader_parameter(&"progress", k)
	_flash.scale = Vector3.ONE * (0.85 + k * 0.35)
	_ghost.set_instance_shader_parameter(&"progress", k)
	_ghost.scale = Vector3(1.0 + k * 0.35, 1.0 + k * 0.12, 1.0)

func _process(delta: float) -> void:
	_age += delta
	if _streak != null:
		_animate(clampf(_age / LIFETIME, 0.0, 1.0))
	if _age >= 1.0:
		queue_free()
