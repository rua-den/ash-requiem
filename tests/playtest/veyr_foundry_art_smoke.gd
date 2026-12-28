extends "res://tests/playtest/veyr_ashfield_art_smoke.gd"
const FloorFinish := preload("res://game/campaign/veyr/terrain/foundry_floor.gdshader")


func _run() -> void:
	var dressed := Layout.new()
	root.add_child(dressed)
	dressed.build(2)
	var bare := Layout.new()
	root.add_child(bare)
	bare.build(2, false)
	var causeway := Layout.new()
	root.add_child(causeway)
	causeway.build(1)
	var works := dressed.get_node_or_null("Geometry/BellfoundryWorks") as Node3D
	_check(works != null, "dressed Bellfoundry includes the casting station")
	_check(not bare.has_node("Geometry/BellfoundryWorks") and not causeway.has_node("Geometry/BellfoundryWorks"),
		"casting station is exclusive to the dressed Foundry")
	_check(_colliders(dressed) == _colliders(bare), "all collider shapes, transforms and layers are identical")
	_check(dressed.points == bare.points and dressed.path("forge") == bare.path("forge"),
		"encounter markers and Foundry path are identical")
	var cover := dressed.get_node("Geometry/ForgeCover") as StaticBody3D
	_check(cover.position == dressed.point("pillar_forge") + Vector3.UP * 1.15,
		"first cover keeps its original position and height")
	if works != null:
		_check(works.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"foundry dressing is presentation only")
		_check(works.find_children("*", "Light3D", true, false).is_empty(),
			"foundry dressing leaves combat lighting alone")
		var bell := works.get_node("AbandonedCastingStation/BronzeBellMould") as MeshInstance3D
		var station_bounds: AABB = bell.global_transform * bell.get_aabb()
		_check(station_bounds.end.x < -8.0 and station_bounds.size.y >= 2.5,
			"full size mould stands beyond the parapet")
		var finish := works.get_node("FoundryDeckFinish") as MeshInstance3D
		_check((finish.material_override as ShaderMaterial).shader == FloorFinish and finish.global_position.y < 8.025,
			"deck finish remains below the warning and hot channel meshes")
		var hazard := AABB(dressed.point("05b") + Vector3(-1.75, 0.01, -7.0), Vector3(3.5, 3.0, 6.0))
		var cover_space := AABB(dressed.point("pillar_forge") + Vector3(-1.8, 0.01, -1.0), Vector3(3.6, 3.0, 3.6))
		for instance: Node in works.find_children("*", "MeshInstance3D", true, false):
			var mesh := instance as MeshInstance3D
			if mesh == finish:
				continue
			_check(_clear(mesh, hazard) and _clear(mesh, cover_space),
				"new meshes do not obscure the hammer rectangle or first cover")
	_finish("VEYR_FOUNDRY_ART")


func _clear(instance: MeshInstance3D, space: AABB) -> bool:
	# One batch can span both sides of the deck. Inspect its triangles rather
	# than treating the entire region between both aprons as solid.
	var bounds: AABB = instance.global_transform * instance.get_aabb()
	if not bounds.intersects(space):
		return true
	for surface: int in instance.mesh.get_surface_count():
		var arrays: Array = instance.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = instance.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for index: int in range(0, indices.size(), 3):
			var face := AABB(vertices[indices[index]], Vector3.ZERO)
			face = face.expand(vertices[indices[index + 1]]).expand(vertices[indices[index + 2]])
			if face.intersects(space):
				return false
	return true