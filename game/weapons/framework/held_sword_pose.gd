class_name HeldSwordPose
extends SkeletonModifier3D
## Presentation only. Raise the forearm in ready carry, not the prop inside the
## fist. Outside carry the authored combo/guard/launcher still owns the arm.
## Keep held fingers closed using the *character's* finger pose, not new bones.

var _rig: WeaponRig
var _model: SkeletalCharacterModel
var _left: bool
var _fore: int
var _hand: int
var _wrist_axis: Vector3
var _fingers: Dictionary = {}

static func bind(model: SkeletalCharacterModel, rig: WeaponRig, left: bool) -> HeldSwordPose:
	if not is_instance_valid(model) or model.skeleton == null:
		return null
	var pose := HeldSwordPose.new()
	pose._rig = rig
	pose._model = model
	pose._left = left
	var side := "l" if left else "r"
	pose._fore = model.skeleton.find_bone("lowerarm_" + side)
	pose._hand = model.skeleton.find_bone("hand_" + side)
	pose._wrist_axis = Basis.from_euler(model.grip_rotation_degrees * PI / 180.0).x
	if pose._fore < 0 or pose._hand < 0:
		pose.free()
		return null # A stock slot-only skeleton keeps its calibrated rest/animation.
	if model.animation_player != null and model.animation_player.has_animation(&"Idle"):
		var idle := model.animation_player.get_animation(&"Idle")
		for i in idle.get_track_count():
			if idle.track_get_type(i) != Animation.TYPE_ROTATION_3D:
				continue
			var path := idle.track_get_path(i)
			if path.get_subname_count() != 1:
				continue
			var bone := String(path.get_subname(0))
			if not bone.ends_with("_" + side) or bone.contains("leaf") or bone.get_slice("_", 0) not in ["index", "middle", "ring", "pinky", "thumb"]:
				continue
			var id := model.skeleton.find_bone(bone)
			if id >= 0:
				pose._fingers[id] = idle.rotation_track_interpolate(i, 0.0)
	model.skeleton.add_child(pose)
	return pose

func _process_modification() -> void:
	if not is_instance_valid(_rig) or not _rig.is_visible_in_tree() or not is_instance_valid(_model):
		return
	var skel := get_skeleton()
	for id: int in _fingers:
		skel.set_bone_pose_rotation(id, _fingers[id])
	if not _model.is_neutral_carry_pose():
		return
	# +Z is model-forward; its anatomical right side is -X. Preserve animation
	# and wrist roll: apply just a bounded swing to the elbow, no mirrored scale.
	var from := (skel.get_bone_global_pose(_hand).basis.orthonormalized() * _wrist_axis).normalized()
	var target := Vector3(0.30 if _left else -0.30, 0.84, 0.46).normalized()
	var swing := Quaternion(from, target).normalized()
	var weight := minf(0.88, deg_to_rad(50.0) / maxf(0.0001, swing.get_angle()))
	var fore := skel.get_bone_global_pose(_fore)
	fore.basis = Basis(Quaternion.IDENTITY.slerp(swing, weight)) * fore.basis
	skel.set_bone_global_pose(_fore, fore)

func release() -> void:
	active = false
	_rig = null
	queue_free()
