extends RefCounted
## The cohort's held post: split Veyr shields still standing in line, and behind their flank a ladder
## that was never untied. No colliders; the shelf floor and edges belong to abyss_floor.
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Memory := preload("res://game/campaign/azrakar/art/memory_relief.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const STONE := &"stone"
const WOOD := &"base"
const SHALE := Color("514851")
const BASALT := Color("46474a")
const KERB := Color("82746a")
const TIMBER := Color("8b6c4c")
const ROPE := Color("bfa374")
const CORD := Color("883c48")
const IRON := Color("9b9991")
## The front rank stands near the far edge, facing the mouth.
const LINE_X := -14.9
const RANK: Array[float] = [-16.4, -18.2, -20.0, -21.8]


static func dress(parent: Node3D, rock: Material) -> void:
	var root := Node3D.new()
	root.name = "HeldPost"
	parent.add_child(root)
	var painted := StandardMaterial3D.new()
	painted.vertex_color_use_as_albedo = true
	painted.vertex_color_is_srgb = true
	painted.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = 5081
	var batch := Batch.new()
	_footing(batch)
	_kerbs(batch, rng)
	batch.commit(root, {STONE: rock})
	var gear := Batch.new()
	_line(gear, root, painted)
	_anchor_posts(gear)
	gear.commit(root, {WOOD: painted})
	_rolled_ladder(root, painted)
	_hanging_ladder(root, painted)


## The shelf is a spur of the same cliff, not a slab floating over the terraces.
static func _footing(batch: RefCounted) -> void:
	var area := Plan.SHELF
	var top := PackedVector3Array()
	var low := PackedVector3Array()
	for corner: Vector2 in [Vector2(area.position.x, area.end.y), area.end, Vector2(area.end.x, area.position.y), area.position]:
		var at := Vector3(minf(corner.x, -8.0), -0.56, corner.y)
		top.append(at)
		var inward := (area.get_center() - corner) * 0.34
		low.append(Vector3(at.x + inward.x, -7.5, at.z + inward.y))
	top.append_array(low)
	batch.prism(STONE, top, SHALE)


## Broken kerbstones show where the invisible edges stand. The mouth stays clear between two tall ones.
static func _kerbs(batch: RefCounted, rng: RandomNumberGenerator) -> void:
	var area := Plan.SHELF
	var mouth := Plan.SHELF_MOUTH
	_run(batch, Vector3(-8.18, 0, area.end.y), Vector3(-8.18, 0, mouth.y), 0.55, rng)
	_run(batch, Vector3(-8.18, 0, mouth.x), Vector3(-8.18, 0, area.position.y), 0.55, rng)
	_run(batch, Vector3(area.position.x, 0, area.position.y), Vector3(area.position.x, 0, area.end.y), 0.34, rng)
	for z: float in [area.position.y, area.end.y]:
		_run(batch, Vector3(area.position.x, 0, z), Vector3(-8.4, 0, z), 0.24, rng)
	for z: float in [mouth.x - 0.1, mouth.y + 0.1]:
		var foot := Vector3(-8.18, 0, z)
		batch.limb(STONE, foot, foot + Vector3(0, 1.45, 0), 0.27, 0.17, KERB, 6)
		batch.clump(STONE, foot + Vector3(0, 1.52, 0), Vector3(0.23, 0.17, 0.23), KERB.lightened(0.1), rng)


static func _run(batch: RefCounted, from: Vector3, to: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	var count := maxi(1, roundi(from.distance_to(to) / 0.56))
	for index: int in count + 1:
		var at := from.lerp(to, float(index) / count)
		var tall := height * rng.randf_range(0.55, 1.2)
		batch.clump(STONE, at + Vector3.UP * tall * 0.4, Vector3(0.23, tall, 0.27), KERB.lerp(BASALT, rng.randf()), rng)


## Four shields and four spears, still in their places; the ground in front of them is worn, the ground behind is not.
static func _line(batch: RefCounted, root: Node3D, painted: Material) -> void:
	for index: int in RANK.size():
		var z := RANK[index]
		var shield := MeshInstance3D.new()
		shield.name = "PostShield"
		shield.mesh = Memory.shield_face()
		shield.material_override = painted
		root.add_child(shield, true)
		shield.position = Vector3(LINE_X, [0.72, 0.66, 0.74, 0.60][index], z)
		shield.scale = Vector3.ONE * 1.15
		shield.rotation = Vector3(-0.16, PI * 0.5 + [0.08, -0.11, 0.05, -0.19][index], [-0.06, 0.09, -0.04, 0.15][index])
		var foot := Vector3(LINE_X - 0.36, 0, z + 0.52)
		var tip := foot + Vector3(0.14 if index % 2 == 0 else -0.1, 2.05, 0.06)
		batch.limb(WOOD, foot, tip, 0.042, 0.035, TIMBER, 5)
		batch.limb(WOOD, tip, tip + Vector3(0, 0.34, 0), 0.085, 0.004, IRON, 4)
		batch.limb(WOOD, Vector3(LINE_X - 0.1, 0.62, z), Vector3(LINE_X - 0.62, 0.02, z), 0.05, 0.05, TIMBER.darkened(0.25), 4)
		batch.box(WOOD, Vector3(LINE_X + 0.82, 0.015, z), Vector3(0.14, 0.03, 1.35), BASALT.darkened(0.2))


static func _anchor_posts(batch: RefCounted) -> void:
	var edge := Plan.SHELF.end.y
	for side: float in [-0.55, 0.55]:
		var foot := Vector3(Plan.POST_LADDER.x + side, 0, edge - 0.18)
		batch.limb(WOOD, foot, foot + Vector3(0, 0.78, 0), 0.10, 0.085, TIMBER.darkened(0.15), 6)


static func _rolled_ladder(root: Node3D, painted: Material) -> void:
	var holder := Node3D.new()
	holder.name = "PostLadderRolled"
	root.add_child(holder)
	var batch := Batch.new()
	var centre := Vector3(Plan.POST_LADDER.x, 0.25, Plan.SHELF.end.y - 0.42)
	for turn: int in 7:
		var angle := TAU * turn / 7.0
		var at := centre + Vector3(0, sin(angle), cos(angle)) * 0.21
		batch.limb(WOOD, at + Vector3(-0.56, 0, 0), at + Vector3(0.56, 0, 0), 0.055, 0.055, TIMBER, 5)
	for x: float in [-0.34, 0.34]:
		for turn: int in 8:
			var a := TAU * turn / 8.0
			var b := TAU * (turn + 1) / 8.0
			batch.limb(WOOD, centre + Vector3(x, sin(a) * 0.29, cos(a) * 0.29),
				centre + Vector3(x, sin(b) * 0.29, cos(b) * 0.29), 0.038, 0.038, CORD, 4)
	batch.commit(holder, {WOOD: painted})


static func _hanging_ladder(root: Node3D, painted: Material) -> void:
	var holder := Node3D.new()
	holder.name = "PostLadderDown"
	holder.visible = false
	root.add_child(holder)
	var batch := Batch.new()
	var edge := Plan.SHELF.end.y
	var mid := Plan.POST_LADDER.x
	# Paid out from the posts across the worn floor, then over the lip: it reads from above and from the side.
	var path: Array[Vector3] = [Vector3(0, 0.07, edge - 1.5), Vector3(0, 0.34, edge - 0.02),
		Vector3(0, 0.02, edge + 0.42), Vector3(0, -3.1, edge + 0.72)]
	for side: float in [-0.52, 0.52]:
		var offset := Vector3(mid + side, 0, 0)
		batch.limb(WOOD, Vector3(mid + side, 0.7, edge - 0.18), offset + path[0], 0.04, 0.04, CORD, 5)
		for index: int in path.size() - 1:
			batch.limb(WOOD, offset + path[index], offset + path[index + 1], 0.05, 0.05, ROPE, 5)
	for span: int in path.size() - 1:
		var from := path[span]
		var to := path[span + 1]
		var rungs := maxi(1, roundi(from.distance_to(to) / 0.36))
		for rung: int in rungs:
			var at := from.lerp(to, (rung + 0.5) / rungs)
			batch.box(WOOD, at + Vector3(mid, 0, 0), Vector3(1.2, 0.09, 0.13), TIMBER.lightened(0.22))
	batch.commit(holder, {WOOD: painted})
