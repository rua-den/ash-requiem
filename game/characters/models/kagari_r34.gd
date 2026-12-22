class_name KagariR34Model
extends SuperheroCharacterModel
## The R34 glTF includes its costume, textured materials, cape morphs and UAL clips.

const MODEL_PATH := "res://game/characters/models/kagari_r34/motion.gltf"
const SKIN_ID := &"kagari_r34"

## Kept for the process lifetime: nothing else references the glTF, so a plain load() would be freed again.
static var _scene: PackedScene

## Loads the ~70 MB glTF once. The loading screen calls this so the cost lands behind its progress bar.
static func preload_assets() -> void:
	if _scene != null:
		return
	var started := Time.get_ticks_usec()
	_scene = load(MODEL_PATH) as PackedScene
	PlaytestLogger.note_model_load("kagari_r34", float(Time.get_ticks_usec() - started) / 1000.0)

func _ready() -> void:
	# The roster loads all SkinDef scenes. Delay the large model until R34 is displayed.
	preload_assets()
	model = _scene
	super._ready()

func _bind_rig(instance: Node3D) -> void:
	skeleton = instance.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		return
	# Each preview and live player installs its own chain clips and loop flags.
	# Keep the imported player's root so mesh morph tracks still resolve.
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

func _make_animator() -> SkeletalAnimator:
	var result := KagariR34Animator.new()
	result.phase_locked_lab_motion = true
	return result

func _apply_materials(_node: Node) -> void:
	# Keep the authored normal maps, roughness and metal finishes.
	pass

func _apply_armor() -> void:
	# The cloak, gloves and boots are already skinned to this rig.
	pass

## Motion Studio authors its single-sword pose along hand-local +X. The common
## R34 grip remains unchanged for other props; Vesper keeps its fixed Studio
## frame from ready through attack so the sword cannot roll inside the hand.
const STUDIO_VESPER_GRIP := Vector3(0.0, 0.09, 0.01)

func _uses_studio_vesper_socket(left: bool) -> bool:
	if left or not is_instance_valid(_sword):
		return false
	var rig := _visible_weapon_rig(_sword)
	return rig != null and rig.requests_authored_hand_socket()

func weapon_grip_basis(left: bool) -> Basis:
	if _uses_studio_vesper_socket(left) and is_instance_valid(hand_attachment):
		return hand_attachment.global_basis.orthonormalized()
	return super.weapon_grip_basis(left)

func palm_position(left: bool) -> Vector3:
	if _uses_studio_vesper_socket(left) and is_instance_valid(hand_attachment) and hand_attachment.is_inside_tree():
		return hand_attachment.global_transform * STUDIO_VESPER_GRIP
	return super.palm_position(left)
