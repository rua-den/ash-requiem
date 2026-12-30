extends RefCounted
## Everything that is not a floor: foundations, the land below, vines and planters on the walls, arches, columns,
## trees, the frozen water and the hanging petals. Places things from the layout's own decks and rails, so nothing
## stands on a fight floor and nothing tall stands between the camera and a floor. No colliders.

const Look := preload("res://game/campaign/garden/art/garden_look.gd")
const PILLAR := preload("res://game/campaign/veyr/terrain/modules/ashlar_pillar.glb")
const ARCH := preload("res://game/campaign/veyr/terrain/modules/broken_arch.glb")
const CART := preload("res://game/campaign/veyr/terrain/modules/ash_cart.glb")
const OUTCROP := preload("res://game/campaign/veyr/terrain/modules/ash_outcrop.glb")
const DRUM := preload("res://game/campaign/veyr/terrain/modules/winding_drum.glb")
const GROUND := preload("res://game/campaign/garden/art/garden_understory.gdshader")
const MIST := preload("res://game/campaign/garden/art/still_mist.gdshader")

## The land under the terraces, below the lowest floor (0 m on both maps).
var _land_y := -1.6
const DECK_DEPTH := 0.8
const ROOT_SURFACE := 7.0 / 8.0
const FOUNTAIN_BRONZE := Color("bc9e70")
const FOUNTAIN_CARTOUCHE := Color("8a7768")
const RELIEF_BANDS: Array[float] = [0.0, 0.10, 0.23, 0.39, 0.61, 0.78, 1.0]
## A thing may stand this far above a floor on its camera side (the rails are 0.9 m).
const LOW_M := 1.2
## Share of petals and droplets drawn at effects Low, Normal and High.
const SHARE: Array[float] = [0.45, 0.75, 1.0]

## Bounds of every tall thing placed here (layout space), for the sight check.
var tall: Array[AABB] = []
## Footprints of the ornamental dry basins, for the scenery smoke.
var dry_basins: Array[AABB] = []
## [Transform3D, Color] of every hanging petal.
var petals: Array = []
var earth: ShaderMaterial

var _art: Node3D
var _layout: Node3D
var _look: Look
var _map := 0
var _rng := RandomNumberGenerator.new()
var _decks: Array[Dictionary] = []
var _rails: Array[Dictionary] = []
var _columns: Array[Vector3] = []
var _drops: Array = []
var _multimeshes: Array[MultiMesh] = []
var _mist: MeshInstance3D
var _shift := 0.0


func _init(art: Node3D) -> void:
	_art = art
	_layout = art.layout
	_look = art.look
	_map = art.map
	_land_y = -3.4 if _map == 4 else -1.6
	_decks = _layout.decks
	_rng.seed = 5200 + _map
	# Floor metres hidden sideways (x and z alike) per metre a thing stands above the floor.
	_shift = sin(deg_to_rad(AshCombatCamera.BASE_YAW_DEG)) / tan(deg_to_rad(AshCombatCamera.PITCH_DEG))


func build() -> void:
	_ground()
	_foundations()
	if _has("ColonnadeU2"):
		_root_underside()
		_root_branches()
		_bridge_ribs()
		# These curtains fall behind the root bridge and away from the channel route.
		_bridge_falls()
		_cascade(Vector3(4.5, -0.88, -54.9), 0.89)
	for rail_data: Dictionary in _rails:
		_vines(rail_data)
		_planters(rail_data)
	if _has("Road07a"):
		_road_landmarks()
		_gate_roots(Vector3(-9.4, 0.0, -113.0), 1.0)
		_gate_causeway()
	if _has("Gate08a"):
		_terrace_landmarks()
	if _has("FountainCourt"):
		_court_landmarks()
	_rim_water()
	_bank_groves()
	_ravine_frame()
	_colonnade()
	_scatter()
	_drift()
	_multimesh("Petals", petals, _petal_mesh(), _petal_material())
	_multimesh("Droplets", _drops, _drop_mesh(), _drop_material())


func apply_quality(level: int) -> void:
	for multi: MultiMesh in _multimeshes:
		multi.visible_instance_count = roundi(multi.instance_count * SHARE[level])
	if _mist != null:
		_mist.visible = level > 0


# ---- what the grey box hands over --------------------------------------------

## Returns true when the grown coping supplies the full visible rail.
func rail(corners: PackedVector3Array) -> bool:
	var along_x: bool = absf(corners[1].x - corners[0].x) > absf(corners[0].z - corners[3].z)
	var a: Vector3 = (corners[0] + corners[3 if along_x else 1]) * 0.5
	var b: Vector3 = (corners[1 if along_x else 3] + corners[2]) * 0.5
	# The face the camera sees: south for a rail along X, east for a rail along Z.
	var edge: Vector3 = b - a
	var face := Vector3(-edge.z, 0, edge.x).normalized()
	var middle: Vector3 = (a + b) * 0.5
	var far: bool = _floor_near(middle + face * 0.5)
	_rails.append({"a": a, "b": b, "face": face, "far": far})
	if _garden(middle.z) > 0.86:
		var tint := Color(_look.wall.lerp(_look.moss, 0.37), 1.0)
		for deck: Dictionary in _decks:
			if _is_root(deck.name) and middle.z <= deck.z0 and middle.z >= deck.z1 \
					and middle.x >= deck.x0 - 0.2 and middle.x <= deck.x1 + 0.2:
				tint = Color(_look.colonnade.lerp(_look.moss, 0.30), ROOT_SURFACE)
				break
		_grown_rail(a, b, face, tint)
		return true
	# A coping flush with the rail's top marks where the floor ends.
	var side: Vector3 = face * 0.16
	var down := Vector3.UP * 0.09
	var lift := Vector3.UP * 0.006
	var from: Vector3 = a + lift
	var to: Vector3 = b + lift
	var south_west: Vector3 = from + side if along_x else from - side
	var south_east: Vector3 = to + side if along_x else from + side
	var north_east: Vector3 = to - side if along_x else to + side
	var north_west: Vector3 = from - side if along_x else to - side
	var top := PackedVector3Array([south_west, south_east, north_east, north_west])
	for index: int in 4:
		top.append(top[index] - down)
	_art.batch.prism(&"stone", top, _look.coping)
	return false


func _grown_rail(a: Vector3, b: Vector3, face: Vector3, tint: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	var steps: int = maxi(1, ceili(a.distance_to(b) / 0.43))
	var root: bool = is_equal_approx(tint.a, ROOT_SURFACE)
	for index: int in range(steps + 1):
		var at: Vector3 = a.lerp(b, index / float(steps))
		var wave: float = sin(at.x * 1.62 + at.z * 1.38) * 0.70 + sin(at.x * 2.3 - at.z * 3.49) * 0.30
		var half: float = 0.24 + wave * 0.099
		var low: float = 0.44 + wave * 0.24 + (0.13 if root else 0.0)
		rows.append(PackedVector3Array([
			at + face * (half + 0.08) + Vector3.DOWN * 0.95,
			at + face * half + Vector3.DOWN * (0.78 + wave * 0.05),
			at + face * (half * 0.54) + Vector3.DOWN * low,
			at - face * (half * 0.60) + Vector3.DOWN * (low + 0.035),
			at - face * half + Vector3.DOWN * (0.73 - wave * 0.045),
			at - face * (half + 0.09) + Vector3.DOWN * 0.95,
		]))
	_skin(&"floor", rows, face, tint)


func prop(center: Vector3, size: Vector3) -> void:
	var foot: Vector3 = center - Vector3.UP * size.y * 0.5
	if size.y > 3.0:
		# Garden gate posts.
		_art.batch.module(&"stone", PILLAR, _at(foot, 0.0, Vector3(size.x / 1.35, size.y / 2.3, size.z / 1.35)), _tint)
		var cap: Vector3 = foot + Vector3.UP * size.y
		_art.batch.box(&"stone", cap + Vector3.UP * 0.035, Vector3(1.28, 0.18, 1.28), _look.coping)
		_art.batch.box(&"foliage", cap + Vector3.UP * 0.136, Vector3(1.16, 0.045, 1.16), FOUNTAIN_BRONZE.darkened(0.32))
		_art.batch.limb(&"stone", cap + Vector3.UP * 0.13, cap + Vector3.UP * 0.41, 0.44, 0.23, _look.wall, 8)
		_bush(cap + Vector3.UP * 0.43, Vector3(0.32, 0.21, 0.32), _look.wine_dark)
		_note(foot, 0.7, size.y + 0.7, 0.7)
	elif size.x > 5.0:
		_fountain(foot, size)
	elif size.z > 6.0:
		_basin(foot, size)
	elif size.x >= 1.5 and size.z >= 1.7 and size.y <= 1.15:
		_art.batch.module(&"stone", CART, _at(foot, 0.0, Vector3(size.x / 2.27, size.y / 0.8, size.z / 2.84)), _tint)
		for index: int in 6:
			_art.batch.clump(&"stone", foot + Vector3(_rng.randf_range(-0.6, 0.6), 0.18, _rng.randf_range(-0.7, 0.7)),
				Vector3(0.3, 0.2, 0.3), _look.soil, _rng)
	elif size.x > 1.0 and size.x < 1.3 and size.y > 1.1:
		# The colonnade's broken stubs.
		_art.batch.module(&"stone", PILLAR, _at(foot, 0.0, Vector3(size.x / 1.35, size.y / 2.3, size.z / 1.35)), _tint)
	elif size.x < 1.0:
		# The winch has its own material: a thing Kane works must not sink into the dark floor.
		_art.batch.module(&"winch", DRUM, _at(foot, 0.0, Vector3(size.x / 1.53, size.y / 1.33, size.z / 0.8)), _winch_tint)
	else:
		_art.batch.box(&"stone", center, size - Vector3(0.04, 0.0, 0.04), _look.wall)
		_art.batch.box(&"stone", center + Vector3.UP * (size.y * 0.5 - 0.06), Vector3(size.x, 0.12, size.z), _look.coping)


func column(center: Vector3) -> void:
	_columns.append(center - Vector3.UP * 1.5)


## The sunken road's high west bank: a hedge on its head and vines down its face.
func bank(center: Vector3, size: Vector3) -> void:
	var top: float = center.y + size.y * 0.5
	var z: float = center.z - size.z * 0.5 + 0.7
	while z < center.z + size.z * 0.5:
		_bush(Vector3(center.x, top + 0.2, z), Vector3(0.6, 0.38, 0.8), _look.hedge)
		if _rng.randf() < 0.65:
			_strands(Vector3(center.x + size.x * 0.5 + 0.02, top, z), Vector3.RIGHT, size.y - 0.5, 4)
		z += 1.25


# ---- ground and foundations --------------------------------------------------

func _bounds() -> Rect2:
	var bounds := Rect2(_decks[0].x0, _decks[0].z1, 0.0, 0.0)
	for deck: Dictionary in _decks:
		bounds = bounds.expand(Vector2(deck.x0, deck.z1)).expand(Vector2(deck.x1, deck.z0))
	return bounds


func _ground() -> void:
	var bounds := _bounds().grow(34.0)
	var sheet := PlaneMesh.new()
	sheet.size = bounds.size
	earth = ShaderMaterial.new()
	earth.shader = GROUND
	earth.set_shader_parameter("grain_map", _art.grain)
	earth.set_shader_parameter("ash", _look.ash_ground)
	earth.set_shader_parameter("earth", _look.garden_ground)
	earth.set_shader_parameter("hedge", _look.hedge)
	earth.set_shader_parameter("bloom", _look.wine)
	if _map == 4:
		earth.set_shader_parameter("garden_from", 200.0)
		earth.set_shader_parameter("garden_to", 100.0)
	_sheet("Land", sheet, earth, Vector3(bounds.get_center().x, _land_y - 0.1, bounds.get_center().y))
	var haze := ShaderMaterial.new()
	haze.shader = MIST
	haze.set_shader_parameter("grain_map", _art.grain)
	haze.set_shader_parameter("mist", _look.fog.darkened(0.28))
	haze.set_shader_parameter("density", 0.20)
	haze.render_priority = -2
	_mist = _sheet("Mist", sheet, haze, Vector3(bounds.get_center().x, _land_y + 0.6, bounds.get_center().y))


func _sheet(node_name: String, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_art.add_child(instance)
	return instance


## Masonry from each deck down to the land, with a course under the floor and piers on the faces the camera sees.
func _foundations() -> void:
	for deck: Dictionary in _decks:
		var s: Vector4 = deck.s
		var n: Vector4 = deck.n
		var south := s.w - DECK_DEPTH
		var north := n.w - DECK_DEPTH
		var inset := 0.14
		var root_bridge: bool = _is_root(deck.name)
		if _garden(deck.z1) > 0.85:
			for side: float in [-1.0, 1.0]:
				var from := Vector3(s.y if side < 0.0 else s.z, s.w, s.x)
				var to := Vector3(n.y if side < 0.0 else n.z, n.w, n.x)
				if not _floor_near(from.lerp(to, 0.5) + Vector3.RIGHT * side * 0.35):
					_bank_lip(from, to, side, root_bridge, deck.name)
		# The root carries itself over air.
		if root_bridge:
			continue
		_art.batch.prism(&"base", PackedVector3Array([
			Vector3(s.y + inset, south, s.x), Vector3(s.z - inset, south, s.x),
			Vector3(n.z - inset, north, n.x), Vector3(n.y + inset, north, n.x),
			Vector3(s.y + inset, _land_y - 0.1, s.x), Vector3(s.z - inset, _land_y - 0.1, s.x),
			Vector3(n.z - inset, _land_y - 0.1, n.x), Vector3(n.y + inset, _land_y - 0.1, n.x),
		]), _look.skirt)
		if _garden(deck.z0) > 0.82:
			_relief_face(Vector3(s.z, s.w, s.x), Vector3(n.z, n.w, n.x), Vector3.RIGHT)
			_relief_face(Vector3(s.y, s.w, s.x), Vector3(n.y, n.w, n.x), Vector3.LEFT)
			# Only the open, south-facing caps have an exposed cut. Never draw a skirt on an internal seam.
			if not _floor_near(Vector3((s.y + s.z) * 0.5, s.w, s.x + 0.1)):
				_relief_face(Vector3(s.y, s.w, s.x), Vector3(s.z, s.w, s.x), Vector3.BACK)
			continue
		var x: float = deck.x0 + 1.0
		while x < deck.x1 - 0.5:
			if not _floor_near(Vector3(x, deck.y0, deck.z0 + 0.5)):
				_pier(Vector3(x, south, deck.z0 - inset), Vector3(0.55, 0.0, 0.34))
				_art.batch.box(&"base", Vector3(x, south - 0.09, deck.z0 - 0.04), Vector3(3.2, 0.18, 0.1), _look.wall.darkened(0.3))
			x += 3.2
		var z: float = deck.z0 - 1.2
		while z > deck.z1 + 0.5:
			var y: float = _deck_y(deck, z)
			if not _floor_near(Vector3(deck.x1 + 0.5, y, z)):
				_pier(Vector3(deck.x1 - inset, y - DECK_DEPTH, z), Vector3(0.34, 0.0, 0.55))
				_art.batch.box(&"base", Vector3(deck.x1 - 0.04, y - DECK_DEPTH - 0.09, z), Vector3(0.1, 0.18, 3.2),
					_look.wall.darkened(0.3))
			z -= 3.2


func _pier(head: Vector3, footprint: Vector3) -> void:
	var height: float = head.y - _land_y
	if height > 0.4:
		_art.batch.box(&"base", Vector3(head.x, _land_y + height * 0.5, head.z),
			Vector3(footprint.x, height, footprint.z), _look.wall.darkened(0.38))


## Moss and mineral lips trace both banks. The upper band overlaps the floor by millimeters;
## the ledges outside it sit well below the walk surface and never imply a route.
func _bank_lip(start: Vector3, finish: Vector3, side: float, root: bool, room: String) -> void:
	var rows: Array[PackedVector3Array] = []
	var shelf: Array[PackedVector3Array] = []
	var coping: Array[PackedVector3Array] = []
	var spillway: Array[PackedVector3Array] = []
	var toes: Array[PackedVector3Array] = []
	var pools: Array[PackedVector3Array] = []
	var steps: int = maxi(1, ceili(start.distance_to(finish) / 0.36))
	var mineral: bool = room.begins_with("Channel") or room.begins_with("Shell") or room == "Pool08c"
	var wet: bool = mineral or room in ["FountainCourt", "Gate07g"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2(start.x, start.z))
	for index: int in range(steps + 1):
		var at: Vector3 = start.lerp(finish, index / float(steps))
		var wave: float = 0.52 + sin(at.z * 1.99 + at.x * 1.27) * 0.28 + sin(at.z * 4.23 - at.x) * 0.20
		var lobe: float = 0.50 + sin(at.z * 1.40 + at.x * 0.26 - side * 0.52) * 0.35 \
			+ sin(at.z * 2.51 + at.x) * 0.15
		var out := Vector3.RIGHT * side
		if mineral:
			# Broad, asymmetric deposits with offset crests. The wet treads sit
			# below the path and the lower scallops project beyond the upper lip.
			var bend: float = at.z + 0.31 * sin(at.z * 0.79 + side) + side * 1.16
			var upper: float = 0.48 + 0.83 * pow(0.5 + 0.5 * sin(bend * 1.86), 1.65) + 0.16 * wave
			var middle: float = upper + 0.64 + 0.94 * pow(0.5 + 0.5 * sin(bend * 1.44 + 0.78), 1.35)
			var lower: float = middle + 0.64 + 0.92 * pow(0.5 + 0.5 * sin(bend * 1.16 + 1.81), 1.55)
			var crest: float = 0.08 * wave + 0.052 * sin(bend * 2.15)
			var level: float = minf(2.95, at.y - _land_y - 0.10)
			var tread: float = 1.12 + crest
			var waterline: float = at.y - level + 0.13
			coping.append(PackedVector3Array([
				at - out * 0.27 + Vector3.DOWN * 0.028,
				at + out * upper * 0.67 + Vector3.DOWN * (0.21 + crest),
				at + out * upper + Vector3.DOWN * (0.16 + crest),
				at + out * (upper + 0.10) + Vector3.DOWN * (0.28 + crest),
				at + out * (upper * 0.88) + Vector3.DOWN * (0.59 + crest),
				at + out * (upper * 0.79) + Vector3.DOWN * (tread - 0.30),
			]))
			shelf.append(PackedVector3Array([
				at + out * (upper * 0.77) + Vector3.DOWN * (tread - 0.27),
				at + out * (middle - 0.30) + Vector3.DOWN * (tread - 0.11),
				at + out * middle + Vector3.DOWN * (tread - 0.19),
				at + out * (middle + 0.09) + Vector3.DOWN * (tread + 0.02),
				at + out * (middle - 0.20) + Vector3.DOWN * (tread + 0.42),
			]))
			spillway.append(PackedVector3Array([
				at + out * (middle - 0.22) + Vector3.DOWN * (tread + 0.41),
				at + out * (lower - 0.38) + Vector3.DOWN * (tread + 0.57),
				at + out * lower + Vector3.DOWN * (tread + 0.49),
				at + out * (lower + 0.11) + Vector3.DOWN * (tread + 0.68),
				Vector3(at.x + side * (lower - 0.21), waterline - 0.08, at.z),
			]))
			toes.append(PackedVector3Array([
				Vector3(at.x + side * (lower - 0.10), waterline - 0.12, at.z),
				Vector3(at.x + side * (lower + 0.88 + 0.28 * lobe), waterline - 0.12, at.z),
				Vector3(at.x + side * (lower + 1.58 + 0.37 * lobe), waterline - 0.31, at.z),
			]))
			pools.append(PackedVector3Array([
				Vector3(at.x + side * (lower - 0.15), waterline, at.z),
				Vector3(at.x + side * (lower + 1.12 + 0.38 * lobe), waterline - 0.04, at.z),
				Vector3(at.x + side * (lower + 1.49 + 0.37 * lobe), waterline - 0.15, at.z),
			]))
		# Moss spreads farther in beside exposed timber and gathers in bays.
		var spread: float = 0.46 + wave * 0.30 + lobe * 0.24
		if root:
			spread += 0.32 + lobe * 0.49
		rows.append(PackedVector3Array([
			at - out * spread + Vector3.UP * 0.011,
			at - out * 0.20 + Vector3.UP * (0.024 + wave * 0.028),
			at + out * (0.06 + wave * 0.20) + Vector3.DOWN * 0.025,
			at + out * (0.13 + wave * 0.24) + Vector3.DOWN * (0.24 + wave * 0.17),
		]))
		if wet and not mineral:
			var lip: float = 0.67 + lobe * 1.39
			var toe: float = 1.01 + lobe * 1.74
			shelf.append(PackedVector3Array([
				at + out * 0.06 + Vector3.DOWN * 0.68,
				at + out * (lip * 0.53) + Vector3.DOWN * (0.74 + wave * 0.10),
				at + out * lip + Vector3.DOWN * (0.64 + wave * 0.09),
				at + out * (lip + 0.10) + Vector3.DOWN * (0.96 + wave * 0.13),
			]))
			if room != "Gate07g":
				spillway.append(PackedVector3Array([
					at + out * 0.12 + Vector3.DOWN * 1.26,
					at + out * (toe * 0.75) + Vector3.DOWN * (1.34 + wave * 0.07),
					at + out * toe + Vector3.DOWN * (1.21 + wave * 0.06),
					at + out * (toe + 0.10) + Vector3.DOWN * (1.49 + wave * 0.12),
				]))
		if index < steps:
			var edge_y: float = 0.05 + wave * 0.026
			var cluster: float = smoothstep(0.26, 0.79, 0.51 + 0.36 * sin(at.z * 1.03 + at.x * 0.93)
				+ 0.13 * sin(at.z * 2.29 - at.x * 1.35))
			if cluster > 0.54 and index % 2 == 0:
				var crest: Vector3 = at + Vector3.UP * edge_y - out * rng.randf_range(0.32, spread * 0.88)
				if _floor_near(crest):
					for shoot: int in 7:
						var tuft := crest + Vector3(rng.randf_range(-0.27, 0.27), rng.randf_range(0.001, 0.023),
							rng.randf_range(-0.29, 0.29))
						var tint: Color = _look.moss.lerp(_look.hedge, rng.randf()).darkened(0.11)
						_art.batch.leaf(&"foliage", tuft, Vector3.UP,
							Vector3.FORWARD.rotated(Vector3.UP, rng.randf_range(0.0, TAU)), rng.randf_range(0.10, 0.24), tint)
			for leaf: int in roundi(4.0 + cluster * 24.0):
				var distance: float = pow(rng.randf(), 1.7) * (0.64 + 1.85 * cluster)
				var fleck := Vector3(0.0, edge_y, rng.randf_range(-0.16, 0.16)) - out * (0.11 + distance)
				var spot: Vector3 = at + fleck
				if not _floor_near(spot):
					continue
				var tint: Color = _look.moss.lerp(_look.hedge, rng.randf())
				var length: float = rng.randf_range(0.11, 0.26)
				if rng.randf() < 0.16 + cluster * 0.47:
					tint = _look.wine.lerp(_look.petal, rng.randf_range(0.28, 0.83))
					length *= 0.88
				_art.batch.leaf(&"foliage", spot, Vector3.UP,
					Vector3.FORWARD.rotated(Vector3.UP, rng.randf_range(0.0, TAU)), length, tint)
	var edge_tint: Color = _look.colonnade.lerp(_look.moss, 0.76) if root else _look.coping.lerp(_look.moss, 0.72)
	_skin(&"floor", rows, Vector3.UP, Color(edge_tint, ROOT_SURFACE if root else 1.0))
	if mineral:
		_skin(&"floor", coping, Vector3.UP, Color("b9b4a4"))
		_skin(&"floor", shelf, Vector3.UP, Color("a6a395"))
		_skin(&"floor", spillway, Vector3.UP, Color("8b9284"))
		_skin(&"floor", toes, Vector3.UP, Color("515f55"))
		_skin(&"glass", pools, Vector3.UP, Color(0.27, 0.62, 0.66, 0.79))
		_shelf_trickles(coping, shelf, spillway, pools, side)
	elif wet:
		_skin(&"floor", shelf, Vector3.UP, _look.coping.lerp(_look.moss, 0.44))
		if not spillway.is_empty():
			_skin(&"floor", spillway, Vector3.UP, _look.channel.lerp(_look.coping, 0.38))


## Fixed ribbons hug the limestone crests and split into separate threads
## across the lower treads before reaching the frozen pools.
func _shelf_trickles(upper: Array[PackedVector3Array], middle: Array[PackedVector3Array],
		lower: Array[PackedVector3Array], pool: Array[PackedVector3Array], side: float) -> void:
	var out := Vector3.RIGHT * side
	var short_strip: bool = upper.size() < 6
	var start: int = floori(upper.size() * 0.5) if short_strip else 2
	var end: int = start + 1 if short_strip else upper.size() - 2
	# The layout subdivides sharp bends into short strips. Choose a lobe
	# within each and leave irregular dry gaps between the ribbons.
	if short_strip and sin(upper[start][2].z * 3.11 + side * 1.30) < -0.12:
		return
	for index: int in range(start, end, 4):
		var lip: Vector3 = upper[index][2]
		var seed: float = lip.z * 2.37 + lip.x * 1.62
		var width: float = 0.21 + 0.17 * (0.5 + 0.5 * sin(seed))
		var steps: PackedVector3Array = PackedVector3Array([
			upper[index][1], lip, lip + out * 0.20 + Vector3.DOWN * 0.28,
			upper[index][4] + out * 0.32 + Vector3.DOWN * 0.06,
			middle[index][1] + Vector3.UP * 0.055, middle[index][2],
			middle[index][3] + out * 0.16, middle[index][4] + out * 0.33,
			lower[index][1] + Vector3.UP * 0.05, lower[index][2],
			lower[index][3] + out * 0.15, pool[index][0] + out * 0.43 + Vector3.UP * 0.03,
			pool[index][1] + Vector3.UP * 0.025,
		])
		var ribbons: Array[PackedVector3Array] = []
		for step: int in steps.size():
			var at: Vector3 = steps[step] + Vector3.UP * 0.055 + out * 0.055
			var shift: float = sin(step * 0.84 + seed) * 0.065
			var span: float = width * (0.68 + 0.32 * sin(step * 0.78 + 0.62))
			ribbons.append(PackedVector3Array([
				at + Vector3.BACK * (shift - span),
				at + Vector3.BACK * (shift - span * 0.40) + out * 0.048,
				at + Vector3.BACK * (shift + span * 0.28) - out * 0.015,
				at + Vector3.BACK * (shift + span * 0.55) + out * 0.052,
				at + Vector3.BACK * (shift + span),
			]))
		_skin(&"glass", ribbons, out + Vector3.UP, Color(0.69, 0.85, 0.87, 0.96))


## Curving, continuous bands follow the true slab edge, with the relief below the walking surface.
func _relief_face(start: Vector3, finish: Vector3, outward: Vector3) -> void:
	var rows: Array[PackedVector3Array] = []
	var steps := ceili(start.distance_to(finish) / 0.8)
	for index: int in range(steps + 1):
		var edge: Vector3 = start.lerp(finish, index / float(steps))
		var row := PackedVector3Array()
		var scallop := 0.56 + 0.26 * sin(edge.z * 0.78 + edge.x * 0.81) + 0.18 * sin(edge.z * 1.47 - edge.x * 0.69)
		for index_band: int in RELIEF_BANDS.size():
			var band: float = RELIEF_BANDS[index_band]
			var overhang: float = (0.10 + scallop * (0.32 if index_band % 2 == 0 else 1.26)) * sin(band * PI)
			var point := edge + outward * overhang
			point.y = lerpf(edge.y - 0.17, _land_y - 0.14, band)
			row.append(point)
		rows.append(row)
	_skin(&"floor", rows, outward, _look.skirt.lerp(_look.wall, 0.32))


## Continuous indexed strips with curved normals; the material and map chunk still come from GardenBatch.
func _skin(bin: StringName, rows: Array[PackedVector3Array], facing: Vector3, tint: Color) -> void:
	var width: int = rows[0].size()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var first_normal: Vector3 = (rows[0][1] - rows[0][0]).cross(rows[1][0] - rows[0][0])
	var reverse: bool = first_normal.dot(facing) < 0.0
	for row: int in rows.size():
		for column: int in width:
			var along: Vector3 = rows[mini(row + 1, rows.size() - 1)][column] - rows[maxi(row - 1, 0)][column]
			var across: Vector3 = rows[row][mini(column + 1, width - 1)] - rows[row][maxi(column - 1, 0)]
			var normal: Vector3 = across.cross(along).normalized()
			vertices.append(rows[row][column])
			normals.append(-normal if reverse else normal)
			if row == rows.size() - 1 or column == width - 1:
				continue
			var a: int = row * width + column
			var b: int = a + width
			if reverse:
				indices.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
			else:
				indices.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	_art.batch.add(bin, arrays, Transform3D.IDENTITY, tint)


## Thick, tapered roots twist as a single surface between their authored knots.
func _root(knots: PackedVector3Array, radius: float, flatten := 1.0, weathering := 0.0) -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.36
	for index: int in knots.size():
		var tangent: Vector3 = (knots[mini(index + 1, knots.size() - 1)] - knots[maxi(index - 1, 0)]) / 6.0
		curve.add_point(knots[index], -tangent, tangent)
	var points: PackedVector3Array = curve.get_baked_points()
	var rows: Array[PackedVector3Array] = []
	var guide: Vector3 = Vector3.UP if absf((knots[-1] - knots[0]).normalized().y) < 0.47 else Vector3.BACK
	for index: int in points.size():
		var ahead: Vector3 = (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]).normalized()
		var side: Vector3 = guide.cross(ahead).normalized()
		if side.is_zero_approx():
			side = Vector3.FORWARD.cross(ahead).normalized() if absf(ahead.y) > 0.9 else Vector3.UP.cross(ahead).normalized()
		var cross: Vector3 = side.cross(ahead).normalized()
		var t: float = index / float(points.size() - 1)
		var width: float = radius * lerpf(1.0, 0.035, pow(t, 1.45))
		var row := PackedVector3Array()
		for spoke: int in 13:
			var angle: float = TAU * spoke / 12.0 + 0.62 * sin(t * PI * 1.5)
			var flute: float = 1.0 + 0.17 * sin(angle * 3.0 + t * 7.0) + 0.06 * cos(angle * 5.0 - t * 3.0)
			row.append(points[index] + (side * cos(angle) + cross * sin(angle) * flatten) * width * flute)
		rows.append(row)
	var tint := Color(_look.colonnade.lerp(_look.coping, 0.36).lerp(_look.bark, weathering), ROOT_SURFACE)
	_skin(&"floor", rows, rows[0][0] - points[0], tint)


## One continuous fluted trunk. Its broad back is the actual walk surface, its taper hangs
## in space below it. Sample the same stations, including the necks between fight rooms.
func _root_underside() -> void:
	var rows: Array[PackedVector3Array] = []
	var points := PackedVector4Array()
	for d: Dictionary in _decks:
		if not _is_root(d.name):
			continue
		if points.is_empty():
			points.append(d.s)
		points.append(d.n)
	for i: int in range(1, points.size()):
		var a: Vector4 = points[i - 1]
		var b: Vector4 = points[i]
		var steps: int = ceili(absf(a.x - b.x) / 0.8)
		for j: int in range(0 if i == 1 else 1, steps + 1):
			var station: Vector4 = a.lerp(b, j / float(steps))
			var row := PackedVector3Array()
			var hw := (station.z - station.y) * 0.5
			var cx := station.y + hw
			for k: int in 19:
				var phi := k * PI / 18.0
				var depth := hw * (0.62 + 0.14 * sin(station.x * 0.42)) + 0.31 * sin(station.x * 0.92)
				var flute := sin(phi) * (0.49 * sin(phi * 10.0 + station.x * 0.44)
					+ 0.22 * sin(phi * 17.0 - station.x * 0.82))
				row.append(Vector3(cx + cos(phi) * (hw + flute),
					station.w - 0.20 - sin(phi) * (depth + flute), station.x))
			rows.append(row)
	_skin(&"floor", rows, Vector3.DOWN, Color(_look.colonnade.lerp(_look.coping, 0.40), ROOT_SURFACE))
	for spec: Array in [["ColonnadeU1", -43.0], ["ColonnadeU2", -55.0], ["ColonnadeU3", -68.0]]:
		var side: Vector3 = _layout.section(spec[0], spec[1])
		_gate_roots(Vector3(side.x - 2.0, side.z - 1.9, spec[1]), 0.64)


## Exposed roots fold down into the ravine off the sides, below the walk surface.
func _root_branches() -> void:
	for spec: Array in [["ColonnadeU1", -42.5], ["ColonnadeU2", -53.0], ["ColonnadeU2", -57.7], ["ColonnadeU3", -67.5]]:
		var z: float = spec[1]
		var section: Vector3 = _layout.section(spec[0], z)
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and section.y > -6.5:
				continue # The elevated root here overlooks the runnable shortcut.
			var at := Vector3(section.x if side < 0.0 else section.y, section.z, z)
			var out := Vector3.RIGHT * side
			var bend: float = side * 0.65 + sin(z * 0.43) * 1.9
			_root(PackedVector3Array([at - out * 0.52 + Vector3.DOWN * 1.10,
				at + out * 1.45 + Vector3(0.0, -0.94, bend),
				at + out * 2.68 + Vector3(0.0, -2.83, bend + 1.34),
				at + out * 1.95 + Vector3(0.0, -4.18, bend + 3.24),
				at - out * 1.38 + Vector3(0.0, -5.52, bend + 4.38)]), 1.15, 0.68)


## Ribs from the living bridge double back underneath their own deck.
func _bridge_ribs() -> void:
	_root(PackedVector3Array([
		Vector3(-11.6, 6.74, -51.5), Vector3(-8.5, 6.41, -52.5),
		Vector3(-6.4, 5.18, -54.65), Vector3(-7.38, 3.89, -56.3),
		Vector3(-10.4, 3.90, -56.0), Vector3(-11.97, 4.90, -54.69),
	]), 1.38, 0.82, 0.23)
	_root(PackedVector3Array([
		Vector3(-20.8, 6.74, -53.7), Vector3(-24.08, 6.43, -54.16),
		Vector3(-25.25, 4.30, -55.33), Vector3(-24.04, 3.33, -57.81),
		Vector3(-20.78, 4.34, -59.24), Vector3(-19.17, 4.69, -59.39),
	]), 1.17, 0.86, 0.30)


## Intertwined roots hold the gate shelf and descend into the water clear of the stone lane.
func _gate_causeway() -> void:
	_root(PackedVector3Array([
		Vector3(-11.36, -1.08, -108.6), Vector3(-9.82, -0.28, -109.98),
		Vector3(-8.75, 0.63, -112.42), Vector3(-8.68, 1.08, -114.44),
		Vector3(-10.21, 2.21, -117.09), Vector3(-11.85, 3.32, -117.73),
	]), 1.13, 0.88, 0.27)
	_root(PackedVector3Array([
		Vector3(-9.6, 0.17, -113.15), Vector3(-8.02, 0.63, -112.00),
		Vector3(-7.41, 0.32, -110.00), Vector3(-6.81, -0.13, -107.7),
		Vector3(-8.31, -0.65, -105.9),
	]), 0.76, 0.63, 0.12)
	_root(PackedVector3Array([
		Vector3(-9.36, -0.06, -113.29), Vector3(-8.28, 0.55, -114.43),
		Vector3(-7.75, 0.32, -116.52), Vector3(-6.0, 0.05, -117.08),
	]), 0.71, 0.68, 0.16)
	_root(PackedVector3Array([
		Vector3(8.70, -0.13, -118.8), Vector3(7.65, 0.60, -117.60),
		Vector3(7.21, 0.34, -115.75), Vector3(7.31, -0.53, -113.59),
		Vector3(9.37, -0.80, -111.90), Vector3(10.39, -1.25, -112.94),
	]), 1.02, 0.68, 0.20)


## The gate's mature tree stays west of the lane, with a crown over its roots and tiny buds along the bank.
func _gate_roots(at: Vector3, size: float) -> void:
	var trunk := PackedVector3Array([at + Vector3(-1.4, -1.4, 2.8) * size,
		at + Vector3(0.1, 0.33, 0.4) * size, at + Vector3(-0.4, 2.0, -0.35) * size,
		at + Vector3(-2.1, 3.4, -1.1) * size, at + Vector3(-3.2, 4.6, -3.2) * size])
	_root(trunk, 1.07 * size)
	for index: int in 4:
		var start: Vector3 = trunk[1] + Vector3(-0.2 * index, 0.65, -0.23 * index) * size
		var end: Vector3 = at + Vector3(-0.4 - 0.62 * index, -0.1, -2.5 - 1.65 * index) * size
		_root(PackedVector3Array([start, start.lerp(end, 0.42) + Vector3.LEFT * 0.48, end]), 0.36 * size)
		var bloom: Vector3 = trunk[3] + Vector3(-0.41 * index, 0.42 + index * 0.23, 1.9 - index * 1.2) * size
		_root(PackedVector3Array([trunk[2], trunk[2].lerp(bloom, 0.6) + Vector3.UP * 0.18, bloom]), 0.30 * size)
		_bush(bloom, Vector3(0.85, 0.38, 0.62) * size, _look.wine_dark)
		_bloom(bloom, 1.22 * size, 36)

# ---- walls -------------------------------------------------------------------

func _vines(rail_data: Dictionary) -> void:
	var a: Vector3 = rail_data.a
	var b: Vector3 = rail_data.b
	var face: Vector3 = rail_data.face
	var length: float = a.distance_to(b)
	var at: float = _rng.randf_range(0.3, 1.6)
	while at < length - 0.3:
		var spot: Vector3 = a.lerp(b, at / length)
		var growth := _garden(spot.z)
		if _rng.randf() < 0.12 + growth * 0.55:
			# Inside a floor's far wall the strands stop above the floor; on a near wall's outer face they hang lower.
			var drop: float = 0.68 if rail_data.far else _rng.randf_range(0.9, 2.1)
			_strands(spot + face * 0.165, face, drop, 2 + _rng.randi_range(0, 1 + roundi(growth * 2.0)))
		at += _rng.randf_range(1.4, 3.4)


## A hanging tuft of vine on a face that looks along `face`, hanging motionless from `head`.
func _strands(head: Vector3, face: Vector3, drop: float, count: int) -> void:
	var across: Vector3 = face.cross(Vector3.UP)
	for strand: int in count:
		var from: Vector3 = head + across * _rng.randf_range(-0.35, 0.35) + Vector3.UP * 0.02
		var length: float = drop * _rng.randf_range(0.45, 1.0)
		var steps: int = maxi(2, ceili(length / 0.26))
		for step: int in steps:
			var to: Vector3 = from + Vector3.DOWN * (length / steps) + across * _rng.randf_range(-0.09, 0.09)
			_art.batch.limb(&"foliage", from, to, 0.02, 0.016, _look.wine_dark, 3)
			for side: float in [-1.0, 1.0]:
				_art.batch.leaf(&"foliage", to + across * side * 0.07 + face * 0.02,
					face + across * _rng.randf_range(-0.5, 0.5) + Vector3.UP * _rng.randf_range(0.0, 0.7),
					Vector3.DOWN + across * side * 0.7, _rng.randf_range(0.13, 0.2),
					_look.wine if _rng.randf() < 0.55 else _look.wine_dark)
			from = to
	for index: int in count * 2:
		_art.batch.leaf(&"foliage", head + across * _rng.randf_range(-0.45, 0.45) - face * _rng.randf_range(0.02, 0.26)
			+ Vector3.UP * _rng.randf_range(0.02, 0.07), Vector3.UP + face * 0.25, across.rotated(Vector3.UP,
			_rng.randf_range(-1.4, 1.4)), 0.16, _look.wine_dark)


## Stone troughs of clipped hedge and dark flowers, corbelled off the outside of the far walls.
func _planters(rail_data: Dictionary) -> void:
	if not rail_data.far:
		return
	var a: Vector3 = rail_data.a
	var b: Vector3 = rail_data.b
	var face: Vector3 = rail_data.face
	var length: float = a.distance_to(b)
	var along: Vector3 = (b - a) / length
	var at: float = 1.6
	while at < length - 1.4:
		var spot: Vector3 = a.lerp(b, at / length) - face * 0.72
		var floor_y: float = spot.y - 0.9
		var half: Vector3 = Vector3(absf(along.x), 0.0, absf(along.z)) * 1.2 + Vector3(absf(face.x), 0.0, absf(face.z)) * 0.5
		var box := AABB(Vector3(spot.x - half.x, floor_y - 0.3, spot.z - half.z), Vector3(half.x * 2.0, 1.35, half.z * 2.0))
		if _rng.randf() < 0.72 and not _overlaps_floor(box, 0.05) and clear_of_sight(box):
			_art.batch.box(&"stone", Vector3(spot.x, floor_y + 0.08, spot.z), Vector3(half.x * 2.0, 0.6, half.z * 2.0), _look.wall)
			_art.batch.box(&"stone", Vector3(spot.x, floor_y + 0.41, spot.z),
				Vector3(half.x * 2.0 + 0.12, 0.1, half.z * 2.0 + 0.12), _look.coping)
			var green: bool = _rng.randf() < _garden(spot.z)
			for part: int in 3:
				var center: Vector3 = spot + along * (part - 1) * 0.72
				center.y = floor_y + 0.64
				if green:
					_bush(center, Vector3(0.42, 0.34, 0.42), _look.hedge)
					if _rng.randf() < 0.6:
						_bloom(center + Vector3.UP * 0.22, 0.34, 8)
				else:
					# Burnt road: the beds hold ash and dead sticks.
					var root_at: Vector3 = center - Vector3.UP * 0.22
					for twig: int in 3:
						_art.batch.limb(&"stone", root_at, root_at + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.3, 0.65),
							_rng.randf_range(-0.3, 0.3)), 0.035, 0.006, _look.bark, 4)
			tall.append(box)
		at += _rng.randf_range(3.2, 5.0)


# ---- landmarks ---------------------------------------------------------------

func _road_landmarks() -> void:
	var bank_rng := RandomNumberGenerator.new()
	bank_rng.seed = 22307
	for deck: Dictionary in _decks:
		if deck.name in ["Road07a", "Road07b"]:
			_road_bank(deck, true, bank_rng)
			_road_bank(deck, false, bank_rng)
	_dry_basin(Vector3(-10.8, 0.38, -0.7), Vector2(3.45, 2.75), true)
	_road_retaining_wall()
	for spec: Array in [[Vector3(-8.8, 4, -9), 84.0, 0.9], [Vector3(-9.6, 4, -26), 101.0, 1.0],
			[Vector3(-8.6, 2, -47), 90.0, 0.85], [Vector3(-9.4, 2, -61), 80.0, 1.05],
			[Vector3(-8.3, 0, -98.4), 90.0, 0.86], [Vector3(-7.6, 0, -84), 94.0, 0.82]]:
		_arch(spec[0], spec[1], spec[2])
	# The way into the garden, past the end of the path.
	_arch(Vector3(0, 0, -129.6), 0.0, 1.12)
	for at: Vector3 in [Vector3(-6.3, 4, -3), Vector3(-6.6, 4, -20), Vector3(-6.4, 2, -40), Vector3(-8.3, 2, -55),
			Vector3(-6.3, 0, -79), Vector3(-9.3, 0, -108), Vector3(-9.3, 0, -119), Vector3(-4.6, 0, -128.2),
			Vector3(4.6, 0, -128.2)]:
		if at.z > -70.0:
			_stump(at)
		else:
			_lantern(at)
	for spec: Array in [[Vector3(-12.5, _land_y, -17), 1.0], [Vector3(-13, _land_y, -55), 1.15],
			[Vector3(11, _land_y, -12), 0.55], [Vector3(10.5, _land_y, -38), 0.5], [Vector3(23, _land_y, -84), 0.8],
			[Vector3(14, _land_y, -99), 0.7]]:
		_art.batch.module(&"stone", OUTCROP, _at(spec[0], _rng.randf_range(0.0, 360.0), Vector3.ONE * spec[1]),
			func(_material: Material) -> Color: return _look.skirt)


## Broken banks meet the retaining walls from below. The camera-side bank stays low along the wall's foot.
func _road_bank(deck: Dictionary, west: bool, rng: RandomNumberGenerator) -> void:
	var edge: float = deck.x0 if west else deck.x1
	var out: float = -1.0 if west else 1.0
	var rows: Array[PackedVector3Array] = []
	for step: int in 9:
		var t: float = step / 8.0
		var shoulder: float = pow(maxf(0.0, sin(t * PI)), 0.6) * rng.randf_range(0.75, 1.0)
		var z: float = lerpf(deck.z0 - 0.22, deck.z1 + 0.22, t)
		var height: float = shoulder * (4.65 if west else 1.35)
		var spread: float = lerpf(0.65, 5.15 if west else 3.2, shoulder)
		var crest := Vector3(edge + out * 0.12, _land_y + height, z)
		var toe := Vector3(edge + out * spread, _land_y - 0.11, z + rng.randf_range(-0.3, 0.3))
		var apron: Vector3 = crest.lerp(toe, rng.randf_range(0.45, 0.64)) - Vector3.UP * height * 0.12
		rows.append(PackedVector3Array([toe, apron, crest] if west else [crest, apron, toe]))
		if shoulder > 0.4:
			# Broken border stones are low and partially buried in the drift.
			var rubble: Vector3 = apron.lerp(toe, rng.randf_range(0.08, 0.5))
			_art.batch.clump(&"stone", rubble, Vector3(0.44, 0.18, 0.75) * rng.randf_range(0.72, 1.25),
				_look.coping.darkened(rng.randf_range(0.34, 0.49)), rng)
	for row: int in range(rows.size() - 1):
		for strip: int in 2:
			var shell := PackedVector3Array([rows[row][strip], rows[row][strip + 1],
				rows[row + 1][strip + 1], rows[row + 1][strip]])
			for corner: int in 4:
				shell.append(Vector3(shell[corner].x, _land_y - 0.16, shell[corner].z))
			_art.batch.prism(&"bank", shell, Color.WHITE)


func _road_retaining_wall() -> void:
	# The remaining two courses of a garden wall sink into the ash at different points down the bank.
	for step: int in 2:
		var head := Vector3(-7.9 + step * 0.78, 0.07 + step * 0.86, -3.9 - step * 0.83)
		for block: int in 5 - step:
			var top: Vector3 = head + Vector3.FORWARD * block * 1.16 + Vector3.UP * 0.22 * sin(block * 1.3)
			var height: float = top.y - _land_y
			_art.batch.box(&"stone", top - Vector3.UP * height * 0.5, Vector3(0.65, height, 1.12),
				_look.wall.darkened(0.22), -0.05)
			if block < 3:
				_art.batch.box(&"stone", top, Vector3(0.72, 0.10, 1.15),
					_look.coping.darkened(0.23), -0.05)


func _terrace_landmarks() -> void:
	_gate_roots(Vector3(-8.6, 3.0, -4.5), 1.0)
	_gate_roots(Vector3(-18.3, 3.0, -17.0), 0.86)
	_dry_basin(Vector3(-11.8, 0.27, 0.2), Vector2(4.15, 3.0), false)
	_dry_basin(Vector3(10.15, -0.60, -5.2), Vector2(3.55, 2.8), false)
	_dry_basin(Vector3(10.0, -0.27, 2.2), Vector2(2.7, 2.15), true)
	for spec: Array in [[Vector3(-9.2, 3, -5), 90.0, 0.95], [Vector3(-19.6, 3, -19), 90.0, 1.05],
			[Vector3(-12.4, 4, -96), 90.0, 1.0], [Vector3(-12.4, 4, -104), 86.0, 0.8]]:
		_arch(spec[0], spec[1], spec[2])
	for at: Vector3 in [Vector3(-7.4, 3, -1), Vector3(-18, 3, -13), Vector3(-18, 3, -25), Vector3(-10.4, 4, -91.5),
			Vector3(-10.4, 4, -100), Vector3(-8.6, 4, -112), Vector3(-8.6, 4, -119)]:
		_lantern(at)
	# Water stopped in the air between the shortcut and the dry channel.
	for spec: Array in [["ChannelD1", -43.0], ["ChannelD2", -55.5], ["ChannelD3", -68.0]]:
		var z: float = spec[1]
		var shore: Vector3 = _layout.section(spec[0], z)
		_cascade(Vector3(2.04, 3.52, z), 1.0)
		_petal_basin(Vector3(shore.y + 2.65, shore.z - 1.55, z + 1.6), Vector2(2.8, 4.0), true, 0.51)
		_petal_basin(Vector3(shore.y + 1.6, shore.z - 1.75, z - 1.4), Vector2(1.28, 2.45), true, 1.5)
	# The exposed banks are genuine absences in the walkable strip. A recessed
	# crescent of still water catches moonlight on the river side of each fold.
	for room: String in ["ChannelD1", "ChannelD2", "ChannelD3"]:
		var pool_rows: Array[PackedVector3Array] = []
		for d: Dictionary in _decks:
			if d.name != room:
				continue
			for station: Vector4 in ([d.s, d.n] if pool_rows.is_empty() else [d.n]):
				var lip := Vector3(station.y, station.w - 1.0, station.x)
				var span := 1.35 + 0.38 * cos(station.x * 0.85)
				pool_rows.append(PackedVector3Array([lip + Vector3.LEFT * 0.14,
					lip + Vector3.LEFT * span, lip + Vector3.LEFT * (span + 0.35) + Vector3.DOWN * 0.23]))
		_skin(&"glass", pool_rows, Vector3.UP, Color(0.35, 0.67, 0.70, 0.66))
	_petal_basin(Vector3(10.10, 2.75, -99.6), Vector2(1.6, 3.8), true, 0.15)
	_petal_basin(Vector3(11.51, 1.85, -101.2), Vector2(1.9, 3.4), true, 2.1)
	_pond_pads("Pool08c", -95.4, 1.0, 7)
	_pond_pads("Pool08c", -100.3, 1.0, 6)


## Wind-shaped groves silhouette the ravine. The far crowns remain off the combat sightline.
func _bank_groves() -> void:
	for spec: Array in [["Gate07g", -111.0, 1.0], ["Gate07g", -118.0, 0.90],
			["ColonnadeU2", -51.6, 1.0], ["ColonnadeU2", -56.2, 0.80], ["ChannelD2", -54.0, 0.88],
			["ChannelD2", -59.2, 1.0], ["FountainCourt", -139.4, 1.16], ["FountainCourt", -145.0, 0.88],
			["Pool08c", -95.7, 1.04], ["Pool08c", -100.4, 0.83]]:
		var z: float = spec[1]
		var section: Vector3 = _layout.section(spec[0], z)
		if not section.is_finite():
			continue
		var size: float = spec[2]
		var west := Vector3(section.x, section.z, z)
		var east := Vector3(section.y, section.z, z)
		var crown := AABB(west - Vector3(5.4, 1.4, 2.1) * size, Vector3(4.65, 4.85, 5.0) * size)
		if clear_of_sight(crown):
			tall.append(crown)
			var base: Vector3 = west + Vector3(-0.96, -1.4, 0.24) * size
			var trunk: Vector3 = west + Vector3(-2.32, 2.14, 0.51) * size
			_root(PackedVector3Array([base, west + Vector3(-1.15, 0.23, -0.30) * size,
				trunk, trunk + Vector3(-1.90, 0.45, -2.13) * size]), 0.87 * size, 0.93)
			for branch: int in 4:
				var reach: Vector3 = trunk + Vector3(-1.13 - branch * 0.39, 0.36 + 0.26 * cos(branch * 2.5),
					-1.56 + 1.03 * branch) * size
				_root(PackedVector3Array([trunk + Vector3(0.45, -0.38, 0.0) * size,
					trunk.lerp(reach, 0.48) + Vector3.UP * 0.26 * size, reach]), 0.37 * size)
				_bush(reach, Vector3(0.82, 0.31, 0.73) * size, _look.wine_dark)
				_bloom(reach, 1.12 * size, 44)
				_bloom(reach + Vector3(0.74, -0.29, 0.53) * size, 0.65 * size, 18)
		# Low roots and blossoms can lean out and down on the near bank.
		var feet: Vector3 = east + Vector3(0.18, -0.25, -0.21) * size
		_root(PackedVector3Array([feet, feet + Vector3(0.54, -0.05, 0.56) * size,
			feet + Vector3(1.35, -0.76, 1.18) * size, feet + Vector3(2.04, -1.48, 0.69) * size]), 0.59 * size)
		for tuft: int in 4:
			var at: Vector3 = feet + Vector3(0.32 + tuft * 0.20, 0.12 - tuft * 0.13, -0.49 + 0.41 * tuft) * size
			_bush(at, Vector3(0.47, 0.19, 0.43) * size, _look.hedge)
			_bloom(at + Vector3.UP * 0.14 * size, 0.62 * size, 17)


## Localized thickets frame the rooms in depth. Near crowns grow down into the ravine;
## far crowns can rise where they stay outside the camera rays to the lane.
func _ravine_frame() -> void:
	var before: int = _rng.state
	for spec: Array in [["Gate07g", -106.6, -1.0, 1.0], ["Gate07g", -111.7, 1.0, 1.06],
			["Gate07g", -116.3, -1.0, 1.05], ["Gate07g", -119.3, 1.0, 1.16],
			["ColonnadeU2", -51.7, -1.0, 1.28], ["ColonnadeU2", -55.7, 1.0, 1.10],
			["ColonnadeU2", -59.1, -1.0, 1.24], ["ChannelD2", -53.1, 1.0, 1.13],
			["ChannelD2", -54.2, -1.0, 0.94], ["ChannelD2", -59.4, 1.0, 1.19],
			["FountainCourt", -136.2, -1.0, 1.17], ["FountainCourt", -142.4, 1.0, 1.14],
			["FountainCourt", -146.1, -1.0, 1.16], ["Pool08c", -94.7, -1.0, 1.06], ["Pool08c", -99.2, 1.0, 1.07]]:
		var z: float = spec[1]
		var section: Vector3 = _layout.section(spec[0], z)
		if not section.is_finite():
			continue
		var side: float = spec[2]
		var scale: float = spec[3]
		var edge := Vector3(section.x if side < 0.0 else section.y, section.z, z)
		var out := Vector3.RIGHT * side
		var crown: Vector3 = edge + out * 2.73 * scale + Vector3.UP * (1.02 if side < 0.0 else -0.58) * scale
		var bulk := Vector3(1.73, 1.17, 2.45) * scale
		var bounds := AABB(crown - bulk, bulk * 2.0)
		if not clear_of_sight(bounds):
			continue
		tall.append(bounds)
		var foot: Vector3 = edge + out * 1.15 * scale + Vector3.DOWN * 1.62 * scale
		_art.batch.clump(&"hedge", foot, Vector3(1.58, 0.62, 1.93) * scale, _look.hedge.darkened(0.41), _rng)
		for branch: int in 5:
			var turn: float = branch * 2.39 + z
			var spread := Vector3(cos(turn) * 0.75, sin(turn) * 0.31, sin(turn) * 1.45) * scale
			var head: Vector3 = crown + spread
			_root(PackedVector3Array([foot, foot.lerp(head, 0.52) + out * (0.22 - 0.10 * branch) * scale,
				head + Vector3.DOWN * 0.21 * scale, head + spread * 0.44]), (0.72 - branch * 0.09) * scale, 0.82, 0.46)
			_thicket(head, scale)
		for shoot: int in 3:
			var base: Vector3 = foot + Vector3(0.0, 0.05, (shoot - 1) * 0.76) * scale
			var tip: Vector3 = edge + out * (0.19 + shoot * 0.19) * scale + Vector3(0.0, -0.25, shoot - 1.0) * scale
			_root(PackedVector3Array([base, base.lerp(tip, 0.6) + Vector3.UP * 0.35 * scale, tip]), 0.49 * scale, 0.55, 0.44)
	_rng.state = before


## Uneven blossom crowns cast dappled shade. Only the upper faces catch the lighter petals.
func _thicket(center: Vector3, scale: float) -> void:
	for index: int in 5:
		var angle: float = index * 2.39
		var at: Vector3 = center + Vector3(cos(angle) * 0.42, sin(angle * 0.78) * 0.23, sin(angle) * 0.50) * scale
		var tint: Color = _look.wine_dark.lerp(_look.wine, _rng.randf_range(0.0, 0.33))
		_art.batch.clump(&"hedge", at, Vector3(0.47, 0.28, 0.53) * scale, tint, _rng)
		for petal: int in 16:
			var ray := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.52, 0.82), _rng.randf_range(-1.0, 1.0))
			var leaf: Vector3 = at + ray * Vector3(0.64, 0.35, 0.68) * scale
			var pink: Color = tint.lerp(_look.petal, pow(_rng.randf(), 2.4) * 0.73)
			_art.batch.leaf(&"hedge", leaf, Vector3.UP + ray, Vector3.FORWARD.rotated(Vector3.UP, angle + petal),
				_rng.randf_range(0.19, 0.38) * scale, pink)


## Recessed spillways mark the wet bands. Their threads hug the cliff instead of crossing the lane.
func _rim_water() -> void:
	for spec: Array in [["Gate07g", -108.7, 1.0], ["Gate07g", -110.4, 1.0], ["Gate07g", -114.6, -1.0],
			["Gate07g", -109.0, -1.0], ["Gate07g", -110.0, -1.0],
			["ColonnadeU2", -53.8, -1.0], ["ColonnadeU2", -56.0, -1.0], ["ColonnadeU2", -56.7, 1.0],
			["FountainCourt", -140.3, 1.0], ["FountainCourt", -144.7, -1.0]]:
		var z: float = spec[1]
		var section: Vector3 = _layout.section(spec[0], z)
		if not section.is_finite():
			continue
		var side: float = spec[2]
		var at := Vector3(section.x if side < 0.0 else section.y, section.z - 0.43, z)
		var out := Vector3.RIGHT * side
		var rows: Array[PackedVector3Array] = []
		for step: int in 9:
			var t: float = step / 8.0
			var shoulder: Vector3 = at + out * (0.39 + t * 1.13) + Vector3.DOWN * (t * t * minf(4.8, at.y - _land_y))
			var row := PackedVector3Array()
			for edge: int in 6:
				var flow: float = (edge - 2.5) * (0.30 - 0.10 * t)
				row.append(shoulder + Vector3(side * 0.066 * sin(edge * 2.9), 0.07 * sin(edge + t * PI), flow))
			rows.append(row)
		_skin(&"glass", rows, out + Vector3.UP, Color(0.67, 0.82, 0.84, 0.88))
		for strand: int in 5:
			var span: float = (strand - 2) * 0.23
			var lip: Vector3 = at + out * (0.57 + sin(strand) * 0.05) + Vector3.BACK * span
			var seconds: float = sqrt(2.0 * maxf(0.4, minf(4.4, lip.y - _land_y)) / 9.8)
			_stream(lip, out * (0.47 + absf(span) * 0.48), seconds, 0.034, 10)


## Concentric stone steps around a dry drain, repeated at different elevations outside the road.
func _dry_basin(at: Vector3, radius: Vector2, broken: bool) -> void:
	var bounds := AABB(Vector3(at.x - radius.x, _land_y, at.z - radius.y),
		Vector3(radius.x * 2.0, at.y - _land_y + 0.85, radius.y * 2.0))
	if _overlaps_floor(bounds, 0.1) or not clear_of_sight(bounds):
		return
	dry_basins.append(bounds)
	_petal_basin(at, radius, false, 0.42 if broken else 0.0)
	if not broken:
		_basin_petals(at, radius)


## Scalloped terraces are connected surfaces with gently folded lips.
func _petal_basin(at: Vector3, radius: Vector2, wet: bool, turn: float) -> void:
	var profile: Array[Vector2] = [Vector2(0.05, 0.04), Vector2(0.30, 0.05), Vector2(0.47, 0.07),
		Vector2(0.52, 0.19), Vector2(0.62, 0.20), Vector2(0.66, 0.32), Vector2(0.77, 0.33),
		Vector2(0.83, 0.48), Vector2(0.96, 0.51), Vector2(1.0, 0.42), Vector2(0.95, _land_y - at.y)]
	var rows: Array[PackedVector3Array] = []
	for index: int in 29:
		var angle: float = TAU * index / 28.0
		var scallop: float = 0.83 + 0.15 * sin(angle * 5.0 + turn) + 0.02 * cos(angle * 3.0)
		var direction := Vector3(cos(angle) * radius.x, 0.0, sin(angle) * radius.y)
		var row := PackedVector3Array()
		for point: Vector2 in profile:
			row.append(at + direction * (scallop * point.x) + Vector3.UP * (point.y + 0.032 * sin(angle * 5.0 + turn)))
		rows.append(row)
	_skin(&"floor", rows, Vector3.UP, _look.wall.lerp(_look.moss, 0.24))
	if wet:
		var sheets: Array[PackedVector3Array] = []
		var lips: Array[PackedVector3Array] = []
		for row: PackedVector3Array in rows:
			sheets.append(PackedVector3Array([at + (row[0] - at) * Vector3(1, 0, 1) + Vector3.UP * 0.17,
				at + (row[3] - at) * Vector3(1, 0, 1) + Vector3.UP * 0.17]))
			lips.append(PackedVector3Array([row[7] + Vector3.UP * 0.011, row[8] + Vector3.UP * 0.011]))
		_skin(&"glass", sheets, Vector3.UP, Color(0.39, 0.67, 0.68, 0.55))
		_skin(&"floor", lips, Vector3.UP, _look.coping.lerp(_look.channel, 0.5))


func _basin_petals(at: Vector3, radius: Vector2) -> void:
	var before: int = _rng.state
	var faded: Color = _look.petal.lerp(_look.coping, 0.58).lightened(0.08)
	for index: int in 21:
		var t: float = index / 20.0
		var angle: float = lerpf(0.48, 2.84, t)
		var sweep: float = lerpf(0.48, 0.92, t)
		var lift: float = 0.45 + 1.05 * sin(t * PI)
		var loose := Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.13, 0.13), _rng.randf_range(-0.18, 0.18))
		_petal(at + Vector3(cos(angle) * radius.x * sweep, lift, sin(angle) * radius.y * sweep) + loose,
			faded.darkened(_rng.randf_range(0.0, 0.22)))
	_rng.state = before


func _court_landmarks() -> void:
	for index: int in 5:
		var z: float = -129.0 - index * 4.8
		_stand(Vector3(-14.0, 5.0, z), 0.75)
		_art.batch.module(&"stone", PILLAR, _at(Vector3(-14.0, 5.0, z), 0.0, Vector3(0.72, 1.45 if index != 2 else 0.6, 0.72)), _tint)
		_note(Vector3(-14.0, 5.0, z), 0.5, 3.35, 0.5)
		if index == 3 or index == 0:
			_art.batch.box(&"stone", Vector3(-14.0, 8.5, z - 2.4), Vector3(0.8, 0.32, 5.6), _look.coping)
		_strands(Vector3(-13.5, 7.6, z), Vector3.RIGHT, 1.9, 3)
	_gate_roots(Vector3(-14.9, 5.0, -133.8), 1.12)
	_petal_basin(Vector3(15.2, 2.45, -141.0), Vector2(3.0, 7.1), true, 1.5)
	_pond_pads("FountainCourt", -132.8, -1.0, 8)
	_pond_pads("FountainCourt", -136.7, -1.0, 9)
	_pond_pads("FountainCourt", -140.2, 1.0, 10)
	_pond_pads("FountainCourt", -145.8, 1.0, 7)
	_pond_pads("FountainCourt", -148.5, -1.0, 6)
	_petal_basin(Vector3(17.1, 1.15, -142.6), Vector2(3.8, 7.6), true, 2.4)
	_cascade(Vector3(-15.6, 7.2, -133.0), 1.25)
	_cascade(Vector3(-17.25, 8.35, -133.8), 1.35)
	_arch(Vector3(0, 5, -153.8), 0.0, 1.35)
	_arch(Vector3(-8.6, 5, -152.6), 18.0, 0.9)
	_arch(Vector3(8.6, 5, -152.6), -18.0, 0.9)
	for at: Vector3 in [Vector3(-4.6, 5, -151.6), Vector3(4.6, 5, -151.6), Vector3(-13.4, 5, -150.8), Vector3(13.4, 5, -150.8)]:
		_lantern(at)
	for at: Vector3 in [Vector3(-6.4, _land_y, -155), Vector3(6.6, _land_y, -155.5), Vector3(-16, _land_y, -154),
			Vector3(15.5, _land_y, -153)]:
		_tree(at, 5.4 + _rng.randf_range(0.0, 1.2), true)


## Piers under the upper colonnade's columns and what is left of the beams on top of them.
func _colonnade() -> void:
	for index: int in _columns.size():
		var foot: Vector3 = _columns[index]
		_stand(foot, 0.95)
		var height: float = [1.30, 0.77, 1.18, 0.48][index % 4]
		_art.batch.module(&"stone", PILLAR, _at(foot, 0.0, Vector3(0.66, height, 0.66)), _tint)
		_note(foot, 0.5, height * 2.3, 0.5)
		if index % 2 == 0:
			_strands(foot + Vector3(0.42, height * 2.1, 0.0), Vector3.RIGHT, 1.45, 3)


func _arch(at: Vector3, yaw: float, size: float) -> void:
	var span := Vector3(2.95, 0.0, 0.7) * size
	var turned := Vector3(absf(span.x * cos(deg_to_rad(yaw))) + absf(span.z * sin(deg_to_rad(yaw))), 0.0,
		absf(span.x * sin(deg_to_rad(yaw))) + absf(span.z * cos(deg_to_rad(yaw))))
	var box := AABB(at - turned, turned * 2.0 + Vector3.UP * 4.8 * size)
	if not clear_of_sight(box):
		push_warning("Garden art: an arch at %s would hide a floor" % at)
		return
	tall.append(box)
	var height: float = at.y - _land_y
	if height > 0.1:
		_art.batch.box(&"base", at + Vector3.DOWN * height * 0.5, Vector3(5.9 * size, height, 1.4 * size),
			_look.skirt, deg_to_rad(yaw))
	_art.batch.module(&"stone", ARCH, _at(at, yaw, Vector3.ONE * size), _tint)
	var face: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
	var across: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(yaw))
	for side: float in [-1.0, 1.0]:
		_strands(at + across * side * 2.2 * size + face * 0.66 * size + Vector3.UP * 3.0 * size, face, 2.0 * size, 3)


## A stone pier from the land up to `top`.
func _stand(top: Vector3, width: float) -> void:
	var height: float = top.y - _land_y
	if height > 0.05:
		_art.batch.box(&"base", top + Vector3.DOWN * height * 0.5, Vector3(width, height, width), _look.skirt)


func _lantern(at: Vector3) -> void:
	var box := AABB(at - Vector3(0.4, 0.0, 0.4), Vector3(0.8, 2.1, 0.8))
	if not clear_of_sight(box) or _overlaps_floor(box, 0.05):
		return
	tall.append(box)
	_stand(at, 0.7)
	_art.batch.box(&"stone", at + Vector3.UP * 0.12, Vector3(0.6, 0.24, 0.6), _look.coping)
	_art.batch.box(&"stone", at + Vector3.UP * 0.82, Vector3(0.24, 1.2, 0.24), _look.wall)
	_art.batch.box(&"glow", at + Vector3.UP * 1.6, Vector3(0.26, 0.36, 0.26), _look.lantern)
	for side: Vector3 in [Vector3(0.18, 0, 0.18), Vector3(-0.18, 0, 0.18), Vector3(0.18, 0, -0.18), Vector3(-0.18, 0, -0.18)]:
		_art.batch.box(&"stone", at + Vector3.UP * 1.6 + side, Vector3(0.08, 0.44, 0.08), _look.iron)
	_art.batch.box(&"stone", at + Vector3.UP * 1.9, Vector3(0.62, 0.14, 0.62), _look.coping)
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3.UP * 1.75
	lamp.light_color = _look.lantern
	lamp.light_energy = 0.85
	lamp.omni_range = 5.5
	lamp.light_specular = 0.2
	_art.add_child(lamp, true)


## A burnt post of Veyr's road, south of where the garden starts.
func _stump(at: Vector3) -> void:
	var box := AABB(at - Vector3(0.5, 0.0, 0.5), Vector3(1.0, 1.9, 1.0))
	if not clear_of_sight(box) or _overlaps_floor(box, 0.05):
		return
	tall.append(box)
	_stand(at, 0.6)
	var head: Vector3 = at + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(1.2, 1.7), _rng.randf_range(-0.2, 0.2))
	_art.batch.limb(&"stone", at, head, 0.17, 0.1, _look.bark)
	_art.batch.limb(&"stone", at.lerp(head, 0.6), head + Vector3(0.35, -0.1, -0.2), 0.06, 0.02, _look.bark, 4)


# ---- water -------------------------------------------------------------------

## The pool's basin: a rim around still water, with three jets caught in mid-air above it.
func _basin(foot: Vector3, size: Vector3) -> void:
	# Mark the full rectangular blocker even where the scalloped rim recedes.
	_art.batch.box(&"stone", foot + Vector3.UP * 0.15, Vector3(size.x, 0.3, size.z), _look.coping.lerp(_look.wall, 0.5))
	var rows: Array[PackedVector3Array] = []
	var water_rows: Array[PackedVector3Array] = []
	for index: int in 37:
		var angle: float = TAU * index / 36.0
		var outward := Vector3(signf(cos(angle)) * pow(absf(cos(angle)), 0.54) * size.x * 0.5, 0,
			signf(sin(angle)) * pow(absf(sin(angle)), 0.54) * size.z * 0.5)
		var fold: float = 0.92 + sin(angle * 5.0) * 0.07
		var edge: Vector3 = outward * fold
		var top: Vector3 = foot + Vector3.UP * size.y
		rows.append(PackedVector3Array([top + edge * 0.74 - Vector3.UP * 0.11, top + edge * 0.83 + Vector3.UP * 0.02,
			top + edge + Vector3.UP * 0.07, top + edge * 1.04 - Vector3.UP * 0.035,
			top + edge * 0.93 - Vector3.UP * 0.16, top + edge * 0.89 - Vector3.UP * 0.21,
			foot + edge * 0.88 + Vector3.UP * 0.18, foot + edge * 0.99 + Vector3.UP * 0.12, foot + edge * 0.97]))
		water_rows.append(PackedVector3Array([top + outward * 0.008 - Vector3.UP * 0.06,
			top + edge * 0.81 - Vector3.UP * 0.06]))
	_skin(&"floor", rows, Vector3.UP, _look.coping.lerp(_look.channel, 0.35))
	_skin(&"glass", water_rows, Vector3.UP, Color(0.31, 0.54, 0.60, 0.89))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4796
	for corner: Vector2 in [Vector2(-0.96, 0.90), Vector2(0.94, -0.78), Vector2(-0.93, -0.87), Vector2(0.99, 0.82)]:
		var at: Vector3 = foot + Vector3(corner.x * size.x * 0.5, 0.012, corner.y * size.z * 0.5)
		for index: int in 23:
			var sprig := at + Vector3(rng.randf_range(-0.46, 0.46), rng.randf_range(0.025, 0.13), rng.randf_range(-0.64, 0.64))
			var tint: Color = _look.moss.lerp(_look.hedge, rng.randf_range(0.26, 0.86))
			if index % 5 == 0:
				tint = _look.wine.lerp(_look.petal, 0.40)
			_art.batch.leaf(&"foliage", sprig, Vector3.UP,
				Vector3.FORWARD.rotated(Vector3.UP, rng.randf_range(0.0, TAU)), rng.randf_range(0.13, 0.27), tint)
	_lotus(foot + Vector3(-0.45, size.y + 0.07, -2.45), 1.07, 0.34)
	for index: int in 3:
		var center: Vector3 = foot + Vector3(0.28 * sin(index * 2.4), size.y - 0.027, (index - 1) * 1.45)
		_lily_pad(center, 0.49 - 0.075 * index, index * 2.7)
	for index: int in 3:
		var at: Vector3 = foot + Vector3(0.0, size.y + 0.05, (index - 1) * 2.5)
		# Kept low: the basin stands inside a fight floor.
		var height: float = 0.6 if index == 1 else 0.4
		_stream(at, Vector3(0, sqrt(19.6 * height), 0), sqrt(2.0 * height / 9.8), 0.05, 9)
		for spoke: int in 6:
			var turn: float = TAU * spoke / 6.0 + index
			_stream(at + Vector3.UP * height, Vector3(cos(turn) * 0.95, 0.5, sin(turn) * 0.95), 0.5, 0.022, 9)


## Pads overlap in irregular colonies. Keep the broad court center clear for tells.
func _pond_pads(room: String, z: float, side: float, count: int) -> void:
	for index: int in count:
		var t: float = index / float(count - 1)
		var path: float = z + (t - 0.5) * (2.2 + count * 0.13) + 0.27 * sin(index * 2.39)
		var station: Vector3 = _layout.section(room, path)
		if not station.is_finite():
			continue
		var edge: float = station.x if side < 0.0 else station.y
		var offset: float = 0.35 + 1.22 * sin(t * PI) * (0.49 + 0.51 * sin(0.77 + index * 2.39))
		var radius: float = 0.27 + 0.29 * (0.5 + 0.5 * cos(index * 3.17 + z))
		_lily_pad(Vector3(edge - side * offset, station.z + 0.026 + (index % 3) * 0.032, path),
			radius, path * 2.26, index % 3 == 1 and t < 0.84)


func _lily_pad(center: Vector3, radius: float, turn: float, flowering := true) -> void:
	var rows: Array[PackedVector3Array] = []
	var rims: Array[PackedVector3Array] = []
	for index: int in 19:
		var angle: float = turn + 0.17 + (TAU - 0.34) * index / 18.0
		var fan: float = 1.0 + 0.047 * sin(angle * 8.0) + 0.026 * sin(angle * 15.0)
		var edge := Vector3(cos(angle), 0.0, sin(angle) * 0.87) * radius * fan
		var rim: Vector3 = center + edge + Vector3.UP * (0.019 + 0.017 * sin(angle * 3.0))
		rows.append(PackedVector3Array([center + edge * 0.018, rim]))
		rims.append(PackedVector3Array([rim + Vector3.UP * 0.003, rim - edge * 0.081 + Vector3.UP * 0.004]))
	var pad: Color = _look.hedge.lerp(_look.moss, 0.44 + 0.32 * sin(turn)).darkened(0.12)
	_skin(&"foliage", rows, Vector3.UP, pad)
	_skin(&"foliage", rims, Vector3.UP, pad.lightened(0.13))
	for index: int in [2, 5, 8, 11, 14, 17]:
		_art.batch.limb(&"foliage", center + Vector3.UP * 0.005, rows[index][1].lerp(center, 0.12), 0.009, 0.003, pad.lightened(0.12), 3)
	if not flowering:
		return
	var heart: Vector3 = center + Vector3.UP * (0.075 + radius * 0.14)
	for tier: int in 2:
		var span: float = radius * (0.54 if tier == 0 else 0.35)
		var tint: Color = _look.wine.lerp(_look.petal.lightened(0.13), 0.37 + tier * 0.39)
		for index: int in 6:
			var angle: float = turn + TAU * index / 6.0 + tier * 0.39
			var stem := Vector3(cos(angle), 0.0, sin(angle))
			_art.batch.leaf(&"foliage", heart + stem * span * 0.38 + Vector3.UP * tier * span * 0.19,
				Vector3.UP - stem * (0.49 + tier * 0.26), stem, span * (1.09 + tier * 0.14), tint)
	_art.batch.clump(&"foliage", heart + Vector3.UP * 0.039, Vector3.ONE * radius * 0.13, Color("af8c54"), _rng)


func _fountain(foot: Vector3, size: Vector3) -> void:
	var top: float = foot.y + size.y
	# A moulded plinth curves around the carved faces and still fits the blocker.
	var rows: Array[PackedVector3Array] = []
	var rim: Array[PackedVector3Array] = []
	var water_rows: Array[PackedVector3Array] = []
	var profile: Array[Vector2] = [Vector2(0.97, 0.0), Vector2(0.98, 0.10), Vector2(0.94, 0.16),
		Vector2(0.87, 0.25), Vector2(0.87, 0.73), Vector2(0.95, 0.80), Vector2(0.98, 0.91),
		Vector2(0.98, 1.0), Vector2(0.72, 1.0), Vector2(0.65, 0.79)]
	for index: int in 49:
		var angle: float = TAU * index / 48.0
		var edge := Vector3(signf(cos(angle)) * pow(absf(cos(angle)), 0.36) * size.x * 0.5, 0,
			signf(sin(angle)) * pow(absf(sin(angle)), 0.42) * size.z * 0.5)
		edge.z *= 0.97 + 0.028 * cos(edge.x * 5.4)
		var row := PackedVector3Array()
		for course: Vector2 in profile:
			row.append(foot + edge * course.x + Vector3.UP * course.y * size.y)
		rows.append(row)
		rim.append(PackedVector3Array([foot + edge * 0.988 + Vector3.UP * (size.y * 0.90),
			foot + edge * 0.989 + Vector3.UP * (size.y * 0.96)]))
		var level: Vector3 = foot + Vector3.UP * (size.y * 0.956)
		water_rows.append(PackedVector3Array([level + edge * 0.001, level + edge * 0.73]))
	_skin(&"floor", rows, Vector3.RIGHT, _look.wall.lerp(_look.coping, 0.37))
	_skin(&"foliage", rim, Vector3.RIGHT, FOUNTAIN_BRONZE)
	_skin(&"glass", water_rows, Vector3.UP, Color(0.31, 0.57, 0.63, 0.88))
	_art.batch.box(&"stone", foot + Vector3.UP * size.y * 0.76, Vector3(size.x * 0.68, size.y * 0.33, size.z * 0.68),
		_look.channel.darkened(0.22))
	# Five carved shells follow the south face. Only the tips carry bronze.
	for index: int in range(-2, 3):
		var center: Vector3 = foot + Vector3(index * 0.91, size.y * 0.44, size.z * 0.432)
		var shell: Array[PackedVector3Array] = []
		for step: int in 11:
			var t: float = step / 10.0
			var width: float = sin(PI * t) * 0.35 + 0.012
			var row := PackedVector3Array()
			for ray: int in range(-2, 3):
				var cross: float = ray * 0.5
				row.append(center + Vector3(cross * width, (t - 0.5) * 0.51,
					0.017 + width * (0.24 - 0.30 * cross * cross)))
			shell.append(row)
		_skin(&"floor", shell, Vector3.BACK, FOUNTAIN_CARTOUCHE)
		for edge: int in [0, 2, 4]:
			for step: int in range(1, shell.size()):
				_art.batch.limb(&"foliage", shell[step - 1][edge] + Vector3.BACK * 0.014,
					shell[step][edge] + Vector3.BACK * 0.014, 0.023, 0.021, FOUNTAIN_BRONZE, 4)
	_lotus(Vector3(foot.x, top + 0.12, foot.z - 0.87), 2.35, 1.0)
	for index: int in 7:
		var angle: float = PI * (index + 0.5) / 7.0
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var from: Vector3 = foot + Vector3(0, size.y + 1.55, -1.05) + direction * 0.44
		_stream(from, direction * 2.52 + Vector3.UP * 0.78, 0.86, 0.057, 18)


## Broad, cupped petals rise from the rear of the reservoir. The outer fan is low toward the fight.
func _lotus(center: Vector3, radius: float, height: float) -> void:
	for tier: int in 2:
		var count: int = 8 if tier == 0 else 6
		for index: int in count:
			var angle: float = TAU * (index + tier * 0.42) / count
			var stem := Vector3(cos(angle), 0.0, sin(angle))
			var side := stem.cross(Vector3.UP)
			var span: float = radius * (0.58 if tier == 1 else 1.0)
			var lift: float = height * (0.46 - 0.60 * maxf(stem.z, 0.0) + 0.88 * maxf(-stem.z, 0.0) + 0.72 * tier)
			var rows: Array[PackedVector3Array] = []
			for step: int in 9:
				var t: float = step / 8.0
				var base: Vector3 = center + stem * (0.13 + span * t) + Vector3.UP * (0.10 * tier + lift * t * t)
				var width: float = (0.04 + sin(PI * t) * 0.43) * span
				var row := PackedVector3Array()
				for fin: int in 5:
					var cross: float = (fin - 2) * 0.5
					var rib: float = 0.089 * width if fin == 2 else 0.0
					row.append(base + side * (width * cross) + Vector3.UP * (cross * cross * width * 0.36 + rib))
				rows.append(row)
			_skin(&"floor", rows, Vector3.UP, Color("c9bfbd").lerp(Color("908381"), tier * 0.33))
			for edge: int in [0, 4]:
				for row: int in range(1, rows.size()):
					_art.batch.limb(&"foliage", rows[row - 1][edge], rows[row][edge], 0.016, 0.012, Color("af9e78"), 3)


## Curtains in the west ravine are layered behind the living bridge ribs.
func _bridge_falls() -> void:
	for spec: Vector3 in [Vector3(-26.7, 8.25, -48.5), Vector3(-26.4, 7.58, -51.3), Vector3(-27.8, 8.62, -54.7)]:
		var ledge: Array[PackedVector3Array] = []
		for station: int in 17:
			var t: float = station / 16.0
			var across: float = (t - 0.5) * 4.8
			var head: Vector3 = spec + Vector3(0.10 + 0.18 * sin(t * TAU), across * 0.17, across)
			ledge.append(PackedVector3Array([
				head + Vector3(-3.2, 0.83 + 0.24 * sin(t * TAU), 0),
				head + Vector3(-1.16, 0.38, 0),
				head + Vector3(0.32, 0.14, 0),
				head + Vector3(0.38, -0.38, 0),
				head + Vector3(-0.38, -1.85, 0),
			]))
		_skin(&"floor", ledge, Vector3.UP, _look.wall.lerp(_look.moss, 0.23))
		var rows: Array[PackedVector3Array] = []
		for step: int in 17:
			var t: float = step / 16.0
			var row := PackedVector3Array()
			for thread: int in 13:
				var flow: float = thread / 12.0 - 0.5
				var ripple: float = 0.15 * sin(thread * 2.32 + t * 4.0) + 0.07 * cos(thread * 5.11 - t * 7.0)
				row.append(spec + Vector3(0.15 + 1.18 * t + ripple,
					-10.35 * pow(t, 1.65) + flow * 0.64, flow * lerpf(3.7, 4.8, t)))
			rows.append(row)
		_skin(&"glass", rows, Vector3.RIGHT, Color(0.49, 0.76, 0.80, 0.76))
		_cascade(spec + Vector3(0.18, -0.05, 0.43), 1.16)


## A spout on the shortcut's east side, its fall stopped halfway to the land.
func _cascade(lip: Vector3, size: float) -> void:
	for band: int in 3:
		var rows: Array[PackedVector3Array] = []
		var drop: float = 2.64 + 0.47 * sin(lip.z + band * 2.2)
		for step: int in 9:
			var t: float = step / 8.0
			var base: Vector3 = lip + Vector3(0.18 + 1.58 * t, 0.18 * sin(t * PI) - drop * t * t, (band - 1) * 0.9) * size
			var row := PackedVector3Array()
			for edge: int in 6:
				var slide: float = (edge - 2.5) * (0.19 - 0.065 * t)
				row.append(base + Vector3(0.12 * sin(step * 0.61 + edge * 1.4), 0.09 * cos(edge + t * PI), slide) * size)
			rows.append(row)
		_skin(&"glass", rows, Vector3(1.0, 0.85, 0.0), Color(0.58, 0.80, 0.89, 0.48))
		for strand: int in 4:
			var from: Vector3 = lip + Vector3(0.32, 0.08, (band - 1) * 0.9 + (strand - 1.5) * 0.19)
			_stream(from, Vector3(1.8, 0.3, 0.03), 0.84, 0.035, 12)


## Water on a ballistic path, frozen: a glassy thread for the first half, loose drops after it.
func _stream(from: Vector3, velocity: Vector3, seconds: float, radius: float, parts: int) -> void:
	var previous: Vector3 = from
	for index: int in range(1, parts + 1):
		var t: float = seconds * index / parts
		var at: Vector3 = from + velocity * t + Vector3.DOWN * 4.9 * t * t
		if index * 2 <= parts:
			_art.batch.limb(&"glass", previous, at, radius * (1.0 - 0.3 * index / parts), radius * (1.0 - 0.3 * (index + 1) / parts),
				Color(_look.droplet, 0.68), 4)
		else:
			_drop(at + Vector3(_rng.randf_range(-0.03, 0.03), 0, _rng.randf_range(-0.03, 0.03)), at - previous,
				radius * _rng.randf_range(0.8, 1.35), 1.9)
		previous = at


func _drop(at: Vector3, along: Vector3, radius: float, stretch: float) -> void:
	var up := along.normalized() if along.length() > 0.001 else Vector3.UP
	var side := up.cross(Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP).normalized()
	_drops.append([Transform3D(Basis(side * radius, up * radius * stretch, side.cross(up) * radius), at), Color.WHITE])


# ---- planting ----------------------------------------------------------------

## Trees, hedges, ash heaps and burnt stumps on the land around the terraces.
func _scatter() -> void:
	var bounds := _bounds().grow(13.0)
	var z: float = bounds.position.y
	while z < bounds.end.y:
		var x: float = bounds.position.x
		while x < bounds.end.x:
			var at := Vector3(x + _rng.randf_range(-1.1, 1.1), _land_y, z + _rng.randf_range(-1.1, 1.1))
			x += 3.9
			if _overlaps_floor(AABB(at - Vector3(1.7, 0, 1.7), Vector3(3.4, 0.1, 3.4)), 0.3):
				continue
			var pick: float = _rng.randf()
			if _rng.randf() < _garden(at.z):
				if pick < 0.16:
					_tree(at, _rng.randf_range(3.6, 6.2), true)
				elif pick < 0.34:
					var turn: bool = _rng.randf() < 0.5
					_art.batch.box(&"hedge", at + Vector3.UP * 0.42, Vector3(2.6, 0.84, 0.7) if turn else Vector3(0.7, 0.84, 2.6),
						_look.hedge)
					for part: int in 4:
						_bush(at + (Vector3.RIGHT if turn else Vector3.BACK) * (part - 1.5) * 0.66 + Vector3.UP * 0.82,
							Vector3(0.42, 0.26, 0.42), _look.hedge)
				elif pick < 0.55:
					_bush(at + Vector3.UP * 0.42, Vector3.ONE * _rng.randf_range(0.5, 0.85), _look.hedge)
					_bloom(at + Vector3.UP * 0.95, 0.6, 12)
				elif pick < 0.62:
					_art.batch.limb(&"stone", at, at + Vector3.UP * 0.9, 0.35, 0.22, _look.wall)
					_art.batch.limb(&"stone", at + Vector3.UP * 0.9, at + Vector3.UP * 1.25, 0.22, 0.55, _look.coping)
					_bloom(at + Vector3.UP * 1.45, 0.45, 10)
			else:
				if pick < 0.14:
					_tree(at, _rng.randf_range(2.8, 4.8), false)
				elif pick < 0.4:
					for part: int in 3:
						_art.batch.box(&"stone", at + Vector3(_rng.randf_range(-0.8, 0.8), 0.2, _rng.randf_range(-0.8, 0.8)),
							Vector3(_rng.randf_range(0.4, 1.1), _rng.randf_range(0.3, 0.7), _rng.randf_range(0.3, 0.8)),
							_look.skirt, _rng.randf_range(0.0, TAU))
				elif pick < 0.62:
					_art.batch.clump(&"stone", at, Vector3(1.1, 0.4, 1.1), _look.ash_ground, _rng)
		z += 3.9


## A still tree. In the garden it keeps a crown of dark blossom; on the ash road it is bare.
func _tree(at: Vector3, height: float, blossom: bool) -> void:
	var box := AABB(at - Vector3(1.6, 0.0, 1.6), Vector3(3.2, height + 0.6, 3.2))
	if not clear_of_sight(box):
		return
	tall.append(box)
	var lean := Vector3(_rng.randf_range(-0.35, 0.35), height * 0.55, _rng.randf_range(-0.35, 0.35))
	_art.batch.limb(&"stone", at, at + lean, 0.26, 0.14, _look.bark)
	var turn: float = _rng.randf_range(0.0, TAU)
	for branch: int in 4:
		var angle: float = turn + TAU * branch / 4.0
		var from: Vector3 = at + lean * _rng.randf_range(0.75, 1.0)
		var to: Vector3 = from + Vector3(cos(angle) * 1.05, height * _rng.randf_range(0.16, 0.38), sin(angle) * 1.05)
		_art.batch.limb(&"stone", from, to, 0.1, 0.035, _look.bark, 5)
		if blossom:
			_art.batch.clump(&"hedge", to, Vector3(0.37, 0.28, 0.41), _look.wine_dark, _rng)
			_bloom(to, 0.96, 32)
		else:
			_art.batch.limb(&"stone", to, to + Vector3(cos(angle + 0.9), 0.55, sin(angle + 0.9)) * 0.55, 0.035, 0.008, _look.bark, 4)
	if blossom:
		# Petals let go and never landed; the ones that did lie on the soil.
		for index: int in 22:
			var fall := at + lean + Vector3(_rng.randf_range(-1.7, 1.7), _rng.randf_range(-height * 0.45, height * 0.35),
				_rng.randf_range(-1.7, 1.7))
			_petal(fall, _look.petal)
		for index: int in 8:
			_art.batch.leaf(&"foliage", at + Vector3(_rng.randf_range(-1.6, 1.6), 0.03, _rng.randf_range(-1.6, 1.6)),
				Vector3.UP, Vector3.FORWARD.rotated(Vector3.UP, _rng.randf_range(0.0, TAU)), 0.2, _look.wine)


func _bush(center: Vector3, radius: Vector3, color: Color) -> void:
	_art.batch.clump(&"hedge", center, radius, color, _rng)


func _bloom(center: Vector3, radius: float, count: int) -> void:
	for index: int in count:
		var out := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.4, 0.9), _rng.randf_range(-1.0, 1.0)).normalized()
		_art.batch.leaf(&"foliage", center + out * radius * _rng.randf_range(0.65, 1.05), out + Vector3.UP * 0.5,
			Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)),
			_rng.randf_range(0.18, 0.3), _look.wine.lerp(_look.petal, _rng.randf()))


## Petals (ash motes on the burnt road) hanging just off the walls, some still in the shape of the gust that took them.
func _drift() -> void:
	for rail_data: Dictionary in _rails:
		var a: Vector3 = rail_data.a
		var b: Vector3 = rail_data.b
		for index: int in ceili(a.distance_to(b) * 0.9):
			var at: Vector3 = a.lerp(b, _rng.randf()) - (rail_data.face as Vector3) * _rng.randf_range(0.3, 3.2)
			at.y += _rng.randf_range(-1.4, 2.0)
			_petal(at, _look.petal if _rng.randf() < _garden(at.z) else _look.wall)
		# A gust that had just lifted off the wall when time stopped.
		if rail_data.far and a.distance_to(b) > 4.0 and _rng.randf() < 0.55:
			var middle: Vector3 = a.lerp(b, _rng.randf_range(0.2, 0.8)) - (rail_data.face as Vector3) * 0.5
			var along: Vector3 = (b - a).normalized()
			var color: Color = _look.petal.darkened(0.12) if _rng.randf() < _garden(middle.z) else _look.wall
			for index: int in 34:
				var t: float = index / 33.0
				var swirl: float = t * TAU * 1.4
				var loose := Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.4, 0.4))
				_petal(middle + loose * (0.4 + t) + along * (t - 0.5) * 4.2 + Vector3.UP * (0.1 + t * 1.5 + sin(swirl) * 0.3)
					- (rail_data.face as Vector3) * (0.4 + cos(swirl) * 0.3 + t * 0.6), color)


## A petal is kept only off every floor's footprint and where no floor lies behind it on screen.
func _petal(at: Vector3, color: Color) -> void:
	var box := AABB(at - Vector3.ONE * 0.1, Vector3.ONE * 0.2)
	if _overlaps_floor(box, 0.25) or not clear_of_sight(box):
		return
	var turn := Basis.from_euler(Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(0.0, TAU), _rng.randf_range(-1.2, 1.2)))
	petals.append([Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.7, 1.25)), at), color])


# ---- helpers -------------------------------------------------------------------

## True when `box` hides no floor from the gameplay camera (or only as much as a rail would).
func clear_of_sight(box: AABB) -> bool:
	for deck: Dictionary in _decks:
		var floor_low: float = minf(deck.y0, deck.y1)
		if box.end.y <= floor_low + LOW_M:
			continue
		# The floor points a box hides lie north-west of it, further the higher it stands (from head height to feet).
		var near: float = maxf(box.position.y - floor_low - 1.6, 0.0) * _shift
		var far: float = (box.end.y - floor_low) * _shift
		if box.position.x - far < deck.x1 and box.end.x - near > deck.x0 \
				and box.position.z - far < deck.z0 and box.end.z - near > deck.z1:
			return false
	return true


func _overlaps_floor(box: AABB, margin: float) -> bool:
	for deck: Dictionary in _decks:
		if box.position.x < deck.x1 + margin and box.end.x > deck.x0 - margin and box.position.z < deck.z0 + margin \
				and box.end.z > deck.z1 - margin and box.end.y > minf(deck.y0, deck.y1) - DECK_DEPTH:
			return true
	return false


func _floor_near(at: Vector3) -> bool:
	for deck: Dictionary in _decks:
		if at.x > deck.x0 and at.x < deck.x1 and at.z < deck.z0 and at.z > deck.z1 and absf(_deck_y(deck, at.z) - at.y) < 1.5:
			return true
	return false


func _deck_y(deck: Dictionary, z: float) -> float:
	return lerpf(deck.y0, deck.y1, clampf((deck.z0 - z) / (deck.z0 - deck.z1), 0.0, 1.0))


func _is_root(deck_name: String) -> bool:
	return deck_name.begins_with("Colonnade") or deck_name.begins_with("Root")


func _has(deck_name: String) -> bool:
	return _decks.any(func(deck: Dictionary) -> bool: return deck.name == deck_name)


## 0 on the burnt road, 1 in the garden.
func _garden(z: float) -> float:
	return 1.0 if _map == 4 else clampf((-30.0 - z) / 75.0, 0.0, 1.0)


func _note(foot: Vector3, half_x: float, height: float, half_z: float) -> void:
	tall.append(AABB(foot - Vector3(half_x, 0.0, half_z), Vector3(half_x * 2.0, height, half_z * 2.0)))


func _at(origin: Vector3, yaw: float, size: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(size), origin)


## Veyr module materials, re-coloured as weathered Garden limestone.
func _tint(material: Material) -> Color:
	match material.resource_name if material != null else "":
		"Volcanic tuff":
			return _look.wall
		"Pearl ash":
			return _look.coping
		"Soot-dark coping", "Weathered basalt":
			return _look.wall.darkened(0.25)
		"Oak endgrain", "Blackened oak":
			return _look.timber.lerp(_look.coping, 0.25)
		"Hammered iron":
			return _look.iron.lerp(_look.wall, 0.27)
	return _look.coping.darkened(0.2)


## Verdigris bronze, darker on the iron: neither the red of harm nor the pale gold of the bars.
func _winch_tint(material: Material) -> Color:
	var iron: bool = material != null and material.resource_name == "Hammered iron"
	return _look.winch.darkened(0.45) if iron else _look.winch


func _multimesh(node_name: String, instances: Array, mesh: Mesh, material: Material) -> void:
	if instances.is_empty():
		return
	# Shuffled, so lowering the effects level thins them evenly.
	for index: int in range(instances.size() - 1, 0, -1):
		var other: int = _rng.randi_range(0, index)
		var held: Array = instances[index]
		instances[index] = instances[other]
		instances[other] = held
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = instances.size()
	for index: int in instances.size():
		multi.set_instance_transform(index, instances[index][0])
		multi.set_instance_color(index, instances[index][1])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_art.add_child(instance)
	_multimeshes.append(multi)


func _petal_mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.15), Vector3(0.09, 0.03, 0), Vector3(0, 0, 0.12),
		Vector3(-0.09, 0.03, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _petal_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = _look.wine_dark
	material.emission_energy_multiplier = 0.35
	return material


func _drop_mesh() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	return mesh


func _drop_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = _look.droplet
	return material
