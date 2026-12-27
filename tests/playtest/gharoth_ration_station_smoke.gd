extends SmokeBase
## Pure affordance and authored prop. The real route, fresh key edge, subtitle
## timing and unchanged save bytes are independently qualified through F5.
const Ration := preload("res://game/campaign/gharoth/art/ration_station.gd")
const Floor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const Story := preload("res://game/campaign/gharoth/story/gharoth_story.gd")

func _run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var station := Ration.make(scene)
	await process_frame
	_check(station.position == Ration.POINT and Ration.make(scene) == station,
		"one fixed wall-side station per layout")
	var bowl := station.get_node_or_null("WaitingRationBowl") as MeshInstance3D
	var sack := station.get_node_or_null("LastRationSack") as MeshInstance3D
	_check(bowl != null and bowl.mesh != null and sack != null and sack.mesh != null,
		"distinct empty dish and cloth sack, not the household cart bowl")
	_check(station.find_children("*","CollisionObject3D",true,false).is_empty()
		and station.find_children("*","Light3D",true,false).is_empty(),
		"station is visual only: no obstacle, target or new light")
	for part: Node in station.find_children("*","MeshInstance3D",true,false):
		var mesh := part as MeshInstance3D
		# Rotation of an axis-aligned local AABB overestimates a circular bowl.
		# Check the original transformed surface vertices instead of relaxing the
		# world safety envelope or relying on whether a decorative node has collision.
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
		print("RATION_PROP_BOUNDS ",mesh.name," vertices=",count," min=",lo," max=",hi)
		_check(count > 0 and lo.x >= -8.02 and hi.x <= -7.32 and lo.z >= -30.07 and hi.z <= -28.20,
			"actual transformed visual vertices stay at west edge and clear of bridge: "+mesh.name)
	var approach := Vector3(-6.1,0.901,-29.0)
	_check(Ration.offered(2,true,false,false,approach),"safe repaired shoulder affords read")
	_check(not Ration.offered(2,false,false,false,approach),"no offer until real road receipt")
	_check(not Ration.offered(2,true,true,false,approach),"hazard prevents optional distraction")
	_check(not Ration.offered(2,true,false,true,approach),"already read remains optional and one-shot")
	for room: int in [0,1,3]:
		_check(not Ration.offered(room,true,false,false,approach),"wrong room never offers")
	_check(not Ration.offered(2,true,false,false,Floor.REPAIR),"separate station, not the repair edge")
	_check(not Ration.offered(2,true,false,false,Floor.STATION)
		and not Ration.offered(2,true,false,false,Vector3(Ration.POINT.x,0.9,-32.01)),
		"existing cold station and active hollow boundary do not redirect")
	_check(Story.lines(&"ration_station").size() == 2,"two brief quiet lines, no required gate")
	scene.free()
	_finish("GHAROTH_RATION_STATION_SMOKE")
