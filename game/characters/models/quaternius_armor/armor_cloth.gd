class_name AshArmorCloth
extends Node
## Presentation-only secondary motion for the armor kit's loose cloth (capes, hood tail, loincloth, mantle hem).
## One damped spring per piece lags behind the attachment's world velocity (plus a slow idle flutter) on a fixed
## 1/60 step, so it is deterministic and independent of frame rate. The result is handed to the cloth shader as the
## per-instance `sway` uniform (mesh-local metres, weighted per vertex by COLOR.g). No physics bodies.
## Pieces that hang behind the body are clamped so they never swing forward into the legs (front ones: back).
## Pelvis-hung pieces (tabards, loincloths, the lower cape) also clear the legs: while a thigh, shin or foot swings
## through the cloth plane, the hem is pushed out of its way (`leg_push`), weighted like the sway so the belt stays put.

const STEP := 1.0 / 60.0
const MAX_SUBSTEPS := 4
const STIFFNESS := 170.0
const DAMPING_RATIO := 0.42
const LAG := 0.045
const MAX_SPEED := 6.0
const MAX_OFFSET := 0.24
const FLUTTER := 0.012
const CLEARANCE := 0.01
const LEG_MARGIN := 0.02
const LEG_MAX_PUSH := 0.34
const LEG_MIN_WEIGHT := 0.3 # sway weight floor when converting a clash high on the cloth into a hem offset
const LEG_RELEASE := 0.25 # per-frame blend back to rest once the leg has passed
## Leg samples along each leg: [from bone, to bone, blend, radius (metres, armor included)].
const LEG_SAMPLES := [["thigh", "calf", 0.5, 0.15], ["calf", "calf", 0.0, 0.115], ["calf", "foot", 0.5, 0.1], ["foot", "foot", 0.0, 0.09]]

class Entry extends RefCounted:
	var attachment: Node3D
	var instance: MeshInstance3D
	var mode := 0
	var gain := 1.0
	var phase := 0.0
	var last := Vector3.ZERO
	var has_last := false
	var offset := Vector3.ZERO
	var velocity := Vector3.ZERO
	# Leg clearance (zero plane = off): plane depth, cloth span (top y, bottom y), sway power, current push, bones.
	var plane := 0.0
	var top := 0.0
	var bottom := 0.0
	var power := 1.0
	var push := 0.0
	var pelvis := -1
	var leg_bones: Array[Array] = [] # per sample: [bone a, bone b, blend, radius]

var entries: Array[Entry] = []
var skeleton: Skeleton3D
var _accumulator := 0.0
var _time := 0.0

## `clearance` (optional) = [plane depth in rest space (+ front / - back), cloth top y, bottom y, sway power] for a
## piece hung from the pelvis; it then keeps clear of the legs.
func add_piece(owner_skeleton: Skeleton3D, attachment: Node3D, instance: MeshInstance3D, mode: int, gain := 1.0, clearance: Array = []) -> void:
	skeleton = owner_skeleton
	var entry := Entry.new()
	entry.attachment = attachment
	entry.instance = instance
	entry.mode = mode
	entry.gain = gain
	entry.phase = float(entries.size()) * 1.7
	if clearance.size() == 4 and attachment is BoneAttachment3D:
		entry.pelvis = skeleton.find_bone((attachment as BoneAttachment3D).bone_name)
		entry.plane = float(clearance[0])
		entry.top = float(clearance[1])
		entry.bottom = float(clearance[2])
		entry.power = float(clearance[3])
		for side in ["_l", "_r"]:
			for sample in LEG_SAMPLES:
				var a := skeleton.find_bone(String(sample[0]) + side)
				var b := skeleton.find_bone(String(sample[1]) + side)
				if a >= 0 and b >= 0:
					entry.leg_bones.append([a, b, float(sample[2]), float(sample[3])])
		if entry.pelvis < 0 or entry.leg_bones.is_empty():
			entry.plane = 0.0
	entries.append(entry)

func _process(delta: float) -> void:
	advance(delta)

## Advances the springs by `delta` seconds in fixed steps (callable from tests).
func advance(delta: float) -> void:
	_accumulator = minf(_accumulator + maxf(delta, 0.0), STEP * MAX_SUBSTEPS)
	while _accumulator >= STEP:
		_accumulator -= STEP
		_step()
	_publish()

func _step() -> void:
	if skeleton == null or not skeleton.is_inside_tree():
		return
	_time += STEP
	var forward := skeleton.global_transform.basis.z.normalized()
	var right := skeleton.global_transform.basis.x.normalized()
	var omega := sqrt(STIFFNESS)
	var damping := 2.0 * DAMPING_RATIO * omega
	for entry in entries:
		if not is_instance_valid(entry.attachment) or not entry.attachment.is_inside_tree():
			continue
		var position := entry.attachment.global_position
		var speed_vector := Vector3.ZERO
		if entry.has_last:
			speed_vector = (position - entry.last) / STEP
		entry.last = position
		entry.has_last = true
		if speed_vector.length() > MAX_SPEED:
			speed_vector = speed_vector.normalized() * MAX_SPEED
		var target := -speed_vector * LAG + right * FLUTTER * sin(_time * 1.9 + entry.phase)
		if entry.mode == AshArmorKit.SWAY_BACK or entry.mode == AshArmorKit.SWAY_FRONT:
			target += forward * FLUTTER * 0.5 * sin(_time * 1.3 + entry.phase * 0.7) * -1.0
		var acceleration := STIFFNESS * (target - entry.offset) - damping * entry.velocity
		entry.velocity += acceleration * STEP
		entry.offset += entry.velocity * STEP
		_constrain(entry, forward)
		if not (entry.offset.is_finite() and entry.velocity.is_finite()):
			entry.offset = Vector3.ZERO
			entry.velocity = Vector3.ZERO

func _constrain(entry: Entry, forward: Vector3) -> void:
	if entry.offset.length() > MAX_OFFSET:
		entry.offset = entry.offset.normalized() * MAX_OFFSET
	var dir_sign := 0.0
	if entry.mode == AshArmorKit.SWAY_BACK:
		dir_sign = 1.0
	elif entry.mode == AshArmorKit.SWAY_FRONT:
		dir_sign = -1.0
	if dir_sign == 0.0:
		return
	var depth := entry.offset.dot(forward) * dir_sign
	if depth > CLEARANCE:
		entry.offset -= forward * dir_sign * (depth - CLEARANCE)
		var speed := entry.velocity.dot(forward) * dir_sign
		if speed > 0.0:
			entry.velocity -= forward * dir_sign * speed

func _publish() -> void:
	for entry in entries:
		if not is_instance_valid(entry.instance) or not is_instance_valid(entry.attachment) or not entry.attachment.is_inside_tree():
			continue
		var local := entry.attachment.global_transform.basis.inverse() * (entry.offset * entry.gain)
		if entry.plane != 0.0 and skeleton != null:
			local += _leg_push(entry)
		entry.instance.set_instance_shader_parameter("sway", local)

## Mesh-local offset that moves a pelvis-hung piece's hem out of the way of the legs. The legs are sampled at joint
## centres, brought back into the pelvis rest frame the cloth was authored in, and compared with the cloth plane.
func _leg_push(entry: Entry) -> Vector3:
	var pelvis_pose := skeleton.get_bone_global_pose(entry.pelvis)
	var pelvis_rest := skeleton.get_bone_global_rest(entry.pelvis)
	var to_rest := pelvis_rest * pelvis_pose.affine_inverse()
	var back := entry.plane < 0.0
	var span := maxf(entry.top - entry.bottom, 0.01)
	var needed := 0.0
	for sample in entry.leg_bones:
		var from_pose := skeleton.get_bone_global_pose(sample[0] as int).origin
		var to_pose := skeleton.get_bone_global_pose(sample[1] as int).origin
		var point := to_rest * from_pose.lerp(to_pose, sample[2] as float)
		var radius := sample[3] as float
		var depth := point.z + radius if not back else -(point.z - radius)
		var plane := absf(entry.plane)
		var clash := depth + LEG_MARGIN - plane
		if clash <= 0.0 or point.y > entry.top + 0.05 or point.y < entry.bottom - radius:
			continue
		var weight := pow(clampf((entry.top - point.y) / span, 0.0, 1.0), entry.power)
		needed = maxf(needed, clash / maxf(weight, LEG_MIN_WEIGHT))
	needed = minf(needed, LEG_MAX_PUSH)
	entry.push = needed if needed > entry.push else lerpf(entry.push, needed, LEG_RELEASE)
	var rest_vector := Vector3(0.0, 0.0, -entry.push if back else entry.push)
	return pelvis_rest.basis.inverse() * rest_vector

## Largest current world-space offset length, for tests.
func max_offset() -> float:
	var largest := 0.0
	for entry in entries:
		largest = maxf(largest, entry.offset.length())
	return largest
