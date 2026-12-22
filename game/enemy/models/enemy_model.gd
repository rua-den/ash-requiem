class_name AshEnemyModel
extends Node3D
## A rigged, outfitted figure (baked/*.scn) that is the visible body of a grunt, elite or caster. Presentation only:
## it builds once (the enemy pool keeps the node), recolours every surface with enemy_model.gdshader
## (the uniform contract the enemy scripts already drive for hit flash, telegraph tint and ash death),
## mounts any extra prop meshes on the hands and runs AshEnemyAnimator from the owner's state.

const SHADER := preload("res://game/enemy/models/enemy_model.gdshader")
const PART_META := &"enemy_model_part"

@export var model: PackedScene
## Extra props mounted on the right and left hand bones. The baked rigs already carry their weapons.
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

var visual: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var animator: AshEnemyAnimator
## [{mat: ShaderMaterial, base: Color}] tinted body and prop surfaces (the enemy's hit-flash targets).
var body_materials: Array = []
## Eye glow materials: dissolved on death, never tinted.
var eye_materials: Array[ShaderMaterial] = []

func _ready() -> void:
	if model == null or visual != null:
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
	_mount(main_hand, "hand_r", main_hand_rotation_degrees)
	_mount(off_hand, "hand_l", off_hand_rotation_degrees)
	_apply_materials(visual)
	animator = AshEnemyAnimator.new()
	animator.name = "Animator"
	animator.clip_set = clip_set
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
