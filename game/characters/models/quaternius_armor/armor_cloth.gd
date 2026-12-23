class_name AshArmorCloth
extends Node
## Presentation-only secondary motion for the armor kit's loose cloth (capes, hood tail, scarf tails, loincloths, mantle).
## One damped spring per piece, on a fixed 1/60 step (deterministic, frame-rate independent, no physics bodies). Its
## target is the sum of three things, all measured on the attachment bone: inertia (the hem lags behind the bone's
## smoothed world velocity and acceleration, both clamped), gravity (the hem is pulled back to where it hangs in the rest
## pose, so a leaning torso never holds a cape out like a board) and a tiny idle flutter. The offset is soft-clamped
## (smooth shoulder, no pop) and handed to the cloth shader as the per-instance `sway` uniform (mesh-local metres,
## weighted per vertex by COLOR.g). A piece never moves into the body along its own (pose-aware) normal.
## Seams: the lower cape hangs from the pelvis but starts where the upper cape (spine) ends; its top rows follow the
## upper hem through the `seam_shift` (middle of the edge) and `seam_twist` (its direction) uniforms, so the two read as
## one cloth.
## Timing: the skeleton applies its pose (and moves the bone attachments) after `_process`, so whatever `_process`
## publishes from the attachments is one frame old on a fast swing. The uniforms are therefore written again right
## after every skeleton update, from the transforms that are actually drawn.
## Pelvis-hung pieces (tabards, loincloths, the lower cape) also clear the legs: while a thigh, shin or foot swings
## through the cloth plane, the hem is pushed out of its way (`leg_push`), weighted like the sway so the belt stays put.

const STEP := 1.0 / 60.0
const MAX_SUBSTEPS := 4
const STIFFNESS := 150.0
const DAMPING_RATIO := 0.6
const LAG := 0.03 # seconds of lag on the smoothed bone velocity
const ACCEL_LAG := 0.005 # metres of trailing per m/s^2 of (smoothed) acceleration
const VELOCITY_SMOOTH := 0.4 # per step blend of the raw bone velocity into the smoothed one (kills bob jitter)
const MAX_SPEED := 7.0
const MAX_ACCEL := 45.0
const MAX_DRIVE := 0.2 # largest inertial target, metres at the hem
const MAX_OFFSET := 0.3 # hard ceiling of any piece's spring offset (hem displacement is offset x gain, see Entry.cap)
const SOFT_START := 0.65 # fraction of a piece's cap where the soft clamp starts bending
const FLUTTER := 0.004
const CLEARANCE := 0.01 # how far a hanging piece may move into the body while the torso is upright
const BODY_GAP := 0.04 # ... and while it leans over (the cloth then lies on the back / chest)
const SEAM_LIMIT := 0.8 # guard against garbage only: a deep spine bend really stretches the seam past 0.45 m
const LEG_MARGIN := 0.02
const LEG_MAX_PUSH := 0.34
const LEG_MIN_WEIGHT := 0.3 # sway weight floor when converting a clash high on the cloth into a hem offset
const LEG_ATTACK := 40.0 # 1/s: how fast the hem gives way to a leg (about two frames)
const LEG_RELEASE := 17.0 # 1/s: how fast it settles back once the leg has passed
## Leg samples along each leg: [from bone, to bone, blend, radius (metres, armor included)].
const LEG_SAMPLES := [["thigh", "calf", 0.5, 0.15], ["calf", "calf", 0.0, 0.115], ["calf", "foot", 0.5, 0.1], ["foot", "foot", 0.0, 0.09]]

static var _extent_cache: Dictionary = {}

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
	var smooth_velocity := Vector3.ZERO # bone velocity, low-passed
	var smooth_accel := Vector3.ZERO
	var hang := 0.7 # 0..1: how strongly gravity pulls the hem back to its rest hang
	var cap := MAX_OFFSET # largest spring offset (before gain)
	var bone := -1
	var arm := Vector3.ZERO # bone-local vector from the cloth top (pinned) to its hem
	var top_point := Vector3.ZERO # bone-local centre of the pinned top edge
	var hem_point := Vector3.ZERO # bone-local centre of the free hem
	var has_extent := false
	var seam_source: Entry # piece whose hem this piece's top edge follows
	var seam := Vector3.ZERO # current mesh-local seam shift (published)
	var seam_twist := Vector3.ZERO # current seam shift per metre along the edge (published)
	var seam_axis := Vector3.ZERO # mesh-local direction of the pinned top edge
	# Leg clearance (zero plane = off): plane depth, cloth span (top y, bottom y), sway power, current push, bones.
	var plane := 0.0
	var top := 0.0
	var bottom := 0.0
	var power := 1.0
	var push := 0.0
	var push_local := Vector3.ZERO # leg clearance as last computed, mesh-local
	var pelvis := -1
	var leg_bones: Array[Array] = [] # per sample: [bone a, bone b, blend, radius]

var entries: Array[Entry] = []
var skeleton: Skeleton3D
var _accumulator := 0.0
var _time := 0.0

## `clearance` (optional) = [plane depth in rest space (+ front / - back), cloth top y, bottom y, sway power] for a
## piece hung from the pelvis; it then keeps clear of the legs.
func add_piece(owner_skeleton: Skeleton3D, attachment: Node3D, instance: MeshInstance3D, mode: int, gain := 1.0, clearance: Array = [], hang := 0.7) -> Entry:
	skeleton = owner_skeleton
	# Deferred: runs after every direct listener, so the bone attachments have already moved to the new pose.
	if not skeleton.skeleton_updated.is_connected(_write_uniforms):
		skeleton.skeleton_updated.connect(_write_uniforms, CONNECT_DEFERRED)
	var entry := Entry.new()
	entry.attachment = attachment
	entry.instance = instance
	entry.mode = mode
	entry.gain = maxf(gain, 0.01)
	entry.hang = clampf(hang, 0.0, 1.0)
	if attachment is BoneAttachment3D:
		entry.bone = skeleton.find_bone((attachment as BoneAttachment3D).bone_name)
	var extent := _extent(instance.mesh)
	if not extent.is_empty() and entry.bone >= 0:
		entry.top_point = extent[0]
		entry.hem_point = extent[1]
		entry.arm = entry.hem_point - entry.top_point
		entry.has_extent = true
		entry.cap = clampf(entry.arm.length() * 0.7, 0.12, MAX_OFFSET) / entry.gain
		entry.cap = minf(entry.cap, MAX_OFFSET)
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
	return entry

## Makes `piece`'s top edge follow `source`'s hem (the upper cape's hem is where the lower cape starts).
func link_seam(piece: Entry, source: Entry) -> void:
	if piece != null and source != null and piece.has_extent and source.has_extent:
		piece.seam_source = source
		piece.seam_axis = _lateral(piece)
		piece.instance.set_instance_shader_parameter("seam_axis", Vector4(piece.seam_axis.x, piece.seam_axis.y, piece.seam_axis.z, -piece.seam_axis.dot(piece.top_point)))

## The body's left-right axis in a piece's mesh (bone-local) space: the direction its top and hem edges run.
func _lateral(entry: Entry) -> Vector3:
	return (skeleton.get_bone_global_rest(entry.bone).basis.orthonormalized().inverse() * Vector3.RIGHT).normalized()

## [top centre, hem centre] of the swaying part of a cloth mesh, in bone-local metres (empty when it has none):
## top = vertices with sway weight ~0 (pinned), hem = vertices with weight ~1; centres are bounding-box midpoints.
## Every piece in a mesh's attachment group shares one entry, so keep unrelated pieces in separate groups (own gain).
static func _extent(mesh: Mesh) -> Array:
	if mesh == null:
		return []
	if _extent_cache.has(mesh):
		return _extent_cache[mesh]
	var top := AABB()
	var hem := AABB()
	var has_top := false
	var has_hem := false
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if colors.size() != vertices.size():
			continue
		for i in vertices.size():
			var weight := colors[i].g
			if weight >= 0.97:
				hem = hem.expand(vertices[i]) if has_hem else AABB(vertices[i], Vector3.ZERO)
				has_hem = true
			elif weight <= 0.02:
				top = top.expand(vertices[i]) if has_top else AABB(vertices[i], Vector3.ZERO)
				has_top = true
	var result: Array = []
	if has_top and has_hem:
		result = [top.get_center(), hem.get_center()]
	_extent_cache[mesh] = result
	return result

func _process(delta: float) -> void:
	advance(delta)

## Advances the springs by `delta` seconds in fixed steps (callable from tests).
func advance(delta: float) -> void:
	_accumulator = minf(_accumulator + maxf(delta, 0.0), STEP * MAX_SUBSTEPS)
	while _accumulator >= STEP:
		_accumulator -= STEP
		_step()
	_publish(minf(delta, STEP * MAX_SUBSTEPS))

func _step() -> void:
	if skeleton == null or not skeleton.is_inside_tree():
		return
	_time += STEP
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
		var previous := entry.smooth_velocity
		entry.smooth_velocity = previous.lerp(speed_vector, VELOCITY_SMOOTH)
		var accel := (entry.smooth_velocity - previous) / STEP
		if accel.length() > MAX_ACCEL:
			accel = accel.normalized() * MAX_ACCEL
		entry.smooth_accel = entry.smooth_accel.lerp(accel, VELOCITY_SMOOTH)
		var drive := -(entry.smooth_velocity * LAG + entry.smooth_accel * ACCEL_LAG)
		if drive.length() > MAX_DRIVE:
			drive = drive.normalized() * MAX_DRIVE
		var target := drive / entry.gain
		if entry.hang > 0.0 and entry.has_extent:
			target += _hang_pull(entry) * (entry.hang / entry.gain)
		target += right * FLUTTER * sin(_time * 1.9 + entry.phase)
		var acceleration := STIFFNESS * (target - entry.offset) - damping * entry.velocity
		entry.velocity += acceleration * STEP
		entry.offset += entry.velocity * STEP
		_constrain(entry)
		if not (entry.offset.is_finite() and entry.velocity.is_finite()):
			entry.offset = Vector3.ZERO
			entry.velocity = Vector3.ZERO
			entry.smooth_velocity = Vector3.ZERO
			entry.smooth_accel = Vector3.ZERO

## World displacement that brings the hem back to where it hangs in the rest pose (cloth hangs, it does not follow the bone's tilt).
func _hang_pull(entry: Entry) -> Vector3:
	var attached := entry.attachment.global_transform.basis.orthonormalized()
	var rest_world := skeleton.global_transform.basis.orthonormalized() * skeleton.get_bone_global_rest(entry.bone).basis.orthonormalized()
	return rest_world * entry.arm - attached * entry.arm

## Rest-space direction `dir` (skeleton-rest axes: +z front, +y up) as it points now on this piece's bone.
func _bone_direction(entry: Entry, dir: Vector3) -> Vector3:
	var attached := entry.attachment.global_transform.basis.orthonormalized()
	var rest := skeleton.get_bone_global_rest(entry.bone).basis.orthonormalized()
	return attached * (rest.inverse() * dir)

func _constrain(entry: Entry) -> void:
	# Soft ceiling: linear up to SOFT_START x cap, then a smooth shoulder that never exceeds the cap (no pop at the limit).
	var length := entry.offset.length()
	var knee := entry.cap * SOFT_START
	if length > knee:
		var room := entry.cap - knee
		entry.offset = entry.offset / length * (knee + room * tanh((length - knee) / room))
	var dir_sign := 0.0
	if entry.mode == AshArmorKit.SWAY_BACK:
		dir_sign = -1.0
	elif entry.mode == AshArmorKit.SWAY_FRONT:
		dir_sign = 1.0
	if dir_sign == 0.0 or entry.bone < 0:
		return
	# Never move into the body along the cloth's own outward normal. While the torso is upright that is the old
	# CLEARANCE; once it leans the cloth may lie down onto the back / chest (BODY_GAP) instead of hovering as a board.
	var outward := _bone_direction(entry, Vector3(0.0, 0.0, dir_sign))
	var allowed := body_allowance(entry)
	var depth := -entry.offset.dot(outward)
	if depth > allowed:
		entry.offset += outward * (depth - allowed)
		var speed := -entry.velocity.dot(outward)
		if speed > 0.0:
			entry.velocity += outward * speed

## Largest distance a hanging piece may move into the body now (small while upright, larger when its bone leans over).
func body_allowance(entry: Entry) -> float:
	var dir_sign := -1.0 if entry.mode == AshArmorKit.SWAY_BACK else 1.0
	var outward := _bone_direction(entry, Vector3(0.0, 0.0, dir_sign))
	return lerpf(CLEARANCE, BODY_GAP, smoothstep(0.25, 0.75, absf(outward.y)))

## How far a front or back piece currently sits inside its own outward normal (positive = toward the body), for tests.
func body_depth(entry: Entry) -> float:
	if entry.bone < 0 or (entry.mode != AshArmorKit.SWAY_BACK and entry.mode != AshArmorKit.SWAY_FRONT):
		return 0.0
	var dir_sign := -1.0 if entry.mode == AshArmorKit.SWAY_BACK else 1.0
	return -entry.offset.dot(_bone_direction(entry, Vector3(0.0, 0.0, dir_sign)))

func _publish(delta: float) -> void:
	for entry in entries:
		if entry.plane != 0.0 and skeleton != null and is_instance_valid(entry.attachment) and entry.attachment.is_inside_tree():
			entry.push_local = _leg_push(entry, delta)
	_write_uniforms()

## Hands the current springs to the shaders, in the attachments' current frames. Changes no spring state, so it is safe
## to call any number of times per frame.
func _write_uniforms() -> void:
	for entry in entries:
		if not is_instance_valid(entry.instance) or not is_instance_valid(entry.attachment) or not entry.attachment.is_inside_tree():
			continue
		var local := entry.attachment.global_transform.basis.inverse() * (entry.offset * entry.gain)
		entry.instance.set_instance_shader_parameter("sway", local + entry.push_local)
		if entry.seam_source != null:
			var source := entry.seam_source
			if is_instance_valid(source.attachment) and source.attachment.is_inside_tree():
				var upper_hem := source.attachment.global_transform * source.hem_point + source.offset * source.gain
				var own_top := entry.attachment.global_transform * entry.top_point
				var shift := entry.attachment.global_transform.basis.inverse() * (upper_hem - own_top)
				entry.seam = shift.limit_length(SEAM_LIMIT) if shift.is_finite() else Vector3.ZERO
				entry.instance.set_instance_shader_parameter("seam_shift", entry.seam)
				var hem_edge := source.attachment.global_transform.basis * _lateral(source)
				var twist := entry.attachment.global_transform.basis.inverse() * hem_edge - entry.seam_axis
				entry.seam_twist = twist if twist.is_finite() else Vector3.ZERO
				entry.instance.set_instance_shader_parameter("seam_twist", entry.seam_twist)

## Mesh-local offset that moves a pelvis-hung piece's hem out of the way of the legs. The legs are sampled at joint
## centres, brought back into the pelvis rest frame the cloth was authored in, and compared with the cloth plane.
func _leg_push(entry: Entry, delta: float) -> Vector3:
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
	var rate := LEG_ATTACK if needed > entry.push else LEG_RELEASE
	entry.push = lerpf(entry.push, needed, 1.0 - exp(-rate * maxf(delta, 0.0)))
	var rest_vector := Vector3(0.0, 0.0, -entry.push if back else entry.push)
	return pelvis_rest.basis.inverse() * rest_vector

## Largest current world-space offset length, for tests.
func max_offset() -> float:
	var largest := 0.0
	for entry in entries:
		largest = maxf(largest, entry.offset.length())
	return largest
