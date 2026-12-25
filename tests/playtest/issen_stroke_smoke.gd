extends SmokeBase
## Presentation contract, using the production player scene and a movable stand-in for a pooled target.

const PLAYER: PackedScene = preload("res://game/player/player_combat.tscn")

func _run() -> void:
	IsolatedUserConfig.begin("issen_stroke")
	GameSettings.set_effects_level(2)
	var camera: Camera3D = Camera3D.new()
	camera.rotation_degrees.x = -52.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.5
	root.add_child(camera)
	camera.make_current()
	var player: Node3D = PLAYER.instantiate() as Node3D
	player.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(player)
	var target: Node3D = Node3D.new()
	root.add_child(target)
	target.position = Vector3(1.0, 0.0, -2.0)
	var presenter: MeshInstance3D = player.get_node("IssenStroke") as MeshInstance3D
	_check(not presenter.is_processing(), "no stroke before a confirmed strike")

	player.emit_signal("issen_chain", 2, "true", target)
	_check(not presenter.is_processing(), "a chain notification cannot start its own stroke")
	player.emit_signal("issen_performed", "true", target)
	var snapshot: Vector3 = presenter.get("_contact")
	_check(presenter.is_processing() and is_equal_approx(snapshot.x, 1.0), "True begins at its contact")
	target.position.x = 5.0
	await process_frame
	await process_frame
	_check(presenter.get("_contact") == snapshot and presenter.global_position.is_equal_approx(snapshot),
		"moving the reused target does not move the mesh anchor")
	_check(presenter.mesh.get_surface_count() == 1, "the presenter draws one batched surface")
	var bounds: AABB = presenter.mesh.get_aabb()
	_check(bounds.position.x < -0.8 and bounds.end.x > 0.8,
		"the local stroke projects beyond both sides of the impact")

	player.emit_signal("issen_performed", "deflect", target)
	var sparks: int = presenter.get("_spark_count")
	var age: float = presenter.get("_age")
	player.emit_signal("issen_chain", 2, "deflect", target)
	_check(bool(presenter.get("_deflect")) and is_equal_approx(float(presenter.get("_contact").x), 5.0),
		"the next link replaces the previous contact and shape")
	_check(presenter.get("_age") == age and sparks <= 6 and int(presenter.get("_spark_count")) <= 6,
		"chain does not restart the lifetime or exceed the spark budget")
	for i: int in 15:
		await process_frame
	_check(not presenter.is_processing() and presenter.mesh.get_surface_count() == 0, "residue expires")

	player.emit_signal("issen_performed", "true", target)
	player.emit_signal("died")
	_check(not presenter.is_processing() and presenter.mesh.get_surface_count() == 0, "death clears the stroke")
	player.queue_free()
	await process_frame
	_check(not is_instance_valid(presenter), "scene teardown frees the presenter")
	IsolatedUserConfig.end()
	_finish("ISSEN_STROKE_SMOKE")
