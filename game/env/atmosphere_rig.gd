class_name AshAtmosphereRig
extends Node3D
## Holds the weather particles (ash flakes, embers, maple leaves) and keeps the
## emitters centred on what the camera sees. Particles use world coordinates, so
## only newly emitted ones follow; the rest drift where they were.

## Screen-up is toward -x/-z; high particles appear shifted up-screen, so bias the
## emission area toward the camera side to cover the whole visible footprint.
const CAMERA_BIAS := Vector3(3.5, 0.0, 3.5)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fwd := -cam.global_transform.basis.z
	if fwd.y > -0.01:
		return
	var t := -cam.global_position.y / fwd.y
	var focus := cam.global_position + fwd * t
	global_position = Vector3(focus.x, 0.0, focus.z) + CAMERA_BIAS
