extends RefCounted
## Optional, shallow ration shelf at the repaired shoulder. World art and pure
## affordance only: no collision, target, pickup, reward, checkpoint or save.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Bowl := preload("res://game/campaign/gharoth/art/wooden_bowl.gd")

# Inside the existing west ravine, north of the opened bridge at z=-30.3.
# Approaching from (-6.1,-29) is within reach; the repair point and the cold
# checkpoint beyond z=-32 are not. Route owns grounded/fresh input/hazard.
const POINT := Vector3(-7.68, 0.0, -29.15)
const READ_REACH := 1.7
const HOLLOW_START_Z := -32.0
const OAK := Color("6d5744")
const EDGE := Color("9a8060")
const HIDE := Color("665147")
const CLOTH := Color("c0a477") # same quiet tan as the existing ration cart sacks
const THREAD := Color("887558")

static func near(at: Vector3) -> bool:
	return Vector2(at.x - POINT.x, at.z - POINT.z).length() <= READ_REACH

static func offered(room: int, road: bool, hazard: bool, read: bool, at: Vector3) -> bool:
	return room == 2 and road and not hazard and not read and at.z > HOLLOW_START_Z and near(at)

static func _material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.92
	return mat

static func _strap(b: RefCounted, start: Vector3, finish: Vector3, width: float, tint: Color) -> void:
	var span := finish - start
	if span.length_squared() <= 0.00001:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.025, span.length())
	var basis := Basis.looking_at(span.normalized(), Vector3.RIGHT if absf(span.normalized().y) > 0.95 else Vector3.UP)
	b.add(&"base", mesh.surface_get_arrays(0), Transform3D(basis, (start + finish)*0.5), tint)

static func make(parent: Node3D) -> Node3D:
	var existing := parent.get_node_or_null("RationShoulderStation") as Node3D
	if existing != null:
		return existing
	var station := Node3D.new()
	station.name = "RationShoulderStation"
	parent.add_child(station)
	station.position = POINT
	var b := Batch.new()
	# A wall-side board, not a table in the walkable path. All pieces fit between
	# the existing side wall and its narrow protected edge, above the feet.
	for z: float in [-0.64, 0.64]:
		b.box(&"stone", Vector3(-0.17,0.76,z), Vector3(0.19,0.58,0.19), OAK.darkened(0.14))
		b.limb(&"stone", Vector3(-0.20,0.56,z), Vector3(0.15,0.96,z), 0.066,0.046, OAK,5)
	b.box(&"stone", Vector3(0.0,0.99,0.0), Vector3(0.54,0.11,1.64), OAK)
	for z: float in [-0.55,0.0,0.55]:
		b.box(&"base",Vector3(-0.008,1.049,z),Vector3(0.50,0.018,0.49),EDGE.darkened(0.07 if z < 0 else 0.14))
	b.box(&"stone", Vector3(0.239,1.03,0.0), Vector3(0.068,0.13,1.66), EDGE.darkened(0.22))

	# One cloth sack, using the existing cart ration's segmented round silhouette
	# and muted linen palette, given its own cinched mouth and gathered seam.
	var sack_mesh := SphereMesh.new()
	sack_mesh.radial_segments = 12
	sack_mesh.rings = 6
	var sack := MeshInstance3D.new()
	sack.name = "LastRationSack"
	sack.mesh = sack_mesh
	var sack_mat := StandardMaterial3D.new()
	sack_mat.albedo_color = CLOTH
	sack_mat.roughness = 0.96
	sack.material_override = sack_mat
	station.add_child(sack)
	sack.position = Vector3(-0.018,1.27,-0.40)
	sack.scale = Vector3(0.46,0.44,0.63)
	sack.rotation.z = -0.08
	b.limb(&"base", Vector3(-0.05,1.42,-0.40),Vector3(-0.05,1.53,-0.40),0.12,0.085,CLOTH.darkened(0.08),8)
	b.box(&"base",Vector3(-0.05,1.49,-0.40),Vector3(0.18,0.035,0.17),THREAD)
	for z: float in [-0.52,-0.40,-0.28]:
		b.limb(&"base",Vector3(0.12,1.38,z),Vector3(0.13,1.45,-0.40),0.018,0.009,THREAD,4)

	# Separate local dish, not the child's already-returned cart bowl. Reuse the
	# authored hollow wood geometry; darker wood and a different placement make
	# it a waiting ration vessel. The missing crescent faces the wall, not Kane.
	var bowl := Bowl.make()
	bowl.name = "WaitingRationBowl"
	bowl.position = Vector3(-0.012,1.064,0.44)
	bowl.rotation.y = PI*0.75
	bowl.scale = Vector3.ONE*0.96
	var bowl_mat := bowl.material_override.duplicate() as StandardMaterial3D
	bowl_mat.albedo_color = Color("b9ad93")
	bowl.material_override = bowl_mat
	station.add_child(bowl)

	# A flat torn belt/strap left draped over the lip; no gleam, socket or loot.
	_strap(b,Vector3(-0.17,1.08,0.03),Vector3(0.208,1.08,0.02),0.13,HIDE)
	_strap(b,Vector3(0.208,1.08,0.02),Vector3(0.26,0.91,0.02),0.13,HIDE)
	_strap(b,Vector3(0.26,0.91,0.02),Vector3(0.24,0.68,0.055),0.12,HIDE)
	for z: float in [0.017,0.066]:
		b.limb(&"base",Vector3(0.24,0.689,z),Vector3(0.235,0.625,z+0.012),0.017,0.006,HIDE,4)
	_strap(b,Vector3(-0.16,1.08,-0.08),Vector3(0.045,1.08,0.14),0.12,HIDE.darkened(0.13))
	var mat := _material()
	b.commit(station,{&"stone":mat,&"base":mat})
	return station
