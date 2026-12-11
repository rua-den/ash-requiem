extends SceneTree
## Camera zoom: clamps to min/max, smooths toward the target, persists through GameSettings,
## and its bindings are registered at runtime and take part in duplicate checks.
##   godot --headless --path . --script res://tests/playtest/camera_zoom_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _run() -> void:
	InputSettings.config_path = "user://test_camera_zoom.cfg"
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	GameSettings.reload()
	InputSettings.apply_saved()
	_check(is_equal_approx(GameSettings.camera_zoom(), AshCombatCamera.ZOOM_DEFAULT), "default zoom")
	_check(AshCombatCamera.ZOOM_DEFAULT > AshCombatCamera.ORTHO_SIZE, "default is farther than the old framing")

	var rig := (load("res://game/camera/combat_camera.tscn") as PackedScene).instantiate() as AshCombatCamera
	root.add_child(rig)
	await process_frame
	_check(is_equal_approx(rig.camera.size, AshCombatCamera.ZOOM_DEFAULT), "camera starts at saved zoom")

	rig.set_zoom_target(1000.0)
	_check(is_equal_approx(rig.zoom_target(), AshCombatCamera.ZOOM_MAX), "zoom out clamps to max")
	rig.set_zoom_target(-5.0)
	_check(is_equal_approx(rig.zoom_target(), AshCombatCamera.ZOOM_MIN), "zoom in clamps to min")

	var before := rig.camera.size
	rig.step_zoom(0.016)
	_check(rig.camera.size < before and rig.camera.size > AshCombatCamera.ZOOM_MIN, "zoom is smoothed, not snapped")
	for i in 200:
		rig.step_zoom(0.016)
	_check(is_equal_approx(rig.camera.size, AshCombatCamera.ZOOM_MIN), "zoom converges to the target")
	_check(is_equal_approx(GameSettings.camera_zoom(), AshCombatCamera.ZOOM_MIN), "choice persisted after settling")

	# Round trip: a new rig reads the saved value; out-of-range config values clamp.
	rig.queue_free()
	var rig2 := (load("res://game/camera/combat_camera.tscn") as PackedScene).instantiate() as AshCombatCamera
	root.add_child(rig2)
	await process_frame
	_check(is_equal_approx(rig2.camera.size, AshCombatCamera.ZOOM_MIN), "persisted zoom restored on a new camera")
	rig2.queue_free()
	GameSettings.set_camera_zoom(999.0)
	_check(is_equal_approx(GameSettings.camera_zoom(), AshCombatCamera.ZOOM_MAX), "saved value clamps")

	# Bindings: registered at runtime, rebindable, duplicate-checked.
	_check(InputMap.has_action("camera_zoom_in") and InputMap.has_action("camera_zoom_out"), "zoom actions registered")
	_check(InputSettings.tracked_actions().has("camera_zoom_in") and InputSettings.tracked_actions().has("camera_zoom_out"), "zoom actions are tracked")
	_check(InputSettings.set_binding("camera_zoom_in", KEY_J) == "attack", "key duplicate rejected")
	_check(InputSettings.set_binding("camera_zoom_in", KEY_N) == "" and InputSettings.get_binding_text("camera_zoom_in") == "N", "key rebind works")
	_check(InputSettings.set_pad_binding("camera_zoom_out", JOY_BUTTON_A) == "attack", "pad duplicate rejected")
	InputSettings.reset_to_defaults()
	_check(InputSettings.get_binding_text("camera_zoom_in") == "Minus", "reset restores the default key")

	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	print("CAMERA ZOOM SMOKE ", "FAIL" if not _failures.is_empty() else "PASS")
	quit(1 if not _failures.is_empty() else 0)
