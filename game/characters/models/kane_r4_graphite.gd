class_name KaneR4GraphiteModel
extends SuperheroCharacterModel
## The optional Asset Lab JawPinned skin keeps the original R4 slot and resource paths for compatibility.
const MODEL_PATH := "res://game/characters/models/kane_r4/ash_side_graphite.gltf"
const HELMET_SCENE := preload("res://game/characters/models/kane_r4/jaw_pinned_helmet.glb")
const HELMET_HEAD_MESHES := ["Kane_Face", "Kane_Brows", "Kane_Hair", "Kane_Strands", "Kane_Wisps"]
const LIP_SHADER := preload("res://game/characters/models/kane_r4/jaw_lip_matte.gdshader")
const LIP_WEIGHT := preload("res://game/characters/models/kane_r4/jaw_lip_weight.png")

func _ready() -> void:
	model = load(MODEL_PATH) as PackedScene
	super._ready()

func _make_animator() -> SkeletalAnimator:
	var result := preload("res://game/weapons/twin_blades/kane_twin_animator.gd").new()
	result.phase_locked_lab_motion = true
	return result

func _bind_rig(instance: Node3D) -> void:
	skeleton = instance.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		return
	# Keep imported track paths. Per-instance library names match the existing combat animator.
	var source := animation_player.get_animation_library(&"")
	var library := AnimationLibrary.new()
	for clip in source.get_animation_list():
		var key := String(clip).trim_suffix("_Loop")
		var animation := source.get_animation(clip)
		if SuperheroAnimator.S_LOOPED.has(key):
			animation = animation.duplicate() as Animation
		library.add_animation(key, animation)
	animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(&"", library)

func _apply_materials(node: Node) -> void:
	# A single-pose-independent pass on JawPinned's skin surface. Both Character Select
	# viewports and the equipped player instantiate this same model adapter.
	var face := node.find_child("Kane_Face", true, false) as MeshInstance3D
	if face == null or face.mesh == null or face.mesh.get_surface_count() == 0:
		return
	_wear_authored_helmet(face)
	var source := face.get_active_material(0) as StandardMaterial3D
	if source == null or source.resource_name != "Kane_Skin" or face.material_overlay != null:
		return
	var lip := ShaderMaterial.new()
	lip.shader = LIP_SHADER
	lip.set_shader_parameter("face_albedo", source.albedo_texture)
	lip.set_shader_parameter("face_emission", source.emission_texture)
	lip.set_shader_parameter("face_tint", source.albedo_color)
	lip.set_shader_parameter("emission_tint", source.emission)
	lip.set_shader_parameter("lip_weight_map", LIP_WEIGHT)
	# Keep the original material RID on every surface: swapping even an identical
	# material can reorder coplanar glints. Eyes and glints have disjoint UV charts
	# from the lip mask; the overlay discards their pixels rather than tinting them.
	face.material_overlay = lip

## Follow the Asset Lab helmet rig: use only its skinned mesh and retain the live
## host's skeleton, pose, clips, morphs and weapon sockets.
func _wear_authored_helmet(face: MeshInstance3D) -> void:
	if face.skin == null or face.get_parent() != skeleton:
		return
	var head_meshes: Array[MeshInstance3D] = []
	for part in HELMET_HEAD_MESHES:
		var mesh := skeleton.get_node_or_null(NodePath(part)) as MeshInstance3D
		if mesh == null:
			return
		head_meshes.append(mesh)
	var donor := HELMET_SCENE.instantiate()
	var helmet := donor.find_child("Kane_Helmet", true, false) as MeshInstance3D
	if helmet == null or not _matching_skin_binds(helmet.skin, face.skin):
		donor.free()
		push_warning("JawPinned helmet not attached: its skin bind table did not match the face.")
		return
	helmet.get_parent().remove_child(helmet)
	donor.free()
	helmet.skin = face.skin
	helmet.skeleton = NodePath("..")
	skeleton.add_child(helmet)
	helmet.show()
	for mesh in head_meshes:
		mesh.hide()

static func _matching_skin_binds(donor: Skin, host: Skin) -> bool:
	if donor == null or host == null or donor.get_bind_count() != host.get_bind_count():
		return false
	for i in host.get_bind_count():
		if donor.get_bind_name(i) != host.get_bind_name(i) or not donor.get_bind_pose(i).is_equal_approx(host.get_bind_pose(i)):
			return false
	return true

func _apply_armor() -> void:
	pass # This model already wears rigged plate and boots.
