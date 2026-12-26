extends SmokeBase
## Real hammer rig; the costume's contract is read-only. Separately exercise the foundry's draw budget.
const Look := preload("res://game/campaign/bragor/art/bragor_look.gd")
const Foundry := preload("res://game/campaign/bragor/art/foundry_look.gd")
const HAMMER := preload("res://game/campaign/veyr/logic/heavy.tscn")

func _run() -> void:
	var layout := Node3D.new()
	root.add_child(layout)
	Foundry.dress(layout)
	Foundry.dress(layout)
	var set_piece := layout.get_node_or_null("FoundryDressing") as Node3D
	_check(set_piece != null and layout.get_child_count() == 1, "one dressing, even if the client builds it twice")
	var meshes := set_piece.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() > 0 and meshes.size() <= 10, "large foundry art is batched (%d meshes)" % meshes.size())
	_check(set_piece.find_children("*", "CollisionObject3D", true, false).is_empty(), "scenery adds no simulation bodies")
	var boss := HAMMER.instantiate() as AshElite
	root.add_child(boss)
	boss.set_physics_process(false)
	var hits: int = boss.receiver.hit_count
	var hp: float = boss.receiver.health
	var state: AshGrunt.State = boss.state
	Look.dress(boss)
	Look.dress(boss)
	var mount := boss.model.skeleton.find_children("BragorMount_*", "BoneAttachment3D", false, false)
	_check(mount.size() == 4, "three articulated shells and helm, no duplicated attachments")
	for remaining: int in [3, 2, 1, 0, 3]:
		Look.plates(boss, remaining)
		for open: bool in [true, false]:
			Look.opening(boss, open)
			var visible_shells := 0
			var visible_joints := 0
			for shell: Node3D in boss.find_children("BellPlate*", "Node3D", true, false):
				visible_shells += int(shell.visible)
			for joint: Node3D in boss.find_children("OpenSeam*", "Node3D", true, false):
				visible_joints += int(joint.visible)
				if joint.visible:
					_check(String(joint.name) == "OpenSeam%d" % remaining, "cue points to next removable piece")
			_check(visible_shells == remaining and visible_joints == int(open and remaining > 0),
				"%d armor; open=%s; %d visible seam cues" % [remaining, open, visible_joints])
	_check(boss.state == state and boss.receiver.hit_count == hits and boss.receiver.health == hp,
		"rendering leaves health, hits and the enemy state unchanged")
	_finish("BRAGOR_ART")
