class_name SkinDef
extends Resource
## Data sheet for one look (model + armour variant + palette). Independent of the class: a CharacterDef lists the
## skin ids it offers. Pure data; SkinRegistry builds the model.

const FAMILY_KAYKIT := &"kaykit"
const FAMILY_QUATERNIUS := &"quaternius"
const BODY_MALE := &"male"
const BODY_FEMALE := &"female"

@export var id: StringName = &""
@export var display_name := ""
@export var description := ""
## FAMILY_KAYKIT (chibi skeleton/knight rigs, SkeletalAnimator) or FAMILY_QUATERNIUS (realistic body, SuperheroAnimator).
@export var model_family: StringName = FAMILY_QUATERNIUS
@export var model_scene: PackedScene
## Quaternius only: which body the scene builds, BODY_MALE or BODY_FEMALE (checked against the scene by SkinRegistry.validate).
@export var body: StringName = BODY_MALE
## Quaternius only: AshArmorKit variant and optional palette override (see AshArmorKit.apply).
@export var armor_variant: StringName = &"heavy_plate"
@export var armor_palette: Dictionary = {}
## Material tint / rim / eye glow overrides; alpha 0 keeps the scene's own value.
@export var tint := Color(0, 0, 0, 0)
@export var rim_color := Color(0, 0, 0, 0)
@export var eye_glow := Color(0, 0, 0, 0)
## Swatches for the select screen (primary, secondary, accent).
@export var swatches: PackedColorArray = PackedColorArray()
@export var unlocked_by_default := true
## Heavy files the model loads in its `_ready` (big glTF). SkinRegistry.preload_async streams them on a worker thread
## at menu start so no menu click or preview waits on the disk read. Plain resources only (no scripts).
@export var preload_paths: PackedStringArray = PackedStringArray()
