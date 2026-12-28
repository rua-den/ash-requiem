extends SmokeBase
## Verify the presentation states against the real floor, gate and world collision.
const Floor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const Bearers := preload("res://game/campaign/gharoth/art/road_bearers.gd")

func _run() -> void:
	var layout := Floor.new()
	root.add_child(layout)
	layout.build()
	var art := layout.get_node("WestShoulderRoad") as Node3D
	var broken := art.get_node("BrokenTimbers") as Node3D
	var planks := art.get_node("LaidPlanks") as Node3D
	var ruts := art.get_node("RescueWheelRuts") as Node3D
	var bearers: Bearers = art.get_node("RoadBearers") as Bearers
	var gate: StaticBody3D = layout.repair_gate
	var collider := gate.get_child(0) as CollisionShape3D
	_check(art.position == gate.position and art.get_child_count() == 4,
		"one shoulder composition centered on the existing BrokenBridge")
	_check(art.find_children("*", "CollisionObject3D", true, false).is_empty()
		and art.find_children("*", "Light3D", true, false).is_empty(),
		"road decoration adds no collision, interaction area or light")
	_check((collider.shape as BoxShape3D).size.is_equal_approx(Vector3(3.3, 9.0, 0.24)),
		"existing closure retains its dimensions")
	for child: Node in gate.get_children():
		if child is MeshInstance3D:
			_check(not (child as MeshInstance3D).visible, "closed timbers replace the drawn iron bars")
	for scene: Node3D in [broken, planks, ruts]:
		var meshes := scene.find_children("*", "MeshInstance3D", true, false)
		_check(not meshes.is_empty(), str(scene.name) + " has authored surfaces")
		for node: Node in meshes:
			var mesh := node as MeshInstance3D
			var region: AABB = mesh.global_transform * mesh.get_aabb()
			_check(region.position.x >= -7.97 and region.end.x <= -4.40
				and region.position.z >= -32.45 and region.end.z <= -28.12,
				"world bounds stay in the west shoulder, outside the east passage")
			if scene != broken:
				_check(region.end.y < 0.10, "open-state boards, pins and tracks are flush with walkable loam")
	_check(_visibility(broken, planks, ruts) == Vector3i(1, 0, 0), "build defaults to the closed road")
	_check(not bearers.visible and not bearers.is_processing(), "the unbuilt road has no phantom travellers")
	await physics_frame
	await physics_frame
	_check(_sees_wall(layout, -6.15) == gate and _sees_wall(layout, 2.25) == null,
		"closed west span blocks and east passage stays open")
	layout.sync_road(false, true)
	_check(_visibility(broken, planks, ruts) == Vector3i(1, 0, 0) and not bearers.visible, "east-route rescue leaves the west road closed and empty")
	layout.sync_road(true, false)
	_check(_visibility(broken, planks, ruts) == Vector3i(0, 1, 0) and gate.collision_layer == 1,
		"presentation shows new planks without changing an authored gate decision")
	_check(bearers.is_visible_in_tree() and bearers.is_processing() and bearers.has_node("OccupiedStretcher"),
		"live repair immediately reveals the occupied stretcher before the separate cart rescue")
	var first_z: float = bearers.position.z
	await _frames(40)
	var in_motion: Vector3 = bearers.position
	_check(in_motion.z < first_z, "bearers move down the existing west lane")
	gate.call("set_closed", false)
	layout.sync_road(true, true)
	layout.sync_road(true, true)
	_check(_visibility(broken, planks, ruts) == Vector3i(0, 1, 1) and art.get_child_count() == 4 and bearers.position == in_motion,
		"real repair and rescue extend the existing wheel path without duplicating scenery")
	await physics_frame
	await physics_frame
	_check(_sees_wall(layout, -6.15) == null and _sees_wall(layout, 2.25) == null,
		"when real gate opens, both existing passages are physically available")
	await _frames(150)
	var end: Vector3 = bearers.position
	_check(not bearers.is_processing() and end.z < -2.0, "bearers finish on the far side and stop ticking")
	var reloaded: Node3D = Floor.new()
	root.add_child(reloaded)
	reloaded.build()
	reloaded.sync_road(true, false)
	var restored: Bearers = reloaded.get_node("WestShoulderRoad/RoadBearers") as Bearers
	_check(restored.visible and not restored.is_processing() and restored.position == end,
		"first sync from a saved repair restores the far-side group without playing the crossing again")
	layout.sync_road(false, false)
	_check(_visibility(broken, planks, ruts) == Vector3i(1, 0, 0) and gate.collision_layer == 0 and not bearers.visible,
		"closed appearance restores on resync without writing gate state")
	_finish("GHAROTH_ROAD_ART")

func _visibility(broken: Node3D, planks: Node3D, ruts: Node3D) -> Vector3i:
	return Vector3i(int(broken.visible), int(planks.visible), int(ruts.visible))

func _sees_wall(layout: Node3D, x: float) -> Object:
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, 0.55, -29.50), Vector3(x, 0.55, -31.11), 1)
	return layout.get_world_3d().direct_space_state.intersect_ray(query).get("collider")
