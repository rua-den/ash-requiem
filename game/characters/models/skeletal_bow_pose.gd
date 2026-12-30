class_name SkeletalBowPose
extends SkeletonModifier3D
## Archery arm pose for the rigged characters. Presentation only: after the animation has posed the skeleton it
## bends both arms (two-bone IK) so the left hand holds the bow out along the aim line and the right hand
## draws the string back to the cheek. BowRig sets `draw` (0 = animation untouched, 1 = full pose), `pull_m`
## (string draw in metres) and `recoil` (release kick); it reads back `grip` and `hand` to place the bow.
## Everything below is in skeleton space (metres before the model scale): +Z is the way the character faces.

const BONES := ["upperarm", "lowerarm", "wrist", "hand", "handslot"]
## Quaternius UE-style rig: three arm bones per side (the hand bone is the end of the chain), spine_03 and Head.
const BONES_UE := ["upperarm_%s", "lowerarm_%s", "hand_%s"]
## UE rigs put the hand bone at the wrist; the palm (where the bow riser and the string are held) is this fraction of
## the way to the mean of the finger-root bones.
const PALM_FINGERS := ["index_01_%s", "middle_01_%s", "ring_01_%s", "pinky_01_%s"]
const PALM_FRACTION := 0.9
## Where the bow grip sits relative to the left shoulder, within reach of the draw hand.
const GRIP_OFFSET := Vector3(0.13, 0.14, 0.53)
## Carry the bow just outside the silhouette by posing the arm, never by offsetting the prop.
const CARRY_OFFSET := Vector3(0.18, 0.045, 0.16)
## Archer's stance: the chest turns so the bow shoulder leads, the head keeps looking down the aim line.
const TWIST_DEG := 50.0
const HEAD_COUNTER := 0.9
## Aim line pitch in degrees (positive looks up) (the string rest distance comes from the bow model).
const AIM_PITCH_DEG := 4.0
## Elbow hints: the bow elbow stays up and out, the draw elbow flares out and back.
const POLE_LEFT := Vector3(0.6, 0.8, 0.0)
const POLE_RIGHT := Vector3(-0.8, 0.35, -1.0)
## Release kick: the draw hand flings out and back, the bow arm dips (skeleton units at recoil 1).
const RECOIL_RIGHT := Vector3(-0.1, 0.03, -0.13)
const RECOIL_LEFT := Vector3(0.0, 0.05, -0.05)

var draw := 0.0
var pull_m := 0.0
var recoil := 0.0
var carry := false
## Last applied hand-slot transforms (skeleton space), for placing the bow and arrow.
var grip := Transform3D.IDENTITY
var hand := Transform3D.IDENTITY
var _skeleton: Skeleton3D
var _ids: Dictionary = {}  # "l"/"r" -> Array[int]
var _palm: Dictionary = {}  # "l"/"r" -> palm centre in the hand bone frame (zero when the hand bone already is the palm)
var _ready_ok := false
var _chest := -1
var _head := -1
var _finger_row_local := Vector3.ZERO

func _ready() -> void:
	_skeleton = get_parent() as Skeleton3D
	if _skeleton == null:
		return
	var ue := _skeleton.find_bone("upperarm_l") >= 0
	for side in ["l", "r"]:
		var ids: Array[int] = []
		if ue:
			for b in BONES_UE:
				ids.append(_skeleton.find_bone(b % side))
		else:
			for b in BONES:
				ids.append(_skeleton.find_bone("%s.%s" % [b, side]))
		if ids.has(-1):
			return
		_ids[side] = ids
		_palm[side] = palm_local(_skeleton, ids[ids.size() - 1], side) if ue else Vector3.ZERO
	if ue:
		var index := _skeleton.find_bone("index_01_l")
		var pinky := _skeleton.find_bone("pinky_01_l")
		if index >= 0 and pinky >= 0:
			var row := _skeleton.get_bone_global_rest(index).origin - _skeleton.get_bone_global_rest(pinky).origin
			var left_hand: int = _ids["l"].back()
			_finger_row_local = (_skeleton.get_bone_global_rest(left_hand).basis.inverse() * row).normalized()
	_chest = _skeleton.find_bone("spine_03" if ue else "chest")
	_head = _skeleton.find_bone("Head" if ue else "head")
	if _chest < 0 or _head < 0:
		return
	_ready_ok = true
	active = false

## Palm centre in the hand bone's frame (skeleton units), from the rest pose: the mean of the finger-root bones.
static func palm_local(skeleton: Skeleton3D, hand: int, side: String) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for pattern in PALM_FINGERS:
		var id := skeleton.find_bone(pattern % side)
		if id >= 0:
			sum += skeleton.get_bone_global_rest(id).origin
			count += 1
	if count == 0 or hand < 0:
		return Vector3.ZERO
	return skeleton.get_bone_global_rest(hand).affine_inverse() * (sum / float(count)) * PALM_FRACTION

## True when the skeleton has the arm bones this pose needs.
func is_usable() -> bool:
	return _ready_ok

## Unit direction of the aim line in skeleton space.
static func aim_dir() -> Vector3:
	var p := deg_to_rad(AIM_PITCH_DEG)
	return Vector3(0.0, sin(p), cos(p))

func set_state(p_draw: float, p_pull_m: float, p_recoil: float, p_carry := false) -> void:
	draw = clampf(p_draw, 0.0, 1.0)
	pull_m = maxf(p_pull_m, 0.0)
	recoil = clampf(p_recoil, 0.0, 1.0)
	carry = p_carry
	active = _ready_ok and (draw > 0.001 or carry)

func _process_modification() -> void:
	if not _ready_ok or (draw <= 0.001 and not carry):
		return
	var carry_anchor := Transform3D.IDENTITY
	if carry:
		var end_bone: int = _ids["l"].back()
		carry_anchor = _skeleton.get_bone_global_pose(end_bone)
		var palm: Vector3 = _palm["l"]
		carry_anchor.origin = carry_anchor * palm + CARRY_OFFSET
	if draw <= 0.001:
		grip = _solve_palm("l", carry_anchor.origin, POLE_LEFT, 1.0)
		return
	var inv_scale := 1.0 / maxf(_skeleton.global_basis.get_scale().x, 0.001)
	var twist := deg_to_rad(TWIST_DEG) * draw
	var chest := _skeleton.get_bone_global_pose(_chest)
	chest.basis = Basis(Vector3.UP, -twist) * chest.basis
	_skeleton.set_bone_global_pose(_chest, chest)
	var head := _skeleton.get_bone_global_pose(_head)
	head.basis = Basis(Vector3.UP, twist * HEAD_COUNTER) * head.basis
	_skeleton.set_bone_global_pose(_head, head)
	var shoulder_l := _skeleton.get_bone_global_pose(_ids["l"][0]).origin
	var aim := aim_dir()
	var left_target := shoulder_l + GRIP_OFFSET + RECOIL_LEFT * recoil
	if carry:
		left_target = carry_anchor.origin.lerp(left_target, smoothstep(0.0, 0.65, draw))
	# The bow arm uses its continuous target from carry to draw; draw weight only lifts the free hand.
	grip = _solve_palm("l", left_target, POLE_LEFT, 1.0 if carry else draw)
	# The bow rides the solved palm even when the requested grip is beyond reach.
	var left_palm: Vector3 = _palm["l"]
	var up := (_skeleton.global_basis.inverse() * Vector3.UP).slide(aim).normalized()
	var nock := grip * left_palm + (-aim * (AshBowMesh.BELLY + pull_m) + up * AshBowMesh.NOCK_RISE) * inv_scale
	hand = _solve_palm("r", nock + RECOIL_RIGHT * recoil, POLE_RIGHT, draw)

## `_solve` for a target that is the palm, not the hand bone: the bone is pulled back by where the palm sits on it.
func _solve_palm(side: String, target: Vector3, pole: Vector3, weight: float) -> Transform3D:
	var palm: Vector3 = _palm[side]
	# The free hand stays rigid with the forearm, so its palm can be the IK endpoint.
	# The bow hand rolls independently and needs its offset measured after the roll.
	if side == "r" or palm == Vector3.ZERO:
		return _solve(side, target, pole, weight, palm)
	var offset := Vector3.ZERO
	var result := Transform3D.IDENTITY
	for i in 2:
		result = _solve(side, target - offset, pole, weight)
		offset = result.basis * palm
	return result

## Two-bone IK that lands a hand-local point on `target`.
func _solve(side: String, target: Vector3, pole: Vector3, weight: float, end_offset := Vector3.ZERO) -> Transform3D:
	var ids: Array = _ids[side]
	var anim: Array[Transform3D] = []
	for id in ids:
		anim.append(_skeleton.get_bone_global_pose(id))
	var rest_up := _skeleton.get_bone_global_rest(ids[0])
	var rest_low := _skeleton.get_bone_global_rest(ids[1])
	var last := ids.size() - 1
	var rest_end := _skeleton.get_bone_global_rest(ids[last]) * end_offset
	var len_a := rest_low.origin.distance_to(rest_up.origin)
	var len_b := rest_end.distance_to(rest_low.origin)
	var rest_dir_a := (rest_low.origin - rest_up.origin).normalized()
	var rest_dir_b := (rest_end - rest_low.origin).normalized()
	var shoulder := anim[0].origin
	var to_target := target - shoulder
	var dist := clampf(to_target.length(), absf(len_a - len_b) + 0.01, len_a + len_b - 0.005)
	var dir := to_target.normalized()
	var along := (len_a * len_a - len_b * len_b + dist * dist) / (2.0 * dist)
	var height := sqrt(maxf(len_a * len_a - along * along, 0.0))
	var perp := pole - dir * pole.dot(dir)
	perp = perp.normalized() if perp.length() > 0.0001 else Vector3.UP
	var elbow := shoulder + dir * along + perp * height
	var new_dir_a := (elbow - shoulder).normalized()
	var new_dir_b := (shoulder + dir * dist - elbow).normalized()
	var upper := Transform3D(Basis(Quaternion(rest_dir_a, new_dir_a)) * rest_up.basis, shoulder)
	var lower := Transform3D(Basis(Quaternion(rest_dir_b, new_dir_b)) * rest_low.basis, elbow)
	var inv_low := rest_low.affine_inverse()
	var result: Array[Transform3D] = [upper, lower]
	for i in range(2, ids.size()):
		result.append(lower * (inv_low * _skeleton.get_bone_global_rest(ids[i])))
	# A horizontal row of knuckles would cradle an upright grip from below. As the
	# bow comes up, roll the grip hand about the forearm, leaving the elbow and wrist
	# lengths, authored finger curls, and palm-centred IK target intact.
	if side == "l" and draw > 0.001 and not _finger_row_local.is_zero_approx():
		var across := (result[last].basis * _finger_row_local).slide(new_dir_b)
		var up := Vector3.UP.slide(new_dir_b)
		if across.length_squared() > 0.05 and up.length_squared() > 0.05:
			var angle := across.normalized().signed_angle_to(up.normalized(), new_dir_b)
			var roll := clampf(angle, -PI * 0.55, PI * 0.55) * smoothstep(0.10, 0.92, draw)
			result[last].basis = Basis(new_dir_b, roll) * result[last].basis
	for i in ids.size():
		_skeleton.set_bone_global_pose(ids[i], anim[i].interpolate_with(result[i], weight))
	return anim[last].interpolate_with(result[last], weight)
