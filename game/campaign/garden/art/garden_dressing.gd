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
const GROUND := preload("res://game/campaign/garden/art/garden_ground.gdshader")
const WATER := preload("res://game/campaign/garden/art/still_water.gdshader")
const MIST := preload("res://game/campaign/garden/art/still_mist.gdshader")

## The land under the terraces, below the lowest floor (0 m on both maps).
const BASE_Y := -1.6
const DECK_DEPTH := 0.8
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
var _water: ShaderMaterial
var _shift := 0.0


func _init(art: Node3D) -> void:
	_art = art
	_layout = art.layout
	_look = art.look
	_map = art.map
	_decks = _layout.decks
	_rng.seed = 5200 + _map
	# Floor metres hidden sideways (x and z alike) per metre a thing stands above the floor.
	_shift = sin(deg_to_rad(AshCombatCamera.BASE_YAW_DEG)) / tan(deg_to_rad(AshCombatCamera.PITCH_DEG))


func build() -> void:
	_ground()
	_foundations()
	for rail_data: Dictionary in _rails:
		_vines(rail_data)
		_planters(rail_data)
	if _has("Road07a"):
		_road_landmarks()
	if _has("Gate08a"):
		_terrace_landmarks()
	if _has("FountainCourt"):
		_court_landmarks()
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

func rail(corners: PackedVector3Array) -> void:
	var along_x: bool = absf(corners[1].x - corners[0].x) > absf(corners[0].z - corners[3].z)
	var a: Vector3 = (corners[0] + corners[3 if along_x else 1]) * 0.5
	var b: Vector3 = (corners[1 if along_x else 3] + corners[2]) * 0.5
	# The face the camera sees: south for a rail along X, east for a rail along Z.
	var face: Vector3 = Vector3.BACK if along_x else Vector3.RIGHT
	var middle: Vector3 = (a + b) * 0.5
	var far: bool = _floor_near(middle + face * 0.5)
	_rails.append({"a": a, "b": b, "face": face, "far": far})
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


func prop(center: Vector3, size: Vector3) -> void:
	var foot: Vector3 = center - Vector3.UP * size.y * 0.5
	if size.y > 3.0:
		# Garden gate posts.
		_art.batch.module(&"stone", PILLAR, _at(foot, 0.0, Vector3(size.x / 1.35, size.y / 2.3, size.z / 1.35)), _tint)
		_bush(foot + Vector3.UP * (size.y + 0.2), Vector3(0.62, 0.42, 0.62), _look.wine)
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


func water(mesh: MeshInstance3D) -> void:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = WATER
	mesh.material_override = _water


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
		earth.set_shader_parameter("dry_entrance", true)
	_sheet("Land", sheet, earth, Vector3(bounds.get_center().x, BASE_Y - 0.1, bounds.get_center().y))
	var haze := ShaderMaterial.new()
	haze.shader = MIST
	haze.set_shader_parameter("grain_map", _art.grain)
	haze.render_priority = -2
	_mist = _sheet("Mist", sheet, haze, Vector3(bounds.get_center().x, BASE_Y + 0.6, bounds.get_center().y))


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
		var south: float = deck.y0 - DECK_DEPTH
		var north: float = deck.y1 - DECK_DEPTH
		var inset := 0.14
		_art.batch.prism(&"base", PackedVector3Array([
			Vector3(deck.x0 + inset, south, deck.z0 - inset), Vector3(deck.x1 - inset, south, deck.z0 - inset),
			Vector3(deck.x1 - inset, north, deck.z1 + inset), Vector3(deck.x0 + inset, north, deck.z1 + inset),
			Vector3(deck.x0 + inset, BASE_Y - 0.1, deck.z0 - inset), Vector3(deck.x1 - inset, BASE_Y - 0.1, deck.z0 - inset),
			Vector3(deck.x1 - inset, BASE_Y - 0.1, deck.z1 + inset), Vector3(deck.x0 + inset, BASE_Y - 0.1, deck.z1 + inset),
		]), _look.skirt)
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
	var height: float = head.y - BASE_Y
	if height > 0.4:
		_art.batch.box(&"base", Vector3(head.x, BASE_Y + height * 0.5, head.z),
			Vector3(footprint.x, height, footprint.z), _look.wall.darkened(0.38))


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
			[Vector3(-6.7, 0, -98.4), 90.0, 0.86], [Vector3(-7.6, 0, -84), 94.0, 0.82]]:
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
	for spec: Array in [[Vector3(-12.5, BASE_Y, -17), 1.0], [Vector3(-13, BASE_Y, -55), 1.15],
			[Vector3(11, BASE_Y, -12), 0.55], [Vector3(10.5, BASE_Y, -38), 0.5], [Vector3(23, BASE_Y, -84), 0.8],
			[Vector3(14, BASE_Y, -99), 0.7]]:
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
		var crest := Vector3(edge + out * 0.12, BASE_Y + height, z)
		var toe := Vector3(edge + out * spread, BASE_Y - 0.11, z + rng.randf_range(-0.3, 0.3))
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
				shell.append(Vector3(shell[corner].x, BASE_Y - 0.16, shell[corner].z))
			_art.batch.prism(&"bank", shell, Color.WHITE)


func _road_retaining_wall() -> void:
	# The remaining two courses of a garden wall sink into the ash at different points down the bank.
	for step: int in 2:
		var head := Vector3(-7.9 + step * 0.78, 0.07 + step * 0.86, -3.9 - step * 0.83)
		for block: int in 5 - step:
			var top: Vector3 = head + Vector3.FORWARD * block * 1.16 + Vector3.UP * 0.22 * sin(block * 1.3)
			var height: float = top.y - BASE_Y
			_art.batch.box(&"stone", top - Vector3.UP * height * 0.5, Vector3(0.65, height, 1.12),
				_look.wall.darkened(0.22), -0.05)
			if block < 3:
				_art.batch.box(&"stone", top, Vector3(0.72, 0.10, 1.15),
					_look.coping.darkened(0.23), -0.05)


func _terrace_landmarks() -> void:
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
	for z: float in [-43.0, -55.5, -68.0]:
		_cascade(z)


## Concentric stone steps around a dry drain, repeated at different elevations outside the road.
func _dry_basin(at: Vector3, radius: Vector2, broken: bool) -> void:
	var bounds := AABB(Vector3(at.x - radius.x, BASE_Y, at.z - radius.y),
		Vector3(radius.x * 2.0, at.y - BASE_Y + 0.85, radius.y * 2.0))
	if _overlaps_floor(bounds, 0.1) or not clear_of_sight(bounds):
		return
	dry_basins.append(bounds)
	var sediment: Color = _look.soil.lerp(_look.ash_road, 0.4)
	var bed := CylinderMesh.new()
	bed.radial_segments = 12
	bed.rings = 0
	bed.top_radius = 0.96
	bed.bottom_radius = 0.96
	bed.height = bounds.size.y - 0.85
	var floor_center := Vector3(at.x, lerpf(BASE_Y, at.y, 0.5), at.z)
	_art.batch.add(&"stone", bed.surface_get_arrays(0), _at(floor_center, 0.0, Vector3(radius.x, 1.0, radius.y)), sediment)
	var stone: Color = _look.wall.lerp(_look.moss, 0.19).darkened(0.15)
	var pale: Color = _look.coping.lerp(_look.garden_paving, 0.32)
	for tier: int in 3:
		var inner: float = 0.36 + tier * 0.21
		var outer: float = inner + 0.22
		var top: float = at.y + 0.22 + tier * 0.24
		for block: int in 12:
			if broken and tier > 0 and block in [1, 2, 5 + tier]:
				continue
			var from: float = TAU * block / 12.0 + 0.012
			var to: float = TAU * (block + 1) / 12.0 - 0.012
			var first := Vector3(cos(from) * radius.x, 0.0, sin(from) * radius.y)
			var last := Vector3(cos(to) * radius.x, 0.0, sin(to) * radius.y)
			var center := Vector3(at.x, top, at.z)
			var corners := PackedVector3Array([center + last * inner, center + last * outer,
				center + first * outer, center + first * inner])
			for corner: int in 4:
				corners.append(Vector3(corners[corner].x, at.y - 0.04, corners[corner].z))
			var worn: Color = stone.lerp(pale, 0.26 + 0.12 * sin((block + tier * 3) * 3.1))
			_art.batch.prism(&"stone", corners, worn)
	var drain := Vector3(at.x, at.y + 0.026, at.z)
	_art.batch.box(&"stone", drain, Vector3(0.79, 0.07, 0.79), _look.iron.darkened(0.45), PI * 0.25)
	for slot: int in 4:
		var cover: Vector3 = drain + Vector3(0.0, 0.047, (slot - 1.5) * 0.17).rotated(Vector3.UP, PI * 0.25)
		_art.batch.box(&"stone", cover, Vector3(0.68, 0.035, 0.065), _look.coping.darkened(0.35), PI * 0.25)
	if not broken:
		_basin_petals(at, radius)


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
	_arch(Vector3(0, 5, -153.8), 0.0, 1.35)
	_arch(Vector3(-8.6, 5, -152.6), 18.0, 0.9)
	_arch(Vector3(8.6, 5, -152.6), -18.0, 0.9)
	for at: Vector3 in [Vector3(-4.6, 5, -151.6), Vector3(4.6, 5, -151.6), Vector3(-13.4, 5, -150.8), Vector3(13.4, 5, -150.8)]:
		_lantern(at)
	for at: Vector3 in [Vector3(-6.4, BASE_Y, -155), Vector3(6.6, BASE_Y, -155.5), Vector3(-16, BASE_Y, -154),
			Vector3(15.5, BASE_Y, -153)]:
		_tree(at, 5.4 + _rng.randf_range(0.0, 1.2), true)


## Piers under the upper colonnade's columns and what is left of the beams on top of them.
func _colonnade() -> void:
	for index: int in _columns.size():
		var foot: Vector3 = _columns[index]
		_stand(foot, 0.95)
		_art.batch.module(&"stone", PILLAR, _at(foot, 0.0, Vector3(0.66, 1.3, 0.66)), _tint)
		_note(foot, 0.5, 3.0, 0.5)
		if index % 3 != 2 and index + 1 < _columns.size():
			var middle: Vector3 = (foot + _columns[index + 1]) * 0.5
			_art.batch.box(&"stone", middle + Vector3.UP * 3.14, Vector3(0.62, 0.3, 5.2), _look.coping)
		if index % 2 == 0:
			_strands(foot + Vector3(0.48, 2.9, 0.0), Vector3.RIGHT, 2.2, 3)


func _arch(at: Vector3, yaw: float, size: float) -> void:
	var span := Vector3(2.95, 0.0, 0.7) * size
	var turned := Vector3(absf(span.x * cos(deg_to_rad(yaw))) + absf(span.z * sin(deg_to_rad(yaw))), 0.0,
		absf(span.x * sin(deg_to_rad(yaw))) + absf(span.z * cos(deg_to_rad(yaw))))
	var box := AABB(at - turned, turned * 2.0 + Vector3.UP * 4.8 * size)
	if not clear_of_sight(box):
		push_warning("Garden art: an arch at %s would hide a floor" % at)
		return
	tall.append(box)
	var height: float = at.y - BASE_Y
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
	var height: float = top.y - BASE_Y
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
	_art.batch.box(&"stone", foot + Vector3.UP * size.y * 0.5, size - Vector3(0.1, 0.0, 0.1), _look.wall)
	for side: float in [-1.0, 1.0]:
		_art.batch.box(&"stone", foot + Vector3(side * (size.x * 0.5 - 0.11), size.y + 0.04, 0), Vector3(0.22, 0.12, size.z),
			_look.coping)
		_art.batch.box(&"stone", foot + Vector3(0, size.y + 0.04, side * (size.z * 0.5 - 0.11)), Vector3(size.x, 0.12, 0.22),
			_look.coping)
	for index: int in 3:
		var at: Vector3 = foot + Vector3(0.0, size.y + 0.05, (index - 1) * 2.5)
		# Kept low: the basin stands inside a fight floor.
		var height: float = 0.6 if index == 1 else 0.4
		_stream(at, Vector3(0, sqrt(19.6 * height), 0), sqrt(2.0 * height / 9.8), 0.05, 9)
		for spoke: int in 6:
			var turn: float = TAU * spoke / 6.0 + index
			_stream(at + Vector3.UP * height, Vector3(cos(turn) * 0.95, 0.5, sin(turn) * 0.95), 0.5, 0.022, 9)


func _fountain(foot: Vector3, size: Vector3) -> void:
	var top: float = foot.y + size.y
	_art.batch.box(&"stone", foot + Vector3.UP * size.y * 0.5, size - Vector3(0.12, 0.0, 0.12), _look.wall)
	for side: float in [-1.0, 1.0]:
		_art.batch.box(&"stone", Vector3(foot.x + side * (size.x * 0.5 - 0.14), top + 0.06, foot.z), Vector3(0.28, 0.16, size.z),
			_look.coping)
		_art.batch.box(&"stone", Vector3(foot.x, top + 0.06, foot.z + side * (size.z * 0.5 - 0.14)), Vector3(size.x, 0.16, 0.28),
			_look.coping)
	# The stele behind the basin with two bowls, and the water it stopped pouring.
	var stele := Vector3(foot.x, foot.y, foot.z - 0.95)
	_art.batch.module(&"stone", PILLAR, _at(stele, 0.0, Vector3(0.82, 1.5, 0.36)), _tint)
	_note(stele, 0.65, 3.6, 0.3)
	var high: Vector3 = stele + Vector3(0, 3.55, 0.15)
	var low: Vector3 = stele + Vector3(0, 2.25, 0.5)
	for bowl: Array in [[high, 0.62], [low, 1.15]]:
		var center: Vector3 = bowl[0]
		_art.batch.limb(&"stone", center - Vector3.UP * 0.32, center, bowl[1] * 0.3, bowl[1], _look.coping, 10)
		_art.batch.limb(&"glass", center, center + Vector3.UP * 0.02, bowl[1] * 0.92, 0.01, Color(_look.droplet, 0.45), 10)
		for spoke: int in 9:
			var turn: float = PI * (spoke + 0.5) / 9.0
			var out := Vector3(cos(turn), 0.0, sin(turn))
			_stream(center + out * bowl[1], out * 0.75 + Vector3.UP * 0.35, sqrt(2.0 * (center.y - top) / 9.8) + 0.04, 0.024, 10)
	_stream(high, Vector3(0, 4.2, 0), 0.43, 0.06, 7)


## A spout on the shortcut's east side, its fall stopped halfway to the land.
func _cascade(z: float) -> void:
	var lip := Vector3(2.0, 3.6, z)
	_art.batch.box(&"stone", lip + Vector3(0.12, -0.1, 0), Vector3(0.5, 0.2, 0.9), _look.coping)
	for index: int in 5:
		var from: Vector3 = lip + Vector3(0.34, 0.0, (index - 2) * 0.15)
		_stream(from, Vector3(1.9 + _rng.randf_range(-0.2, 0.2), 0.3, 0.0), 1.06, 0.05 if index == 2 else 0.028, 16)
	for index: int in 26:
		var at := Vector3(4.3, BASE_Y + _rng.randf_range(0.05, 0.9), z) + Vector3(_rng.randf_range(-0.7, 0.7), 0,
			_rng.randf_range(-0.8, 0.8))
		_drop(at, Vector3.UP, _rng.randf_range(0.03, 0.06), 1.3)


## Water on a ballistic path, frozen: a glassy thread for the first half, loose drops after it.
func _stream(from: Vector3, velocity: Vector3, seconds: float, radius: float, parts: int) -> void:
	var previous: Vector3 = from
	for index: int in range(1, parts + 1):
		var t: float = seconds * index / parts
		var at: Vector3 = from + velocity * t + Vector3.DOWN * 4.9 * t * t
		if index * 2 <= parts:
			_art.batch.limb(&"glass", previous, at, radius * (1.0 - 0.3 * index / parts), radius * (1.0 - 0.3 * (index + 1) / parts),
				Color(_look.droplet, 0.55), 4)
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
			var at := Vector3(x + _rng.randf_range(-1.1, 1.1), BASE_Y, z + _rng.randf_range(-1.1, 1.1))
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
			_art.batch.clump(&"hedge", to, Vector3(0.62, 0.4, 0.62), _look.wine_dark, _rng)
			_bloom(to, 0.85, 14)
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


func _has(deck_name: String) -> bool:
	return _decks.any(func(deck: Dictionary) -> bool: return deck.name == deck_name)


## 0 on the burnt road, 1 in the garden.
func _garden(z: float) -> float:
	return 1.0 if _map == 4 else clampf((-30.0 - z) / 75.0, 0.0, 1.0)


func _note(foot: Vector3, half_x: float, height: float, half_z: float) -> void:
	tall.append(AABB(foot - Vector3(half_x, 0.0, half_z), Vector3(half_x * 2.0, height, half_z * 2.0)))


func _at(origin: Vector3, yaw: float, size: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(size), origin)


## Veyr module materials, re-coloured for the Garden's cool dusk.
func _tint(material: Material) -> Color:
	match material.resource_name if material != null else "":
		"Volcanic tuff":
			return _look.wall
		"Pearl ash":
			return _look.coping
		"Soot-dark coping", "Weathered basalt":
			return _look.wall.darkened(0.25)
		"Oak endgrain", "Blackened oak":
			return _look.timber
		"Hammered iron":
			return _look.iron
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
