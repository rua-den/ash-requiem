extends SmokeBase
## Render-contract checks only. A separate input journey must prove that the caller uses real punish windows.
const Look := preload("res://game/campaign/nerissa/art/nerissa_look.gd")
const Lake := preload("res://game/campaign/nerissa/art/lake_look.gd")
const ELITE := preload("res://game/enemy/elite.tscn")

func _run() -> void:
	var shore := Node3D.new()
	root.add_child(shore)
	Lake.dress(shore)
	Lake.dress(shore)
	var scenery := shore.get_node("DrownedShoreArt") as Node3D
	_check(shore.get_child_count()==1 and scenery.find_children("*","CollisionObject3D",true,false).is_empty(), "one lake, no cosmetic collision")
	var count := scenery.find_children("*","MeshInstance3D",true,false).size()
	_check(count>=2 and count<=12, "%d meshes cover the whole mirrored lake" % count)
	var body := ELITE.instantiate() as AshElite
	root.add_child(body)
	body.set_physics_process(false)
	var hp := body.receiver.health
	var before := body.state
	Look.dress(body)
	Look.dress(body)
	var left := body.find_child("PorcelainLeft",true,false) as Node3D
	var right := body.find_child("PorcelainRight",true,false) as Node3D
	_check(left != null and right != null and left.get_parent()==right.get_parent(), "two true head-bone mask pieces")
	var gap := 0.0
	for open: bool in [true,false,true,false]:
		Look.set_exposed(body,open)
		gap = right.position.x-left.position.x
		_check(gap>0.07 if open else is_zero_approx(gap),"mask gap follows actual caller %s (%s)" % [open,gap])
	_check(body.state==before and is_equal_approx(body.receiver.health,hp),"costume and exposure don't change state or HP")
	_finish("NERISSA_ART")
