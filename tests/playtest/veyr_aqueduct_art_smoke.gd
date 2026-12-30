extends "res://tests/playtest/veyr_ashfield_art_smoke.gd"
const CanalStone := preload("res://game/campaign/veyr/terrain/aqueduct_stone.gdshader")
const SharedStone := preload("res://game/campaign/veyr/terrain/stonework.gdshader")
const SCREE_STONE := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const BANK_STONE := preload("res://game/campaign/veyr/terrain/aqueduct_bank.gdshader")
const BRIDGE_WOOD := preload("res://game/campaign/veyr/terrain/aqueduct_timber.gdshader")
const FALL := preload("res://game/campaign/veyr/terrain/aqueduct_fall.gdshader")
const FOAM := preload("res://game/campaign/veyr/terrain/aqueduct_foam.gdshader")
const SPRAY := preload("res://game/campaign/veyr/terrain/aqueduct_spray.gdshader")

func _run() -> void:
	var dressed := Layout.new()
	root.add_child(dressed)
	dressed.build(1)
	var bare := Layout.new()
	root.add_child(bare)
	bare.build(1, false)
	var foundry := Layout.new()
	root.add_child(foundry)
	foundry.build(2)
	var bank := dressed.get_node_or_null("Geometry/AqueductWaterworks") as Node3D
	_check(bank != null, "dressed Aqueduct includes authored waterworks")
	if bank:
		_check(bank.get_child_count() == 3, "three replaced scree clusters")
		_check(bank.find_children("*", "CollisionObject3D", true, false).is_empty(), "waterworks are presentation only")
		_check(bank.find_children("*", "Light3D", true, false).is_empty(), "waterworks leave venue lighting alone")
		for group: Node in bank.get_children():
			var meshes: Array[Node] = group.find_children("*", "MeshInstance3D", true, false)
			_check(not meshes.is_empty() and meshes.size() <= 4, "each structure batches stone and metal")
			for mesh_node: Node in meshes:
				var mesh := mesh_node as MeshInstance3D
				var bounds: AABB = mesh.global_transform * mesh.get_aabb()
				_check(bounds.end.x < -22.0 and bounds.position.z >= -82.0 and bounds.end.z <= -38.0,
					"bank masonry stays outside the Aqueduct and its side-step corridor")
	_check(bare.get_node_or_null("Geometry/AqueductWaterworks") == null, "undressed layout skips scenery")
	_check(foundry.get_node_or_null("Geometry/AqueductWaterworks") == null, "foundry has no Aqueduct scenery")
	var cliffs := dressed.get_node_or_null("Geometry/AqueductFarBanks") as MeshInstance3D
	_check(cliffs != null, "reservoir has one surrounding bedrock mesh")
	if cliffs:
		var basin := dressed.get_node("Geometry/Water") as MeshInstance3D
		var bounds: AABB = cliffs.get_aabb()
		var water_bounds: AABB = basin.transform * basin.get_aabb()
		_check(bounds.position.x < water_bounds.position.x - 20.0 and bounds.end.x > water_bounds.end.x + 20.0
			and bounds.position.z < water_bounds.position.z - 20.0 and bounds.end.z > water_bounds.end.z + 20.0,
			"banks cover all four exposed edges of the reservoir")
		_check(bounds.position.y < water_bounds.end.y and bounds.end.y > water_bounds.end.y and bounds.end.y < -2.0,
			"banks meet the water and remain below the Aqueduct deck")
		_check(cliffs.find_children("*", "CollisionObject3D", true, false).is_empty()
			and cliffs.find_children("*", "Light3D", true, false).is_empty(), "shore introduces no collider or light")
	_check(bare.get_node_or_null("Geometry/AqueductFarBanks") == null
		and foundry.get_node_or_null("Geometry/AqueductFarBanks") == null, "shore stays in the dressed reservoir")
	_check_bridge(dressed, bare, foundry)
	_check_crag(dressed, "AqueductFarBanks/BrokenBasaltShelves", 3.0)
	_check_crag(dressed, "NorthWeirWaterworks/WeirFracturedCliffs", 7.5)
	_check_cascade(dressed, "AqueductSluiceFalls", 3)
	_check_cascade(dressed, "NorthWeirWaterworks/BrokenDamOverflow", 10)
	_check(bare.get_node_or_null("Geometry/AqueductSluiceFalls") == null
		and foundry.get_node_or_null("Geometry/NorthWeirWaterworks") == null, "cascade dressing stays in dressed Veyr")
	_check(_colliders(dressed) == _colliders(bare), "all collider shapes, transforms and layers are identical")
	_check(dressed.points == bare.points and dressed.path("A") == bare.path("A"), "route markers and walk path are identical")
	var cover := dressed.get_node("Geometry/A4Cover") as StaticBody3D
	var view_cover := ViewCover.new()
	_check(cover.is_in_group(ViewCover.GROUP) and view_cover.prepare(cover), "A4 optical cover can ghost its replaced basalt")
	_check(not (cover.get_child(0) as MeshInstance3D).visible, "visible A4 basalt replaces the physics proxy")
	for label: String in ["A1Cover", "A4Cover", "CanalBaffle", "LeftBridgePier", "RightBridgePier"]:
		var shape_owner := dressed.get_node("Geometry/" + label) as StaticBody3D
		_check(not (shape_owner.get_child(0) as MeshInstance3D).visible, "%s hides its original box" % label)
		_check_setpiece(dressed, bare, "Geometry/" + label + "Basalt", 2)
	for label: String in ["CanalWaystoneFoot", "WeirWaystoneFoot"]:
		_check_setpiece(dressed, bare, "Geometry/" + label, 2)
	var block := dressed.get_node("Geometry/A1CoverBasalt")
	var cover_bounds := AABB()
	for mesh: MeshInstance3D in block.find_children("*", "MeshInstance3D", true, false):
		var finish := mesh.material_override as ShaderMaterial
		_check(finish != null and finish.shader == SCREE_STONE
			and float(finish.get_shader_parameter("damp")) > 0.5, "aqueduct cover shades its stone faces with damp basalt")
		cover_bounds = mesh.get_aabb() if cover_bounds == AABB() else cover_bounds.merge(mesh.get_aabb())
	_check(cover_bounds.size.y > 2.05 and cover_bounds.size.x > 1.25, "the broken cover still reads at full cover height")
	_check_surface_material(dressed, "Aqueduct", CanalStone)
	_check_surface_material(dressed, "WheelLedge", CanalStone)
	_check_surface_material(dressed, "NorthWeir", SharedStone)
	_check_surface_material(dressed, "Court", SharedStone)
	_check_surface_material(foundry, "BannerCourt", SharedStone)
	_check_surface_material(foundry, "Foundry", SharedStone)
	_check_authored_scree(dressed, bare)
	_finish("VEYR_AQUEDUCT_ART")

func _check_bridge(dressed: Node3D, bare: Node3D, foundry: Node3D) -> void:
	const PATH := "Geometry/NorthWeirRepairs"
	var repairs := dressed.get_node_or_null(PATH) as Node3D
	_check(repairs != null and bare.get_node_or_null(PATH) == null and foundry.get_node_or_null(PATH) == null,
		"bridge repairs only belong to the dressed North Weir")
	if repairs == null:
		return
	_check(repairs.find_children("*", "CollisionObject3D", true, false).is_empty()
		and repairs.find_children("*", "Light3D", true, false).is_empty(), "bridge repairs only add scenery")
	var meshes: Array[Node] = repairs.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() <= 6, "bridge boards, masonry and iron hardware stay batched")
	var timber := AABB()
	var iron := AABB()
	var top := AABB()
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		var material := mesh.material_override as ShaderMaterial
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		var oxide: Variant = material.get_shader_parameter("oxide")
		if material.shader == BRIDGE_WOOD:
			timber = bounds if timber == AABB() else timber.merge(bounds)
			var vertices: PackedVector3Array = mesh.global_transform * \
				(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			for point: Vector3 in vertices:
				if point.y >= 7.98 and point.x >= 13.7 and point.x <= 18.3:
					top = AABB(point, Vector3.ZERO) if top == AABB() else top.expand(point)
		elif oxide is float and oxide > 0.4:
			iron = bounds if iron == AABB() else iron.merge(bounds)
	_check(top.size.x > 4.10 and top.position.z < -74.8 and top.end.z > -70.1,
		"planks cover the bridge and reach both stone approaches")
	_check(timber.position.y < 4.0 and timber.size.x > 5.5, "the timber truss drops below and braces both sides of the deck")
	_check(iron.end.x > 22.8 and iron.position.z < -76.7 and iron.position.y < 5.2,
		"iron fittings reach the truss and the off-lane geared drum")


func _check_crag(layout: Node3D, path: String, height: float) -> void:
	var mesh := layout.get_node_or_null("Geometry/" + path) as MeshInstance3D
	_check(mesh != null, "%s has layered basalt relief" % path)
	if mesh == null:
		return
	var material := mesh.material_override as ShaderMaterial
	_check(material != null and material.shader == BANK_STONE
		and material.get_shader_parameter("ground_sheet") == GroundSheet, "%s uses wet basalt material" % path)
	_check(mesh.get_aabb().size.y >= height, "%s has visible cliff relief" % path)


func _check_cascade(layout: Node3D, path: String, outlets: int) -> void:
	var base: String = "Geometry/" + path
	var pool := layout.get_node("Geometry/Water") as MeshInstance3D
	var waterline: float = (pool.transform * pool.get_aabb()).end.y
	var layers: Dictionary[String, Shader] = {"": FALL, "Impact": FOAM, "Spray": SPRAY}
	for suffix: String in layers:
		var node := layout.get_node_or_null(base + suffix) as MeshInstance3D
		_check(node != null, "%s cascade includes '%s' layer" % [path, suffix])
		if node == null:
			continue
		var material := node.material_override as ShaderMaterial
		var arrays: Array = node.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		_check(material != null and material.shader == layers[suffix] and node.mesh.get_surface_count() == 1
			and vertices.size() >= outlets * 6, "%s %s batches all outlets into one surface" % [path, suffix])
		_check(node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s %s casts no shadow" % [path, suffix])
		var bounds: AABB = node.get_aabb()
		if suffix == "Impact":
			_check(bounds.position.y >= waterline and bounds.end.y < waterline + 0.1, "%s foam stays at the waterline" % path)
		elif suffix == "Spray":
			_check(node.custom_aabb.encloses(bounds) and node.custom_aabb.size.y > bounds.size.y + 2.0,
				"%s spray visibility bounds include animated motion" % path)
		else:
			_check(is_equal_approx(bounds.position.y, waterline) and bounds.size.y > 1.0,
				"%s falls reach the pool from their outlets" % path)


func _check_surface_material(layout: Node3D, label: String, shader: Shader) -> void:
	var mesh := layout.get_node("Geometry/" + label).get_child(0) as MeshInstance3D
	var material := mesh.material_override as ShaderMaterial
	_check(material != null and material.shader == shader
		and material.get_shader_parameter("ground_sheet") == GroundSheet,
		"%s binds the ground sheet to its floor shader" % label)


func _check_authored_scree(dressed: Node3D, bare: Node3D) -> void:
	var expected: Array[Vector3] = [
		Vector3(12.7, -1.3, -19), Vector3(-15, -2.65, -26), Vector3(16, -1.6, -27),
		Vector3(23.5, 0.15, -58), Vector3(25, 0.25, -76), Vector3(24, 1.2, -92),
		Vector3(-22, 1.3, -106), Vector3(13.9, 1.5, -145),
	]
	var groups: Array[Node] = dressed.get_node("Geometry").find_children("BasaltOutcrops*", "Node3D", false, false)
	_check(groups.size() == 2 and bare.get_node("Geometry").find_children("BasaltOutcrops*", "Node3D", false, false).is_empty(),
		"both outcrop groups belong to the dressed causeway")
	# Staggered clumps share chunk meshes. Classify the actual rendered vertices
	# in separate site envelopes instead of counting instances or using chunk AABBs.
	var reach := Vector3(3.7, 2.2, 3.4)
	var bounds: Dictionary[Vector3, AABB] = {}
	var samples: Dictionary[Vector3, int] = {}
	var unassigned := 0
	var mesh_count := 0
	for group: Node in groups:
		var meshes: Array[Node] = group.find_children("*", "MeshInstance3D", true, false)
		mesh_count += meshes.size()
		_check(group.find_children("*", "CollisionObject3D", true, false).is_empty()
			and group.find_children("*", "Light3D", true, false).is_empty(), "outcrops add no collider or light")
		for node: Node in meshes:
			var mesh := node as MeshInstance3D
			var material := mesh.material_override as ShaderMaterial
			_check(mesh.is_visible_in_tree() and material != null and material.shader == SCREE_STONE,
				"%s draws the weathered rock material" % mesh.name)
			for surface: int in mesh.mesh.get_surface_count():
				var points: PackedVector3Array = mesh.global_transform * (mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				for point: Vector3 in points:
					var matched := false
					for anchor: Vector3 in expected:
						if AABB(anchor - reach, reach * 2.0).has_point(point):
							bounds[anchor] = bounds[anchor].expand(point) if bounds.has(anchor) else AABB(point, Vector3.ZERO)
							samples[anchor] = samples.get(anchor, 0) + 1
							matched = true
							break
					if not matched:
						unassigned += 1
	_check(mesh_count > 0 and mesh_count <= 6, "outcrops are batched across the causeway")
	_check(unassigned == 0, "all outcrop vertices lie within the eight site envelopes (%d outside)" % unassigned)
	for anchor: Vector3 in expected:
		var cluster: AABB = bounds.get(anchor, AABB())
		var spans_site: bool = cluster.has_point(anchor) and cluster.size.x >= 2.0 \
			and cluster.size.y >= 1.1 and cluster.size.z >= 2.0
		_check(spans_site and samples.get(anchor, 0) >= 300, "scree at %s covers its site with a substantial rock mesh (%s, %d vertices)"
			% [anchor, cluster.size, samples.get(anchor, 0)])
