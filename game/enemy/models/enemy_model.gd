class_name AshEnemyModel
extends Node3D
## A rigged figure (a baked human outfit rig in baked/, or a KayKit skeleton) that is the visible body of an enemy.
## Presentation only:
## it builds once (the enemy pool keeps the node; AshEnemyMeshMerge folds a skeleton's parts into one mesh),
## recolours every surface with enemy_model.gdshader
## (the uniform contract the enemy scripts already drive for hit flash, telegraph tint and ash death),
## mounts any extra prop meshes on the hands and runs AshEnemyAnimator from the owner's state.

const SHADER := preload("res://game/enemy/models/enemy_model.gdshader")
const PART_META := &"enemy_model_part"

@export var model: PackedScene
## Extra props mounted on the right and left hand bones (null = bare hand). The baked rigs already carry theirs.
@export var main_hand: PackedScene
@export var off_hand: PackedScene
@export var main_hand_rotation_degrees := Vector3.ZERO
@export var off_hand_rotation_degrees := Vector3.ZERO
@export var model_scale := 1.2
## Multiplies the outfit texture: darkens and recolours it.
@export var tint := Color(0.62, 0.6, 0.58, 1)
@export var rim_color := Color(1.0, 0.45, 0.2, 1)
@export var rim_strength := 0.5
## Higher keeps the rim to the silhouette's edge.
@export var rim_power := 2.6
## Greys the outfit texture before the tint; skin and eyes keep their colour.
@export_range(0.0, 1.0) var desaturation := 0.0
@export var eye_color := Color(1.0, 0.35, 0.1, 1)
@export var eye_energy := 4.0
## Clip set the animator uses: "melee", "shield" (bashes with the off hand),
## "assassin" (lunge slash) or "caster".
@export var clip_set := &"melee"
## Optional variety: each body built under the same parent takes the next look in turn, which then replaces
## model, props, tint, desaturation, eye colour and scale above.
@export var looks: AshEnemyLookSet
## Size of a skeleton's head (skull, jaw, eyes and headgear) about the neck, kept as a trial knob for the owner's
## choice. 1.0 ships.
@export_range(0.4, 1.0) var head_scale := 1.0:
	set(value):
		head_scale = value
		_size_head()

## The look this body wears (null when `looks` is unset).
var look: AshEnemyLook
## Rig family, an AshEnemyAnimator.RIGS key, read from the skeleton.
var rig := AshEnemyAnimator.RIG_UAL

var visual: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var animator: AshEnemyAnimator
## [{mat: ShaderMaterial, base: Color}] tinted body and prop surfaces (the enemy's hit-flash targets).
var body_materials: Array = []
## Eye glow materials: dissolved on death, never tinted.
var eye_materials: Array[ShaderMaterial] = []
## The model's own Skin, shared by every body of this model; a resized head wears a copy.
var _source_skin: Skin

func _ready() -> void:
	if visual != null:
		return
	_wear_next_look()
	if model == null:
		return
	visual = Node3D.new()
	visual.name = "Visual"
	visual.scale = Vector3.ONE * model_scale
	visual.rotation.y = PI # glTF faces +Z; the game faces -Z
	add_child(visual)
	var instance := model.instantiate() as Node3D
	visual.add_child(instance)
	skeleton = instance.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if skeleton == null or animation_player == null:
		push_warning("AshEnemyModel: model has no Skeleton3D/AnimationPlayer")
		return
	if skeleton.find_bone("handslot.r") >= 0:
		rig = AshEnemyAnimator.RIG_KAYKIT
	_hide_parts(instance)
	var bones: Dictionary = AshEnemyAnimator.RIGS[rig]
	_mount(main_hand, bones["main_bone"], main_hand_rotation_degrees)
	_mount(off_hand, bones["off_bone"], off_hand_rotation_degrees)
	if rig == AshEnemyAnimator.RIG_KAYKIT:
		var hidden := look.hidden_parts if look != null else PackedStringArray()
		var borrowed := _borrow_parts()
		AshEnemyMeshMerge.merge_body(skeleton, str([model.resource_path, hidden, main_hand.resource_path if main_hand != null else "",
			main_hand_rotation_degrees, off_hand.resource_path if off_hand != null else "", off_hand_rotation_degrees, borrowed]))
		if not is_equal_approx(head_scale, 1.0):
			_size_head()
	_apply_materials(visual)
	animator = AshEnemyAnimator.new()
	animator.name = "Animator"
	animator.clip_set = clip_set
	animator.rig = rig
	add_child(animator)
	animator.setup(animation_player, _find_owner())

## True for a mesh built by an AshEnemyModel (the enemy scripts leave those materials alone).
static func owns(mi: MeshInstance3D) -> bool:
	return mi.has_meta(PART_META)

## Adds this model's tinted surfaces to the enemy's hit-flash list and every surface to its dissolve list.
func register_materials(tinted: Array, all: Array) -> void:
	for e in body_materials:
		tinted.append(e)
		all.append(e["mat"])
	for m in eye_materials:
		all.append(m)

## Back to the rest pose for a pooled enemy that is about to be reused.
func reset_pose() -> void:
	if animator != null:
		animator.reset()

## Picks by build order, counted on the enemy's parent: a fresh arena repeats the same sequence, and a pooled
## body keeps its look for good (no rebuilding on reuse). A model with no enemy above it takes the first look.
func _wear_next_look() -> void:
	if looks == null or looks.looks.is_empty():
		return
	var index := 0
	var enemy := _find_owner()
	if enemy != null and enemy.get_parent() != null:
		var parent := enemy.get_parent()
		var counts: Dictionary = parent.get_meta(&"enemy_look_counts", {})
		index = counts.get(looks.resource_path, 0)
		counts[looks.resource_path] = index + 1
		parent.set_meta(&"enemy_look_counts", counts)
	look = looks.looks[index % looks.looks.size()]
	model = look.model
	main_hand = look.main_hand
	off_hand = look.off_hand
	tint = look.tint
	eye_color = look.eye_color
	model_scale = look.model_scale
	desaturation = look.desaturation

## Puts `head_scale` on a built skeleton body: the merged body and the separate eyes share one Skin.
func _size_head() -> void:
	if skeleton == null or rig != AshEnemyAnimator.RIG_KAYKIT:
		return
	var body := skeleton.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	if _source_skin == null:
		_source_skin = body.skin
	var skin := _source_skin
	if not is_equal_approx(head_scale, 1.0):
		skin = AshEnemyMeshMerge.scaled_skin(_source_skin, skeleton, &"head", head_scale)
	for node in skeleton.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).skin = skin

## Mounts the parts the look takes from another figure, each on the bone it hangs on there, with a material of their
## own that carries their colours through the merge. Returns what identifies them in the merged mesh's key.
func _borrow_parts() -> Array:
	if look == null or look.parts_from == null:
		return []
	var donor := look.parts_from.instantiate()
	for part in look.borrowed_parts:
		var source := donor.find_child(part, true, false) as MeshInstance3D
		var from := source.get_parent() as BoneAttachment3D if source != null else null
		if from == null or skeleton.find_bone(from.bone_name) < 0:
			push_warning("AshEnemyModel: no part '%s' to borrow" % part)
			continue
		var copy := source.duplicate() as MeshInstance3D
		for s in copy.mesh.get_surface_count():
			var own := copy.get_active_material(s).duplicate() as StandardMaterial3D
			own.albedo_color = look.borrowed_tint
			own.set_meta(&"own_tint", true)
			own.set_meta(&"own_desaturation", look.borrowed_desaturation)
			copy.set_surface_override_material(s, own)
		if from.bone_name.begins_with("handslot"):
			copy.scale *= look.borrowed_weapon_scale
		var attachment := BoneAttachment3D.new()
		attachment.name = "Borrowed_" + part
		attachment.bone_name = from.bone_name
		skeleton.add_child(attachment)
		attachment.add_child(copy)
	donor.free()
	return [look.parts_from.resource_path, look.borrowed_parts, look.borrowed_tint, look.borrowed_desaturation, look.borrowed_weapon_scale]

## Drops the body meshes the look does without (hood, cape, hat), before materials are built.
func _hide_parts(instance: Node) -> void:
	if look == null:
		return
	for part in look.hidden_parts:
		for mesh in instance.find_children("*_" + part, "MeshInstance3D", true, false):
			mesh.free()

func _find_owner() -> Node:
	var n := get_parent()
	while n != null and not n.has_method("presentation_info"):
		n = n.get_parent()
	return n

func _mount(prop: PackedScene, bone: String, rot_deg: Vector3) -> void:
	if prop == null or skeleton.find_bone(bone) < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Mount_" + bone.replace(".", "_")
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var node := prop.instantiate() as Node3D
	node.rotation = rot_deg * (PI / 180.0)
	attachment.add_child(node)
	if node.get_script() != null:
		AshEnemyMeshMerge.merge_static(node, prop.resource_path)

func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.set_meta(PART_META, true)
		var glow := String(mi.name).contains("Eyes")
		if glow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var base := mi.get_active_material(s) as StandardMaterial3D
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter(&"seed", randf() * 40.0)
			m.set_shader_parameter(&"rim_color", Vector3(rim_color.r, rim_color.g, rim_color.b))
			m.set_shader_parameter(&"rim_strength", rim_strength)
			m.set_shader_parameter(&"rim_power", rim_power)
			var surface_tint := tint
			if base != null:
				if base.has_meta(&"own_tint"):
					surface_tint = base.albedo_color
					m.set_shader_parameter(&"desaturate", float(base.get_meta(&"own_desaturation", 0.0)))
				else:
					m.set_shader_parameter(&"desaturate", desaturation)
				m.set_shader_parameter(&"albedo_texture", base.albedo_texture)
			if glow:
				m.set_shader_parameter(&"albedo", Color(0, 0, 0, 1))
				m.set_shader_parameter(&"base_emission", eye_color)
				m.set_shader_parameter(&"base_energy", eye_energy)
				m.set_shader_parameter(&"fill", 0.0)
				m.set_shader_parameter(&"rim_strength", 0.0)
				eye_materials.append(m)
			else:
				m.set_shader_parameter(&"albedo", surface_tint)
				m.set_shader_parameter(&"rest_albedo", surface_tint)
				body_materials.append({"mat": m, "base": surface_tint})
			mi.set_surface_override_material(s, m)
	for c in node.get_children():
		_apply_materials(c)
