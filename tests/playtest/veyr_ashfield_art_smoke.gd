extends SmokeBase
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const Ground := preload("res://game/campaign/veyr/terrain/ashfield_ground.gdshader")
const ViewCover := preload("res://game/camera/view_cover.gd")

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
		_check(surface.material_override is ShaderMaterial and (surface.material_override as ShaderMaterial).shader == Ground,
			"dressed Ash Field and Gate Approach share the local worn ash material")
	var canal := dressed.get_node("Geometry/Aqueduct").get_child(0) as MeshInstance3D
	_check(canal.material_override is ShaderMaterial and (canal.material_override as ShaderMaterial).shader != Ground,
		"other route surfaces retain their stonework shader")
	_check(ruins.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"burned district and equipment have no collision objects")
	_check(not bare.has_node("Geometry/AshFieldRuins"), "bare geometry skips visual dressing")
	var masonry := ruins.get_node("BurnedQuarters/StreetMasonry") as MeshInstance3D
	var surface: Array = masonry.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var outside_lane: bool = true
	for vertex: Vector3 in vertices:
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
	_finish("VEYR_ASHFIELD_ART")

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
