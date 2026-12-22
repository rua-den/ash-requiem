class_name SkeletalCharacterModel
extends Node3D
## A rigged glTF body that replaces the primitive body under Motor/Body. Presentation only:
## it recolours materials, hides the pack's own props, mounts the player's weapon rig on the
## hand bone through a BoneAttachment3D and lets SkeletalAnimator play the clips. It never
## writes combat state.

const SHADER := preload("res://game/characters/models/skeletal_character.gdshader")
const BODY_META := &"skeletal_model"
const ARM_MESHES: Array[String] = ["Motor/ArmRig/UpperArm", "Motor/ArmRig/Forearm/Mesh", "Motor/ArmRig/Forearm/Hand"]
const SWORD_PATH := "Motor/ArmRig/Forearm/Sword"
const OFFHAND_PATH := "Motor/OffhandMount"
## Offhand rigs hang their weapon on this node (the end of a procedural arm chain); it is snapped to the
## left hand bone while the rest of the offhand mount (greaves, orbit blades) stays on the body.
const OFFHAND_HAND := "LHand"
## Procedural left-arm meshes hidden while a rigged body is worn.
const OFFHAND_ARM_MESHES: Array[String] = ["UpperArm", "Mesh"]

@export var model: PackedScene
## Uniform scale; the KayKit rigs are ~1.45 m tall, the capsule is 1.8 m.
@export var model_scale := 1.25
## Multiplies the pack texture so the palette stays dark and ashen.
@export var tint := Color(1, 1, 1, 1)
@export var rim_color := Color(1.0, 0.55, 0.25, 1)
@export var rim_strength := 0.55
## Ember glow added to meshes whose name contains "Eyes".
@export var eye_glow := Color(1.0, 0.5, 0.15, 1)
@export var hand_bone := "handslot.r"
@export var offhand_bone := "handslot.l"
## Where the sword origin (the grip) sits in the hand slot frame, and how it is turned.
## The slot's +Y runs along a held blade; the sword rig's blade runs along its +X.
@export var grip_rotation_degrees := Vector3(0, 0, 90)
@export var grip_position := Vector3(0, -0.2, 0)

var visual: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var hand_attachment: BoneAttachment3D
var offhand_attachment: BoneAttachment3D
var animator: SkeletalAnimator
## Smooth turn and lean of the visual (AshBodyPoise).
var body_poise: AshBodyPoise
## Archery arm pose (IK over the clips); BowRig drives it while the bow is equipped. Null when the rig lacks arm bones.
var bow_pose: SkeletalBowPose
var _player: Node
var _sword: Node3D
var _grip: Transform3D
var _hidden_arm: Array[MeshInstance3D] = []
var _offhand_rig: WeaponRig
var _offhand_hand: Node3D
var _right_palm: Vector3 = Vector3.ZERO
var _left_palm: Vector3 = Vector3.ZERO

func _ready() -> void:
	process_priority = 1000
	if model == null:
		return
	visual = Node3D.new()
	visual.name = "Visual"
	visual.scale = Vector3.ONE * model_scale
	visual.rotation.y = PI  # glTF faces +Z; the game faces -Z
	visual.position.y = -0.9  # feet on the floor under the capsule centre
	add_child(visual)
	var instance := model.instantiate() as Node3D
	visual.add_child(instance)
	_bind_rig(instance)
	if skeleton == null or animation_player == null:
		push_warning("SkeletalCharacterModel: model has no Skeleton3D/AnimationPlayer")
		return
	_hide_props()
	_apply_materials(visual)
	hand_attachment = _attach(hand_bone, "HandRight")
	offhand_attachment = _attach(offhand_bone, "HandLeft")
	_right_palm = SkeletalBowPose.palm_local(skeleton, skeleton.find_bone(hand_bone), "r")
	_left_palm = SkeletalBowPose.palm_local(skeleton, skeleton.find_bone(offhand_bone), "l")
	_grip = Transform3D(Basis.from_euler(grip_rotation_degrees * (PI / 180.0)), grip_position)
	_player = _find_player()
	var body := get_parent()
	if body != null:
		body.set_meta(BODY_META, true)
		if body is Node3D:
			(body as Node3D).rotation = Vector3.ZERO
	if _player != null:
		_sword = _player.get_node_or_null(SWORD_PATH) as Node3D
		for path in ARM_MESHES:
			var mesh := _player.get_node_or_null(path) as MeshInstance3D
			if mesh != null and mesh.visible:
				mesh.visible = false
				_hidden_arm.append(mesh)
	var pose := SkeletalBowPose.new()
	pose.name = "BowPose"
	skeleton.add_child(pose)
	if pose.is_usable():
		bow_pose = pose
	else:
		pose.queue_free()
	animator = _make_animator()
	animator.name = "SkeletalAnimator"
	add_child(animator)
	animator.setup(animation_player, _player)
	if _player != null:
		body_poise = AshBodyPoise.new()
		body_poise.name = "BodyPoise"
		add_child(body_poise)
		body_poise.setup(self, visual, _player)
	# Keep the callback for process-disabled previews. The hand position still follows
	# the skeleton, but rigs with authored wrist poses retain their animation basis.
	skeleton.skeleton_updated.connect(_mount_weapons)

## Finds the skeleton and AnimationPlayer in the instantiated model. Subclasses with clips in a separate file override this.
func _bind_rig(instance: Node3D) -> void:
	skeleton = instance.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer

func _make_animator() -> SkeletalAnimator:
	return SkeletalAnimator.new()

## Applies a skin's per-model settings before the model enters the tree. Base: colour overrides only.
## Subclasses override and call super.
func apply_skin(skin: SkinDef) -> void:
	if skin.tint.a > 0.0:
		tint = skin.tint
	if skin.rim_color.a > 0.0:
		rim_color = skin.rim_color
	if skin.eye_glow.a > 0.0:
		eye_glow = skin.eye_glow

func _exit_tree() -> void:
	for mesh in _hidden_arm:
		if is_instance_valid(mesh):
			mesh.visible = true
	_hidden_arm.clear()
	var body := get_parent()
	if body != null and body.has_meta(BODY_META):
		body.remove_meta(BODY_META)

func _find_player() -> Node:
	var n := get_parent()
	while n != null and not n.has_method("get_state_label"):
		n = n.get_parent()
	return n

func _attach(bone: String, node_name: String) -> BoneAttachment3D:
	if skeleton.find_bone(bone) < 0:
		return null
	var attachment := BoneAttachment3D.new()
	attachment.name = node_name
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	return attachment

## The pack ships swords, shields and crossbows parented to the hand slots; the player's own
## weapon rig replaces them.
func _hide_props() -> void:
	for child in skeleton.get_children():
		if child is BoneAttachment3D and String(child.name).begins_with("handslot"):
			for prop in child.get_children():
				if prop is Node3D:
					(prop as Node3D).visible = false

func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var glow := String(mi.name).contains("Eyes")
		for s in mi.mesh.get_surface_count():
			var base := mi.get_active_material(s) as StandardMaterial3D
			if base == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter("albedo_texture", base.albedo_texture)
			m.set_shader_parameter("tint", Color(1, 1, 1, 1) if glow else tint)
			m.set_shader_parameter("rim_color", rim_color)
			m.set_shader_parameter("rim_strength", rim_strength)
			if glow:
				m.set_shader_parameter("glow", eye_glow * 1.6)
			mi.set_surface_override_material(s, m)
	for c in node.get_children():
		_apply_materials(c)

func _process(_delta: float) -> void:
	_mount_weapons()

## Runs after the skeleton pose and again at the end of the frame: the arm chain the weapon
## rig is parented to is still driven by the legacy clips, so the hand bone has the last word.
func _mount_weapons() -> void:
	if _player == null or not is_instance_valid(_player) or not is_inside_tree() or not _player.is_inside_tree():
		return
	if _sword == null or not is_instance_valid(_sword):
		_sword = _player.get_node_or_null(SWORD_PATH) as Node3D
	if _sword != null and _sword.is_inside_tree() and hand_attachment != null and hand_attachment.is_inside_tree():
		var mounted := _hand_transform(hand_attachment, _grip)
		var rig := _visible_weapon_rig(_sword)
		if rig != null and rig.mounts_at_palm_center() and not _right_palm.is_zero_approx():
			mounted.origin = palm_position(false)
		if animator != null and animator.launcher_weight > 0.001:
			_sword.global_transform = _launcher_grip(mounted, _sword.global_basis.get_scale(), animator.launcher_axis)
		elif is_neutral_carry_pose() and (rig == null or not rig.preserves_authored_grip_basis()):
			var neutral := _sword.global_transform
			neutral.basis = mounted.basis
			neutral.origin = mounted.origin
			_sword.global_transform = neutral
		else:
			_sword.global_position = mounted.origin
	if offhand_attachment == null or not offhand_attachment.is_inside_tree():
		return
	if not is_instance_valid(_offhand_rig) or not _offhand_rig.is_visible_in_tree():
		_offhand_rig = null
		_offhand_hand = null
		_find_offhand_hand()
	if _offhand_hand != null and _offhand_hand.is_inside_tree():
		var off_mounted := _hand_transform(offhand_attachment, _grip)
		if animator != null and animator.launcher_weight > 0.001 and not animator.launcher_off_axis.is_zero_approx():
			_offhand_hand.global_transform = _launcher_grip(off_mounted, _offhand_hand.global_basis.get_scale(), animator.launcher_off_axis)
		elif is_neutral_carry_pose() and (not is_instance_valid(_offhand_rig) or not _offhand_rig.preserves_authored_grip_basis()):
			var off_neutral := _offhand_hand.global_transform
			off_neutral.basis = off_mounted.basis
			off_neutral.origin = off_mounted.origin
			_offhand_hand.global_transform = off_neutral
		else:
			_offhand_hand.global_position = off_mounted.origin

## Rotate at the existing grip pivot. Retain wrist roll and the geometry's imported scale.
func _launcher_grip(grip: Transform3D, gear_scale: Vector3, axis: Vector3) -> Transform3D:
	var base_basis := grip.basis.orthonormalized()
	var target := (skeleton.global_basis * axis).normalized()
	var rotation := Quaternion(base_basis.x, target * signf(gear_scale.x))
	var sway := Quaternion.IDENTITY.slerp(rotation, animator.launcher_weight)
	return Transform3D(Basis(sway) * base_basis * Basis.from_scale(gear_scale), grip.origin)

func _visible_weapon_rig(mount: Node3D) -> WeaponRig:
	for child: Node in mount.get_children():
		if child is WeaponRig and (child as WeaponRig).is_visible_in_tree() and not child.is_queued_for_deletion():
			return child as WeaponRig
	return null

func is_neutral_carry_pose() -> bool:
	if _player == null or not _player.has_method("get_state_label"):
		return true
	return String(_player.call("get_state_label")) in ["idle", "move", "land"]

## Calibrated weapon axis at the wrist, independent of skeleton scale.
func weapon_grip_basis(left: bool) -> Basis:
	var attachment: BoneAttachment3D = offhand_attachment if left else hand_attachment
	var grip := animator.reviewed_weapon_grip(left) if animator != null and animator.has_reviewed_weapon_grip() else _grip
	return _hand_transform(attachment, grip).basis if is_instance_valid(attachment) else Basis.IDENTITY

## Anatomical palm origin for grips whose mesh is authored around a closed fist.
func palm_position(left: bool) -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var attachment: BoneAttachment3D = offhand_attachment if left else hand_attachment
	if not is_instance_valid(attachment) or not attachment.is_inside_tree():
		return global_position
	var palm_local: Vector3 = _left_palm if left else _right_palm
	if animator != null and animator.has_reviewed_weapon_grip():
		palm_local = animator.reviewed_weapon_grip(left).origin
	return attachment.global_transform * palm_local

## Extra wearable anchors read the final pose after skeleton modifiers.
func wearable_attachment(bone: String) -> BoneAttachment3D:
	var attachment_name: String = "Wearable_" + bone
	var anchor := skeleton.get_node_or_null(attachment_name) as BoneAttachment3D
	return anchor if anchor != null else _attach(bone, attachment_name)

func _find_offhand_hand() -> void:
	var off := _player.get_node_or_null(OFFHAND_PATH) as Node3D
	if off == null:
		return
	for child: Node in off.get_children():
		if child is WeaponRig and (child as WeaponRig).is_visible_in_tree():
			_offhand_rig = child as WeaponRig
			break
	if _offhand_rig == null:
		return
	_offhand_hand = _offhand_rig.find_child(OFFHAND_HAND, true, false) as Node3D
	for arm in _offhand_rig.find_children("*", "MeshInstance3D", true, false):
		var mesh := arm as MeshInstance3D
		var parent := String(mesh.get_parent().name)
		if mesh.visible and OFFHAND_ARM_MESHES.has(String(mesh.name)) and (parent == "LArm" or parent == "LFore"):
			mesh.visible = false

static func _hand_transform(attachment: Node3D, grip: Transform3D) -> Transform3D:
	var t := attachment.global_transform
	t.basis = t.basis.orthonormalized()  # keep the weapon at its native size
	return t * grip
