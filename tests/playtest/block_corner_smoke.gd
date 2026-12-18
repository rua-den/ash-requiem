extends SceneTree

const CORNER := preload("res://game/env/block_corner/block_corner.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var corner: Node3D = CORNER.instantiate() as Node3D
	root.add_child(corner)
	var batch: Array[Node] = corner.find_children("*", "MultiMeshInstance3D", false, false)
	var tiles: int = 0
	for node: Node in batch:
		var paving: MultiMeshInstance3D = node as MultiMeshInstance3D
		tiles += paving.multimesh.instance_count
	var colliders: int = corner.find_children("*", "CollisionObject3D", true, false).size()
	corner.hide()
	var has_visible_geometry: bool = false
	for node: Node in corner.find_children("*", "GeometryInstance3D", true, false):
		has_visible_geometry = has_visible_geometry or (node as GeometryInstance3D).is_visible_in_tree()
	var passed: bool = tiles == 576 and colliders == 0 and not has_visible_geometry
	print("block_corner_smoke tiles=%d colliders=%d visible_after_hide=%s" % [tiles, colliders, has_visible_geometry])
	quit(0 if passed else 1)
