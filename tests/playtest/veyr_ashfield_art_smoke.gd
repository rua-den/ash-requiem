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
	var bank_w := dressed.get_node("Geometry/AshFieldRuinBankWest") as MeshInstance3D
	var bank_e := dressed.get_node("Geometry/AshFieldRuinBankEast") as MeshInstance3D
	var ruins := dressed.get_node("Geometry/AshFieldRuins") as Node3D
	_check(deck.material_override is ShaderMaterial and (deck.material_override as ShaderMaterial).shader == Ground,
		"only the dressed Ash Field uses its local worn ash shader")
	var canal := dressed.get_node("Geometry/Aqueduct").get_child(0) as MeshInstance3D
	_check(canal.material_override is ShaderMaterial and (canal.material_override as ShaderMaterial).shader != Ground, "other route surfaces retain their stonework shader")
	_check(bank_w != null and bank_e != null and ruins != null and ruins.get_child_count() == 8,
		"two non-solid ruin banks and eight existing stone modules give the old approach a silhouette")
	for bank: MeshInstance3D in [bank_w,bank_e]:
		var bounds := bank.get_aabb()
		_check(bank.mesh is ArrayMesh and (bounds.end.x < -7.0 or bounds.position.x > 7.0)
			and absf(bounds.position.y+7.49)<0.02 and absf(bounds.end.y+1.4)<0.02,
			"irregular non-solid shoulder slope meets valley outside combat span")
	_check(ruins.find_children("*","CollisionObject3D",true,false).is_empty(), "local art has no collision objects")
	for n: Node in ruins.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		var bounds: AABB = mi.global_transform * mi.get_aabb()
		_check(bounds.end.x < -7.0 or bounds.position.x > 7.0, "decorative ruin stays outside 14 m combat span")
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
