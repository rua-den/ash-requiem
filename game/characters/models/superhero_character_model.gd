class_name SuperheroCharacterModel
extends SkeletalCharacterModel
## The Quaternius Superhero body (CC0) as a playable skeletal model. The body glTF has no animations, so the UAL1
## Standard clips (same 65-bone skeleton, no retargeting) are copied into an AnimationPlayer on load, with the
## "_Loop" suffix stripped from clip names. Weapons mount on hand_r / hand_l through the shared SkeletalCharacterModel
## path; SuperheroAnimator plays the clips; SkeletalBowPose auto-detects the UE bone names for archery.
## The armour kit (AshArmorKit, optional) is applied to the skeleton when the script is present.

const BODY := preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const CLIPS := preload("res://game/characters/models/third_party/quaternius_superhero/UAL1_Standard.glb")
const ARMOR_KIT_PATH := "res://game/characters/models/quaternius_armor/armor_kit.gd"

@export var armor_variant := &"heavy_plate"
## Optional AshArmorKit palette override (see AshArmorKit.apply). Set by SkinRegistry before the model enters the tree.
@export var armor_palette: Dictionary = {}
var armor: Node3D

func _ready() -> void:
	super._ready()
	_apply_armor()

func _bind_rig(instance: Node3D) -> void:
	skeleton = instance.find_child("Skeleton3D", true, false) as Skeleton3D
	var donor := CLIPS.instantiate()
	var source := donor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animation_player = AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	instance.add_child(animation_player)
	animation_player.root_node = animation_player.get_path_to(instance)
	var library := AnimationLibrary.new()
	for clip in source.get_animation_list():
		var name := String(clip).trim_suffix("_Loop")
		library.add_animation(name, source.get_animation(clip).duplicate() as Animation)
	animation_player.add_animation_library("", library)
	donor.free()

func _make_animator() -> SkeletalAnimator:
	return SuperheroAnimator.new()

func _apply_armor() -> void:
	if skeleton == null or not ResourceLoader.exists(ARMOR_KIT_PATH):
		return
	var kit: Script = load(ARMOR_KIT_PATH)
	if kit != null and kit.has_method("apply"):
		armor = kit.call("apply", skeleton, armor_variant, armor_palette) as Node3D
