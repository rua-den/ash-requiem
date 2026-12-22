extends SmokeBase

func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var actor := AshTargetCandidate.new()
	world.add_child(actor)
	actor.global_position = Vector3(10, 8, -90)
	actor.set_meta(&"veyr_ground", 8.0)
	var pillar := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(1, 3, 1)
	pillar.add_child(box)
	world.add_child(pillar)
	pillar.position = actor.position + Vector3(0, 1, -2)
	await physics_frame
	await physics_frame
	AshEnemyMotion.move_clamped(actor, Vector3.FORWARD, 0.0, 11.0)
	_check(actor.position == Vector3(10, 8, -90), "No walking over a void, no Lab clamp")
	AshEnemyMotion.move_clamped(actor, Vector3.ZERO, 1.5, 11.0)
	_check(actor.position.y == 9.5, "Juggle height is relative to local ground")
	actor.set_meta(&"teaching_cover", pillar.position)
	var bolt := AshCasterBolt.spawn(world, actor, null, actor.position, Vector3.RIGHT, AshCasterTuning.new(), 200)
	_check(bolt.velocity.z < 0 and is_equal_approx(bolt.position.y, 9.1), "First cast targets cover at local height")
	bolt._physics_process(0.8)
	_check(bolt.is_queued_for_deletion() and bolt.last_result == "cover", "Pillar blocks even a long projectile step")
	var director := AshGruntDirector.new()
	director.max_attackers = 2
	director.reserved_threats = 2
	_check(not director.request_token(actor), "Hot floor and live bolt deny a third threat")
	director.free()
	world.queue_free()
	await process_frame
	_finish("VEYR_GROUND_SMOKE")
