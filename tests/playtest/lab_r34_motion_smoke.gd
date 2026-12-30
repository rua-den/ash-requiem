extends SmokeBase
## Exercise the real MOON light chain and launcher. No direct action starts or pose overrides.
const PLAYER := preload("res://game/player/player_combat.tscn")
var player: Node3D
var model: SkeletalCharacterModel

func _run() -> void:
	IsolatedUserConfig.begin("r34_motion")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 1, 50)
	collision.shape = box
	ground.position.y = -0.5
	ground.add_child(collision)
	root.add_child(ground)
	player = PLAYER.instantiate()
	root.add_child(player)
	input_target = player
	await _select(&"kagari_r34")
	_check(model is KagariR34Model and model.animator is KagariR34Animator, "R34 uses the Lab skin-specific presenter")
	_check_moon_toes("ready")
	_tap(KEY_J)
	await _visit(&"gauntlets_light_1", "KGR_Punch_Lead_V1", 8.0 / 30.0, &"hand_l", true)
	_tap(KEY_J)
	await _visit(&"gauntlets_light_2", "KGR_Punch_Rear_V1", 11.0 / 30.0, &"hand_r", true)
	_tap(KEY_J)
	await _visit(&"gauntlets_light_3", "KGR_Kick_Front_V1", 16.0 / 30.0, &"foot_r", false, 0.25)
	await _frames(50)
	_tap(KEY_O)
	await _visit(&"launcher", "KGR_Kick_Rising_V1", 15.0 / 30.0, &"foot_r", false, 0.4)
	await _frames(50)
	await _select(&"kagari_hood")
	_check(not model.animator is KagariR34Animator, "non-R34 remains on the stock presentation")
	_tap(KEY_J)
	await _visit(&"gauntlets_light_1", "Punch_Jab", 0.0, &"hand_l", false)
	player.queue_free()
	await _frames(3)
	IsolatedUserConfig.end()
	_finish("LAB_R34_MOTION")

func _select(skin: StringName) -> void:
	var skin_def := SkinRegistry.get_skin(skin)
	_check(skin_def != null, "load %s" % skin)
	CharacterRegistry.apply_to(player, &"kagari", skin_def)
	player.set_loadout(WeaponRegistry.build_loadout([&"gauntlets"]))
	player.reset_player()
	player.motor.global_position = Vector3(0, 0.90, 0)
	await _frames(18)
	model = player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel

func _visit(action: StringName, clip: String, contact_s: float, limb: StringName, exit_on_active: bool, min_lift := 0.0) -> void:
	var runner: ActionRunner = player.action_runner
	var bone := model.skeleton.find_bone(limb)
	var base := model.skeleton.get_bone_global_pose(bone).origin.y
	var high := base
	var seen := false
	var active := false
	var current := ""
	var err := 0.0
	var forward_lead := -1.0
	var support_height := -1.0
	var grip_errors: Array[float] = []
	for _i in 90:
		await physics_frame
		if runner.current_action_id != action:
			if seen:
				break
			continue
		seen = true
		var phase: String = runner.snapshot().get("phase", "")
		var pose: float = model.animation_player.current_animation_position
		if phase == "active":
			if limb in [&"hand_l", &"hand_r"]:
				var other := model.skeleton.find_bone("hand_r" if limb == &"hand_l" else "hand_l")
				var ahead := model.skeleton.get_bone_global_pose(bone).origin.z - model.skeleton.get_bone_global_pose(other).origin.z
				forward_lead = maxf(forward_lead, ahead)
			else:
				var support := model.skeleton.find_bone(&"foot_l")
				support_height = maxf(support_height, model.skeleton.get_bone_global_pose(support).origin.y)
			for side: String in ["L", "R"]:
				for part: Node in player.find_children("Fist" + side, "MeshInstance3D", true, false):
					var gauntlet := part as MeshInstance3D
					if gauntlet.is_visible_in_tree():
						grip_errors.append(gauntlet.global_position.distance_to(model.palm_position(side == "L")))
			if not active:
				current = model.animator.current_clip
				err = absf(pose - contact_s)
			active = true
			high = maxf(high, model.skeleton.get_bone_global_pose(bone).origin.y)
			if exit_on_active:
				break
	_check(active and current == clip, "%s active uses %s (saw %s)" % [action, clip, current])
	if contact_s > 0.0:
		_check(err < 0.125, "%s Lab frame at the live active window (%.3fs off)" % [action, err])
		_check(not grip_errors.is_empty() and grip_errors.max() < 0.02, "%s both MOON fists stay anchored throughout sampled active frames" % action)
		if limb in [&"hand_l", &"hand_r"]:
			_check(forward_lead > 0.16, "%s %s leads during active window (%.2fm)" % [action, limb, forward_lead])
	if min_lift > 0.0:
		_check_moon_toes(String(action))
		_check(high - base > min_lift and support_height < 0.18, "%s right foot lifted while left plants (%.2fm / %.2fm)" % [action, high, support_height])

## Bring the live rigid toe plate back to the skeleton's rest frame. The leather
## cap on this R34 source reaches 0.201 m forward from either ankle. Allow 8 mm
## for the added metal thickness rather than letting an unseated ornament hover.
func _check_moon_toes(label: String) -> void:
	for side: String in ["l", "r"]:
		var toe: MeshInstance3D
		for candidate: Node in player.find_children("Foot" + side.to_upper(), "MeshInstance3D", true, false):
			if (candidate as MeshInstance3D).is_visible_in_tree():
				toe = candidate as MeshInstance3D
				break
		var bone := model.skeleton.get_node_or_null("Wearable_ball_" + side) as BoneAttachment3D
		_check(toe != null and bone != null and toe.is_visible_in_tree(), "%s %s visible MOON toe plate" % [label, side])
		if toe == null or bone == null:
			continue
		var rest := model.skeleton.get_bone_global_rest(bone.bone_idx)
		var to_rest := rest * bone.global_transform.affine_inverse() * toe.global_transform
		var bounds := to_rest * toe.get_aabb()
		var ankle := model.skeleton.get_bone_global_rest(model.skeleton.find_bone("foot_" + side))
		var toe_end := bounds.end.z - ankle.origin.z
		_check(toe_end >= 0.186 and toe_end <= 0.209, "%s %s toe plate tracks leather cap (%.3f m)" % [label, side, toe_end])
