extends RefCounted
## Site-authored water, with each ribbon, plunge pool and spray bank sharing its impact point.

const FALL := preload("res://game/campaign/veyr/terrain/aqueduct_fall.gdshader")
const FOAM := preload("res://game/campaign/veyr/terrain/aqueduct_foam.gdshader")
const SPRAY := preload("res://game/campaign/veyr/terrain/aqueduct_spray.gdshader")
const POOL_Y := -2.79
const QUAD: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1),
	Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]

var _flow: SurfaceTool = _surface()
var _pool: SurfaceTool = _surface()
var _plume: SurfaceTool = _surface()
var _spray_bounds: AABB


func add(mouth: Vector3, reach: Vector2, width: float, phase: float, shade: float = 0.0) -> void:
	var drop := Vector3(reach.x, POOL_Y - mouth.y, reach.y)
	var impact: Vector3 = mouth + drop
	var offshore := Vector3(signf(reach.x), 0, 0)
	var tall: float = smoothstep(2.0, 7.0, -drop.y)
	_ribbon(mouth, drop, width, phase, tall, shade)
	_impact(impact, offshore, width, phase, tall)
	if _spray_bounds == AABB():
		_spray_bounds = AABB(impact, Vector3.ONE * 0.01)
	_spray(impact, offshore, width, phase, tall)
	if tall > 0.0:
		for step: int in 3:
			var t: float = 0.45 + step * 0.18
			var spray := mouth + Vector3(drop.x * t, drop.y * t * t, drop.z * t) + offshore * 0.48
			_billboard(spray, Vector2(width * (1.71 + t), 1.07 + t * 2.2),
				Color(fposmod(phase + step * 0.41, 1.0), 0, 0.72 + t * 0.25))


func finish(parent: Node3D, label: String) -> void:
	_mesh(parent, label, _flow, FALL)
	_mesh(parent, label + "Impact", _pool, FOAM)
	var plume: MeshInstance3D = _mesh(parent, label + "Spray", _plume, SPRAY)
	plume.custom_aabb = _spray_bounds.grow(4.0)


func _ribbon(mouth: Vector3, drop: Vector3, width: float, phase: float, tall: float, shade: float) -> void:
	for row: int in 14:
		for column: int in 6:
			for corner: Vector2 in QUAD:
				var uv := Vector2((column + corner.x) / 6.0, (row + corner.y) / 14.0)
				var t: float = uv.y
				var across: float = uv.x - 0.5
				var spread: float = lerpf(0.82, 1.53 + tall * 0.26, t) + 0.12 * sin(t * 11.0 + phase * TAU)
				var bend: float = sin(TAU * (across * 2.1 + phase) + t * 7.0) * t * (0.10 + 0.14 * tall)
				var drift := Vector3(drop.x * t + bend, drop.y * t * t, drop.z * t)
				drift.z += across * width * spread + sin(t * 7.4 + phase * TAU) * t * 0.15
				_flow.set_uv(uv)
				_flow.set_color(Color(phase, tall, shade))
				_flow.add_vertex(mouth + drift)


func _impact(at: Vector3, direction: Vector3, width: float, phase: float, tall: float) -> void:
	var spread: float = width * (1.8 + tall * 0.58)
	for corner: Vector2 in QUAD:
		var local: Vector2 = corner * 2.0 - Vector2.ONE
		_pool.set_uv(corner)
		_pool.set_color(Color(phase, tall, 0))
		_pool.add_vertex(at + direction * (local.x * spread * 1.18 + 0.34 * width)
			+ Vector3.BACK * local.y * spread + Vector3.UP * (0.016 + phase * 0.008))


func _spray(at: Vector3, direction: Vector3, width: float, phase: float, tall: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(2007 + phase * 8201.0)
	for i: int in 5:
		var centre: Vector3 = at + direction * rng.randf_range(0.02, 0.90) * width
		centre += Vector3(0, rng.randf_range(0.23, 0.58) + tall * i * 0.44,
			rng.randf_range(-0.82, 0.82) * width)
		var size := Vector2(rng.randf_range(1.5, 2.8) * width, rng.randf_range(0.58, 0.88) + tall * 1.3)
		_billboard(centre, size, Color(rng.randf(), 0, 0.68 + tall * 0.22))
	for i: int in 24:
		var centre := at + Vector3(0, 0.08, rng.randf_range(-0.78, 0.78) * width)
		var size := Vector2(rng.randf_range(0.019, 0.049), rng.randf_range(0.13, 0.30))
		_billboard(centre, size, Color(rng.randf(), 1, rng.randf_range(0.35, 0.98)))


func _billboard(centre: Vector3, size: Vector2, parameters: Color) -> void:
	_spray_bounds = _spray_bounds.expand(centre)
	for corner: Vector2 in QUAD:
		_plume.set_uv(corner)
		_plume.set_uv2(size)
		_plume.set_color(parameters)
		_plume.add_vertex(centre)


static func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _mesh(parent: Node3D, label: String, surface: SurfaceTool, shader: Shader) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = shader
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = surface.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
