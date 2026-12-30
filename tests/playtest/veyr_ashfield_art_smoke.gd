extends SmokeBase
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const GroundSheet := preload("res://game/campaign/surfaces/ground_sheet.png")
const Ground := preload("res://game/campaign/veyr/terrain/ashfield_ground.gdshader")
const WetBasalt := preload("res://game/campaign/veyr/terrain/aqueduct_stone.gdshader")
const WEATHERED_WORKS := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const ViewCover := preload("res://game/camera/view_cover.gd")
const LandEdges := preload("res://game/campaign/veyr/terrain/land_edges.gd")

func _run() -> void:
	var dressed := Layout.new()
	root.add_child(dressed)
	dressed.build(1)
	var bare := Layout.new()
	root.add_child(bare)
	bare.build(1, false)
	var deck := dressed.get_node("Geometry/AshField").get_child(0) as MeshInstance3D
	var gate_deck := dressed.get_node("Geometry/GateApproach").get_child(0) as MeshInstance3D
	var ruins := dressed.get_node("Geometry/AshFieldRuins") as Node3D
	for surface: MeshInstance3D in [deck, gate_deck]:
		var material := surface.material_override as ShaderMaterial
		_check(material != null and material.shader == Ground
			and material.get_shader_parameter("ground_sheet") == GroundSheet,
			"dressed Ash Field and Gate Approach bind the ground sheet to the worn ash material")
	var canal := dressed.get_node("Geometry/Aqueduct").get_child(0) as MeshInstance3D
	_check(canal.material_override is ShaderMaterial and (canal.material_override as ShaderMaterial).shader == WetBasalt,
		"the canal has the dedicated wet basalt finish")
	var old_rail := dressed.get_node("Geometry/AqueductParapet").get_child(0) as MeshInstance3D
	var bridge := dressed.get_node("Geometry/NorthWeirDeck").get_child(0) as MeshInstance3D
	_check(not old_rail.visible and not bridge.visible,
		"the old solid coping and bridge prism are covered by the fractured rim and repaired bridge")
	_check_setpiece(dressed, bare, "Geometry/FracturedRetainingStone", 6)
	var fractured: Node = dressed.get_node("Geometry/FracturedRetainingStone")
	for mesh: MeshInstance3D in fractured.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.material_override as ShaderMaterial
		_check(material != null and material.shader == WEATHERED_WORKS,
			"fractured rims use the weathered works material")
	_check(ruins.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"burned district and equipment have no collision objects")
	_check(not bare.has_node("Geometry/AshFieldRuins"), "bare geometry skips visual dressing")
	_check_setpiece(dressed, bare, "Geometry/AshFieldRuins/BrokenRoadShoulders", 4)
	var road := ruins.get_node("BrokenRoadShoulders") as Node3D
	var has_wood := false
	var has_iron := false
	for mesh: MeshInstance3D in road.find_children("*", "MeshInstance3D", true, false):
		var finish := mesh.material_override as ShaderMaterial
		var timber: Variant = finish.get_shader_parameter("timber")
		var oxide: Variant = finish.get_shader_parameter("oxide")
		has_wood = has_wood or (timber is float and timber > 0.5)
		has_iron = has_iron or (oxide is float and oxide > 0.7)
	_check(has_wood and has_iron, "the broken cart and wheels batch worn timber and cast fittings separately")
	var replay := Node3D.new()
	LandEdges.ashfield(replay)
	_check(_vertices(road) == _vertices(replay.get_node("BrokenRoadShoulders")),
		"broken road profile, stone scatter and wreckage are deterministic")
	replay.free()
	var clear_center: bool = true
	for at: Vector3 in _vertices(road):
		var row: Vector4 = Layout.Sections.sample(Layout.Sections.FIELD, at.z)
		clear_center = clear_center and absf(at.x - row.x) > 2.65
	_check(clear_center, "raised shoulder stones and wheel wreckage leave the width of the rutted lane open")
	var masonry := ruins.get_node("BurnedQuarters/StreetMasonry") as MeshInstance3D
	var surface: Array = masonry.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var outside_lane: bool = true
	for vertex: Vector3 in vertices:
		if vertex.z >= -14.0 and vertex.z <= 13.0:
			var section: Vector4 = Layout.Sections.sample(Layout.Sections.FIELD, vertex.z)
			# The slumped rubble can undercut a lip; only rocks ABOVE deck could obstruct the player.
			outside_lane = outside_lane and (absf(vertex.x - section.x) > section.w * 0.5 - 0.12 or vertex.y < section.y)
		else:
			outside_lane = outside_lane and (absf(vertex.x) > 7.0 or vertex.z > 13.0)
	_check(outside_lane, "ruined architecture stays outside the combat span")
	var line := ruins.get_node("AbandonedShieldLine")
	_check(line.find_children("DentedShield*", "MeshInstance3D", true, false).size() == 4,
		"the abandoned watch leaves a readable line of four shields")
	_check(line.has_node("TornStandardAndStretcher"), "the formation includes empty stretcher and torn standard")
	_check(ruins.get_node("AshAndEmbers").get_child(0) is MultiMeshInstance3D,
		"ash and cinders use one batched mote mesh")
	_check(_colliders(dressed) == _colliders(bare), "dressed and authored bare layout have exactly identical collider shapes/transforms/layers")
	_check(dressed.points == bare.points and dressed.path("approach") == bare.path("approach"), "same markers and approach walk route")
	_check(dressed.get_node("Geometry/A4Cover").is_in_group(ViewCover.GROUP), "A4 camera optical pair retained")
	_check_setpiece(dressed, bare, "Geometry/AshFieldRuins/FallenWatchtower", 3)
	_check_setpiece(dressed, bare, "Geometry/AqueductSluiceFalls", 1)
	_check_setpiece(dressed, bare, "Geometry/NorthWeirRepairs", 4)
	_check_setpiece(dressed, bare, "Geometry/CourtyardSiegeWorks", 4)
	var foundry := Layout.new()
	root.add_child(foundry)
	foundry.build(2)
	var foundry_bare := Layout.new()
	root.add_child(foundry_bare)
	foundry_bare.build(2, false)
	_check_setpiece(foundry, foundry_bare, "Geometry/FracturedRetainingStone", 6)
	_check_setpiece(foundry, foundry_bare, "Geometry/FoundryPowerAndSlag", 4)
	_check_setpiece(foundry, foundry_bare, "Geometry/BannerCourtSiegeWorks", 4)
	var clear_boss_deck: bool = true
	var siege: Node = foundry.get_node("Geometry/BannerCourtSiegeWorks")
	for model: MeshInstance3D in siege.find_children("*", "MeshInstance3D", true, false):
		var vertices_world: PackedVector3Array = model.global_transform * (model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		for vertex: Vector3 in vertices_world:
			clear_boss_deck = clear_boss_deck and absf(vertex.x) > 12.1
	_check(clear_boss_deck, "siege gear stays beyond the Varkhan arena parapets")
	_check(not dressed.has_node("Geometry/FoundryPowerAndSlag"), "foundry machinery stays in map II")
	_check(_colliders(foundry) == _colliders(foundry_bare) and foundry.points == foundry_bare.points,
		"foundry dressing preserves its collider manifest and markers")
	_finish("VEYR_ASHFIELD_ART")


func _check_setpiece(dressed: Node3D, bare: Node3D, path: String, draw_budget: int) -> void:
	var piece: Node = dressed.get_node_or_null(path)
	_check(piece != null and not bare.has_node(path), "%s appears only in dressed terrain" % path)
	if piece == null:
		return
	var mesh_count: int = 1 if piece is MeshInstance3D else piece.find_children("*", "MeshInstance3D", true, false).size()
	_check(mesh_count > 0 and mesh_count <= draw_budget, "%s is batched within its mesh budget" % path)
	_check(piece.find_children("*", "CollisionObject3D", true, false).is_empty()
		and piece.find_children("*", "Light3D", true, false).is_empty(), "%s adds no collision or lights" % path)


func _vertices(group: Node3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for instance: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
		result.append_array(instance.transform * (instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return result


func _colliders(layout: Node3D) -> Array[String]:
	var result: Array[String] = []
	for n: Node in layout.get_node("Geometry").find_children("*","CollisionObject3D",true,false):
		var body := n as CollisionObject3D
		var shapes: Array[String] = []
		for child: Node in body.get_children():
			if child is CollisionShape3D:
				var cs := child as CollisionShape3D
				var dim := ""
				if cs.shape is BoxShape3D: dim = str((cs.shape as BoxShape3D).size)
				elif cs.shape is ConvexPolygonShape3D: dim = str((cs.shape as ConvexPolygonShape3D).points)
				shapes.append(str([cs.transform, cs.disabled, cs.shape.get_class(), dim]))
		result.append(str([body.transform, body.collision_layer, body.collision_mask, shapes]))
	result.sort()
	return result
