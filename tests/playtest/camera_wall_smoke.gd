extends SceneTree

# The camera must keep following the player next to every arena wall. The invisible boundary colliders used to count
# as occluders and froze the rig near the east and south walls (pose invalid, focus left behind by up to 9 m).
#   godot --headless --path . --script res://tests/playtest/camera_wall_smoke.gd

const SPOTS := [
	Vector3(10.8, 0.9, 0.0), Vector3(10.8, 0.9, -9.0), Vector3(10.8, 0.9, 9.0),
	Vector3(0.0, 0.9, 10.8), Vector3(-9.0, 0.9, 10.8), Vector3(-10.8, 0.9, 0.0), Vector3(0.0, 0.9, -10.8),
]

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _run() -> void:
	IsolatedUserConfig.begin("camera_wall")
	PlaytestLogger.log_dir = "user://camera_wall_logs"
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	for i in 40:
		await physics_frame
	var player: Node3D = arena.get("player")
	var cam: Object = arena.get("camera_rig")
	_check(cam != null and player != null, "arena has a player and a camera rig")
	if cam == null or player == null:
		quit(1)
		return
	for g in arena.get("grunts"):
		g.set_physics_process(false)
	for pos: Vector3 in SPOTS:
		player.motor.global_position = pos
		player.motor.velocity = Vector3.ZERO
		for i in 90:
			player.set("_invuln_left", 100000)
			await physics_frame
		var s: Dictionary = cam.get_camera_snapshot()
		var lag := Vector2(s["requested_focus"].x - s["focus"].x, s["requested_focus"].z - s["focus"].z).length()
		_check(bool(s["pose_valid"]), "camera pose valid next to the wall at %s (%s)" % [pos, s["unsupported_reason"]])
		_check(lag < 1.0, "camera focus keeps up with the player at %s (lag %.2f m)" % [pos, lag])
	print("FAILED: %d" % _failures.size() if not _failures.is_empty() else "ALL PASS")
	quit(1 if not _failures.is_empty() else 0)
