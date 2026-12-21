extends SmokeBase
## Exercise the real equipment path with both production Lab skins. Measure the
## mesh, the hand and the labels independently; a floating upright marker alone
## would not pass the physical point, edge, pivot or swing regressions.

const PLAYER := preload("res://game/player/player_combat.tscn")
const SKINS := {&"ronin": &"kane_r4_graphite", &"kagari": &"kagari_r34"}

func _run() -> void:
	IsolatedUserConfig.begin("held_sword_ready")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	var collider := CollisionShape3D.new()
	collider.shape = box
	floor_body.position.y = -0.5
	floor_body.add_child(collider)
	root.add_child(floor_body)
	for fighter: StringName in SKINS:
		_check(SkinRegistry.select(CharacterRegistry.get_def(fighter), SKINS[fighter]), "%s requested skin" % fighter)
		var player := PLAYER.instantiate() as Node3D
		root.add_child(player)
		input_target = player
		CharacterRegistry.apply_to(player, fighter)
		var model := player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
		_check((model is KagariR34Model if fighter == &"kagari" else model is KaneR4GraphiteModel), "%s actual Lab armature" % fighter)
		for id: StringName in [&"katana", &"twin_blades"]:
			_check(player.set_loadout(WeaponRegistry.build_loadout([id])), "%s/%s equipped" % [fighter, id])
			player.reset_player()
			await _frames(25)
			await create_timer(0.0).timeout
			for left: bool in ([false, true] if id == &"twin_blades" else [false]):
				_check_mesh_fit(player, model, id, left)
			_tap(KEY_J)
			await _frames(10)
			_check(player.get_state_label() != "idle", "%s/%s authored attack still executes" % [fighter, id])
			await _frames(60)
		player.queue_free()
		await process_frame
	floor_body.queue_free()
	await process_frame
	IsolatedUserConfig.end()
	_finish("HELD_SWORD_READY_SMOKE")


func _check_mesh_fit(player: Node3D, model: SkeletalCharacterModel, id: StringName, left: bool) -> void:
	var tag := "%s/%s/%s" % [model.name, id, "left" if left else "right"]
	var mount := player.get_node("Motor/OffhandMount" if left else "Motor/ArmRig/Forearm/Sword")
	var rig: WeaponRig
	for child: Node in mount.get_children():
		if child is WeaponRig and child.is_visible_in_tree() and not child.is_queued_for_deletion():
			rig = child as WeaponRig
			break
	_check(rig != null and model != null, tag + " rig and skeleton")
	if rig == null or model == null:
		return
	var path := "Model/Mesh" if id == &"katana" else ("LArm/LFore/LHand/Blade/Model/Mesh" if left else "Blade/Model/Mesh")
	var mesh := rig.get_node(path) as MeshInstance3D
	var tip := rig.get_node(rig.trail_tip) as Node3D
	var handle := mesh.global_position
	var actual_axis := (tip.global_position - handle).normalized()
	_check(handle.distance_to(model.palm_position(left)) < 0.025, tag + " actual hilt centered in the palm")
	_check(actual_axis.y > 0.62, tag + " idle point up (%.3f)" % actual_axis.y)
	_check(actual_axis.dot(model.weapon_grip_basis(left).x) > 0.995, tag + " sword follows the hand, not a world-space fake")
	if id != &"twin_blades":
		return
	var side := (player.get_node("Motor") as Node3D).global_basis.x * (-1.0 if left else 1.0)
	_check(mesh.global_basis.x.normalized().dot(side.normalized()) > 0.6, tag + " authored cutting edge faces out")
	var exact_tip := false
	var triangle_count := 0
	var textured := false
	for s in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		triangle_count += int(indices.size() / 3.0)
		var mat := mesh.get_active_material(s) as BaseMaterial3D
		textured = textured or (mat != null and mat.albedo_texture != null)
		for point in vertices:
			if (mesh.global_transform * point).distance_to(tip.global_position) < 0.002:
				exact_tip = true
				break
	_check(exact_tip, tag + " trail ends on physical Lab blade vertex")
	_check(triangle_count == 33314 and textured, tag + " original V5 geometry + embedded PBR textures")
