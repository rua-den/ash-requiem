class_name WeaponRig
extends Node3D
## Base for every rig scene root. Subclasses override the hooks they need.

@export var trail_base: NodePath
@export var trail_tip: NodePath
@export var trail_base_2: NodePath
@export var trail_tip_2: NodePath

func on_equipped(_player: Node) -> void:
	pass

func on_unequipped() -> void:
	pass

func on_action(_action_id: StringName, _phase: String, _elapsed: float) -> void:
	pass

func on_hit(_event: Dictionary) -> void:
	pass

func on_charge(_level: int, _ratio: float) -> void:
	pass

func on_issen(_kind: String) -> void:
	pass
