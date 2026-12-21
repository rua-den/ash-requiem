class_name KaneR4GraphiteModel
extends SuperheroCharacterModel
## The optional Asset Lab JawPinned skin keeps the original R4 slot and resource paths for compatibility.
const MODEL_PATH := "res://game/characters/models/kane_r4/ash_side_graphite.gltf"

func _ready() -> void:
	model = load(MODEL_PATH) as PackedScene
	super._ready()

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

func _apply_materials(_node: Node) -> void:
	pass # Keep JawPinned’s authored vertex colours, PBR textures and skin tones.

func _apply_armor() -> void:
	pass # This model already wears rigged plate and boots.
