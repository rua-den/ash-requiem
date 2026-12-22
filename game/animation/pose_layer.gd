class_name AshPoseLayer
extends SkeletonModifier3D
## Pose layer on top of the AnimationPlayer's pose (presentation only; it never reads or writes combat state).
##  * Snapshot crossfade: begin_blend(seconds) freezes the pose on screen right now and fades from it to whatever the clips
##    produce. Unlike the AnimationPlayer's own blend this does not depend on the clip speed (the attack retiming and the
##    windup seek play clips at 0x to 5x, which made the outgoing clip race or stall), so no transition can pop, and a
##    transition that starts mid-blend continues from the pose actually shown.
##  * Idle breathing: a slow pitch ripple up the spine so a standing hero never freezes.
##  * Hit flinch: a short additive kick of spine and head.
## Spine rotations are applied about the skeleton's side axis (+X, the model faces +Z), so they do not depend on the
## rig's local bone axes. Bone names are looked up for both rigs (Quaternius UE style and KayKit).

const SPINES_UE: Array[String] = ["spine_01", "spine_02", "spine_03"]
const SPINES_KAYKIT: Array[String] = ["spine", "chest"]
const NECK_UE := "neck_01"
const HEAD_UE := "Head"
const HEAD_KAYKIT := "head"
const NECK_KAYKIT := "neck"
const SIDE := Vector3.RIGHT
const FORWARD := Vector3.BACK # +Z

## 0..1 target for the breathing layer; the animator raises it while the hero stands still.
var breath_weight := 0.0
## Launcher rotations in degrees: right arm (pitch, yaw, roll), left arm, then chest pitch.
var launcher_right := Vector3.ZERO
var launcher_left := Vector3.ZERO
var launcher_chest := 0.0
var launcher_twist := 0.0
var launcher_elbow_right := 0.0
var launcher_elbow_left := 0.0
var launcher_leg := Vector3.ZERO
## Same three angles for the left leg (spin kick).
var launcher_leg_left := Vector3.ZERO
## Leg locomotion override: while the body clip holds the legs still (guard stance, attack clips) the animator hands the
## layer a walk/run clip, its clock and a 0..1 target; the layer replaces the leg bones with that clip's pose, faded by weight.
var leg_clip: Animation
var leg_time := 0.0
var leg_target := 0.0
var _leg_w := 0.0
var _leg_cache_clip: Animation
var _leg_cache: Array = []  # [track, bone, type]
var _leg_bones := {}
var _skeleton: Skeleton3D
var _spine: Array[int] = []
var _neck := -1
var _head := -1
var _upper_right := -1
var _upper_left := -1
var _fore_right := -1
var _fore_left := -1
var _thigh_right := -1
var _calf_right := -1
var _foot_right := -1
var _thigh_left := -1
var _calf_left := -1
var _foot_left := -1
var _snap_rot: Array[Quaternion] = []
var _snap_pos: Array[Vector3] = []
var _out_rot: Array[Quaternion] = []
var _out_pos: Array[Vector3] = []
var _blend_left := 0.0
var _blend_len := 0.0
var _breath := 0.0
var _t := 0.0
var _flinch_age := 99.0
var _flinch_strength := 0.0
var _flinch_side := 1.0

func _ready() -> void:
	_skeleton = get_parent() as Skeleton3D
	if _skeleton == null:
		return
	var ue := _skeleton.find_bone("spine_01") >= 0
	for n in (SPINES_UE if ue else SPINES_KAYKIT):
		var id := _skeleton.find_bone(n)
		if id >= 0:
			_spine.append(id)
	_neck = _skeleton.find_bone(NECK_UE if ue else NECK_KAYKIT)
	_head = _skeleton.find_bone(HEAD_UE if ue else HEAD_KAYKIT)
	_upper_right = _skeleton.find_bone("upperarm_r" if ue else "upperarm.r")
	_upper_left = _skeleton.find_bone("upperarm_l" if ue else "upperarm.l")
	_fore_right = _skeleton.find_bone("lowerarm_r" if ue else "lowerarm.r")
	_fore_left = _skeleton.find_bone("lowerarm_l" if ue else "lowerarm.l")
	_thigh_right = _skeleton.find_bone("thigh_r" if ue else "upperleg.r")
	_calf_right = _skeleton.find_bone("calf_r" if ue else "lowerleg.r")
	_foot_right = _skeleton.find_bone("foot_r" if ue else "foot.r")
	_thigh_left = _skeleton.find_bone("thigh_l" if ue else "upperleg.l")
	_calf_left = _skeleton.find_bone("calf_l" if ue else "lowerleg.l")
	_foot_left = _skeleton.find_bone("foot_l" if ue else "foot.l")
	for root_name in (["thigh_l", "thigh_r"] if ue else ["upperleg.l", "upperleg.r"]):
		var root_bone := _skeleton.find_bone(root_name)
		if root_bone < 0:
			continue
		for b in _skeleton.get_bone_count():
			var cur := b
			while cur >= 0 and cur != root_bone:
				cur = _skeleton.get_bone_parent(cur)
			if cur == root_bone:
				_leg_bones[b] = true

## Metres per skeleton unit (the model's uniform scale), so clip paces measured in skeleton units become world speeds.
func world_scale() -> float:
	if _skeleton == null or not _skeleton.is_inside_tree():
		return 1.0
	return maxf(_skeleton.global_basis.get_scale().x, 0.01)

## True while a crossfade is running.
func is_blending() -> bool:
	return _blend_left > 0.0

## Seconds left on the crossfade (test hook).
func blend_left() -> float:
	return _blend_left

## Fade from the pose on screen now to the clips' pose over `seconds`. 0 cancels.
func begin_blend(seconds: float) -> void:
	if seconds <= 0.0 or _skeleton == null or _out_rot.size() != _skeleton.get_bone_count():
		_blend_left = 0.0
		return
	_snap_rot = _out_rot.duplicate()
	_snap_pos = _out_pos.duplicate()
	_blend_left = seconds
	_blend_len = seconds

## Current leg override weight 0..1 (test hook).
func leg_weight() -> float:
	return _leg_w

func _apply_legs(delta: float) -> void:
	var goal := leg_target if leg_clip != null else 0.0
	_leg_w = move_toward(_leg_w, goal, delta * (AshAnimTuning.LEG_FADE if goal > _leg_w else AshAnimTuning.LEG_FADE_OUT))
	if _leg_w <= 0.0 or leg_clip == null or _leg_bones.is_empty():
		return
	if leg_clip != _leg_cache_clip:
		_leg_cache_clip = leg_clip
		_leg_cache = []
		for track in leg_clip.get_track_count():
			var type := leg_clip.track_get_type(track)
			if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
				continue
			var path := leg_clip.track_get_path(track)
			if path.get_subname_count() == 0:
				continue
			var bone := _skeleton.find_bone(String(path.get_subname(0)))
			if bone >= 0 and _leg_bones.has(bone):
				_leg_cache.append([track, bone, type])
	var t := fposmod(leg_time, maxf(leg_clip.length, 0.001))
	for row in _leg_cache:
		var bone: int = row[1]
		if row[2] == Animation.TYPE_ROTATION_3D:
			var q := leg_clip.rotation_track_interpolate(row[0], t)
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(q, _leg_w))
		else:
			var v := leg_clip.position_track_interpolate(row[0], t)
			_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_pose_position(bone).lerp(v, _leg_w))

## A fully authored clip supplies its own footwork, including its entry.
func clear_leg_override() -> void:
	leg_target = 0.0
	_leg_w = 0.0

func clear_launcher() -> void:
	launcher_right = Vector3.ZERO
	launcher_left = Vector3.ZERO
	launcher_chest = 0.0
	launcher_twist = 0.0
	launcher_elbow_right = 0.0
	launcher_elbow_left = 0.0
	launcher_leg = Vector3.ZERO
	launcher_leg_left = Vector3.ZERO

func cancel() -> void:
	_blend_left = 0.0
	_flinch_age = 99.0
	_breath = 0.0

## Additive flinch (strength about 0.5 to 1.2); `side` is -1 or 1 and picks which way the shoulders twist.
func flinch(strength: float, side: float = 1.0) -> void:
	_flinch_age = 0.0
	_flinch_strength = strength
	_flinch_side = signf(side) if side != 0.0 else 1.0

## Current flinch envelope 0..1 (test hook).
func flinch_amount() -> float:
	return _flinch_envelope()

func breath_amount() -> float:
	return _breath

func _flinch_envelope() -> float:
	if _flinch_age >= 99.0:
		return 0.0
	var rise := AshAnimTuning.FLINCH_RISE
	if _flinch_age < rise:
		return _flinch_strength * (_flinch_age / rise)
	return _flinch_strength * exp(-(_flinch_age - rise) / AshAnimTuning.FLINCH_DECAY)

func _process_modification_with_delta(delta: float) -> void:
	if _skeleton == null:
		return
	var count := _skeleton.get_bone_count()
	_t += delta
	if _blend_left > 0.0 and _snap_rot.size() == count:
		_blend_left = maxf(_blend_left - delta, 0.0)
		var x := 1.0 - _blend_left / maxf(_blend_len, 0.0001)
		var w := x * x * (3.0 - 2.0 * x)
		for b in count:
			_skeleton.set_bone_pose_rotation(b, _snap_rot[b].slerp(_skeleton.get_bone_pose_rotation(b), w))
			_skeleton.set_bone_pose_position(b, _snap_pos[b].lerp(_skeleton.get_bone_pose_position(b), w))
	_apply_legs(delta)
	_breath = move_toward(_breath, breath_weight, delta * AshAnimTuning.BREATH_FADE)
	if _breath > 0.001:
		var wave := sin(_t * TAU * AshAnimTuning.BREATH_HZ) * AshAnimTuning.BREATH_AMPLITUDE * _breath
		for i in _spine.size():
			_pitch(_spine[i], wave * float(i + 1) / float(_spine.size()))
		if _neck >= 0:
			_pitch(_neck, -wave * 0.6)
	if _flinch_age < 99.0:
		_flinch_age += delta
		var e := _flinch_envelope()
		if e < 0.002 and _flinch_age > AshAnimTuning.FLINCH_RISE:
			_flinch_age = 99.0
		else:
			for i in _spine.size():
				var k := float(i + 1) / float(_spine.size())
				_pitch(_spine[i], -AshAnimTuning.FLINCH_SPINE * e * k)
				_roll(_spine[i], AshAnimTuning.FLINCH_SIDE * e * k * _flinch_side)
			if _neck >= 0:
				_pitch(_neck, -AshAnimTuning.FLINCH_HEAD * e * 0.5)
			if _head >= 0:
				_pitch(_head, -AshAnimTuning.FLINCH_HEAD * e * 0.5)
	# Absolute from the base pose every callback; no physics root or hand-slot translation.
	if not _spine.is_empty():
		_lift_arm(_spine.back(), Vector3(launcher_chest, launcher_twist, 0.0))
	_lift_arm(_upper_right, launcher_right)
	_lift_arm(_upper_left, launcher_left)
	_lift_arm(_fore_right, Vector3(launcher_elbow_right, 0.0, 0.0))
	_lift_arm(_fore_left, Vector3(launcher_elbow_left, 0.0, 0.0))
	_lift_arm(_thigh_right, Vector3(launcher_leg.x, 0.0, 0.0))
	_lift_arm(_calf_right, Vector3(launcher_leg.y, 0.0, 0.0))
	_lift_arm(_foot_right, Vector3(launcher_leg.z, 0.0, 0.0))
	_lift_arm(_thigh_left, Vector3(launcher_leg_left.x, 0.0, 0.0))
	_lift_arm(_calf_left, Vector3(launcher_leg_left.y, 0.0, 0.0))
	_lift_arm(_foot_left, Vector3(launcher_leg_left.z, 0.0, 0.0))
	# Remember what is shown: the next crossfade starts from here.
	if _out_rot.size() != count:
		_out_rot.resize(count)
		_out_pos.resize(count)
	for b in count:
		_out_rot[b] = _skeleton.get_bone_pose_rotation(b)
		_out_pos[b] = _skeleton.get_bone_pose_position(b)

func _lift_arm(bone: int, degrees: Vector3) -> void:
	if bone >= 0 and not degrees.is_zero_approx():
		_rotate(bone, Quaternion.from_euler(degrees * (PI / 180.0)))

## Pitch (positive tips the chest forward) in skeleton space.
func _pitch(bone: int, angle: float) -> void:
	_rotate(bone, Quaternion(SIDE, angle))

func _roll(bone: int, angle: float) -> void:
	_rotate(bone, Quaternion(FORWARD, angle))

func _rotate(bone: int, q_skeleton: Quaternion) -> void:
	var parent := _skeleton.get_bone_parent(bone)
	var pb := Basis.IDENTITY if parent < 0 else _skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	var local_delta := Quaternion(pb.inverse() * Basis(q_skeleton) * pb)
	_skeleton.set_bone_pose_rotation(bone, (local_delta * _skeleton.get_bone_pose_rotation(bone)).normalized())
