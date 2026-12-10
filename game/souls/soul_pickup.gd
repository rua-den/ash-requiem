class_name AshSoulPickup
extends Node3D
## Placeholder soul visual. Reads rules state, writes nothing back.

const BASE_COLOR := Color(0.55, 0.85, 1.0)

var soul_id := 0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D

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

## remaining: 0..1 of lifetime left; absorbing: 0..1 commit progress (0 when idle).
func present(remaining: float, absorbing: float, bob_tick: int) -> void:
	_mesh.position.y = 0.6 + sin(float(bob_tick) * 0.08 + float(soul_id)) * 0.08
	var fade := clampf(remaining * 4.0, 0.25, 1.0)
	_mat.albedo_color = BASE_COLOR.lerp(Color.WHITE, absorbing)
	_mesh.scale = Vector3.ONE * (fade * (1.0 + absorbing * 0.6))
