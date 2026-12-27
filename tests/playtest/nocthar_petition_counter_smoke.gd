extends SmokeBase
## A new optional read does not own the encounter, a seal or any file. Full input route separately
## proves reaching and inspecting the actual prop with and without the existing note.
const Counter := preload("res://game/campaign/nocthar/art/petition_counter.gd")
const Story := preload("res://game/campaign/nocthar/story/nocthar_story.gd")

func _run() -> void:
	var hall := Node3D.new()
	root.add_child(hall)
	var docket: Node3D = Counter.make(hall)
	await process_frame
	_check(docket.position == Counter.POINT and docket.find_children("*","MeshInstance3D",true,false).size() > 0
		and docket.find_children("*","CollisionObject3D",true,false).is_empty(), "counter has physical art but no target/gate/collider")
	var at: Vector3 = Counter.POINT + Vector3(1.0,0.9,0.0)
	_check(Counter.offered(2,false,false,at), "ordinary approach from the aisle offers the reading")
	for wrong: int in [0,1,3,4]:
		_check(not Counter.offered(wrong,false,false,at), "cannot read outside the quiet gallery")
	_check(not Counter.offered(2,true,false,at) and not Counter.offered(2,false,true,at)
		and not Counter.offered(2,false,false,Vector3(0,0.9,-23.60)),
		"active hazard, duplicate reading, and central route do not offer it")
	_check(Story.lines(&"docket").size() == 2 and Story.lines(&"docket_with_note").size() == 2
		and "truce date" in Story.lines(&"docket_with_note")[0].text, "both optional copies convey the marked routes")
	hall.free()
	_finish("NOCTHAR_PETITION_COUNTER_SMOKE")
