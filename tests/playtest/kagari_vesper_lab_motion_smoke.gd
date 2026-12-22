extends SmokeBase
## Preserve the imported Lab take (including cape/shoulder expression), and
## verify that live inputs reach the trimmed descending beat, not a stock arc.
const PLAYER := preload("res://game/player/player_combat.tscn")
const AUTHORED := &"KGR_Slash_TwoHand_Chain_V1"
const TRIMMED := &"KGR_Vesper_Downward_Finish_Lab"
const SOURCE_START := 19.0 / 30.0
const SOURCE_CONTACT := 27.0 / 30.0
const SOURCE_END := 36.0 / 30.0

func _run() -> void:
	IsolatedUserConfig.begin("kagari_vesper_lab_motion")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	collider.shape = shape
	floor_body.position.y = -0.5
	floor_body.add_child(collider)
	root.add_child(floor_body)
	await _exercise(&"kagari", &"kagari_r34", &"katana", true)
	await _exercise(&"kagari", &"kagari_r34", &"twin_blades", false)
	await _exercise(&"ronin", &"kane_r4_graphite", &"katana", false)
	floor_body.queue_free()
	IsolatedUserConfig.end()
	_finish("KAGARI_VESPER_LAB_MOTION")

func _exercise(who: StringName, skin: StringName, weapon: StringName, lab: bool) -> void:
	var tag := "%s/%s" % [who, weapon]
	_check(SkinRegistry.select(CharacterRegistry.get_def(who), skin), tag + " actual skin")
	var player := PLAYER.instantiate() as Node3D
	root.add_child(player)
	input_target = player
	CharacterRegistry.apply_to(player, who)
	var body := player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	_check(player.set_loadout(WeaponRegistry.build_loadout([weapon])), tag + " equipped")
	player.reset_player()
	await _frames(24)
	await create_timer(0.0).timeout
	var ap := body.animation_player
	if lab:
		_compare_trim(ap)
	var chain := (WeaponRegistry.get_def(weapon) as WeaponDef).light_chain
	var runner: ActionRunner = player.action_runner
	var sent := 0
	var previous_instance := -1
	var active_steps: Array[StringName] = []
	var third_tick := -1
	var third_time := -1.0
	var third_clip := &""
	for sample in 95:
		var action := runner.current_action
		if sample == 8:
			_tap(KEY_J)
			sent += 1
		elif sent < 3 and action != null and previous_instance != runner.instance_id \
				and runner.elapsed_ticks / 60.0 >= action.startup_seconds + 0.85 * action.active_seconds:
			previous_instance = runner.instance_id
			_tap(KEY_J)
			sent += 1
		await physics_frame
		await create_timer(0.0).timeout
		var id := runner.current_action_id
		if runner.snapshot()["phase"] != "active" or active_steps.has(id):
			continue
		active_steps.append(id)
		if id == chain[2]:
			third_tick = runner.elapsed_ticks
			third_time = ap.current_animation_position
			third_clip = ap.current_animation
	var expected_clip := TRIMMED if lab else &"Sword_Finishing_Cut"
	var expected_tick := 14 if weapon == &"katana" else 8
	_check(active_steps == chain.slice(0, 3), tag + " three real J inputs in order")
	print("LAB_ROUTE %s tick=%d clip=%s clip_seconds=%.9f" % [tag, third_tick, third_clip, third_time])
	_check(third_tick == expected_tick and third_clip == expected_clip, tag + " live active tick and clip")
	if lab:
		_check(absf(third_time - (SOURCE_CONTACT - SOURCE_START)) < 0.00001, tag + " live pose is source frame 27")
	_check(player.get_state_label() == "idle", tag + " returns to neutral")
	player.queue_free()
	await process_frame

func _compare_trim(ap: AnimationPlayer) -> void:
	_check(ap.has_animation(AUTHORED) and ap.has_animation(TRIMMED), "Lab source plus imported interval")
	if not ap.has_animation(AUTHORED) or not ap.has_animation(TRIMMED):
		return
	var source := ap.get_animation(AUTHORED)
	var target := ap.get_animation(TRIMMED)
	_check(absf(target.length - (SOURCE_END - SOURCE_START)) < 0.00001, "Lab frames 19..36 at 30 FPS")
	var total := 0
	var cloth_tracks := 0
	var absent := 0
	var maximum := 0.0
	for a in source.get_track_count():
		var kind := source.track_get_type(a)
		if kind not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D, Animation.TYPE_BLEND_SHAPE]:
			continue
		var b := target.find_track(source.track_get_path(a), kind)
		if b < 0:
			absent += 1
			continue
		if kind == Animation.TYPE_BLEND_SHAPE:
			cloth_tracks += 1
		for i in 69: # 120 Hz, including fractional original frames and both boundaries
			var t := i / 120.0
			var u := SOURCE_START + t
			var err := 0.0
			match kind:
				Animation.TYPE_POSITION_3D:
					err = source.position_track_interpolate(a, u).distance_to(target.position_track_interpolate(b, t))
				Animation.TYPE_SCALE_3D:
					err = source.scale_track_interpolate(a, u).distance_to(target.scale_track_interpolate(b, t))
				Animation.TYPE_ROTATION_3D:
					var q1 := source.rotation_track_interpolate(a, u)
					var q2 := target.rotation_track_interpolate(b, t)
					var v1 := Vector4(q1.x, q1.y, q1.z, q1.w)
					var v2 := Vector4(q2.x, q2.y, q2.z, q2.w)
					err = minf((v1 - v2).length(), (v1 + v2).length())
				Animation.TYPE_BLEND_SHAPE:
					err = absf(source.blend_shape_track_interpolate(a, u) - target.blend_shape_track_interpolate(b, t))
			maximum = maxf(maximum, err)
			total += 1
	_check(absent == 0 and total >= 10000 and cloth_tracks > 0, "bone and cloth paths match source")
	_check(maximum < 0.00001, "no pose/key differences across the trimmed source")
	print("LAB_TRIM tracks=%d/%d cloth=%d samples=%d max_error=%.9f" % [target.get_track_count(), source.get_track_count(), cloth_tracks, total, maximum])
