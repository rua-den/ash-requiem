extends SkeletonModifier3D
## Reaches an enemy's arms onto something it carries (the shield soldier's shield, the burster's keg), over whatever
## clip is playing. Two-bone reach: upper arm and forearm only, the wrist keeps the clip's pose. Presentation only:
## `drive` reads the enemy and writes `want`, the arm targets and nothing else; `placed` puts the prop down once
## the arms are posed.

const BLEND_SPEED := 8.0

## Space the targets and poles are given in (the enemy's Body).
var frame: Node3D
## 0 leaves the clip alone, 1 holds the targets; `weight` follows it.
var want := 1.0
var weight := 1.0
var drive: Callable # func(delta: float)
var placed: Callable # func()
var _arms: Array[Dictionary] = []

## `bones` = [upper arm, forearm, hand]. `pole` is the side the elbow bends to.
func add_arm(skeleton: Skeleton3D, bones: Array, target: Vector3, pole: Vector3) -> void:
	_arms.append({"bones": bones.map(func(n: String) -> int: return skeleton.find_bone(n)), "target": target, "pole": pole})

func aim(arm: int, target: Vector3) -> void:
	_arms[arm]["target"] = target

func target_of(arm: int) -> Vector3:
	return _arms[arm]["target"]

## A bone's pose in `frame`'s space, rotation normalised.
func bone_in_frame(bone: String) -> Transform3D:
	var skeleton := get_skeleton()
	var at := frame.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return Transform3D(at.basis.orthonormalized(), at.origin)

func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or frame == null:
		return
	if drive.is_valid():
		drive.call(delta)
	weight = move_toward(weight, want, delta * BLEND_SPEED)
	if weight > 0.0:
		var to_skeleton := skeleton.global_transform.affine_inverse() * frame.global_transform
		for arm in _arms:
			_reach(skeleton, arm["bones"], to_skeleton * (arm["target"] as Vector3), to_skeleton.basis * (arm["pole"] as Vector3))
	if placed.is_valid():
		placed.call()

func _reach(skeleton: Skeleton3D, bones: Array, target: Vector3, pole: Vector3) -> void:
	var upper := skeleton.get_bone_global_pose(bones[0])
	var a := upper.origin
	var b := skeleton.get_bone_global_pose(bones[1]).origin
	var upper_length := a.distance_to(b)
	var fore_length := b.distance_to(skeleton.get_bone_global_pose(bones[2]).origin)
	var to := target - a
	var reach := clampf(to.length(), absf(upper_length - fore_length) + 0.001, upper_length + fore_length - 0.001)
	var n := to.normalized()
	var cosine := clampf((upper_length * upper_length + reach * reach - fore_length * fore_length) / (2.0 * upper_length * reach), -1.0, 1.0)
	var side := (pole - n * pole.dot(n)).normalized()
	var elbow := a + n * (upper_length * cosine) + side * (upper_length * sqrt(1.0 - cosine * cosine))
	var turn := Quaternion.IDENTITY.slerp(Quaternion((b - a).normalized(), (elbow - a).normalized()), weight)
	skeleton.set_bone_global_pose(bones[0], Transform3D(Basis(turn) * upper.basis, a))
	var fore := skeleton.get_bone_global_pose(bones[1])
	var hand := skeleton.get_bone_global_pose(bones[2]).origin
	turn = Quaternion.IDENTITY.slerp(Quaternion((hand - fore.origin).normalized(), (a + n * reach - fore.origin).normalized()), weight)
	skeleton.set_bone_global_pose(bones[1], Transform3D(Basis(turn) * fore.basis, fore.origin))
