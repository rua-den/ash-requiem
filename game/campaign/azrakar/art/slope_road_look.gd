extends RefCounted
## Dressing of chapter VIII's slope road: the abyss sediment underfoot, rubble banks and standing stones over the
## leg's solid boxes, and the worn print under each falling palm. Presentation only, no colliders.

const AbyssLook := preload("res://game/campaign/azrakar/art/abyss_look.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const STONE := &"stone"
const RUBBLE := Color("#6a5d54")
const BONE := Color("#aa977a")
const DARK := Color("#46474a")
const PRINT_EDGE := Color("#c0a37c")
const PRINT_BED := Color("#2a2429")
## Walls 0..2 of the plan are the two edges and the far end; the banks follow, then the standing stones.
const EDGE_WALLS := 3

static func dress(road: Node3D, banks: int) -> void:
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
			if index >= EDGE_WALLS + banks:
				AbyssLook.shelter_pillar(batch, Vector3(body.position.x, 0, body.position.z), rng)
			elif index >= EDGE_WALLS:
				_bank(batch, Vector3(body.position.x, 0, body.position.z), size, rng)
	batch.commit(road, {STONE: shared[1]})

## Broken fossil stone filling the whole solid box, so nothing invisible stops Kane. Ribs stand along its inner face.
static func _bank(batch: RefCounted, at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> void:
	var half := size * 0.5
	var corners := PackedVector3Array()
	for corner: Vector3 in [Vector3(-half.x, 0.55, half.z), Vector3(half.x, 0.7, half.z), Vector3(half.x, 0.6, -half.z),
			Vector3(-half.x, 0.8, -half.z), Vector3(-half.x, 0, half.z), Vector3(half.x, 0, half.z),
			Vector3(half.x, 0, -half.z), Vector3(-half.x, 0, -half.z)]:
		corners.append(at + corner)
	batch.prism(STONE, corners, RUBBLE.darkened(0.18))
	var columns := maxi(1, roundi(size.x / 1.25))
	var rows := maxi(1, roundi(size.z / 1.25))
	var cell := Vector2(size.x / columns, size.z / rows)
	for column: int in columns:
		for row: int in rows:
			var spot := at + Vector3(-half.x + cell.x * (column + 0.5), 0.0, -half.z + cell.y * (row + 0.5))
			var radius := Vector3(cell.x * 0.46, rng.randf_range(0.28, 0.6), cell.y * 0.46)
			spot.y = 0.55 + rng.randf_range(-0.05, 0.3)
			batch.clump(STONE, spot, radius, RUBBLE.lerp(DARK, rng.randf_range(0.0, 0.7)), rng)
	# The face that looks into the passage: the one nearer the road's middle.
	var inner := at.x - signf(at.x) * (half.x - 0.16)
	for rib: int in 5:
		var z := at.z - half.z + size.z * (rib + 0.5) / 5.0
		var foot := Vector3(inner, 0.0, z)
		var knee := foot + Vector3(signf(at.x) * 0.12, 0.95 + rng.randf_range(-0.1, 0.15), 0.0)
		var tip := knee + Vector3(signf(at.x) * 0.38, 0.42, -0.1)
		batch.limb(STONE, foot, knee, 0.16, 0.11, BONE.darkened(0.12), 6)
		batch.limb(STONE, knee, tip, 0.11, 0.035, BONE, 6)

## The exact ground one palm covers: every point within `half` of the line from heel to fingertip.
static func palm_print(parent: Node3D, heel: Vector3, tip: Vector3, half: float) -> void:
	parent.add_child(_capsule(heel, tip, half, 0.012, PRINT_EDGE))
	parent.add_child(_capsule(heel, tip, half - 0.14, 0.018, PRINT_BED))
	var along := (tip - heel).normalized()
	var side := along.cross(Vector3.UP)
	# Four finger cuts toward the tip, so the print reads as a hand and points the way it will lie.
	for k: int in 4:
		var offset := side * (k - 1.5) * half * 0.36
		var from := heel.lerp(tip, 0.62) + offset
		var cut := _capsule(from, tip + offset, half * 0.075, 0.024, PRINT_EDGE.darkened(0.15))
		parent.add_child(cut)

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
