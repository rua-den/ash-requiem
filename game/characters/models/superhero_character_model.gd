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
## Which Quaternius body the scene wears: &"male" (warden_rigged.tscn) or &"female" (female_rigged.tscn). Informational
## and validated against SkinDef.body; the body mesh itself is the scene's `model`.
@export var body := &"male"
var armor: Node3D

func _ready() -> void:
	super._ready()
	_apply_armor()

func apply_skin(skin: SkinDef) -> void:
	super.apply_skin(skin)
	armor_variant = skin.armor_variant
	armor_palette = skin.armor_palette

func _bind_rig(instance: Node3D) -> void:
	skeleton = instance.find_child("Skeleton3D", true, false) as Skeleton3D
	_strip_custom_channels(skeleton)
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

## The female body carries extra authoring UV/colour sets that the importer stores as custom vertex channels
## (CUSTOM0..3). Mesh rebuilds (AshArmorKit's body cover mask) cannot round-trip those, so rebuild each such
## surface without them; the game never reads them. Meshes without custom channels are left untouched.
static func _strip_custom_channels(sk: Skeleton3D) -> void:
	if sk == null:
		return
	for child in sk.get_children():
		var mi := child as MeshInstance3D
		var source := mi.mesh as ArrayMesh if mi != null else null
		if source == null:
			continue
		var needs_rebuild := false
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			for channel in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				if arrays[channel] != null:
					needs_rebuild = true
		if not needs_rebuild:
			continue
		var rebuilt := ArrayMesh.new()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			for channel in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				arrays[channel] = null
			rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays)
			rebuilt.surface_set_material(surface, source.surface_get_material(surface))
		rebuilt.custom_aabb = source.get_aabb()
		mi.mesh = rebuilt
