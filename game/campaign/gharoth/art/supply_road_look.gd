extends RefCounted
## The supply road's scenery in the grove's own loam, banks and dead wood. Presentation only: the leg owns the floor,
## walls, gates and cover. Tall shapes stay beyond the far (-X) bank; the camera looks from +X,+Z.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Bank := preload("res://game/campaign/gharoth/art/gorge_banks.gd")
const CartModel := preload("res://game/campaign/veyr/terrain/modules/ash_cart.glb")
const Road := preload("res://game/campaign/gharoth/leg/supply_road.gd")
const BARK := Color("61574b")
const ROOT := Color("6b5846")
const HEART := Color("9d7b57")
const SHALE := Color("756c5d")
const STONE := Color("9a8f7c")
const OAK := Color("806347")
const SACK := Color("a8895c")

## `layout` is the grove floor, already built and dressed; `road` is the node the leg built its blocks under.
static func dress(layout: Node3D, road: Node3D) -> void:
	var loam := _material_of(layout.get_node("Loam"))
	var shelf := loam.duplicate() as ShaderMaterial
	shelf.set_shader_parameter("shale_shelf", true)
	var upright := loam.duplicate() as ShaderMaterial
	upright.set_shader_parameter("upright", true)
	for body: Node in road.get_children():
		var id := String(body.name)
		if not (body is StaticBody3D) or not (id.begins_with("Floor") or id.begins_with("Wall")):
			continue
		for child: Node in body.get_children():
			if child is MeshInstance3D:
				var mesh := child as MeshInstance3D
				if id.begins_with("Floor"):
					mesh.material_override = loam
				elif id == "Wall2":
					mesh.material_override = upright
				else:
					# Banks, cart and trunk replace the box; its body still owns the boundary.
					mesh.hide()
	var art := Node3D.new()
	art.name = "SupplyRoadDressing"
	road.add_child(art)
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8061
	_banks(batch, rng)
	_gates(batch)
	_knots(batch)
	_cart_yard(batch, rng)
	_trunk(batch, rng)
	_litter(batch, rng)
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.roughness = 0.94
	var rock := wood.duplicate() as StandardMaterial3D
	rock.albedo_color = Color("d2c6b8")
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	batch.commit(art, {&"stone": wood, &"bank": rock, &"floor": shelf})
	var cart := CartModel.instantiate() as Node3D
	cart.name = "AbandonedCart"
	cart.position = Vector3(Road.CART_COVER[0].x, 0.0, Road.CART_COVER[0].z)
	art.add_child(cart)

static func _material_of(body: Node) -> ShaderMaterial:
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			return (child as MeshInstance3D).material_override as ShaderMaterial
	return null

## The grove's broken ledge carried on past its old end, on both sides of the road.
static func _banks(batch: Batch, rng: RandomNumberGenerator) -> void:
	for side: int in [-1, 1]:
		var leading_z := 65.4
		var leading := Bank._profile(side, leading_z, rng)
		var station := 0
		while leading_z > 5.0:
			var trailing_z := maxf(5.0, leading_z - rng.randf_range(2.4, 3.9))
			var trailing := Bank._profile(side, trailing_z, rng)
			Bank._stratum(batch, leading, trailing, rng)
			var crest := leading[1].lerp(trailing[1], 0.5)
			var bench := leading[4].lerp(trailing[4], 0.5)
			if station % 4 != 1:
				Bank._outcrop(batch, crest, rng, side)
			if station % 3 != 0:
				Bank._outcrop(batch, bench, rng, side)
			if side < 0:
				Bank._deadwood(batch, bench + Vector3(-0.21, -0.18, rng.randf_range(-0.7, 0.7)), rng,
					rng.randf_range(0.85, 1.35), station % 4 != 2)
			elif station % 3 == 0:
				Bank._deadwood(batch, bench + Vector3(0.12, -0.15, 0.65), rng, 0.77, false)
			leading = trailing
			leading_z = trailing_z
			station += 1

## Two dead trunks stand at the ends of every gate, so the bars read as a way held shut.
static func _gates(batch: Batch) -> void:
	for z: float in Road.GATES:
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(side * 8.25, 0.0, z)
			var top := foot + Vector3(-side * 0.18, 2.1, 0.0)
			batch.limb(&"stone", foot, top, 0.46, 0.27, BARK, 9)
			batch.limb(&"stone", top, top + Vector3(-side * 0.95, 0.45, 0.1), 0.2, 0.05, ROOT, 7)
			for reach: float in [-0.62, 0.62]:
				batch.limb(&"stone", foot + Vector3.UP * 0.5, foot + Vector3(-side * 0.55, 0.02, reach), 0.17, 0.04, ROOT, 6)

## Flat root scars fanning from each knot, and the stump that is left once it is cut.
static func _knots(batch: Batch) -> void:
	for x: float in [-4.6, 4.6]:
		var at := Vector3(x, 0.0, 46.5)
		batch.limb(&"stone", at, at + Vector3.UP * 0.34, 0.5, 0.36, ROOT, 9)
		batch.limb(&"stone", at + Vector3.UP * 0.34, at + Vector3.UP * 0.37, 0.27, 0.27, HEART, 9)
		for reach: Vector3 in [Vector3(-1.3, 0.03, 0.5), Vector3(1.2, 0.03, 0.7), Vector3(-0.6, 0.03, -1.3),
				Vector3(0.8, 0.03, -1.3)]:
			batch.limb(&"stone", at + Vector3.UP * 0.18, at + reach, 0.14, 0.025, BARK, 6)

## The cart's spilled load: sacks, a loose wheel and drag poles, all flat enough to fight over.
static func _cart_yard(batch: Batch, rng: RandomNumberGenerator) -> void:
	var cart: Vector3 = Road.CART_COVER[0]
	var at := Vector3(cart.x, 0.0, cart.z)
	for drop: Vector3 in [Vector3(1.35, 0.13, 0.9), Vector3(1.75, 0.11, 0.25), Vector3(1.2, 0.1, -1.5),
			Vector3(-1.5, 0.12, -0.7)]:
		batch.clump(&"stone", at + drop, Vector3(0.34, drop.y + 0.05, 0.27), SACK.darkened(rng.randf_range(0.0, 0.25)), rng)
	for x: float in [-0.55, 0.55]:
		batch.limb(&"stone", at + Vector3(x, 0.42, -1.1), at + Vector3(x * 1.4, 0.05, -2.7), 0.07, 0.06, OAK, 6)
	# The load still aboard.
	for load_at: Vector3 in [Vector3(-0.28, 0.86, -0.42), Vector3(0.3, 0.86, -0.3), Vector3(0.0, 0.92, 0.35)]:
		batch.clump(&"stone", at + load_at, Vector3(0.36, 0.25, 0.4), SACK, rng)
	var hub := at + Vector3(2.3, 0.09, 1.55)
	for i: int in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		batch.limb(&"stone", hub + Vector3(cos(a), 0, sin(a)) * 0.5, hub + Vector3(cos(b), 0, sin(b)) * 0.5,
			0.06, 0.06, OAK.darkened(0.2), 5)
		if i % 2 == 0:
			batch.limb(&"stone", hub, hub + Vector3(cos(a), 0, sin(a)) * 0.5, 0.04, 0.03, OAK, 4)

## The tree that came down: one log on the cover box's footprint, its flush cuts, and the torn root plate.
static func _trunk(batch: Batch, rng: RandomNumberGenerator) -> void:
	var mid: Vector3 = Road.TRUNK_COVER[0]
	var size: Vector3 = Road.TRUNK_COVER[1]
	var left := mid - Vector3(size.x * 0.5, 0.06, 0.0)
	var right := mid + Vector3(size.x * 0.5, -0.06, 0.0)
	batch.limb(&"stone", left, right, 0.72, 0.6, BARK, 11)
	for end: Array in [[left, -1.0, 0.52], [right, 1.0, 0.43]]:
		var cut: Vector3 = end[0]
		for i: int in 4:
			batch.limb(&"stone", cut + Vector3(0.009 * i * end[1], 0, 0), cut + Vector3(0.009 * (i + 1) * end[1], 0, 0),
				end[2] - i * 0.1, end[2] - i * 0.1, STONE.darkened(i * 0.1), 12)
	for i: int in 7:
		var a := -0.4 + i * 0.55
		var out := Vector3(0, cos(a), sin(a))
		batch.limb(&"stone", left + out * 0.68, right + out.rotated(Vector3.RIGHT, 0.12) * 0.57, 0.07, 0.06,
			SHALE.darkened(0.06 * (i % 3)), 5)
	for reach: Vector3 in [Vector3(-0.8, 0.6, 0.7), Vector3(-0.9, 0.35, -0.8), Vector3(-1.0, -0.4, 0.2),
			Vector3(-0.5, 0.9, -0.15)]:
		batch.limb(&"stone", left, left + reach, 0.24, 0.04, ROOT, 7)
	for i: int in 8:
		var at := Vector3(rng.randf_range(-0.4, 5.4), 0.02, mid.z + rng.randf_range(0.85, 1.9) * (1.0 if i % 2 else -1.0))
		batch.limb(&"stone", at, at + Vector3(rng.randf_range(-0.7, 0.7), 0.01, rng.randf_range(-0.4, 0.4)), 0.05, 0.012,
			ROOT, 5)

## Pale chips and twigs along the edges; nothing stands high enough to hide a foe.
static func _litter(batch: Batch, rng: RandomNumberGenerator) -> void:
	for i: int in 90:
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(side * rng.randf_range(5.4, 7.75), 0.015, rng.randf_range(5.8, 64.5))
		if i % 3 == 0:
			batch.clump(&"stone", at, Vector3(0.17, 0.05, 0.13) * rng.randf_range(0.5, 1.4), SHALE, rng)
		else:
			batch.limb(&"stone", at, at + Vector3(rng.randf_range(-0.6, 0.6), 0.01, rng.randf_range(-0.6, 0.6)),
				0.035, 0.008, BARK.lightened(rng.randf_range(0.0, 0.15)), 4)
