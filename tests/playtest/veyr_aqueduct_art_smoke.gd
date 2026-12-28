extends "res://tests/playtest/veyr_ashfield_art_smoke.gd"
const CanalStone := preload("res://game/campaign/veyr/terrain/aqueduct_stone.gdshader")
const SharedStone := preload("res://game/campaign/veyr/terrain/stonework.gdshader")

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
	_check(_colliders(dressed) == _colliders(bare), "all collider shapes, transforms and layers are identical")
	_check(dressed.points == bare.points and dressed.path("A") == bare.path("A"), "route markers and walk path are identical")
	_check(dressed.get_node("Geometry/A4Cover").is_in_group(ViewCover.GROUP), "A4 optical cover pair is intact")
	_check(_shader(dressed, "Aqueduct") == CanalStone and _shader(dressed, "WheelLedge") == CanalStone,
		"only Aqueduct stone uses Aqueduct material routing")
	_check(_shader(dressed, "NorthWeir") == SharedStone and _shader(foundry, "Foundry") == SharedStone,
		"Weir and Foundry still use common stonework")
	_check(_authored_scree(dressed), "all eight neighboring scree pieces keep their original scale and spin")
	_finish("VEYR_AQUEDUCT_ART")

func _shader(layout: Node3D, label: String) -> Shader:
	var mesh := layout.get_node("Geometry/" + label).get_child(0) as MeshInstance3D
	return (mesh.material_override as ShaderMaterial).shader

func _authored_scree(layout: Node3D) -> bool:
	var expected: Dictionary[Vector3, int] = {
		Vector3(12.7, -1.3, -19): 3, Vector3(-15, -2.65, -26): 4, Vector3(16, -1.6, -27): 5,
		Vector3(23.5, 0.15, -58): 9, Vector3(25, 0.25, -76): 10, Vector3(24, 1.2, -92): 11,
		Vector3(-22, 1.3, -106): 12, Vector3(13.9, 1.5, -145): 13,
	}
	for node: Node in layout.get_node("Geometry").get_children():
		if not node.scene_file_path.ends_with("/ash_outcrop.glb"):
			continue
		var rock := node as Node3D
		if not expected.has(rock.position):
			return false
		var index: int = expected[rock.position]
		if not rock.scale.is_equal_approx(Vector3.ONE * (1.5 + (index % 4) * 0.18)):
			return false
		if absf(angle_difference(rock.rotation.y, deg_to_rad(index * 47.0))) > 0.0001:
			return false
		expected.erase(rock.position)
	return expected.is_empty()
