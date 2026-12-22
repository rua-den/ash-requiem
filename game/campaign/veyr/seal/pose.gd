extends RefCounted
## Runtime posing on a humanoid rig for the seal scene: sample authored clips, bend the back and place a hand.
## Writes bone poses only; baked clips are never edited. Everything is solved in skeleton space, so a rig
## with a non-uniform scale (Varkhan is wider than tall) still puts the hand exactly on the target.

const FINGERS: Array[String] = ["index", "middle", "ring", "pinky", "thumb"]

## Writes `clip_a` at `time_a`, blended by `weight` towards `clip_b` at `time_b`, into the bone poses.
static func sample(skeleton: Skeleton3D, player: AnimationPlayer, clip_a: String, time_a: float,
		clip_b: String = "", time_b: float = 0.0, weight: float = 0.0) -> void:
	var first := player.get_animation(clip_a)
	var second: Animation = player.get_animation(clip_b) if clip_b != "" else null
	skeleton.reset_bone_poses() # turns are relative: a bone the clip does not key must not keep last frame's
	for track in first.get_track_count():
		var type := first.track_get_type(track)
		if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D:
			continue
		var path := first.track_get_path(track)
		var bone := skeleton.find_bone(path.get_concatenated_subnames())
		if bone < 0:
			continue
		var other := second.find_track(path, type) if second != null else -1
		if type == Animation.TYPE_POSITION_3D:
			var position := first.position_track_interpolate(track, time_a)
			if other >= 0:
				position = position.lerp(second.position_track_interpolate(other, time_b), weight)
			skeleton.set_bone_pose_position(bone, position)
		else:
			var rotation := first.rotation_track_interpolate(track, time_a)
			if other >= 0:
				rotation = rotation.slerp(second.rotation_track_interpolate(other, time_b), weight)
			skeleton.set_bone_pose_rotation(bone, rotation)

## Turns a bone by `turn`, expressed in skeleton space, keeping its joint where it is.
static func turn(skeleton: Skeleton3D, bone_name: String, by: Quaternion) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var parent := Quaternion.IDENTITY
	var parent_bone := skeleton.get_bone_parent(bone)
	if parent_bone >= 0:
		parent = skeleton.get_bone_global_pose(parent_bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, (parent.inverse() * by * parent * skeleton.get_bone_pose_rotation(bone)).normalized())

static func joint(skeleton: Skeleton3D, bone_name: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).origin

## Two-bone IK: moves the wrist of side "l" or "r" to `target` (skeleton space), elbow pushed towards `pole`.
static func reach(skeleton: Skeleton3D, side: String, target: Vector3, pole: Vector3) -> void:
	var upper := "upperarm_" + side
	var lower := "lowerarm_" + side
	var hand := "hand_" + side
	var shoulder := joint(skeleton, upper)
	var first := shoulder.distance_to(joint(skeleton, lower))
	var second := joint(skeleton, lower).distance_to(joint(skeleton, hand))
	var line := target - shoulder
	var span := clampf(line.length(), absf(first - second) + 0.001, first + second - 0.001)
	var along := line.normalized()
	var out := (pole - along * pole.dot(along)).normalized()
	var cosine := clampf((first * first + span * span - second * second) / (2.0 * first * span), -1.0, 1.0)
	var elbow := shoulder + (along * cosine + out * sqrt(1.0 - cosine * cosine)) * first
	turn(skeleton, upper, Quaternion((joint(skeleton, lower) - shoulder).normalized(), (elbow - shoulder).normalized()))
	var bent := joint(skeleton, lower)
	turn(skeleton, lower, Quaternion((joint(skeleton, hand) - bent).normalized(), (shoulder + along * span - bent).normalized()))

## Turns the hand so the knuckles point along `direction` (skeleton space).
static func point_hand(skeleton: Skeleton3D, side: String, direction: Vector3, weight: float) -> void:
	var from := (joint(skeleton, "middle_01_" + side) - joint(skeleton, "hand_" + side)).normalized()
	var to := from.slerp(direction.normalized(), weight).normalized()
	turn(skeleton, "hand_" + side, Quaternion(from, to))

## Takes the fingers of hand `side` over from the sampled clip by `weight`: `closed` 0 is a nearly flat hand,
## 1 folds them towards the palm.
static func curl(skeleton: Skeleton3D, side: String, closed: float, weight: float) -> void:
	if weight <= 0.0 or skeleton.find_bone("hand_" + side) < 0:
		return
	for finger: String in FINGERS:
		for index in 3: # a partial rig keeps the clip's hand
			if skeleton.find_bone("%s_%02d_%s" % [finger, index + 1, side]) < 0:
				return
	var ahead := joint(skeleton, "middle_01_" + side) - joint(skeleton, "hand_" + side)
	var across := joint(skeleton, "index_01_" + side) - joint(skeleton, "pinky_01_" + side)
	var inward := ahead.cross(across).normalized()
	if inward.dot(joint(skeleton, "thumb_02_" + side) - joint(skeleton, "hand_" + side)) < 0.0:
		inward = -inward # the thumb rests on the palm's side of the hand
	for finger: String in FINGERS:
		var is_thumb := finger == "thumb"
		var names: Array[String] = []
		var sampled: Array[Quaternion] = []
		for index in 3:
			names.append("%s_%02d_%s" % [finger, index + 1, side])
			var bone := skeleton.find_bone(names[index])
			sampled.append(skeleton.get_bone_pose_rotation(bone))
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
		var along := joint(skeleton, names[1]) - joint(skeleton, names[0])
		var towards := inward + across.normalized() * -0.8 if is_thumb else inward
		var axis := along.cross(towards).normalized()
		for index in 3:
			var full: float = [0.25, 0.5, 0.55][index] if is_thumb else [0.7, 1.0, 0.9][index]
			turn(skeleton, names[index], Quaternion(axis, full * lerpf(0.1, 1.0, closed)))
		for index in 3:
			var bone := skeleton.find_bone(names[index])
			skeleton.set_bone_pose_rotation(bone, sampled[index].slerp(skeleton.get_bone_pose_rotation(bone), weight))

## The far end of whatever rides hand `side` of this skinned mesh (the tip of a baked weapon), in hand space.
static func held_tip(skeleton: Skeleton3D, body: MeshInstance3D, side: String, axis: Vector3) -> Vector3:
	var hand := skeleton.find_bone("hand_" + side)
	var bind := -1
	for index in body.skin.get_bind_count():
		if body.skin.get_bind_name(index) == &"hand_" + side:
			bind = index
	var tip := Vector3.ZERO
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / vertices.size()
		for vertex in vertices.size():
			for k in per:
				if weights[vertex * per + k] > 0.99 and (bones[vertex * per + k] == bind or (bind < 0 and bones[vertex * per + k] == hand)):
					var local := body.skin.get_bind_pose(bind if bind >= 0 else hand) * vertices[vertex]
					if local.dot(axis) > tip.dot(axis):
						tip = local
	return tip

## World position of the middle of the palm.
static func palm(skeleton: Skeleton3D, side: String) -> Vector3:
	return skeleton.global_transform * joint(skeleton, "hand_" + side).lerp(joint(skeleton, "middle_01_" + side), 0.6)
