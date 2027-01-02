extends SceneTree
## Isolated camera contract fixture using the actual dressed A4 layout. Native
## title-to-A4 input evidence is separate: this test moves anchors deliberately.
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const ViewCover := preload("res://game/camera/view_cover.gd")
const RIG := preload("res://game/camera/combat_camera.tscn")
const HERO := Vector3(-18.9727, -1.099, -84.83064)
const DELTA := 1.0 / 60.0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1

func _run() -> void:
	IsolatedUserConfig.begin("veyr_camera_cover")
	var arena := Node3D.new()
	root.add_child(arena)
	var layout := Layout.new()
	arena.add_child(layout)
	layout.build(1)
	var cover := layout.get_node("Geometry/A4Cover") as StaticBody3D
	var art := cover.get_meta(ViewCover.ART) as Node3D
	var mesh := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var original := mesh.get_active_material(0) as StandardMaterial3D
	var prior_override := mesh.get_surface_override_material(0)
	var shape := cover.get_node("CollisionShape3D") as CollisionShape3D if cover.has_node("CollisionShape3D") else cover.get_child(1) as CollisionShape3D
	var prior_size := (shape.shape as BoxShape3D).size
	var hero := Node3D.new()
	arena.add_child(hero)
	hero.global_position = HERO
	var subject := Node3D.new()
	arena.add_child(subject)
	subject.global_position = HERO
	var rig := RIG.instantiate() as AshCombatCamera
	arena.add_child(rig)
	rig.set_physics_process(false)
	rig.follow_terrain = true
	rig.bind_anchors(hero, null, -2.0)
	await physics_frame
	await physics_frame
	var registered := get_nodes_in_group(ViewCover.GROUP)
	_check(registered.size() == 2 and registered.has(cover) and registered.has(layout.get_node("Geometry/A1Cover")), "only measured A1 and A4 covers are opted in on map one")
	for zoom: float in [AshCombatCamera.ZOOM_MIN, AshCombatCamera.ZOOM_DEFAULT, AshCombatCamera.ZOOM_MAX]:
		rig.camera.size = zoom
		var pose := rig.step_camera(DELTA)
		var ghost := mesh.get_active_material(0) as StandardMaterial3D
		_check(pose.pose_valid and is_equal_approx(pose.actual_boom, AshCombatCamera.NOMINAL_BOOM), "A4 does not pull the orthographic lens into terrain at zoom %s" % zoom)
		_check(ghost != original and is_equal_approx(ghost.albedo_color.a, ViewCover.GHOST_ALPHA) and is_equal_approx(original.albedo_color.a, 1.0), "only the local imported visual is translucent; shared material unchanged")
		var ray := PhysicsRayQueryParameters3D.create(pose.focus, pose.position, AshCombatCamera.WORLD_MASK)
		var hit := rig.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and hit.collider == cover and cover.collision_layer == 1 and not shape.disabled and (shape.shape as BoxShape3D).size == prior_size,
			"unmodified gameplay physics still hits A4")
	# Check a real second world blocker behind the opted-in cover: it must
	# remain authoritative even when a ghost is the nearest center hit.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var block := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	block.shape = box
	wall.add_child(block)
	arena.add_child(wall)
	var snap := rig.get_camera_snapshot()
	var direction: Vector3 = (snap.position - snap.focus).normalized()
	wall.global_position = snap.focus + direction * 9.0
	await physics_frame
	await physics_frame
	var blocked := rig.step_camera(DELTA)
	_check(blocked.pose_valid and blocked.occlusion_hit and blocked.actual_boom > 6.0 and blocked.actual_boom < 10.0,
		"untagged solid behind A4 still retracts the camera")
	wall.queue_free()
	await physics_frame
	await physics_frame
	# Locked subject obstructed even if blended focus is not directly behind A4.
	hero.global_position = Vector3(-15.0, -1.099, -88.0)
	rig.teleport_to_floor(-2.0)
	rig.set_subject(subject)
	for i in 120: rig.step_camera(DELTA)
	_check(mesh.get_active_material(0) != original, "subject silhouette receives the same local optical protection")
	rig.clear_subject()
	hero.global_position = Vector3(-16.0, -1.099, -77.0)
	for i in 120: rig.step_camera(DELTA)
	_check(mesh.get_active_material(0) == original and mesh.get_surface_override_material(0) == prior_override and art.visible,
		"clear sight restores exact original material and visible cover")
	# The same tag in non-campaign mode cannot change the strict Lab ray contract.
	hero.global_position = HERO
	rig.follow_terrain = false
	rig.bind_anchors(hero, null, -2.0)
	rig.teleport_to_floor(-2.0)
	var strict := rig.step_camera(DELTA)
	_check(not strict.pose_valid and strict.unsupported_reason == "world_hit_inside_supported_envelope" and mesh.get_active_material(0) == original,
		"non-campaign keeps strict legacy center-ray behavior; no ghost")
	print("VEYR CAMERA COVER ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
