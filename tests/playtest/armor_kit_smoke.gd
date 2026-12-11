extends SceneTree

# Quaternius armor kit: every variant attaches to the expected bones, stays under the node budget,
# follows the skeleton under Sword_Attack, and a second apply replaces the first.
#   godot --headless --path . --script res://tests/playtest/armor_kit_smoke.gd

const EXPECTED := {
	&"heavy_plate": ["Head", "neck_01", "upperarm_l", "upperarm_r", "spine_03", "pelvis", "lowerarm_l", "lowerarm_r", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"],
	&"light_hood": ["Head", "upperarm_l", "upperarm_r", "spine_03", "lowerarm_l", "lowerarm_r", "foot_l", "foot_r", "pelvis"],
	&"ragged_cloth": ["Head", "spine_03", "pelvis", "lowerarm_l", "calf_l", "calf_r", "foot_l", "foot_r"],
}

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _kits(skeleton: Skeleton3D) -> int:
	var count := 0
	for child in skeleton.get_children():
		if child.name.begins_with(AshArmorKit.KIT_NAME):
			count += 1
	return count

func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total

func _run() -> void:
	var model := (load("res://game/characters/models/superhero_male_rigged.tscn") as PackedScene).instantiate() as SuperheroRigged
	root.add_child(model)
	await _frames(3)
	var skeleton := model.skeleton
	_check(skeleton != null, "skeleton found")
	var listed := AshArmorKit.variants()
	for variant in EXPECTED.keys():
		_check(listed.has(variant), "variants() lists %s" % variant)
	_check(listed.size() == 3, "three variants")
	var body := skeleton.find_child("SuperHero_Male", false, false) as MeshInstance3D
	var original_mesh := body.mesh
	for variant in EXPECTED.keys():
		var kit := AshArmorKit.apply(skeleton, variant)
		await _frames(2)
		_check(kit != null and kit.get_parent() == skeleton, "%s kit parented under skeleton" % variant)
		_check(_count_nodes(kit) < 80, "%s node count %d < 80" % [variant, _count_nodes(kit)])
		var bones: Array[String] = []
		var materials := {}
		for attachment in kit.get_children():
			var node := attachment as BoneAttachment3D
			_check(node != null and node.get_child_count() == 1, "%s attachment %s has one mesh" % [variant, attachment.name])
			if node == null:
				continue
			bones.append(node.bone_name)
			var instance := node.get_child(0) as MeshInstance3D
			_check(instance.mesh != null and instance.mesh.get_surface_count() == 1, "%s mesh %s built" % [variant, node.name])
			materials[instance.material_override] = true
		for bone in EXPECTED[variant]:
			_check(bones.has(bone), "%s attaches to %s" % [variant, bone])
		_check(materials.size() <= 2, "%s uses at most 2 materials" % variant)
		_check(body.mesh != original_mesh and body.get_surface_override_material(0) is ShaderMaterial, "%s masks the body" % variant)
		# Kit follows bones under Sword_Attack.
		model.animation_player.play("Idle")
		model.animation_player.seek(0.0, true)
		await _frames(3)
		var before: Dictionary = {}
		for attachment in kit.get_children():
			before[attachment.name] = (attachment as Node3D).global_position
		model.animation_player.play("Sword_Attack")
		model.animation_player.seek(0.35, true)
		await _frames(3)
		var moved := 0
		var tracks := 0
		for attachment in kit.get_children():
			var node := attachment as BoneAttachment3D
			var bone := skeleton.find_bone(node.bone_name)
			var expected := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin
			tracks += 1
			if node.global_position.distance_to(expected) < 0.01:
				moved += 1
			else:
				print("  off ", variant, " ", node.name, " ", node.global_position.distance_to(expected))
		_check(moved == tracks, "%s attachments track their bones (%d/%d)" % [variant, moved, tracks])
		var displaced := 0
		for attachment in kit.get_children():
			if (attachment as Node3D).global_position.distance_to(before[attachment.name]) > 0.02:
				displaced += 1
		_check(displaced >= 2, "%s kit moves with the Sword_Attack pose (%d moved)" % [variant, displaced])
	# Second apply replaces the first.
	AshArmorKit.apply(skeleton, &"heavy_plate")
	var second := AshArmorKit.apply(skeleton, &"ragged_cloth")
	await _frames(2)
	_check(_kits(skeleton) == 1, "second apply leaves exactly one kit (%d)" % _kits(skeleton))
	_check(second.get_meta("variant") == &"ragged_cloth", "second kit is the new variant")
	AshArmorKit.clear(skeleton)
	await _frames(1)
	_check(_kits(skeleton) == 0 and body.mesh == original_mesh and body.get_surface_override_material(0) == null, "clear restores the body")
	print("armor_kit_smoke: ", _checks, " checks, ", _failures.size(), " failures")
	quit(0 if _failures.is_empty() else 1)
