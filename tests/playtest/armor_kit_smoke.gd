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

func _attachments(kit: Node) -> Array[BoneAttachment3D]:
	var result: Array[BoneAttachment3D] = []
	for child in kit.get_children():
		if child is BoneAttachment3D:
			result.append(child)
	return result

## Mesh AABB of an attachment in skeleton space, computed from the bone rest pose (independent of animation).
func _rest_aabb(skeleton: Skeleton3D, node: BoneAttachment3D) -> AABB:
	var instance := node.get_child(0) as MeshInstance3D
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(node.bone_name))
	var vertices: PackedVector3Array = instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := AABB(rest * vertices[0], Vector3.ZERO)
	for v in vertices:
		box = box.expand(rest * v)
	return box

func _scale_rest_origin(skeleton: Skeleton3D, names: Array, factor: float) -> void:
	for n in names:
		var bone := skeleton.find_bone(n)
		var rest := skeleton.get_bone_rest(bone)
		rest.origin *= factor
		skeleton.set_bone_rest(bone, rest)

func _fit_case(skeleton: Skeleton3D, label: String, hip: float, shoulder: float) -> void:
	var saved: Array[Transform3D] = []
	for i in skeleton.get_bone_count():
		saved.append(skeleton.get_bone_rest(i))
	_scale_rest_origin(skeleton, ["thigh_l", "thigh_r"], hip)
	_scale_rest_origin(skeleton, ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"], shoulder)
	var info := AshArmorKit.fit_info(skeleton)
	_check(info["valid"] and absf(float(info["hip"]) - hip) < 0.08, "%s measures hip ratio %.2f (%.2f)" % [label, hip, info["hip"]])
	_check(absf(float(info["shoulder"]) - shoulder) < 0.08, "%s measures shoulder ratio %.2f (%.2f)" % [label, shoulder, info["shoulder"]])
	var kit := AshArmorKit.apply(skeleton, &"heavy_plate")
	for node in _attachments(kit):
		var box := _rest_aabb(skeleton, node)
		var bone := skeleton.get_bone_global_rest(skeleton.find_bone(node.bone_name)).origin
		var center := box.get_center()
		var side := signf(bone.x)
		if node.bone_name.begins_with("thigh"):
			_check(absf(center.x - bone.x) < 0.03 and box.position.y < bone.y and box.end.y > bone.y - 0.5, "%s cuisse hugs the thigh (%.3f vs %.3f)" % [label, center.x, bone.x])
		elif node.bone_name.begins_with("upperarm"):
			_check(absf(center.x - bone.x) < 0.1 and absf(center.y - bone.y) < 0.08, "%s pauldron sits on the shoulder (%.3f,%.3f vs %.3f,%.3f)" % [label, center.x, center.y, bone.x, bone.y])
		elif node.bone_name.begins_with("lowerarm"):
			var hand := skeleton.get_bone_global_rest(skeleton.find_bone("hand_l" if side > 0.0 else "hand_r")).origin
			_check(box.end.x * side <= hand.x * side + 0.1 or box.position.x * side <= hand.x * side + 0.1, "%s vambrace stops near the wrist" % label)
		elif node.bone_name == "foot_l" or node.bone_name == "foot_r":
			_check(box.position.y > -0.03 and absf(center.x - bone.x) < 0.04, "%s boot sits on the floor under the foot" % label)
	AshArmorKit.clear(skeleton)
	for i in saved.size():
		skeleton.set_bone_rest(i, saved[i])

func _cloth_case(model: SuperheroRigged, variant: StringName) -> void:
	var skeleton := model.skeleton
	var kit := AshArmorKit.apply(skeleton, variant)
	var cloth := kit.get_node_or_null("Cloth") as AshArmorCloth
	_check(cloth != null and not cloth.entries.is_empty(), "%s has swaying cloth pieces" % variant)
	if cloth == null:
		return
	model.animation_player.play("Idle")
	model.animation_player.seek(0.0, true)
	await _frames(2)
	var forward := skeleton.global_transform.basis.z.normalized()
	var peak := 0.0
	var worst_forward := -1.0
	var finite := true
	for step in 90:
		model.position.z += 5.0 / 60.0
		cloth.advance(1.0 / 60.0)
		peak = maxf(peak, cloth.max_offset())
		for entry in cloth.entries:
			finite = finite and entry.offset.is_finite()
	for step in 90:
		cloth.advance(1.0 / 60.0)
		peak = maxf(peak, cloth.max_offset())
		for entry in cloth.entries:
			finite = finite and entry.offset.is_finite()
			var depth := entry.offset.dot(forward)
			if entry.mode == AshArmorKit.SWAY_BACK:
				worst_forward = maxf(worst_forward, depth)
			elif entry.mode == AshArmorKit.SWAY_FRONT:
				worst_forward = maxf(worst_forward, -depth)
	_check(finite, "%s cloth stays finite (no NaN)" % variant)
	_check(peak > 0.03 and peak <= AshArmorCloth.MAX_OFFSET + 0.001, "%s cloth sways while running, bounded (peak %.3f)" % [variant, peak])
	_check(worst_forward <= AshArmorCloth.CLEARANCE + 0.002, "%s cloth never swings into the legs on a stop (%.3f)" % [variant, worst_forward])
	_check(cloth.max_offset() < 0.05, "%s cloth settles after the stop (%.3f)" % [variant, cloth.max_offset()])
	var param: Variant = (cloth.entries[0].instance as MeshInstance3D).get_instance_shader_parameter("sway")
	_check(param is Vector3 and (param as Vector3).is_finite(), "%s publishes the sway uniform" % variant)
	model.position = Vector3.ZERO
	AshArmorKit.clear(skeleton)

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
		for attachment in _attachments(kit):
			var node := attachment as BoneAttachment3D
			_check(node != null and node.get_child_count() == 1, "%s attachment %s has one mesh" % [variant, attachment.name])
			if node == null:
				continue
			bones.append(node.bone_name)
			var instance := node.get_child(0) as MeshInstance3D
			_check(instance.mesh != null and instance.mesh.get_surface_count() >= 1, "%s mesh %s built" % [variant, node.name])
			for surface in instance.mesh.get_surface_count():
				var material := instance.get_surface_override_material(surface) as ShaderMaterial
				_check(material != null, "%s mesh %s surface %d has a kit material" % [variant, node.name, surface])
				materials[material] = true
		for bone in EXPECTED[variant]:
			_check(bones.has(bone), "%s attaches to %s" % [variant, bone])
		_check(materials.size() <= AshArmorKit.KINDS.size(), "%s uses at most %d materials (plate, cloth, leather, accent)" % [variant, AshArmorKit.KINDS.size()])
		_check(materials.size() >= 3, "%s mixes at least three material kinds (%d)" % [variant, materials.size()])
		var cover: Dictionary = AshArmorKit.VARIANTS[variant]["cover"]
		for bone in ["spine_03", "clavicle_l", "upperarm_l", "lowerarm_r", "thigh_l", "calf_r", "foot_l"]:
			_check(float(cover.get(bone, 0.0)) >= 0.9, "%s under-armor covers %s (skin stays on head and hands)" % [variant, bone])
		_check(body.mesh != original_mesh and body.get_surface_override_material(0) is ShaderMaterial, "%s masks the body" % variant)
		# Kit follows bones under Sword_Attack.
		model.animation_player.play("Idle")
		model.animation_player.seek(0.0, true)
		await _frames(3)
		var before: Dictionary = {}
		for attachment in _attachments(kit):
			before[attachment.name] = (attachment as Node3D).global_position
		model.animation_player.play("Sword_Attack")
		model.animation_player.seek(0.35, true)
		await _frames(3)
		var moved := 0
		var tracks := 0
		for attachment in _attachments(kit):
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
		for attachment in _attachments(kit):
			if (attachment as Node3D).global_position.distance_to(before[attachment.name]) > 0.02:
				displaced += 1
		_check(displaced >= 2, "%s kit moves with the Sword_Attack pose (%d moved)" % [variant, displaced])
	var reference := AshArmorKit.fit_info(skeleton)
	_check(reference["valid"] and reference["reference"], "male body is the reference fit")
	_fit_case(skeleton, "hips+15 shoulders+15", 1.15, 1.15)
	_fit_case(skeleton, "hips-15 shoulders-15", 0.85, 0.85)
	_fit_case(skeleton, "hips+15 shoulders-15", 1.15, 0.85)
	await _frames(1)
	for variant in [&"light_hood", &"ragged_cloth"]:
		await _cloth_case(model, variant)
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
