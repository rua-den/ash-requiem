extends RefCounted
## Dressing of chapter VIII's slope road: the abyss sediment underfoot, rubble banks and standing stones over the
## leg's solid boxes, and the worn print under each falling palm. Presentation only, no colliders.

const AbyssLook := preload("res://game/campaign/azrakar/art/abyss_look.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const STONE := &"stone"
const RUBBLE := Color("#6a5d54")
const BONE := Color("#aa977a")
const DARK := Color("#46474a")
const PRINT_EDGE := Color("#a88a70")
const PRINT_BED := Color("#5b4d50")
const PRINT_HAND := Color("#352b30")
## Walls 0..2 of the plan are the two edges and the far end; the banks follow, then the stones in the gaps, then the
## standing stones.
const EDGE_WALLS := 3

static func dress(road: Node3D, banks: int, plugs: int) -> void:
	var shared := AbyssLook.materials()
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1012
	for child: Node in road.get_children():
		var body := child as StaticBody3D
		if body == null:
			continue
		var view: MeshInstance3D = null
		var size := Vector3.ZERO
		for part: Node in body.get_children():
			if part is MeshInstance3D:
				view = part
				size = (view.mesh as BoxMesh).size
		var label := String(body.name)
		if label.begins_with("Floor"):
			view.material_override = shared[0]
		elif label.begins_with("Wall"):
			view.hide()
			var index := label.trim_prefix("Wall").to_int()
			if index >= EDGE_WALLS + banks + plugs:
				AbyssLook.shelter_pillar(batch, Vector3(body.position.x, 0, body.position.z), rng)
			elif index >= EDGE_WALLS + banks:
				_plug(batch, Vector3(body.position.x, 0, body.position.z), size, rng)
			elif index >= EDGE_WALLS:
				_bank(batch, Vector3(body.position.x, 0, body.position.z), size, rng)
	_scatter(batch, rng)
	batch.commit(road, {STONE: shared[1]})

## Broken fossil stone filling the whole solid box, so nothing invisible stops Kane. Ribs stand along its inner face.
static func _bank(batch: RefCounted, at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> void:
	var half := size * 0.5
	var corners := PackedVector3Array()
	for y: float in [1.0, 0.0]:
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(at + Vector3(corner.x * half.x, y * rng.randf_range(0.16, 0.34), corner.y * half.z))
	batch.prism(STONE, corners, RUBBLE.darkened(0.3))
	var columns := maxi(1, roundi(size.x / 1.1))
	var rows := maxi(1, roundi(size.z / 1.1))
	var cell := Vector2(size.x / columns, size.z / rows)
	for column: int in columns:
		for row: int in rows:
			var spot := at + Vector3(-half.x + cell.x * (column + 0.5 + rng.randf_range(-0.28, 0.28)), 0.0,
				-half.z + cell.y * (row + 0.5 + rng.randf_range(-0.28, 0.28)))
			var tall := rng.randf_range(0.24, 0.55) if rng.randf() < 0.8 else rng.randf_range(0.7, 0.95)
			var radius := Vector3(cell.x * rng.randf_range(0.42, 0.66), tall, cell.y * rng.randf_range(0.42, 0.66))
			spot.x = clampf(spot.x, at.x - half.x + radius.x * 0.7, at.x + half.x - radius.x * 0.7)
			spot.z = clampf(spot.z, at.z - half.z + radius.z * 0.7, at.z + half.z - radius.z * 0.7)
			spot.y = tall * rng.randf_range(0.45, 0.8)
			batch.clump(STONE, spot, radius, RUBBLE.lerp(DARK, rng.randf_range(0.0, 0.75)), rng)
	# A fallen column shaft lies across the heap.
	var from := at + Vector3(-half.x * 0.62, 0.75, half.z * rng.randf_range(-0.4, 0.4))
	var to := at + Vector3(half.x * 0.5, 0.95, half.z * rng.randf_range(-0.55, 0.55))
	batch.limb(STONE, from, to, 0.26, 0.19, BONE.darkened(0.34), 7)
	# The face that looks into the passage: the one nearer the road's middle.
	var inner := at.x - signf(at.x) * (half.x - 0.16)
	for rib: int in 5:
		var z := at.z - half.z + size.z * (rib + 0.5 + rng.randf_range(-0.2, 0.2)) / 5.0
		var foot := Vector3(inner, 0.0, z)
		var knee := foot + Vector3(signf(at.x) * 0.12, rng.randf_range(0.72, 1.18), rng.randf_range(-0.08, 0.08))
		var tip := knee + Vector3(signf(at.x) * rng.randf_range(0.22, 0.46), rng.randf_range(0.24, 0.5), -0.1)
		batch.limb(STONE, foot, knee, 0.16, 0.11, BONE.darkened(0.12), 6)
		batch.limb(STONE, knee, tip, 0.11, 0.035, BONE, 6)

## A heap of the banks' rubble across the gap, over the whole solid box and tall enough to read as a stop.
static func _plug(batch: RefCounted, at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> void:
	var half := size * 0.5
	var corners := PackedVector3Array()
	for y: float in [1.0, 0.0]:
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(at + Vector3(corner.x * half.x, y * rng.randf_range(0.22, 0.4), corner.y * half.z))
	batch.prism(STONE, corners, RUBBLE.darkened(0.3))
	for k: int in 4:
		var radius := Vector3(size.x * rng.randf_range(0.27, 0.32), rng.randf_range(0.38, 0.55), size.z * rng.randf_range(0.45, 0.55))
		var spot := at + Vector3((-0.2 if k % 2 == 0 else 0.2) * size.x, 0.3 if k < 2 else 0.72, rng.randf_range(-0.05, 0.05))
		batch.clump(STONE, spot, radius, RUBBLE.lerp(DARK, rng.randf_range(0.0, 0.75)), rng)

## Flat shards on the open road, too low to matter: thickest along the edges and around the broken relief.
static func _scatter(batch: RefCounted, rng: RandomNumberGenerator) -> void:
	for index: int in 150:
		var z := rng.randf_range(6.0, 63.0)
		var out := rng.randf_range(3.4, 7.8) if index % 4 != 0 else rng.randf_range(0.0, 3.4)
		var at := Vector3(out * (1.0 if index % 2 == 0 else -1.0), 0.015, z)
		var radius := Vector3(rng.randf_range(0.07, 0.24), rng.randf_range(0.025, 0.06), rng.randf_range(0.06, 0.2))
		batch.clump(STONE, at, radius, RUBBLE.lerp(BONE, rng.randf_range(0.0, 0.5)), rng)
	for index: int in 14:
		var at := Vector3(rng.randf_range(-7.4, 7.4), 0.03, rng.randf_range(8.0, 21.0))
		batch.box(STONE, at, Vector3(rng.randf_range(0.25, 0.7), 0.06, rng.randf_range(0.18, 0.45)), DARK.lightened(0.12),
			rng.randf_range(0.0, TAU))

## The ground one palm covers, every point within `half` of the line from heel to fingertip, with a hand worn into
## it. `thumb` is the side (-1 or 1) the thumb lies on.
static func palm_print(parent: Node3D, heel: Vector3, tip: Vector3, half: float, thumb: float) -> void:
	parent.add_child(_capsule(heel, tip, half, 0.01, PRINT_EDGE))
	parent.add_child(_capsule(heel, tip, half - 0.09, 0.014, PRINT_BED))
	var along := (tip - heel).normalized()
	var side := along.cross(Vector3.UP)
	var length := heel.distance_to(tip)
	parent.add_child(_capsule(heel + along * length * 0.14, heel + along * length * 0.46, half * 0.56, 0.018, PRINT_HAND))
	for k: int in 4:
		var lane := k - 1.5
		var from := heel + along * length * 0.64 + side * lane * half * 0.34
		var to := tip + along * (half * 0.36 - absf(lane) * half * 0.12) + side * lane * half * 0.44
		parent.add_child(_capsule(from, to, half * 0.14, 0.018, PRINT_HAND))
	var root := heel + along * length * 0.3 + side * thumb * half * 0.48
	parent.add_child(_capsule(root, root + along * length * 0.27 + side * thumb * half * 0.2, half * 0.17, 0.022, PRINT_HAND))

static func _capsule(from: Vector3, to: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
	var along := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var start := atan2(along.x, along.z)
	var ring := PackedVector3Array()
	for end: int in 2:
		var centre := to if end == 0 else from
		for i: int in 13:
			var angle := start - PI * 0.5 + PI * end + PI * i / 12.0
			ring.append(Vector3(centre.x + sin(angle) * radius, height, centre.z + cos(angle) * radius))
	var middle := from.lerp(to, 0.5)
	middle.y = height
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in ring.size():
		for point: Vector3 in [middle, ring[(i + 1) % ring.size()], ring[i]]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(point)
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part
