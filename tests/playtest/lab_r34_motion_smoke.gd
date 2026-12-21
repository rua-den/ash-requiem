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
	_check(SkinRegistry.select(CharacterRegistry.get_def(&"kagari"), skin), "select %s" % skin)
	CharacterRegistry.apply_to(player, &"kagari")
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
		_check(high - base > min_lift and support_height < 0.18, "%s right foot lifted while left plants (%.2fm / %.2fm)" % [action, high, support_height])
