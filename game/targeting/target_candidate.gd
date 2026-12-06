class_name AshTargetCandidate
extends Node3D

@export var stable_id: int = 0
@export var alive := true
@export var enabled := true

func is_targetable() -> bool:
	return stable_id > 0 and alive and enabled and is_inside_tree() and global_position.is_finite()
