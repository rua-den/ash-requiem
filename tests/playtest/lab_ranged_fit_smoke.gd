extends SmokeBase
## Real player, actual optional owner skins. Inspect mesh contact and live links after equip, swap, and input.
const SKINS := {&"ronin": &"kane_r4_graphite", &"kagari": &"kagari_r34"}

func _run() -> void:
	IsolatedUserConfig.begin("lab_ranged_fit")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var arena := (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	arena.ready_ok = false
	var player: Node = arena.player
	input_target = player
	for fighter: StringName in SKINS:
		var def := CharacterRegistry.get_def(fighter)
		_check(SkinRegistry.select(def, SKINS[fighter]), "%s skin selected" % fighter)
		CharacterRegistry.apply_to(player, fighter)
		player.set_loadout(WeaponRegistry.build_loadout([&"bow", &"chain_whip"]))
		player.reset_player()
		await _frames(25)
		var model := player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
		var mount := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
		var bow := mount.get_node("BowRig") as BowRig
		_check(bow.is_visible_in_tree() and bow.bow.root.global_position.distance_to(model.palm_position(true)) < 0.015, "%s Jupiter grip touches left palm" % fighter)
		var stationary := bow.bow.root.find_child("Stationary graphic string", true, false) as MeshInstance3D
		_check(is_instance_valid(stationary) and not stationary.visible and bow.bow.root.get_node("String").visible, "static line replaced by just one dynamic line")
		var index_mark := BoneAttachment3D.new()
		var pinky_mark := BoneAttachment3D.new()
		index_mark.bone_name = "index_01_l"
		pinky_mark.bone_name = "pinky_01_l"
		model.skeleton.add_child(index_mark)
		model.skeleton.add_child(pinky_mark)
		_key(KEY_K, true)
		await _frames(80)
		_check(bow.bow.arrow.visible and bow.bow.nock_position().x < -AshBowMesh.BELLY - 0.15, "Jupiter draws under real input")
		var row := (index_mark.global_position - pinky_mark.global_position).normalized()
		var along_grip := row.dot(bow.bow.root.global_basis.y.normalized())
		print("JUPITER_FIT ", fighter, " finger-row dot grip-up=", snappedf(along_grip, 0.001))
		_check(along_grip > 0.72, "%s bow fingers wrap in a stack along the grip, not sideways (%.2f)" % [fighter, along_grip])
		_key(KEY_K, false)
		await _frames(70)
		_tap(KEY_TAB)
		await _frames(25)
		var mars := mount.get_node("WhipRig") as WhipRig
		var handle := mars.get_node("Handle") as MeshInstance3D
		_check(mars.is_visible_in_tree() and handle.global_position.distance_to(model.palm_position(false)) < 0.016, "%s Mars grip touches right palm" % fighter)
		var links: Array[Node3D] = mars._links
		_check(links.size() == WhipRig.LINKS, "all 18 live chain joints present")
		var first := links.front() as Node3D
		var last := links.back() as Node3D
		var mesh := first.get_node("Mesh") as MeshInstance3D
		_check(mesh.mesh != null and mesh.mesh == (last.get_node("Mesh") as MeshInstance3D).mesh, "links reuse the Lab mesh")
		_check(mesh.mesh != handle.mesh and mesh.mesh.get_surface_count() > 1, "authored Mars link materials retained")
		var head := last.get_node("BoneTip/AmberHead") as MeshInstance3D
		_check(head.is_visible_in_tree() and head.mesh.get_surface_count() > 1, "authored Mars finial on final live joint")
		var was := first.global_position.distance_to(last.global_position)
		_tap(KEY_J)
		var max_delta := 0.0
		for i in 75:
			await physics_frame
			max_delta = maxf(max_delta, absf(first.global_position.distance_to(last.global_position) - was))
		_check(max_delta > 0.40, "%s Mars links animate instead of a fixed display prop (%.2fm)" % [fighter, max_delta])
	arena.queue_free()
	await _frames(4)
	IsolatedUserConfig.end()
	_finish("LAB_RANGED_FIT")
