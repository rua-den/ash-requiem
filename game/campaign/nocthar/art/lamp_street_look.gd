extends RefCounted
## The street of dead lamps in the vault's own slate, archive bays and lanterns. Presentation only: the leg owns the
## floor, walls and gates. Tall shapes stay beyond the far (-X) curb; the camera looks from +X,+Z.

const Vault := preload("res://game/campaign/nocthar/art/vault_look.gd")
const Archive := preload("res://game/campaign/nocthar/art/archive_kit.gd")
const Street := preload("res://game/campaign/nocthar/leg/lamp_street.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
## Middle and length of the street's side masonry.
const MID := 35.1
const LONG := 59.9

static func dress(road: Node3D, layout: Node3D) -> void:
	var art := Node3D.new()
	art.name = "LampStreetDressing"
	road.add_child(art)
	_pave(road, layout)
	var batch := Batch.new()
	_curbs(batch)
	_far_side(batch)
	_near_side(batch)
	_gate_posts(batch)
	_columns(batch)
	_floor_marks(batch)
	batch.commit(art, Archive._palette())
	# A little cold sky on the dead fronts; the warm light is what Kane lights.
	for z: float in [13.0, 33.0, 55.0]:
		var moon := OmniLight3D.new()
		moon.position = Vector3(-7.0, 3.2, z)
		moon.light_color = Color("9fb0d8")
		moon.light_energy = 0.75
		moon.omni_range = 11.0
		moon.light_specular = 0.15
		moon.shadow_enabled = false
		art.add_child(moon)

## The hall's slate carries straight on; the plan's own wall boxes are collision only.
static func _pave(road: Node3D, layout: Node3D) -> void:
	var paving := layout.get_node(Vault.NAME).get_meta(&"paving") as ShaderMaterial
	for body: Node in road.get_children():
		if not body is StaticBody3D:
			continue
		var floor_body := String(body.name).begins_with("Floor")
		if not floor_body and not String(body.name).begins_with("Wall"):
			continue
		for child: Node in body.get_children():
			if child is MeshInstance3D:
				if floor_body:
					(child as MeshInstance3D).material_override = paving
				else:
					(child as MeshInstance3D).hide()

static func _curbs(batch: Batch) -> void:
	for side: float in [-1.0, 1.0]:
		for span: int in 15:
			var z := 7.0 + 4.0 * span
			batch.box(&"stone", Vector3(side * 8.28, 0.10, z), Vector3(0.50, 0.30, 3.97), Archive.ASHLAR.darkened(0.25 + 0.045 * (span % 4)))
		batch.box(&"stone", Vector3(side * 8.31, -0.18, MID), Vector3(0.81, 0.28, LONG), Archive.SHALE.darkened(0.25))
		batch.box(&"base", Vector3(side * 8.71, -0.53, MID), Vector3(1.60, 0.45, LONG), Archive.BASALT.darkened(0.2))
		batch.box(&"stone", Vector3(side * 10.52, -0.86, MID), Vector3(4.42, 0.55, LONG), Archive.BASALT)
		batch.box(&"base", Vector3(side * 12.14, -1.62, MID), Vector3(6.0, 0.8, LONG), Archive.SHALE.darkened(0.4))
	batch.box(&"stone", Vector3(0, 0.05, 65.15), Vector3(16.82, 0.33, 0.33), Archive.SHALE)
	batch.box(&"stone", Vector3(0, 0.23, 65.15), Vector3(16.98, 0.09, 0.42), Archive.ASHLAR)
	# The vault's foundation ends at z +24; the street's carries on under it.
	batch.box(&"base", Vector3(0, -4.10, 50.0), Vector3(76, 0.7, 52), Color("35343c"))

## Shuttered fronts with their lamps out: the vault's own archive bays, standing along the far side.
static func _far_side(batch: Batch) -> void:
	for i: int in 12:
		var z := 8.2 + 4.9 * i
		Archive._folio_bay(batch, Vector3(-11.35, 0.02, z), PI * 0.5, i + 2)
		if i % 2 == 0:
			Archive._lantern(batch, Vector3(-9.15, -0.58, z + 2.4))
	batch.box(&"base", Vector3(-12.3, 0.40, MID + 0.6), Vector3(1.0, 3.75, LONG), Archive.BASALT)

## Nothing here rises above the curb: toppled post feet and a few dropped folios.
static func _near_side(batch: Batch) -> void:
	for z: float in [10.0, 22.0, 31.0, 41.0, 50.0, 60.0]:
		batch.box(&"stone", Vector3(9.5, -0.45, z), Vector3(0.9, 0.3, 0.9), Archive.SHALE)
		batch.box(&"winch", Vector3(9.75, -0.24, z + 1.1), Vector3(0.14, 0.14, 2.0), Archive.LEAD, 0.35)
		batch.box(&"base", Vector3(9.3, -0.52, z - 2.2), Vector3(0.62, 0.08, 0.45), Archive.HIDE, 0.5)

static func _gate_posts(batch: Batch) -> void:
	for z: float in Street.GATE_Z:
		for x: float in [-8.15, 8.15]:
			batch.box(&"stone", Vector3(x, 0.72, z), Vector3(0.56, 1.44, 0.56), Archive.SHALE)
			batch.box(&"winch", Vector3(x, 1.54, z), Vector3(0.74, 0.2, 0.74), Archive.BRONZE)

static func _columns(batch: Batch) -> void:
	for at: Vector3 in Street.COLUMNS:
		Vault._column(batch, at)
	var size: Vector3 = Street.STUMP_SIZE
	for at: Vector3 in Street.STUMPS:
		batch.box(&"stone", at + Vector3.UP * 0.08, Vector3(size.x, 0.16, size.z), Vault.ASHLAR)
		batch.box(&"stone", at + Vector3.UP * 0.62, Vector3(0.56, 0.95, 0.7), Vault.SHALE)
		batch.box(&"stone", at + Vector3.UP * 1.14, Vector3(size.x, 0.1, size.z), Vault.TRIM)
		batch.box(&"stone", at + Vector3(-0.09, 1.25, -0.1), Vector3(0.38, 0.12, 0.44), Vault.ASHLAR, 0.4)

## Flush trim only: a lead groove from each square lamp to the gate it holds.
static func _floor_marks(batch: Batch) -> void:
	var gate: float = Street.GATE_Z[2]
	for at: Vector3 in Street.SQUARE_LAMPS:
		batch.box(&"stone", Vector3(at.x, 0.008, (at.z + gate + 0.7) * 0.5), Vector3(0.2, 0.012, at.z - gate - 0.7), Archive.LEAD)
		batch.box(&"stone", Vector3(at.x * 0.5, 0.01, gate + 0.7), Vector3(absf(at.x), 0.012, 0.2), Archive.LEAD)
		batch.box(&"stone", Vector3(at.x, 0.012, at.z), Vector3(1.7, 0.012, 1.7), Archive.BRONZE.darkened(0.45))
		batch.box(&"stone", Vector3(at.x, 0.016, at.z), Vector3(1.4, 0.012, 1.4), Archive.LEAD.darkened(0.2))
