extends SceneTree

# Soul and Cinder Step visuals: shared resources, the flight lands exactly on its end, emitters sit at the blink ends,
# and the burst frees itself.
#   godot --headless --path . --script res://tests/playtest/cinder_vfx_smoke.gd

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child)
	return out

## Caster bolts: shared resources, nothing drawn past the hit radius, the tail grows out of the muzzle, no leftovers.
func _bolt_checks() -> void:
	var baseline := root.get_child_count()
	var bolts: Array[AshCasterBolt] = []
	for i in 2:
		var bolt := AshCasterBolt.new()
		bolt.velocity = Vector3(0, 0, 8.5)
		root.add_child(bolt)
		bolts.append(bolt)
	var one := _meshes(bolts[0])
	var two := _meshes(bolts[1])
	_check(one.size() == 2 and two.size() == 2, "a bolt is one orb and one tail (%d)" % one.size())
	for i in mini(one.size(), two.size()):
		_check(one[i].mesh == two[i].mesh and one[i].material_override == two[i].material_override, "bolts share mesh and material %d" % i)
	var orb := one[1]
	var reach := (orb.mesh as QuadMesh).size.x * orb.scale.x * 0.5
	_check(is_equal_approx(reach, bolts[0].hit_radius), "the orb reaches the hit radius and no further (%.2f)" % reach)
	var short := float(one[0].get_instance_shader_parameter(&"length_m"))
	for i in 20:
		await physics_frame
	var long := float(one[0].get_instance_shader_parameter(&"length_m"))
	_check(short < long and long <= AshCasterBolt.TRAIL_LENGTH, "the tail grows out of the muzzle (%.2f -> %.2f)" % [short, long])
	for bolt in bolts:
		bolt.queue_free()
	await process_frame
	await process_frame
	_check(root.get_child_count() == baseline, "bolts leave nothing behind")

func _run() -> void:
	var a := AshSoulPickup.new()
	var b := AshSoulPickup.new()
	a.soul_id = 1
	b.soul_id = 2
	root.add_child(a)
	root.add_child(b)
	a.present(1.0, 0.0, 0)
	b.present(0.05, 1.0, 0)
	var glow := _meshes(a)[0]
	_check(glow.mesh == _meshes(b)[0].mesh and glow.material_override == _meshes(b)[0].material_override, "souls share one mesh and material")
	_check(_meshes(a).size() == 1, "an idle soul has no trail")
	a.fly(Vector3.ZERO, Vector3(6, 0.9, 0), 0.5, 0.35)
	var trail := _meshes(a)[1]
	b.fly(Vector3.ZERO, Vector3(-5, 0.9, 0), 0.4, 0.35)
	var other := _meshes(b)[1]
	_check(trail.visible and other.mesh == trail.mesh and other.material_override == trail.material_override, "flying souls share one trail mesh and material")
	a.fly(Vector3.ZERO, Vector3(6, 0.9, 0), 1.0, 0.35)
	_check(a.global_position.is_equal_approx(Vector3(6, 1.9, 0)), "the soul lands exactly at t = 1")
	_check(not trail.visible, "the trail has closed on landing")

	var baseline := root.get_child_count()
	var from := Vector3(-4, 0.9, 2)
	var to := Vector3(3, 0.9, -1)
	var burst := AshCinderBurst.spawn(root, from, to)
	var at_ends := 0
	var emitters := 0
	for child in burst.get_children():
		if child is CPUParticles3D:
			emitters += 1
			var pos := (child as CPUParticles3D).global_position
			var flat := Vector2(pos.x, pos.z)
			if flat.is_equal_approx(Vector2(from.x, from.z)) or flat.is_equal_approx(Vector2(to.x, to.z)):
				at_ends += 1
	_check(emitters == 4 and at_ends == 4, "smoke and embers emit at the blink ends (%d of %d)" % [at_ends, emitters])
	for i in 90:
		await process_frame
	_check(root.get_child_count() == baseline, "the burst frees itself")
	await _bolt_checks()
	a.queue_free()
	b.queue_free()
	await process_frame
	await process_frame
	print("cinder_vfx_smoke: %d failures" % _fail)
	quit(1 if _fail > 0 else 0)
