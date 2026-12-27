extends RefCounted
## Rejected plate blanks on the existing quench bank. Presentation and planar
## proximity only; route owns real room clears, grounding, input and save gates.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Surface := preload("res://game/campaign/bragor/art/forge_surface.gd")
# Behind the opened second grate, far from the mandatory scarred anvil.
# The tray is on top of the blocking bank, not on walkable ground.
const POINT := Vector3(-5.95, 0.0, -29.45)
const REACH := 2.15
const IRON := Color("413f4b")
const RIM := Color("8f7261")
const STEEL := Color("92a5ac")
const REJECT := Color("78848b")

static func near(at: Vector3) -> bool:
	return Vector2(at.x - POINT.x, at.z - POINT.z).length() <= REACH

static func offered(room: int, mark: bool, quiet: bool, read: bool, at: Vector3) -> bool:
	return room == 2 and not mark and quiet and not read and near(at)

## One connected folded sheet section. Equal-width plate blanks, not the
## asymmetric jaw, stamp or Cradle clasp reserved for the mandatory story.
static func _section(batch: RefCounted, left: float, right: float, z_min: float,
		z_max: float, y_left: float, y_right: float, tint: Color) -> void:
	var top := PackedVector3Array([
		Vector3(left, y_left, z_max), Vector3(right, y_right, z_max),
		Vector3(right, y_right, z_min), Vector3(left, y_left, z_min),
	])
	var corners := top.duplicate()
	for corner: Vector3 in top:
		corners.append(corner + Vector3.DOWN * 0.045)
	batch.prism(&"stone", corners, tint)

static func make(parent: Node3D) -> Node3D:
	var existing := parent.get_node_or_null("ForgeWitness") as Node3D
	if existing != null:
		return existing
	var tray := Node3D.new()
	tray.name = "ForgeWitness"
	parent.add_child(tray)
	tray.position = POINT
	var b := Batch.new()
	# Shallow charcoal iron reject tray supported by the existing bench laths
	# (top at y=1.41). No new furniture or collider.
	b.box(&"stone", Vector3(0.035,1.44,-0.02), Vector3(1.40,0.056,0.84), IRON)
	for x: float in [-0.65,0.72]:
		b.box(&"stone", Vector3(x,1.505,-0.02), Vector3(0.055,0.088,0.84), RIM)
	for z: float in [-0.412,0.372]:
		b.box(&"stone", Vector3(0.035,1.505,z), Vector3(1.34,0.088,0.055), RIM)
	# Ordinary matched flat plates, set separately from the split curled reject.
	_section(b,-0.53,-0.12,-0.332,-0.044,1.53,1.53,STEEL.darkened(0.10))
	_section(b,-0.53,-0.12,0.035,0.323,1.53,1.53,STEEL)
	# Two torn pieces with a visible open split and rising folded lip. The
	# piece's fracture/warp is its cue, never an unequal tooth or glowing glyph.
	_section(b,0.015,0.22,-0.30,0.28,1.53,1.535,REJECT)
	_section(b,0.22,0.36,-0.30,0.28,1.535,1.58,REJECT.lightened(0.10))
	_section(b,0.415,0.53,-0.30,0.28,1.575,1.59,REJECT)
	_section(b,0.53,0.66,-0.30,0.28,1.59,1.77,REJECT.lightened(0.18))
	b.commit(tray, {&"stone":Surface.hammered()})
	return tray
