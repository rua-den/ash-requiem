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
	for label: String in ["ForgeCover", "ForgeSidePier"]:
		var original := dressed.get_node("Geometry/" + label).get_child(0) as MeshInstance3D
		var shell_path: String = "Geometry/" + label + "CastingMould"
		_check(not original.visible, "%s hides the plain box" % label)
		_check_setpiece(dressed, bare, shell_path, 2)
		var shell := dressed.get_node(shell_path) as Node3D
		var vertices: PackedVector3Array = _vertices(shell)
		var height: float = 0.0
		for at: Vector3 in vertices:
			height = maxf(at.y, height)
		_check(vertices.size() >= 650 and height > 2.1, "%s shows a full-height cast housing and fasteners" % label)
	for label: String in ["WestCourtPier", "EastCourtPier"]:
		_check_setpiece(dressed, bare, "Geometry/" + label, 2)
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
		var material := finish.material_override as ShaderMaterial
		_check(material != null and material.shader == FloorFinish and _finish_on_deck(finish),
			"deck finish remains below the warning and hot channel meshes")
		_check(material != null and material.get_shader_parameter("ground_sheet") == GroundSheet,
			"the visible foundry deck binds the ground sheet")
		var hazard := AABB(dressed.point("05b") + Vector3(-1.75, 0.01, -7.0), Vector3(3.5, 3.0, 6.0))
		var cover_space := AABB(dressed.point("pillar_forge") + Vector3(-1.8, 0.01, -1.0), Vector3(3.6, 3.0, 3.6))
		for instance: Node in works.find_children("*", "MeshInstance3D", true, false):
			var mesh := instance as MeshInstance3D
			if mesh == finish:
				continue
			_check(_clear(mesh, hazard) and _clear(mesh, cover_space),
				"new meshes do not obscure the hammer rectangle or first cover")
	_check_setpiece(dressed, bare, "Geometry/BrokenFoundryAprons", 5)
	_check_setpiece(dressed, bare, "Geometry/SplinteredCourtShoulder", 4)
	_check_setpiece(dressed, bare, "Geometry/BuriedCourtMachinery", 6)
	var wreckage := dressed.get_node("Geometry/BuriedCourtMachinery") as Node3D
	var western_iron := PackedVector3Array()
	for mesh: MeshInstance3D in wreckage.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.material_override as ShaderMaterial
		if not is_equal_approx(float(material.get_shader_parameter("oxide")), 0.78):
			continue
		_check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			"cast iron shades the clay around the buried machinery")
		for at: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if at.x < 0.0:
				western_iron.append(at)
	var highest: float = -INF
	var lowest: float = INF
	for at: Vector3 in western_iron:
		highest = maxf(highest, at.y)
		lowest = minf(lowest, at.y)
	_check(highest > 14.1 and lowest < 10.0, "an oversized iron gear rises out of the western clay bank")
	var replay := Node3D.new()
	LandEdges.banner_court(replay)
	_check(_vertices(wreckage) == _vertices(replay.get_node("BuriedCourtMachinery")),
		"cast iron, rock and shattered beams are placed deterministically")
	replay.free()
	var clear_span: bool = true
	for at: Vector3 in _vertices(dressed.get_node("Geometry/BrokenFoundryAprons")):
		var row: Vector4 = Layout.Sections.sample(Layout.Sections.FORGE, at.z)
		clear_span = clear_span and absf(at.x - row.x) > 3.65
	for shoulder: Node3D in [dressed.get_node("Geometry/SplinteredCourtShoulder"), wreckage]:
		for at: Vector3 in _vertices(shoulder):
			var row: Vector4 = Layout.Sections.sample(Layout.Sections.COURT, at.z)
			clear_span = clear_span and (absf(at.x - row.x) > 5.5 or at.y < row.y + 0.05)
	_check(clear_span, "broken aprons, timber and iron stay outside both combat centers")
	_finish("VEYR_FOUNDRY_ART")


func _finish_on_deck(finish: MeshInstance3D) -> bool:
	var vertices: PackedVector3Array = finish.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for local: Vector3 in vertices:
		var at: Vector3 = finish.to_global(local)
		var section: Vector4 = Layout.Sections.sample(Layout.Sections.FORGE, at.z)
		if not is_equal_approx(at.y, section.y + 0.007) or absf(at.x - section.x) > section.w * 0.5 + 0.01:
			return false
	return not vertices.is_empty()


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
