extends Node3D

const READY_MARKER := "ASH_REQUIEM_BOOTSTRAP_READY"
const FRAME_MARKER := "ASH_REQUIEM_BOOTSTRAP_FRAME_READY"

@onready var _camera: Camera3D = $Camera3D

func _ready() -> void:
	_camera.look_at(Vector3(0.0, 0.75, 0.0), Vector3.UP)
	var version_info := Engine.get_version_info()
	var version_string: String = str(version_info.get("string", "unknown"))
	print("%s engine=%s" % [READY_MARKER, version_string])
	if OS.get_cmdline_user_args().has("--smoke-test"):
		call_deferred("_complete_smoke_test")

func _complete_smoke_test() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	print(FRAME_MARKER)
	get_tree().quit(0)
