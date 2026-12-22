extends SmokeBase
## Enter through the real Player and five keyboard inputs. The test pins
## the Lab marks separately from the presenter's slice table.
const PLAYER := preload("res://game/player/player_combat.tscn")
const LAB_MARKS := [17, 33, 50, 66, 86]
const LAB_NAME := "Kane_Ember_Rime_Blade_Native"

func _run() -> void:
	IsolatedUserConfig.begin("kane_blade_native")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(100, 1, 100)
	collider.shape = shape
	floor_body.position.y = -0.5
	floor_body.add_child(collider)
	root.add_child(floor_body)
	var fighter := CharacterRegistry.get_def(&"ronin")
	_check(SkinRegistry.select(fighter, &"kane_r4_graphite"), "select exact Kane JawPinned skin")
	var player := PLAYER.instantiate()
	root.add_child(player)
	input_target = player
	CharacterRegistry.apply_to(player, fighter.id)
	var model := player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	_check(model is KaneR4GraphiteModel and model.skeleton.get_bone_count() == 65, "exact 65-bone player model")
	_check(player.set_loadout(WeaponRegistry.build_loadout([&"twin_blades"])), "equip real Ember and Rime")
	player.reset_player()
	await _frames(24)
	await create_timer(0.0).timeout
	var runner: ActionRunner = player.action_runner
	var def: WeaponDef = player.active_weapon()
	var clip := model.animation_player.get_animation(LAB_NAME) if model.animation_player.has_animation(LAB_NAME) else null
	_check(clip != null and clip.get_track_count() == 195 and is_equal_approx(clip.length, 3.7), "exact baked Lab clip is installed")
	if clip != null:
		var source_root := model.animation_player.get_node(model.animation_player.root_node)
		var valid := true
		for i in clip.get_track_count():
			var track := clip.track_get_path(i)
			valid = valid and source_root.get_node_or_null(NodePath(track.get_concatenated_names())) == model.skeleton
			valid = valid and model.skeleton.find_bone(track.get_subname(0)) >= 0
		_check(valid, "every bone track resolves to the live Kane armature")
	var starts := 0
	var queued := -1
	var contacts: Array[StringName] = []
	var sim := PackedStringArray()
	var motor: Node3D = player.get_node("Motor")
	for i in 210:
		var action := runner.current_action
		if i == 10:
			_tap(KEY_J)
			starts += 1
		elif starts < LAB_MARKS.size() and action != null and queued != runner.instance_id 			and runner.elapsed_ticks / 60.0 >= action.startup_seconds + 0.85 * action.active_seconds:
			queued = runner.instance_id
			_tap(KEY_J)
			starts += 1
		await physics_frame
		await create_timer(0.0).timeout
		var phase := String(runner.snapshot()["phase"])
		var id := runner.current_action_id
		sim.append("%s:%s:%d:%s" % [id, phase, runner.elapsed_ticks, Vector3i((motor.global_position * 1000.0).round())])
		var beat := def.light_chain.find(id)
		if beat < 0 or phase != "active" or contacts.has(id):
			continue
		contacts.append(id)
		var expected := float(LAB_MARKS[beat]) / 30.0
		var actual := model.animation_player.current_animation_position
		_check(model.animator.current_clip == LAB_NAME and absf(actual - expected) < 0.0003,
			"J%d first active matches Lab frame %d (%.5f vs %.5f seconds)" % [beat + 1, LAB_MARKS[beat], actual, expected])
		if beat in [2, 3]:
			var left := beat == 3
			var mount := player.get_node("Motor/OffhandMount" if left else "Motor/ArmRig/Forearm/Sword")
			var rig: WeaponRig
			for child: Node in mount.get_children():
				if child is WeaponRig and child.is_visible_in_tree():
					rig = child as WeaponRig
					break
			var tip := rig.get_node(rig.trail_tip) as Node3D if rig != null else null
			var skel := model.skeleton
			var side := "l" if left else "r"
			var fore := skel.get_bone_global_pose(skel.find_bone("lowerarm_" + side)).origin
			var wrist := skel.get_bone_global_pose(skel.find_bone("hand_" + side)).origin
			var palm := skel.to_local(model.palm_position(left))
			var blade := skel.to_local(tip.global_position) - palm if tip != null else Vector3.ZERO
			var arm_front := Vector2(wrist.x - fore.x, wrist.y - fore.y)
			var blade_front := Vector2(blade.x, blade.y)
			var front_angle := rad_to_deg(absf(arm_front.angle_to(blade_front)))
			_check(arm_front.length() > 0.09 and blade_front.length() > 0.20 and front_angle < 10.0,
				"J%d physical blade follows projected forearm line (%.2f deg)" % [beat + 1, front_angle])
			print("NATIVE_CONTACT J%d t=%.5f front_angle=%.2f" % [beat + 1, actual, front_angle])
	_check(contacts == def.light_chain and player.get_state_label() == "idle", "five ordered real strikes return to idle")
	print("NATIVE_SIM samples=", sim.size(), " sha256=", "\n".join(sim).sha256_text())
	player.queue_free()
	floor_body.queue_free()
	await process_frame
	IsolatedUserConfig.end()
	_finish("KANE_BLADE_NATIVE")
