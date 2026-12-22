class_name HeldSwordPose
extends SkeletonModifier3D
## Presentation only. Raise the forearm in ready carry, not the prop inside the
## fist. Outside carry the authored combo/guard/launcher still owns the arm.
## Keep held fingers closed using the *character's* finger pose, not new bones.

## Seconds to hand the whole held weapon between ready and authored animation.
## The weighted carry arm replaces the abrupt ready/attack switch on Lab skins.
const LAB_CARRY_FADE := 0.0833333
# The right fist in Kane's shared Lab clip brings the sword broadside
# through the third cut. Preserve the authored arc and bring the palm/prop
# around the existing hilt axis, not the prop around the stationary palm.
const KANE_FINISH_ROLL := deg_to_rad(58.0)
const CANCEL_UNWIND_SECONDS := 0.14
var _finishing := false
var _finish_weight := 0.0
var _carry := 0.0
var _uses_lab_carry := false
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
	pose._uses_lab_carry = model is KaneR4GraphiteModel or model is KagariR34Model
	pose._carry = 1.0 if model.is_neutral_carry_pose() else 0.0
	var side := "l" if left else "r"
	pose._fore = model.skeleton.find_bone("lowerarm_" + side)
	pose._hand = model.skeleton.find_bone("hand_" + side)
	var anchor: BoneAttachment3D = model.offhand_attachment if left else model.hand_attachment
	if is_instance_valid(anchor):
		pose._wrist_axis = anchor.global_basis.orthonormalized().inverse() * model.weapon_grip_basis(left).x
	else:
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

func set_finishing_cut(enabled: bool) -> void:
	_finishing = enabled

func _physics_process(delta: float) -> void:
	if _uses_lab_carry and is_instance_valid(_model):
		var next := 1.0 if _model.is_neutral_carry_pose() else 0.0
		_carry = move_toward(_carry, next, delta / LAB_CARRY_FADE)
		if (_finishing or _finish_weight > 0.0) and not _left and _model is KaneR4GraphiteModel:
			var player := _model.animation_player
			if _finishing and player != null and player.current_animation == &"Sword_Finishing_Cut" and player.current_animation_length > 0.0:
				# Follow the sampled authored pose: frozen clip time freezes the roll,
				# independent of render rate or weapon-specific startup duration.
				var u := player.current_animation_position / player.current_animation_length
				_finish_weight = smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.55, 0.94, u))
			else:
				# Input cancellation must not snap the palm back in a single frame.
				_finish_weight = move_toward(_finish_weight, 0.0, delta / CANCEL_UNWIND_SECONDS)

## The Lab skins have anatomical, animated hand bones, unlike the stock slot rigs.
## Carry weight only lifts the forearm; it must NOT release the sword from the fist.
func follows_final_hand() -> bool:
	return _uses_lab_carry and is_instance_valid(_model)

func carry_weight() -> float:
	if not is_instance_valid(_model):
		return 0.0
	if not _uses_lab_carry:
		return 1.0 if _model.is_neutral_carry_pose() else 0.0
	return smoothstep(0.0, 1.0, _carry)

static func blend_grip(authored: Basis, carry: Basis, fraction: float) -> Basis:
	if fraction >= 1.0:
		return carry
	var scale := authored.get_scale()
	if authored.determinant() <= 0.0001:
		return authored
	var rotation := Quaternion(authored.orthonormalized()).slerp(Quaternion(carry), fraction)
	return Basis(rotation) * Basis.from_scale(scale)

func _process_modification() -> void:
	if not is_instance_valid(_rig) or not _rig.is_visible_in_tree() or not is_instance_valid(_model):
		return
	var skel := get_skeleton()
	for id: int in _fingers:
		skel.set_bone_pose_rotation(id, _fingers[id])
	if _finish_weight > 0.0:
		var wrist := skel.get_bone_pose_rotation(_hand)
		skel.set_bone_pose_rotation(_hand, (wrist * Quaternion(_wrist_axis, KANE_FINISH_ROLL * _finish_weight)).normalized())
	var carry := carry_weight()
	if carry <= 0.0:
		return
	# +Z is model-forward; its anatomical right side is -X. Preserve animation
	# and wrist roll: apply just a bounded swing to the elbow, no mirrored scale.
	var from := (skel.get_bone_global_pose(_hand).basis.orthonormalized() * _wrist_axis).normalized()
	var target := Vector3(0.30 if _left else -0.30, 0.84, 0.46).normalized()
	var swing := Quaternion(from, target).normalized()
	var weight := minf(0.88, deg_to_rad(50.0) / maxf(0.0001, swing.get_angle())) * carry
	var fore := skel.get_bone_global_pose(_fore)
	fore.basis = Basis(Quaternion.IDENTITY.slerp(swing, weight)) * fore.basis
	skel.set_bone_global_pose(_fore, fore)

func release() -> void:
	active = false
	_rig = null
	queue_free()
