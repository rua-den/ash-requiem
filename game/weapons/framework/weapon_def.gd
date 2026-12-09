class_name WeaponDef
extends Resource
## Data definition of one equippable weapon. Contract copy: the framework owner's version wins at merge.

@export var id: StringName = &""
@export var display_name: String = ""
@export var element: StringName = &"none"
@export var icon: Texture2D
@export var actions: Array[CombatAction] = []
@export var animation_library: AnimationLibrary
@export var opener_id: StringName = &""
@export var neutral_heavy_id: StringName = &""
@export var dash_action_id: StringName = &""
@export var light_chain: Array[StringName] = []
@export var heavy_by_step: Array[StringName] = []
@export var reach_profiles: Dictionary = {}
@export var charge_action_id: StringName = &""
@export var charge_release_ids: Array[StringName] = []
@export var charge_level_ticks: PackedInt32Array = PackedInt32Array()
@export var grapple_action_ids: Array[StringName] = []
@export var grapple_zip_ticks: int = 10
@export var issen_true_payload: Dictionary = {}
@export var issen_deflect_payload: Dictionary = {}
@export var issen_range_m: float = 3.5
@export var deflect_mode: StringName = &"issen"
@export var deflect_counter_action_id: StringName = &""
@export var perfect_guard_ticks: int = 12
@export var guard_chip: float = 0.0
@export var guard_walk_factor: float = 0.35
@export var rig_scene: PackedScene
@export var offhand_rig_scene: PackedScene
@export var pose_overrides: Dictionary = {}
@export var trail: WeaponTrailStyle
