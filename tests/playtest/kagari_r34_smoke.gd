extends "res://tests/playtest/gear_fit_smoke.gd"
## Exercise R34 through the real player and reuse the Warden's visual grip tolerances.

func _run() -> void:
	IsolatedUserConfig.begin("kagari_r34")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	_player = PLAYER.instantiate() as Node3D
	root.add_child(_player)
	input_target = _player
	var kagari := CharacterRegistry.get_def(&"kagari")
	SkinRegistry.all()
	_check(not ResourceLoader.has_cached("res://game/characters/models/kagari_r34/motion.gltf"), "roster defers R34 mesh load")
	_check(SkinRegistry.select(kagari, &"kagari_r34"), "select R34")
	CharacterRegistry.apply_to(_player, kagari.id)
	_model = _player.get_node_or_null("Motor/Body/CharModel") as SuperheroCharacterModel
	_check(_model != null and _model.skeleton != null and _model.animation_player != null and _model.animator != null, "bound R34 rig")
	if _failures.is_empty():
		_check_asset()
		if _failures.is_empty():
			await _check_motion_and_gear()
	_player.queue_free()
	floor_body.queue_free()
	await process_frame
	IsolatedUserConfig.end()
	_finish("KAGARI_R34_SMOKE")


func _check_asset() -> void:
	_check((_model as SuperheroCharacterModel).armor == null, "no second armor layer")
	_check(_model.skeleton.get_bone_count() == 65, "R34 skeleton")
	for bone: String in ["hand_r", "hand_l", "calf_r", "calf_l", "foot_r", "foot_l", "ball_r", "ball_l"]:
		_check(_model.skeleton.find_bone(bone) >= 0, "anchor " + bone)
		var probe := BoneAttachment3D.new()
		probe.bone_name = bone
		_model.skeleton.add_child(probe)
		_probes[bone] = probe
	var shapes := {"K_Cape": 10, "K_Mantle": 2, "K_Outfit": 2}
	for part: String in shapes:
		var mesh := _model.visual.find_child(part, true, false) as MeshInstance3D
		_check(mesh != null and mesh.get_blend_shape_count() == shapes[part], part + " morphs")
	var clips := _model.animation_player
	var target := clips.get_node(clips.root_node)
	_check(clips.get_animation_list().size() == 58, "55 authored clips plus three derived cuts")
	_check(clips.has_animation(KagariR34Animator.VESPER_DOWN_CLIP), "includes the Lab-sourced Vesper downstroke")
	for key in clips.get_animation_list():
		var motion := clips.get_animation(key)
		var missing := 0
		for index in motion.get_track_count():
			var path := motion.track_get_path(index)
			if not target.has_node(NodePath(path.get_concatenated_names())):
				missing += 1
		_check(missing == 0, "%s resolves its animation targets (%d missing)" % [key, missing])
	for clip: String in SuperheroAnimator.superhero_clips():
		_check(clips.has_animation(clip), "game clip " + clip)
	for clip: String in ["KGR_Kick_Rising_V1", "KGR_Slash_TwoHand_Chain_V1"]:
		_check(clips.has_animation(clip), "embedded clip " + clip)
		if not clips.has_animation(clip):
			continue
		var anim := clips.get_animation(clip)
		var cape_track := false
		for track in anim.get_track_count():
			if anim.track_get_type(track) == Animation.TYPE_BLEND_SHAPE and "K_Cape" in String(anim.track_get_path(track)):
				cape_track = true
				break
		_check(cape_track, clip + " retains cape animation")


func _check_motion_and_gear() -> void:
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana"])), "equip Katana")
	await _settle(15)
	_check_katana_grip("R34 idle")
	_key(KEY_D, true)
	await _settle(20)
	_check(_model.animator.current_clip in ["Walk", "Jog_Fwd"], "locomotion clip")
	_check_katana_grip("R34 moving")
	_key(KEY_D, false)
	await _settle(25)
	_key(KEY_SPACE, true)
	await _settle(6)
	_check(_model.animator.current_clip in ["Jump_Start", "Jump"], "air clip")
	_key(KEY_SPACE, false)
	await _settle(70)
	_tap(KEY_F)
	await _settle(5)
	_check(_model.animator.current_clip == "Roll", "dodge clip")
	await _settle(45)
	_tap(KEY_J)
	await _settle(13)
	_check_katana_grip("R34 attack")
	await _settle(40)
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"twin_blades", &"gauntlets"])), "equip paired weapons")
	await _settle(8)
	_check_blades("R34 twin blades")
	_tap(KEY_TAB)
	await _settle(8)
	_check_gloves("R34 swap")
	_tap(KEY_J)
	await _settle(12)
	_check_gloves("R34 punch")
	await _settle(40)
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"bow"])), "equip bow")
	await _settle(60)
	_key(KEY_K, true)
	await _settle(90)
	var rig := _active_rig(MAIN_MOUNT) as BowRig
	_check(rig != null and rig.bow != null, "active bow")
	if rig != null and rig.bow != null:
		var nock := rig.bow.root.global_transform * rig.bow.nock_position()
		_check(rig.bow.root.global_position.distance_to(_palm("l")) < FIT_TOLERANCE_M, "bow grip in left palm")
		_check(nock.distance_to(_bone_origin("hand_r")) <= 0.12, "draw hand on nock")
	_key(KEY_K, false)
	await _settle(40)


func _expected_boot_mount(side: String) -> Vector3:
	# R34 fits the MOON toe shell to the live ball joint with its measured
	# rest seat; check the visible shell, not the former ankle-only pivot.
	var skeleton := _model.skeleton
	var ankle := skeleton.get_bone_global_rest(skeleton.find_bone("foot_" + side))
	var ball := skeleton.get_bone_global_rest(skeleton.find_bone("ball_" + side))
	var probe := _probes["ball_" + side] as BoneAttachment3D
	var measured_seat := ankle.origin + Vector3(0.0, -0.012, 0.035)
	return probe.global_transform * (ball.affine_inverse() * measured_seat)
