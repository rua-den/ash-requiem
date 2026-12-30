extends RefCounted
## Optional courier's route docket on the quiet west edge of the cleared gallery.
## Neither the visible board nor its local read state is a target, stamp, reward or entitlement.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Archive := preload("res://game/campaign/nocthar/art/archive_kit.gd")
# Clear of the solid pier at (-5.8,-25.5) and the gate at z=-28. The main aisle and all
# three boss heel positions remain untouched. Player approaches from the broad eastern side.
const POINT := Vector3(-7.84, 0.0, -23.60)
const READ_REACH := 2.15

static func near(at: Vector3) -> bool:
	return Vector2(at.x-POINT.x, at.z-POINT.z).length() <= READ_REACH

static func offered(room: int, hazard: bool, read: bool, at: Vector3) -> bool:
	return room == 2 and not hazard and not read and near(at)

static func _finish(box: RefCounted, parent: Node3D) -> void:
	var mats: Dictionary = {}
	for bin: StringName in [&"stone", &"base", &"winch"]:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.metallic = 0.35 if bin == &"winch" else 0.0
		mat.roughness = 0.63 if bin == &"winch" else 0.87
		mats[bin] = mat
	box.commit(parent, mats)

static func make(parent: Node3D) -> Node3D:
	var docket := Node3D.new()
	docket.name = "CourierRouteDocket"
	parent.add_child(docket)
	docket.position = POINT
	var b := Batch.new()
	# Wall-side ledger, raised above the floor. Its entire shallow support stays within
	# the practical edge protected by the existing side wall, so a wandering player
	# cannot visibly walk through a large decorative desk. The page faces the aisle.
	for z: float in [-0.65, 0.65]:
		b.box(&"base",Vector3(-0.04,0.87,z),Vector3(0.22,0.44,0.16),Archive.OAK)
		b.box(&"winch",Vector3(0.02,1.09,z),Vector3(0.20,0.12,0.22),Archive.BRONZE)
	b.box(&"base",Vector3(0.0,1.17,0.0),Vector3(0.30,0.14,1.88),Archive.HIDE)
	b.box(&"winch",Vector3(0.12,1.25,0.0),Vector3(0.08,0.12,1.88),Archive.OXIDE)
	b.box(&"base",Vector3(-0.04,1.72,0.0),Vector3(0.18,0.97,2.10),Archive.OAK)
	b.box(&"winch",Vector3(0.055,2.20,0.0),Vector3(0.14,0.095,2.10),Archive.BRONZE)
	b.box(&"base",Vector3(0.081,1.72,0.0),Vector3(0.045,0.87,1.90),Archive.VELLUM)
	for z: float in [-0.83,0.83]:
		b.box(&"winch",Vector3(0.11,2.06,z),Vector3(0.07,0.12,0.11),Archive.BRONZE)
	# The ink diverges around the shaded obstruction and meets at the same stamp.
	# Bend each route at different points so the paths remain distinct in silhouette.
	var routes: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(0.0,0.75),Vector2(-0.26,0.36),Vector2(-0.23,-0.36),Vector2(0.0,-0.74)]),
		PackedVector2Array([Vector2(0.0,0.75),Vector2(0.25,0.50),Vector2(0.31,-0.14),Vector2(0.14,-0.52),Vector2(0.0,-0.74)]),
	]
	for route: PackedVector2Array in routes:
		for i: int in range(route.size()-1):
			var first: Vector2 = route[i]
			var last: Vector2 = route[i+1]
			b.limb(&"base",Vector3(0.113,1.72+first.x,first.y),Vector3(0.113,1.72+last.x,last.y),0.055,0.055,Archive.INK,6)
	var stamp := CylinderMesh.new()
	stamp.top_radius = 0.095
	stamp.bottom_radius = 0.105
	stamp.height = 0.045
	stamp.radial_segments = 10
	b.add(&"base", stamp.surface_get_arrays(0), Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.14,1.72,-0.74)), Archive.WAX)
	b.box(&"base",Vector3(0.119,1.72,0.75),Vector3(0.04,0.10,0.10),Archive.INK, PI * 0.25)
	b.box(&"base",Vector3(0.119,1.72,0.0),Vector3(0.04,0.17,0.36),Archive.SHALE)
	_finish(b,docket)
	return docket
