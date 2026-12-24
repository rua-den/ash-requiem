extends SkeletonModifier3D
## Adds a forward bend to a few bones of an enemy rig on top of whatever clip plays: the hung head and slumped back of a
## strung body, or the stoop of the bell keeper. Angles are radians about the rig's side axis; presentation only.

var bends: Dictionary = {}
var weight := 1.0
## Radians about the rig's forward axis, to hold an arm out from the side.
var spreads: Dictionary = {}

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or weight <= 0.001:
		return
	for bone_name: String in bends:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(Vector3.RIGHT, float(bends[bone_name]) * weight) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
	for bone_name: String in spreads:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(Vector3.BACK, float(spreads[bone_name]) * weight) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
