extends SmokeBase
## Pure art/affordance only. Independent native physical input proves actual
## room quietness, subtitle delivery and unchanged mandatory progression.
const Witness := preload("res://game/campaign/bragor/art/forge_witness.gd")
const Floor := preload("res://game/campaign/bragor/route/foundry_floor.gd")
const Story := preload("res://game/campaign/bragor/story/bragor_story.gd")

func _run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var tray := Witness.make(scene)
	await process_frame
	_check(tray.position == Witness.POINT and Witness.make(scene) == tray,
		"one fixed reject tray per foundry layout")
	_check(tray.find_children("*","CollisionObject3D",true,false).is_empty()
		and tray.find_children("*","Light3D",true,false).is_empty()
		and tray.find_children("*","Label3D",true,false).is_empty(),
		"existing workbench art only, no new collider, cue or glow")
	var parts := tray.find_children("*","MeshInstance3D",true,false)
	_check(not parts.is_empty(), "real batched tray and plate geometry")
	for part: Node in parts:
		var mesh := part as MeshInstance3D
		var lo := Vector3(INF,INF,INF)
		var hi := Vector3(-INF,-INF,-INF)
		var count := 0
		for surface: int in mesh.mesh.get_surface_count():
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for point: Vector3 in vertices:
				var at := mesh.global_transform * point
				lo = Vector3(minf(lo.x,at.x),minf(lo.y,at.y),minf(lo.z,at.z))
				hi = Vector3(maxf(hi.x,at.x),maxf(hi.y,at.y),maxf(hi.z,at.z))
				count += 1
		print("FORGE_WITNESS_BOUNDS ",mesh.name," vertices=",count," min=",lo," max=",hi)
		_check(count > 0 and lo.x >= -6.68 and hi.x <= -5.15
			and lo.z >= -29.95 and hi.z <= -29.0 and lo.y >= 1.41 and hi.y <= 1.82,
			"actual transformed vertices fit the existing rear bank surface")
		var bank: Vector3 = Floor.BANK_CENTERS[1]
		var half: Vector3 = Floor.BANK_SIZE * 0.5
		_check(lo.x >= bank.x - half.x and hi.x <= bank.x + half.x
			and lo.z >= bank.z - half.z and hi.z <= bank.z + half.z
			and lo.y >= bank.y + half.y,
			"tray stays entirely above the existing blocking solid")
	var approach := Vector3(-5.95,0.901,-31.25)
	_check(Witness.offered(2,false,true,false,approach), "safe rear approach affords optional read")
	_check(not Witness.offered(2,false,false,false,approach), "active danger prevents offer")
	_check(not Witness.offered(2,true,true,false,approach), "mandatory mark already read: no detour")
	_check(not Witness.offered(2,false,true,true,approach), "local read remains one-shot")
	for room: int in [0,1,3]:
		_check(not Witness.offered(room,false,true,false,approach), "wrong room never offers")
	var to_mark := Vector2(Witness.POINT.x-Floor.ANVIL.x,Witness.POINT.z-Floor.ANVIL.z)
	_check(to_mark.length() > Witness.REACH + 3.2
		and not Witness.near(Floor.ANVIL), "planar optional and mandatory reaches never intersect")
	_check(not Witness.near(Floor.CHECKPOINTS[2])
		and not Witness.near(Vector3(Witness.POINT.x,0.9,Floor.TRIGGERS[2])),
		"cold checkpoint and boss trigger never auto-offer")
	var lines := Story.lines(&"witness")
	_check(lines.size() == 2 and lines[0].speaker == "KANE" and lines[1].speaker == "KAGARI",
		"two quiet lines, no mandatory clue or reward")
	scene.free()
	_finish("BRAGOR_FORGE_WITNESS_SMOKE")
