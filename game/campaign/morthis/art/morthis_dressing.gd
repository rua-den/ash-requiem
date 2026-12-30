extends RefCounted
## Everything in Morthis that is not a floor. Places things from the layout's own decks and markers: tall things only
## where they can hide no floor from the gameplay camera (which looks from the south-east), low ones elsewhere.
## The one exception is the great bridge, built apart so morthis_art.gd can thin it. No colliders.

const Relics := preload("res://game/campaign/morthis/art/morthis_relics.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Look := preload("res://game/campaign/garden/art/garden_look.gd")
const GROUND := preload("res://game/campaign/garden/art/garden_ground.gdshader")
const MIST := preload("res://game/campaign/morthis/art/morthis_mist.gdshader")
const CONTACT := preload("res://game/campaign/morthis/art/morthis_contact.gdshader")

## The dead city's ground, well under the lowest floor (0 m).
const BASE_Y := -7.8
const DECK_DEPTH := 0.8
## A thing may stand this far above a floor on its camera side (the rails are 0.9 m).
const LOW_M := 1.2
## Selects the broken slate finish in morthis_masonry.gdshaderinc.
const SLATE_EDGE := 0.16
const MOURNER_AT := Vector3(-4.6, 4.45, -19.85)
const STATUE := Color("8d877d")
const HOLLOW := Color("161215")
const SHOE := Color("2b211e")
const PLATE := Color("cfc9b8")
const BRONZE := Color("5a4b3d")
const EMBER := Color("b44d18")
const THREAD := Color(0.93, 0.88, 0.74, 0.3)

## Bounds of every tall thing placed here (layout space).
var tall: Array[AABB] = []
## Bounds of the great bridge's parts, for the fade.
var bridge_boxes: Array[AABB] = []
## Tall things left out because they would have hidden a floor.
var left_out := 0
var memorials: Array[String] = []
var ruined_spans: Array[AABB] = []

var _art: Node3D
var _layout: Node3D
var _batch: Batch
var _look: Look
var _rng := RandomNumberGenerator.new()
var _stone_rng := RandomNumberGenerator.new()
var _city_rng := RandomNumberGenerator.new()
var _decks: Array[Dictionary] = []
var _rails: Array[Dictionary] = []
var _shafts: MeshInstance3D
var _mist: MeshInstance3D
## Floor metres hidden sideways (x and z alike) per metre a thing stands above the floor.
var _shift := 0.0


func _init(art: Node3D) -> void:
	_art = art
	_layout = art.layout
	_batch = art.batch
	_look = art.look
	_decks = _layout.decks
	_rng.seed = 7310
	_stone_rng.seed = 7311
	_city_rng.seed = 8903
	_shift = sin(deg_to_rad(AshCombatCamera.BASE_YAW_DEG)) / tan(deg_to_rad(AshCombatCamera.PITCH_DEG))


func build() -> void:
	_land()
	_foundations()
	_far_gate()
	_great_bridge()
	_viaducts()
	_memorials()
	_ruined_galleries()
	_shrines()
	_tomb_rows()
	_north_walls()
	_city_below()
	_bell_and_far_stair()
	_bridge_span()
	_wall_growth()
	_fallen_leaves()
	_low_graves()
	_shoes()
	_finds()
	_lamps()
	_ground_contacts()
	_threads()
	_dust()


func apply_quality(level: int) -> void:
	if _shafts != null:
		_shafts.visible = level > 0
	if _mist != null:
		_mist.visible = level > 0


# ---- what the grey box hands over --------------------------------------------

## The ruins keep a raised broken rim where the invisible fence begins.
func rail(corners: PackedVector3Array) -> void:
	var cap_axis: Vector3 = (corners[1] - corners[0] + corners[2] - corners[3]) * 0.5
	var rail_axis: Vector3 = (corners[3] - corners[0] + corners[2] - corners[1]) * 0.5
	var cap: bool = cap_axis.length_squared() > rail_axis.length_squared()
	var a: Vector3 = (corners[0] + corners[3 if cap else 1]) * 0.5
	var b: Vector3 = (corners[1 if cap else 3] + corners[2]) * 0.5
	var face := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized()
	var far: bool = _floor_near((a + b) * 0.5 + face * 0.55)
	var outside: Vector3 = -face if far else face
	var floor_a: Vector3 = a - Vector3.UP * 0.9
	var floor_b: Vector3 = b - Vector3.UP * 0.9
	var growth_height := Vector3.UP * 0.47
	_rails.append({"a": floor_a + growth_height, "b": floor_b + growth_height, "face": face, "far": far})
	var length: float = a.distance_to(b)
	var offset: float = 0.0
	while offset < length - 0.01:
		var end: float = minf(offset + _stone_rng.randf_range(0.52, 1.76), length)
		var start: Vector3 = floor_a.lerp(floor_b, offset / length) - (b - a).normalized() * 0.02
		var finish: Vector3 = floor_a.lerp(floor_b, maxf(end - 0.035, offset + 0.01) / length)
		var middle: Vector3 = (start + finish) * 0.5
		var bedding: float = 0.5 + 0.5 * sin(middle.x * 0.73 + middle.z * 0.64)
		var height: float = _stone_rng.randf_range(0.035, 0.15) + bedding * 0.10
		var reach: float = _stone_rng.randf_range(0.19, 0.55) + bedding * 0.39
		var terrace: Color = _look.skirt.lerp(_look.coping, _stone_rng.randf_range(0.19, 0.73))
		_slate_ledge(start, finish, outside, height, reach, 0.24 + bedding * 0.24, terrace)
		if bedding > 0.19:
			var tier: Vector3 = outside * 0.13 - Vector3.UP * (0.48 + 0.15 * bedding)
			_slate_ledge(start.lerp(finish, 0.12) + tier, finish + tier, outside,
				0.07, reach * (0.62 + bedding * 0.38), 0.26 + bedding * 0.61, terrace.darkened(0.14))
		if bedding > 0.54:
			var shelf: Vector3 = outside * 0.08 - Vector3.UP * (0.99 + 0.27 * bedding)
			_slate_ledge(start.lerp(finish, 0.22) + shelf, finish + shelf, outside,
				0.06, reach * 0.75, 0.61, terrace.darkened(0.25))
		if not far and bedding > 0.39:
			var drop: float = _stone_rng.randf_range(0.46, 1.36)
			var toe: Vector3 = middle + outside * (reach * 0.58) - Vector3.UP * (drop + 0.64)
			var rubble := Vector3(0.42, drop * 1.27, _stone_rng.randf_range(0.35, 0.87)) + outside.abs() * reach * 0.57
			if not hides_floor(AABB(toe - rubble, rubble * 2.0)):
				_batch.clump(&"base", toe, rubble, Color(terrace.darkened(0.26), 0.0), _stone_rng)
		if bedding > 0.59:
			var slope: Vector3 = outside * reach * 0.30 + Vector3.UP * height * 0.69
			_slate_ledge(start.lerp(finish, 0.26) + slope, finish.lerp(start, 0.11) + slope,
				outside, 0.10, reach * 0.58, 0.14, terrace.lightened(bedding * 0.13))
		offset = end


## Each weathered layer is inset into the platform and broken along its outer edge.
func _slate_ledge(start: Vector3, finish: Vector3, outside: Vector3, rise: float, reach: float, drop: float, tint: Color) -> void:
	var break_at: float = 0.19 + 0.12 * sin(start.x * 3.7 + start.z * 2.83)
	var taper: float = 0.57 + 0.24 * cos(finish.x * 2.8 + finish.z * 3.42)
	var top := PackedVector3Array([
		start - outside * 0.19 + Vector3.UP * rise * 0.63,
		start.lerp(finish, break_at) + outside * reach + Vector3.UP * rise,
		finish.lerp(start, 0.09) + outside * reach * taper + Vector3.UP * rise * 0.39,
		finish - outside * 0.17 + Vector3.UP * rise * 0.36,
	])
	var bottom := PackedVector3Array([
		start - outside * 0.17 - Vector3.UP * drop * 0.58,
		start + outside * reach * 0.72 - Vector3.UP * drop,
		finish + outside * reach * 0.94 - Vector3.UP * drop * 0.79,
		finish - outside * 0.11 - Vector3.UP * drop * 0.62,
	])
	if (top[1] - top[0]).cross(top[3] - top[0]).y < 0.0:
		top.reverse()
		bottom.reverse()
	top.append_array(bottom)
	_batch.prism(&"base", top, Color(tint, SLATE_EDGE))


## Uneven well coping surrounds a dark bed of banked embers.
func well(center: Vector3, size: Vector3) -> void:
	var foot: Vector3 = center - Vector3.UP * size.y * 0.5
	var radius: float = size.x * 0.5
	const BLOCKS := 13
	for index: int in BLOCKS:
		var angle: float = TAU * index / BLOCKS
		var arc: float = TAU / BLOCKS
		var wear: float = 0.5 + 0.5 * sin(index * 4.13)
		var course: Color = _look.wall.lerp(_look.skirt, wear * 0.44)
		var ledge: float = size.y - 0.22 + wear * 0.06
		_well_block(foot, Vector2(angle + 0.012, angle + arc - 0.012), Vector2(radius - 0.47, radius - 0.12),
			Vector2(0.0, ledge), course)
		_well_block(foot, Vector2(angle + 0.048, angle + arc - 0.027), Vector2(radius - 0.51, radius - wear * 0.05),
			Vector2(ledge - 0.015, ledge + 0.12 + wear * 0.07), _look.coping.darkened(0.05 + wear * 0.19))
	var bowl: Vector3 = foot + Vector3.UP * (size.y - 0.31)
	_disc(&"glow", bowl, radius - 0.43, Color("342124"))
	var coals := RandomNumberGenerator.new()
	coals.seed = 338
	for index: int in 27:
		var shift: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, index * 2.39996) * sqrt(index / 27.0) * (radius - 0.59)
		var chunk := Vector3(coals.randf_range(0.065, 0.145), 0.04, coals.randf_range(0.065, 0.14))
		var hot: float = coals.randf()
		_batch.clump(&"glow", bowl + shift + Vector3.UP * 0.018, chunk,
			Color("241d21").lerp(EMBER, hot * hot), coals)
		if hot > 0.72:
			_batch.clump(&"glow", bowl + shift + Vector3.UP * 0.06, chunk * 0.46, Color("ca713b"), coals)
	var iron: Vector3 = foot + Vector3(radius - 0.12, size.y + 0.025, 0.24)
	var throat: Vector3 = foot + Vector3(0.59, size.y - 0.06, 0.24)
	var chain := Relics.new(_batch)
	chain.chain(iron, throat, 0.17)
	chain.chain(throat, throat - Vector3.UP * 0.28, 0.17)
	_batch.box(&"winch", iron, Vector3(0.16, 0.06, 0.31), BRONZE)
	_lamp(foot + Vector3.UP * 1.25, Color("dc8b47"), 0.72, 4.1)


func _well_block(foot: Vector3, arc: Vector2, radius: Vector2, height: Vector2, color: Color) -> void:
	var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, arc.x)
	var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, arc.y)
	var corners := PackedVector3Array()
	for tier: float in [height.y, height.x]:
		var at: Vector3 = foot + Vector3.UP * tier
		corners.append(at + a * radius.x)
		corners.append(at + a * radius.y)
		corners.append(at + b * radius.y)
		corners.append(at + b * radius.x)
	_batch.prism(&"stone", corners, Color(color, SLATE_EDGE))


# ---- the sight rule ----------------------------------------------------------

## True when some part of the box would stand between the camera and a floor.
func hides_floor(box: AABB) -> bool:
	for deck: Dictionary in _decks:
		var low: float = minf(deck.y0, deck.y1)
		var high: float = box.end.y
		if high <= maxf(deck.y0, deck.y1) + LOW_M:
			continue
		# A point h above Kane's chest covers the floor h * _shift to its north and west.
		var from: float = maxf(maxf(_shift * 0.3, box.position.x - deck.x1 + 0.1), box.position.z - deck.z0 + 0.1)
		var to: float = minf(minf(_shift * (high - low - 0.9), box.end.x - deck.x0 - 0.1), box.end.z - deck.z1 - 0.1)
		if from < to:
			return true
	return false


func _overlaps_floor(box: AABB) -> bool:
	for deck: Dictionary in _decks:
		if box.end.x > deck.x0 and box.position.x < deck.x1 and box.end.z > deck.z1 and box.position.z < deck.z0 \
				and box.end.y > minf(deck.y0, deck.y1) - DECK_DEPTH:
			return true
	return false


func _floor_near(at: Vector3) -> bool:
	for deck: Dictionary in _decks:
		if at.z < deck.z0 and at.z > deck.z1:
			var span: Vector2 = _layout.span_at(deck, at.z)
			if at.x > span.x and at.x < span.y:
				return true
	return false


## Keeps a tall thing only where it hides nothing and stands on no floor.
func _may_stand(box: AABB) -> bool:
	if hides_floor(box) or _overlaps_floor(box):
		left_out += 1
		return false
	tall.append(box)
	return true


func _deck(label: String) -> Dictionary:
	return _layout.sites[label]


func _site_edge(site: Dictionary, z: float) -> Vector2:
	for deck: Dictionary in _decks:
		if deck.site == site.name and z <= deck.z0 and z >= deck.z1:
			return _layout.span_at(deck, z)
	return Vector2(site.x0, site.x1)


func _deck_y(deck: Dictionary, z: float) -> float:
	return lerpf(deck.y0, deck.y1, clampf((deck.z0 - z) / (deck.z0 - deck.z1), 0.0, 1.0))


# ---- ground and foundations --------------------------------------------------

func _land() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(130.0, 190.0)
	var earth := ShaderMaterial.new()
	earth.shader = GROUND
	earth.set_shader_parameter("grain_map", _art.grain)
	earth.set_shader_parameter("ash", _look.ash_ground)
	# The parterre half of the Garden's ground is never reached here.
	earth.set_shader_parameter("garden_from", -900.0)
	earth.set_shader_parameter("garden_to", -1000.0)
	_sheet("Land", sheet, earth, Vector3(0, BASE_Y - 0.02, -55))
	var haze := ShaderMaterial.new()
	haze.shader = MIST
	haze.set_shader_parameter("grain_map", _art.grain)
	haze.set_shader_parameter("mist", Color("b2aaa8"))
	haze.set_shader_parameter("density", 0.58)
	haze.render_priority = -2
	_mist = _sheet("Mist", sheet, haze, Vector3(0, BASE_Y + 3.0, -55))


func _sheet(node_name: String, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_art.add_child(instance)
	return instance


## Masonry from each deck down to the dead city, with a course under the floor. The bridge stands on arches instead.
func _foundations() -> void:
	for deck: Dictionary in _decks:
		if deck.site == "Bridge":
			continue
		var south: float = deck.y0 - DECK_DEPTH
		var north: float = deck.y1 - DECK_DEPTH
		var a: Vector2 = deck.south
		var b: Vector2 = deck.north
		var overhang: bool = deck.site in ["BellCourt", "TowerTurn", "HandTurn"]
		var low: float = minf(south, north) - 2.6 if overhang else BASE_Y
		# Undercut silhouettes: the upper ring follows the rail, the lower ring tucks
		# back into the rock. The bell shelf has daylight beneath the east projection.
		var foot: float = 1.9 if overhang else 0.64
		_batch.prism(&"base", PackedVector3Array([
			Vector3(a.x + 0.07, south, deck.z0), Vector3(a.y - 0.07, south, deck.z0),
			Vector3(b.y - 0.07, north, deck.z1), Vector3(b.x + 0.07, north, deck.z1),
			Vector3(a.x + foot, low, deck.z0), Vector3(a.y - foot, low, deck.z0),
			Vector3(b.y - foot, low, deck.z1), Vector3(b.x + foot, low, deck.z1),
		]), Color(_look.wall.darkened(0.18), 0.12))
		_scarps(Vector3(a.x, south, deck.z0), Vector3(b.x, north, deck.z1), Vector3.LEFT, low)
		_scarps(Vector3(a.y, south, deck.z0), Vector3(b.y, north, deck.z1), Vector3.RIGHT, low)
		var middle: float = (deck.z0 + deck.z1) * 0.5
		var edge: Vector2 = _layout.span_at(deck, middle)
		var y: float = _deck_y(deck, middle)
		if overhang:
			var pin := Vector3(lerpf(edge.x, edge.y, 0.35), BASE_Y, middle)
			_cone(_batch, &"base", pin, Vector3(pin.x + 0.9, low, pin.z), 0.9, 2.2, _look.wall.darkened(0.25), 6)
		elif not _floor_near(Vector3(edge.y + 0.5, y, middle)):
			_batch.box(&"base", Vector3(edge.y - 0.15, (y + BASE_Y) * 0.5 - 0.5, middle),
				Vector3(0.4, y - BASE_Y - 1.0, 0.64), _look.wall.darkened(0.28))
			_niche(Vector3(edge.y - 0.06, y - 2.3, middle + 0.5), PI * 0.5)


## Broken rock ribs expose different depths instead of repeating the straight foundation edge.
func _scarps(start: Vector3, finish: Vector3, side: Vector3, low: float) -> void:
	var pieces: int = ceili(start.distance_to(finish) / 1.85)
	for index: int in pieces:
		var a: Vector3 = start.lerp(finish, (index + 0.03) / pieces)
		var b: Vector3 = start.lerp(finish, (index + 0.97) / pieces)
		var at: Vector3 = (a + b) * 0.5
		if _floor_near(at + side * 0.72):
			continue
		var wave: float = 0.5 + sin(at.x * 1.96 + at.z * 2.36) * 0.5
		var tint: Color = _look.skirt.lerp(_look.wall, wave).darkened(0.04 + 0.10 * wave)
		var drop: float = minf(at.y - low, 2.0 + wave * 2.45)
		_slate_ledge(a, b, side, 0.11, 0.43 + wave * 0.64, drop, tint)
		if low < at.y - 3.6 and wave > 0.27:
			var lower := Vector3(0, -drop * 0.68, 0)
			_slate_ledge(a.lerp(b, 0.2) + lower, b + lower, side,
				0.07, 0.22 + wave * 0.56, minf(at.y - low - drop * 0.68, 1.8 + wave * 1.65), tint.darkened(0.18))


## A small pointed hollow in a wall that looks along +Z turned by `yaw`.
func _niche(at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	_batch.box(&"base", xf * Vector3(0, 0.0, 0), Vector3(0.62, 0.9, 0.04), HOLLOW, yaw)
	for side: float in [-1.0, 1.0]:
		_cone(_batch, &"stone", xf * Vector3(side * 0.37, 0.38, 0.04), xf * Vector3(0, 0.82, 0.04), 0.07, 0.06, _look.wall, 4)


# ---- masonry kit -------------------------------------------------------------

## One flat triangle of stone facing away from `inside`.
func _tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, b, c])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([normal, normal, normal])
	_batch.add(&"stone", arrays, Transform3D.IDENTITY, color)


func _disc(bin: StringName, at: Vector3, radius: float, color: Color) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for index: int in 14:
		for corner: Vector3 in [Vector3.ZERO, Vector3.RIGHT.rotated(Vector3.UP, TAU * (index + 1) / 14.0),
				Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 14.0)]:
			vertices.append(at + corner * radius)
			normals.append(Vector3.UP)
	_faces(_batch, bin, vertices, normals, color)


## A tapered round limb facing outward. (The shared batch's `limb` winds its sides inward, which only twigs forgive.)
func _cone(batch: Batch, bin: StringName, from: Vector3, to: Vector3, radius_from: float, radius_to: float, color: Color,
		sides := 6) -> void:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.FORWARD if absf(along.y) > 0.9 else Vector3.UP).normalized()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for index: int in sides:
		var a := side.rotated(along, TAU * index / sides)
		var b := side.rotated(along, TAU * (index + 1) / sides)
		var corners: Array[Vector3] = [from + a * radius_from, to + a * radius_to, to + b * radius_to, from + b * radius_from]
		var normal := (a + b).normalized()
		for corner: int in [0, 1, 2, 0, 2, 3]:
			vertices.append(corners[corner])
			normals.append(normal)
	_faces(batch, bin, vertices, normals, color)


func _faces(batch: Batch, bin: StringName, vertices: PackedVector3Array, normals: PackedVector3Array, color: Color) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	batch.add(bin, arrays, Transform3D.IDENTITY, color)


## A robed, hooded mourner, about `height` tall.
func _statue(at: Vector3, height: float, yaw := 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var hip: Vector3 = xf * Vector3(0, height * 0.53, -height * 0.035)
	var chest: Vector3 = xf * Vector3(0.0, height * 0.77, 0.0)
	var hood: Vector3 = xf * Vector3(0.025 * height, height * 0.87, 0.0)
	_cone(_batch, &"stone", at, hip, height * 0.15, height * 0.08, Color(STATUE, 0), 8)
	_cone(_batch, &"stone", hip, chest, height * 0.081, height * 0.117, Color(STATUE, 0), 8)
	_batch.clump(&"stone", hood, height * Vector3(0.097, 0.13, 0.10), Color(STATUE.darkened(0.13), 0), _rng)
	_batch.clump(&"stone", hood + xf.basis.z * height * 0.06 - Vector3.UP * height * 0.027,
		height * Vector3(0.062, 0.060, 0.053), HOLLOW, _rng)
	for i: int in 5:
		var x: float = (i - 2) / 2.0
		var hem := Vector3(height * x * 0.13, 0.018 * height, height * (0.14 - 0.055 * absf(x)))
		var seam := Vector3(height * x * 0.07, height * 0.51, height * 0.088)
		_cone(_batch, &"stone", xf * hem, xf * seam, height * 0.036, height * 0.024,
			Color(STATUE.lightened(0.06 * (i % 3)), 0), 5)
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector3 = xf * Vector3(side * height * 0.103, height * 0.73, 0)
		var elbow: Vector3 = xf * Vector3(side * height * 0.12, height * 0.6, height * 0.077)
		var hand: Vector3 = xf * Vector3(side * height * 0.024, height * 0.61, height * 0.115)
		_cone(_batch, &"stone", shoulder, elbow, height * 0.060, height * 0.048, Color(STATUE, 0), 6)
		_cone(_batch, &"stone", elbow, hand, height * 0.049, height * 0.029, Color(STATUE.lightened(0.11), 0), 6)


## A house of the dead: a plinth, walls, a steep gable with a pale edge, a pointed door with someone in it, and a
## finial. Its front looks along +Z turned by `yaw`. `at` is the middle of its foot.
func _tomb(at: Vector3, yaw: float, width: float, wall: float, depth: float, statue: bool) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var rise: float = width * 0.5
	_batch.box(&"stone", xf * Vector3(0, 0.12, 0), Vector3(width + 0.24, 0.24, depth + 0.24), _look.skirt, yaw)
	_batch.box(&"stone", xf * Vector3(0, wall * 0.5 + 0.2, 0), Vector3(width, wall, depth), _look.wall, yaw)
	var top: float = wall + 0.2
	var half: float = width * 0.5 + 0.1
	var inside: Vector3 = xf * Vector3(0, top + rise * 0.3, 0)
	for end: float in [depth * 0.5, -depth * 0.5]:
		_tri(xf * Vector3(-half, top, end), xf * Vector3(half, top, end), xf * Vector3(0, top + rise, end), inside, _look.wall)
		for side: float in [-1.0, 1.0]:
			_cone(_batch, &"stone", xf * Vector3(side * (half + 0.06), top - 0.02, end + signf(end) * 0.05),
				xf * Vector3(0, top + rise + 0.06, end + signf(end) * 0.05), 0.09, 0.08, _look.coping.darkened(0.1), 4)
	for side: float in [-1.0, 1.0]:
		var eave := Vector3(side * half, top, depth * 0.5)
		var back := Vector3(side * half, top, -depth * 0.5)
		var ridge := Vector3(0, top + rise, depth * 0.5)
		var ridge_back := Vector3(0, top + rise, -depth * 0.5)
		var slate: Color = _look.iron.lerp(_look.wall, 0.35)
		_tri(xf * eave, xf * back, xf * ridge_back, inside, slate)
		_tri(xf * eave, xf * ridge_back, xf * ridge, inside, slate)
	var face: float = depth * 0.5 + 0.02
	var door: float = width * 0.46
	var door_top: float = wall * 0.72
	_batch.box(&"stone", xf * Vector3(0, 0.24 + door_top * 0.5, face), Vector3(door, door_top, 0.04), HOLLOW, yaw)
	for side: float in [-1.0, 1.0]:
		var post: float = side * (door * 0.5 + 0.09)
		_batch.box(&"stone", xf * Vector3(post, 0.24 + door_top * 0.5, face + 0.05), Vector3(0.16, door_top, 0.18), _look.coping.darkened(0.2), yaw)
		_cone(_batch, &"stone", xf * Vector3(post, 0.22 + door_top, face + 0.08), xf * Vector3(0, 0.3 + door_top + door * 0.55, face + 0.08),
			0.09, 0.08, _look.coping.darkened(0.15), 4)
	_tri(xf * Vector3(-door * 0.5, 0.24 + door_top, face), xf * Vector3(door * 0.5, 0.24 + door_top, face),
		xf * Vector3(0, 0.24 + door_top + door * 0.5, face), xf * Vector3.ZERO, HOLLOW)
	if statue:
		_statue(xf * Vector3(0, 0.26, face + 0.16), wall * 0.82, yaw)
	var peak: Vector3 = xf * Vector3(0, top + rise, depth * 0.5)
	_batch.box(&"stone", peak + Vector3.UP * 0.3, Vector3(0.09, 0.56, 0.09), _look.coping, yaw)
	_batch.box(&"stone", peak + Vector3.UP * 0.4, Vector3(0.34, 0.09, 0.09), _look.coping, yaw)
	for side: float in [-1.0, 1.0]:
		var pin: Vector3 = xf * Vector3(side * width * 0.5, 0.2, depth * 0.5)
		_batch.box(&"stone", pin + Vector3.UP * (wall + 0.1) * 0.5, Vector3(0.2, wall + 0.1, 0.2), _look.wall.lightened(0.08), yaw)
		_cone(_batch, &"stone", pin + Vector3.UP * (wall + 0.1), pin + Vector3.UP * (wall + 0.62), 0.13, 0.01, _look.coping.darkened(0.1), 4)


## A pointed arch between two piers standing at `a` and `b` (their feet), flat on top at `top`.
func _arch(batch: Batch, a: Vector3, b: Vector3, spring: float, top: float, depth: float, color: Color, trim := 0.18) -> void:
	var along: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z)
	var span: float = along.length()
	var u: Vector3 = along / span
	var xf := Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), Vector3(a.x, 0, a.z))
	var pier: float = minf(0.9, span * 0.14)
	for end: float in [0.0, span]:
		batch.box(&"stone", xf * Vector3(end, (spring + a.y) * 0.5, 0), Vector3(pier, spring - a.y, depth + 0.16), color,
			atan2(-u.z, u.x))
		batch.box(&"stone", xf * Vector3(end, spring - 0.1, 0), Vector3(pier + 0.24, 0.2, depth + 0.36), _look.coping.darkened(trim),
			atan2(-u.z, u.x))
	var rise: float = minf(span * 0.5, top - spring - 0.35)
	var previous := Vector2(pier * 0.5, spring)
	for index: int in range(1, 11):
		var t: float = index / 10.0
		var next := Vector2(lerpf(pier * 0.5, span - pier * 0.5, t), spring + rise * (1.0 - pow(absf(t * 2.0 - 1.0), 1.7)))
		var corners := PackedVector3Array()
		for high: bool in [true, false]:
			for corner: Vector2 in [Vector2(previous.x, depth), Vector2(next.x, depth), Vector2(next.x, -depth), Vector2(previous.x, -depth)]:
				var edge: Vector2 = previous if is_equal_approx(corner.x, previous.x) else next
				corners.append(xf * Vector3(corner.x, top if high else edge.y, corner.y * 0.5))
		batch.prism(&"stone", corners, color)
		# The pale ring of voussoirs that draws the arch against the dark.
		_cone(batch, &"stone", xf * Vector3(previous.x, previous.y, depth * 0.5 + 0.03), xf * Vector3(next.x, next.y, depth * 0.5 + 0.03),
			0.09, 0.09, _look.coping.darkened(trim), 4)
		previous = next
	batch.box(&"stone", xf * Vector3(span * 0.5, top + 0.08, 0), Vector3(span, 0.16, depth + 0.3), _look.coping.darkened(trim),
		atan2(-u.z, u.x))


## A ruined arcade keeps its original pointed opening. The gap removes whole voussoirs,
## exposing their irregular ends and leaving a thick arch ring and ribbed piers.
func _broken_arch(a: Vector3, b: Vector3, spring: float, rise: float, depth: float, lost: Vector2i) -> void:
	var along: Vector3 = (b - a).normalized()
	var face: Vector3 = along.cross(Vector3.UP)
	var span: float = a.distance_to(b)
	var ext: Vector3 = Vector3.ONE * (depth + 0.45)
	var bounds := AABB(a.min(b) - ext, (a.max(b) - a.min(b)) + ext * 2.0)
	bounds.size.y = spring + rise + 1.28 - bounds.position.y
	if not _may_stand(bounds):
		return
	ruined_spans.append(bounds)
	var xf := Transform3D(Basis(along, Vector3.UP, face), a)
	var yaw: float = atan2(-along.z, along.x)
	var leg: float = spring - a.y
	var block: Color = _look.wall.darkened(0.10)
	var rim: Color = _look.coping.darkened(0.11)
	for end: float in [0.0, span]:
		_batch.box(&"stone", xf * Vector3(end, leg * 0.5, 0), Vector3(0.94, leg, depth), block, yaw)
		for band: Vector2 in [Vector2(0.19, 0.36), Vector2(0.68, 0.25), Vector2(0.96, 0.23)]:
			_batch.box(&"stone", xf * Vector3(end, leg * band.x, 0), Vector3(1.38, band.y, depth + 0.46), rim.darkened(band.x * 0.09), yaw)
		for side: float in [-1.0, 1.0]:
			for offset: float in [-0.27, 0.27]:
				var base := Vector3(end + offset, leg * 0.24, side * (depth * 0.5))
				var cap := Vector3(base.x, leg * 0.97, base.z)
				_cone(_batch, &"stone", xf * base, xf * cap, 0.12, 0.10, rim.darkened(0.14), 6)
		_candles(xf * Vector3(end, leg * 0.20 + 0.21, depth * 0.42), 4, along, 0.85)
		_creeper(_batch, xf * Vector3(end + 0.25, leg + 0.48, depth * 0.52), face, leg * 0.86, 4, 0.62)
	const BLOCKS := 16
	for index: int in BLOCKS:
		if index >= lost.x and index <= lost.y:
			continue
		var from: Vector2 = _arch_curve((index + 0.023) / BLOCKS, span, leg, rise)
		var to: Vector2 = _arch_curve((index + 0.975) / BLOCKS, span, leg, rise)
		var swell: float = 0.74 + sin(index * 2.55) * 0.16
		var corners := PackedVector3Array()
		for outer: bool in [true, false]:
			for point: Vector2 in [from, to, to, from]:
				var z: float = depth * (0.5 if corners.size() % 4 < 2 else -0.5)
				var y: float = point.y + (swell if outer else 0.0)
				var x: float = point.x + ((point.x - span * 0.5) * 0.15 if outer else 0.0)
				corners.append(xf * Vector3(x, y, z))
		var tint: Color = block.lerp(rim, 0.22 + 0.19 * sin(index * 2.73))
		_batch.prism(&"stone", corners, Color(tint, 0.19))
		for side: float in [-1.0, 1.0]:
			var front: float = side * (depth * 0.5 + 0.07)
			var pin: Vector3 = xf * Vector3(from.x, from.y + 0.10, front)
			var tip: Vector3 = xf * Vector3(to.x, to.y + 0.10, front)
			_cone(_batch, &"stone", pin, tip, 0.11, 0.10, Color(rim, 0.18), 4)


func _arch_curve(t: float, span: float, spring: float, rise: float) -> Vector2:
	return Vector2(span * (1.0 - cos(t * PI)) * 0.5, spring + rise * (1.0 - absf(t * 2.0 - 1.0)))


## Red creeper hanging from `head` over a face that looks along `face`.
func _creeper(batch: Batch, head: Vector3, face: Vector3, drop: float, strands: int, spread := 0.5) -> void:
	var across: Vector3 = face.cross(Vector3.UP).normalized()
	for strand: int in strands:
		var from: Vector3 = head + across * _rng.randf_range(-spread, spread)
		var length: float = drop * _rng.randf_range(0.4, 1.0)
		var steps: int = maxi(2, ceili(length / 0.24))
		for step: int in steps:
			var to: Vector3 = from + Vector3.DOWN * (length / steps) + across * _rng.randf_range(-0.1, 0.1)
			_cone(batch, &"foliage", from, to, 0.018, 0.014, _look.wine_dark, 3)
			for side: float in [-1.0, 1.0]:
				batch.leaf(&"foliage", to + across * side * 0.09 + face * 0.03,
					face + across * _rng.randf_range(-0.5, 0.5) + Vector3.UP * _rng.randf_range(0.2, 0.9),
					Vector3.DOWN + across * side * 0.8, _rng.randf_range(0.16, 0.27),
					_look.wine if _rng.randf() < 0.6 else _look.wine_dark)
			from = to
	for index: int in strands * 3:
		batch.leaf(&"foliage", head + across * _rng.randf_range(-spread, spread) + face * _rng.randf_range(0.02, 0.14)
			+ Vector3.UP * _rng.randf_range(-0.25, 0.1), face + Vector3.UP * 0.6, across.rotated(face, _rng.randf_range(-1.4, 1.4)),
			_rng.randf_range(0.18, 0.28), _look.wine)


# ---- set pieces --------------------------------------------------------------

## The way in stands open: two broken gate towers past the yard's north wall, clear of the stair between them.
func _far_gate() -> void:
	for spec: Array in [[-5.4, 4.6, true], [6.4, 3.4, false]]:
		var x: float = spec[0]
		var height: float = spec[1]
		var at := Vector3(x, 6.0, -7.9)
		var box := AABB(Vector3(x - 0.8, BASE_Y, -8.6), Vector3(1.6, 6.0 - BASE_Y + height + 1.0, 1.4))
		if not _may_stand(box):
			continue
		_batch.box(&"stone", Vector3(x, (BASE_Y + 6.0 + height) * 0.5, -7.9), Vector3(1.4, 6.0 + height - BASE_Y, 1.2), _look.wall)
		_batch.box(&"stone", at + Vector3.UP * height, Vector3(1.75, 0.28, 1.5), _look.coping)
		_batch.box(&"stone", at + Vector3.UP * 0.2, Vector3(1.65, 0.4, 1.45), _look.coping.darkened(0.2))
		_niche(at + Vector3(0, 1.5, 0.61), 0.0)
		if spec[2]:
			_cone(_batch, &"stone", at + Vector3.UP * height, at + Vector3.UP * (height + 1.0), 0.45, 0.02, _look.iron, 4)
			# The stump of the arch that once closed it.
			_cone(_batch, &"stone", at + Vector3(0.6, height - 0.3, 0), at + Vector3(2.0, height + 0.55, 0), 0.32, 0.18, _look.wall, 4)
		_creeper(_batch, at + Vector3(0, height - 0.1, 0.66), Vector3.BACK, 2.6, 6)


## The great bridge over the stair: one high arch, its piers beside the steps, running off to the west on more.
func _great_bridge() -> void:
	const Z := -10.4
	var bridge: Batch = _art.bridge_batch
	_arch(bridge, Vector3(-6.4, BASE_Y, Z), Vector3(6.4, BASE_Y, Z), 7.4, 11.4, 2.2, _look.wall.darkened(0.42), 0.45)
	for side: float in [-1.0, 1.0]:
		bridge.box(&"stone", Vector3(0, 11.85, Z + side * 1.1), Vector3(12.8, 0.6, 0.22), _look.wall.darkened(0.38))
		var x: float = -6.0
		while x <= 6.0:
			bridge.box(&"stone", Vector3(x, 12.3, Z + side * 1.1), Vector3(0.3, 0.45, 0.3), _look.coping.darkened(0.4))
			x += 1.5
	for x: float in [-3.6, -2.4, 0.6, 3.1]:
		_creeper(bridge, Vector3(x, 10.9 - absf(x) * 0.14, Z + 1.2), Vector3.BACK, 1.7, 3, 0.35)
	bridge_boxes.append(AABB(Vector3(-5.6, 8.6, Z - 1.3), Vector3(11.2, 4.0, 2.6)))
	bridge_boxes.append(AABB(Vector3(-7.0, BASE_Y, Z - 1.2), Vector3(1.4, 16.0, 2.4)))
	bridge_boxes.append(AABB(Vector3(5.8, BASE_Y, Z - 1.2), Vector3(1.4, 16.0, 2.4)))
	for index: int in 2:
		var from: float = -6.4 - index * 9.0
		if _may_stand(AABB(Vector3(from - 9.5, BASE_Y, Z - 1.3), Vector3(9.5, 12.6 - BASE_Y, 2.6))):
			_arch(_batch, Vector3(from - 9.0, BASE_Y, Z), Vector3(from, BASE_Y, Z), 7.4, 11.4, 2.2, _look.wall.darkened(0.45), 0.45)


## Arcades along the west, behind the tombs: the old aqueduct city. Only things west of the floors can stand this high.
func _viaducts() -> void:
	for run: Array in [[-16.0, 4.0, -26.0, 8.0], [-17.3, -24.0, -45.0, 7.4], [-25.0, -36.0, -60.0, 7.4],
			[-14.6, -56.0, -87.0, 6.2], [-17.5, -88.0, -113.0, 5.6]]:
		var x: float = run[0]
		var z: float = run[1]
		var index := 0
		while z - 4.6 >= float(run[2]) - 0.1:
			var top: float = run[3] - (0.9 if index % 3 == 2 else 0.0)
			if _may_stand(AABB(Vector3(x - 0.9, BASE_Y, z - 5.2), Vector3(1.8, top + 0.4 - BASE_Y, 5.8))):
				_arch(_batch, Vector3(x, BASE_Y, z), Vector3(x, BASE_Y, z - 4.6), top - 2.7, top, 1.2, _look.wall.darkened(0.16))
				if index % 2 == 0:
					_creeper(_batch, Vector3(x + 0.72, top - 0.1, z - 0.3), Vector3.RIGHT, 3.0, 5, 0.8)
				if index % 4 == 1:
					_banner(Vector3(x + 0.75, top - 0.6, z - 4.6))
			z -= 4.6
			index += 1


func _banner(head: Vector3) -> void:
	_batch.box(&"stone", head, Vector3(0.1, 0.1, 1.0), _look.iron)
	_batch.box(&"foliage", head + Vector3(0.02, -1.15, 0), Vector3(0.03, 2.2, 0.82), _look.wine_dark)
	for side: float in [-0.2, 0.2]:
		_batch.leaf(&"foliage", head + Vector3(0.03, -2.4, side), Vector3.RIGHT, Vector3.UP, 0.6, _look.wine_dark)


## Leave the footprint and sight checks with the layout. Large silhouettes replace
## ranks of tombs at these sites. The court chains drop away from the player.
func _memorials() -> void:
	var relics := Relics.new(_batch)
	# The head and hand occupy the re-entrant western bites, not the fighting floor.
	for spec: Array in [
		["Mourner", MOURNER_AT, Vector3(4.9, 4.75, 4.55)],
		["Hand", Vector3(-13.2, 3.8, -35.7), Vector3(2.8, 6.2, 4.0)],
		["FallenBell", Vector3(2.1, 5.7, -72.1), Vector3(3.1, 4.8, 3.0)]]:
		var at: Vector3 = spec[1]
		var half: Vector3 = spec[2]
		if not _may_stand(AABB(at - half, half * 2)):
			continue
		match spec[0]:
			"Mourner": relics.mourner(at)
			"Hand": relics.hand(at)
			"FallenBell": relics.belfry(at)
		memorials.append(spec[0])
	_monument_banks()
	_candles(Vector3(-1.0, 3.42, -19.4), 6, Vector3.FORWARD, 1.16)
	_candles(Vector3(-2.0, 3.35, -22.5), 5, Vector3.RIGHT, 0.94)
	var hoist := Vector3(-23.9, 1.1, -55.0)
	relics.chain(hoist, hoist + Vector3.UP * 4.2, 0.62)
	_batch.box(&"winch", hoist + Vector3(-1.1, 4.2, 0), Vector3(2.9, 0.32, 0.38), BRONZE)
	_batch.box(&"stone", hoist + Vector3(-2.2, 0.6, 0), Vector3(0.72, 7.1, 0.72), _look.wall)
	for side: int in 2:
		for z: float in [-94.7, -105.3]:
			var edge: Vector2 = _layout.fight_span("10z", z)
			var outside: float = -1.0 if side == 0 else 1.0
			var anchor := Vector3(edge[side], 3.32, z)
			relics.chain(anchor, anchor + Vector3(outside * 7.1, -6.6, -2.6), 0.72)
	for z: float in [-94.9, -103.6]:
		var hook := Vector3(-13.6, 9.2, z)
		if _may_stand(AABB(hook - Vector3(1.65, 6.5, 1.65), Vector3(3.3, 6.9, 3.3))):
			_batch.box(&"stone", hook - Vector3(2.1, 4.7, 0), Vector3(0.87, 10.0, 0.87), _look.wall)
			_batch.box(&"winch", hook - Vector3(0.98, 0.08, 0), Vector3(2.6, 0.26, 0.28), BRONZE)
			relics.chain(hook, hook + Vector3.DOWN * 2.8, 0.33)
			relics.bell(hook + Vector3.DOWN * 3.9, Vector3.DOWN, 0.78)
			memorials.append("CourtBell")


## Broken layers carry the monuments into the banks. All tops outside the main
## cliff stay below the adjacent walking shelf.
func _monument_banks() -> void:
	for site: Array in [
		[Vector3(-6.1, 3.05, -23.2), Vector3(1.60, 3.47, -22.2), 1.65],
		[Vector3(-6.9, 3.09, -21.1), Vector3(1.7, 3.42, -20.7), 1.16],
		[Vector3(-6.2, 3.46, -19.6), Vector3(1.52, 3.44, -18.9), 1.33],
		[Vector3(-4.8, 3.0, -17.7), Vector3(1.56, 3.38, -17.5), 0.91],
		[Vector3(-15.2, 2.1, -36.7), Vector3(-8.8, 3.28, -36.5), 1.64],
		[Vector3(-14.3, 2.4, -35.3), Vector3(-8.7, 3.36, -35.0), 1.25],
		[Vector3(-13.1, 2.45, -33.7), Vector3(-8.7, 3.33, -33.8), 0.87],
		[Vector3(0.18, 4.02, -73.4), Vector3(7.05, 4.85, -72.9), 1.85],
		[Vector3(0.24, 3.97, -71.9), Vector3(6.91, 4.86, -71.4), 1.55],
	]:
		var from: Vector3 = site[0]
		var to: Vector3 = site[1]
		var reach: float = site[2]
		var tone: Color = _look.skirt.lerp(_look.coping, _stone_rng.randf_range(0.23, 0.48))
		_slate_ledge(from, to, Vector3.FORWARD, 0.11, reach, 1.1, tone)
		var step := Vector3(-0.32, -0.91, 0.06)
		_slate_ledge(from + step, to.lerp(from, 0.18) + step, Vector3.FORWARD, 0.14, reach * 0.83,
			1.5, tone.darkened(0.19))
		if _stone_rng.randf() > 0.20:
			var foot: Vector3 = from.lerp(to, 0.4) + Vector3.DOWN * 1.75
			_batch.clump(&"base", foot, Vector3(1.85, 1.92, reach), Color(tone.darkened(0.24), 0.12), _stone_rng)


## Surviving ribs and hanging relics give the terraces a larger structure
## without competing with the combat silhouettes on the shelves.
func _ruined_galleries() -> void:
	var relics := Relics.new(_batch)
	var well_rim := Vector3(-10.55, 0.34, -56.2)
	relics.chain(well_rim, well_rim + Vector3(4.15, -8.35, 2.5), 1.14)
	var well_bank := Vector3(-24.85, 0.3, -56.8)
	if _may_stand(AABB(well_bank - Vector3(1.5, 0.1, 1.3), Vector3(3.0, 3.1, 2.6))):
		relics.sentinel(well_bank)
		relics.bank(well_bank + Vector3(1.26, -0.3, 1.8), 4.5)
		var bank: Vector3 = well_bank + Vector3(-0.56, -0.63, -0.25)
		_batch.clump(&"base", bank, Vector3(2.1, 0.92, 2.67), Color(_look.wall, 0.15), _stone_rng)
		for index: int in 3:
			var from: Vector3 = bank + Vector3(-1.04, -0.08 - index * 0.49, -2.25 + index * 0.35)
			_slate_ledge(from, from + Vector3(0.18, 0.07, 4.2 - index * 0.64), Vector3.LEFT,
				0.19, 1.0, 0.62, _look.skirt.lightened(0.08))
		memorials.append("WellSentinel")
	_broken_arch(Vector3(-24.5, -4.2, -64.3), Vector3(-17.25, -4.2, -64.15), 2.65, 3.3, 1.22, Vector2i(6, 7))
	_broken_arch(Vector3(-16.9, -4.5, -64.2), Vector3(-8.8, -4.5, -65.0), 1.8, 3.55, 1.4, Vector2i(11, 14))
	_broken_arch(Vector3(-1.2, -1.7, -67.3), Vector3(-1.0, -1.7, -75.7), 6.4, 3.55, 1.38, Vector2i(5, 8))
	for z: float in [-51.5, -55.4, -59.3]:
		for floor_level: float in [-2.8, -6.7]:
			var court_face: Color = _look.wall.darkened(0.12 if floor_level > -3.0 else 0.24)
			_arch(_batch, Vector3(-5.15, floor_level - 3.7, z + 1.95),
				Vector3(-5.15, floor_level - 3.7, z - 1.95), floor_level - 2.39, floor_level + 0.33,
				0.72, court_face, 0.24)
			_candles(Vector3(-5.2, floor_level - 3.4, z), 3, Vector3.BACK, 1.0)
	# North of the bell court, the open arcade breaks into piers towards the abyss.
	var gallery_z := -112.8
	var bases: Array[float] = [-12.4, -7.7, -3.4, 2.4, 8.1, 13.5]
	for i: int in bases.size():
		var x: float = bases[i]
		var high: float = [8.8, 7.4, 8.45, 7.8, 8.82, 6.5][i]
		var pier := AABB(Vector3(x - 0.5, BASE_Y, gallery_z - 0.5), Vector3(1.0, high - BASE_Y, 1.0))
		if not _may_stand(pier):
			continue
		_batch.box(&"stone", pier.get_center(), pier.size, _look.wall.darkened(0.08))
		for y: float in [2.8, 5.3, high - 0.21]:
			_batch.box(&"stone", Vector3(x, y, gallery_z + 0.08), Vector3(1.37, 0.24, 1.18), _look.coping.darkened(0.22))
		if i % 2 == 0:
			_cone(_batch, &"stone", Vector3(x, high, gallery_z), Vector3(x - 0.16, high + 0.95, gallery_z),
				0.54, 0.07, Color(_look.wall, 0.0), 4)
		if i in [1, 4]:
			var next: float = bases[i + 1]
			var arch := AABB(Vector3(x, BASE_Y, gallery_z - 0.45), Vector3(next - x, 8.7 - BASE_Y, 0.9))
			if _may_stand(arch):
				_arch(_batch, Vector3(x, BASE_Y, gallery_z), Vector3(next, BASE_Y, gallery_z), 4.05, 8.7, 0.82,
					_look.wall, 0.29)
		for flame: int in 3:
			var wax := Vector3(x + (flame - 1) * 0.26, 3.41 + 0.07 * (flame % 2), gallery_z + 0.62)
			_cone(_batch, &"stone", wax - Vector3.UP * 0.16, wax, 0.044, 0.035, PLATE.darkened(0.17), 5)
			_cone(_batch, &"glow", wax, wax + Vector3.UP * 0.13, 0.025, 0.003, Color("faaf64"), 5)


## Dressed ledges on the backs of the fighting shelves, with low candles in front.
func _shrines() -> void:
	for spec: Array in [
		[Vector3(-1.9, 2.7, -22.5), 0.5, 3.0],
		[Vector3(3.1, 4.4, -74.3), 0.52, 4.1],
		[Vector3(-12.4, 2.65, -98.7), 0.95, 4.15],
		[Vector3(-12.7, 2.35, -101.5), 0.64, 3.2],
		[Vector3(-10.7, 2.8, -105.2), 0.9, 3.65],
		[Vector3(-10.65, 3.27, -36.3), 0.62, 3.2],
		[Vector3(-11.2, 3.1, -39.7), 0.8, 3.7],
	]:
		var at: Vector3 = spec[0]
		var half: float = spec[1]
		var height: float = spec[2]
		var bounds := AABB(at - Vector3(1.05, 1.2, half + 0.24), Vector3(2.0, height + 1.55, half * 2.0 + 0.48))
		if not _may_stand(bounds):
			continue
		var wall: Color = _look.wall.darkened(0.1)
		var bevel: Color = _look.coping.darkened(0.14)
		var face: Vector3 = at + Vector3.RIGHT * 0.59
		_batch.box(&"base", at + Vector3.UP * height * 0.33, Vector3(1.18, height * 0.78, half * 1.75), wall)
		_batch.box(&"base", face + Vector3(0, height * 0.35, 0), Vector3(0.055, height * 0.65, half * 1.26), HOLLOW)
		for side: float in [-1.0, 1.0]:
			var foot := face + Vector3(0.04, 0.1, side * half * 0.78)
			var joint := foot + Vector3.UP * height * 0.64
			var point := face + Vector3(0.02, height, 0)
			var knee := point.lerp(joint, 0.55) + Vector3.BACK * side * half * 0.12
			_cone(_batch, &"stone", foot, joint, 0.115, 0.09, bevel, 5)
			_cone(_batch, &"stone", joint, knee, 0.105, 0.09, bevel, 5)
			_cone(_batch, &"stone", knee, point, 0.09, 0.065, bevel, 5)
			_batch.box(&"stone", foot + Vector3.UP * height * 0.58, Vector3(0.31, 0.13, 0.32), bevel)
		_statue(face + Vector3(0.09, 0.14, 0.0), height * 0.58, PI * 0.5)
		_batch.box(&"base", at + Vector3.DOWN * 0.62, Vector3(1.8, 1.25, half * 2.2),
			Color(wall, 0.22))
		_batch.box(&"stone", at + Vector3(0.21, 0.08, 0), Vector3(1.4, 0.22, half * 1.89), bevel)
		_candles(face + Vector3(0.16, 0.2, half * 0.56), 4, Vector3.FORWARD, 0.94)


func _candles(at: Vector3, count: int, across: Vector3, scale: float) -> void:
	for i: int in count:
		var base: Vector3 = at + across * scale * (i - (count - 1) * 0.5) * 0.18
		var height: float = (0.13 + 0.075 * ((i * 3 + 1) % 4)) * scale
		var wick: Vector3 = base + Vector3.UP * height
		_cone(_batch, &"stone", base, wick, 0.048 * scale, 0.042 * scale, PLATE.darkened(0.12), 6)
		_cone(_batch, &"glow", wick, wick + Vector3.UP * 0.105 * scale, 0.034 * scale, 0.004,
			Color("ffd38b"), 5)


## Rows of tombs on the banks west of the floors, their doors to the street.
func _tomb_rows() -> void:
	for spec: Array in [["FarGate", 0.9], ["LowerB", 0.9]]:
		var deck := _deck(spec[0])
		var floor_y: float = deck.y0
		var bank: float = floor_y + float(spec[1])
		var length: float = deck.z0 - deck.z1
		_batch.box(&"base", Vector3(deck.x0 - 3.35, (BASE_Y + bank) * 0.5, deck.z0 - length * 0.5),
			Vector3(2.9, bank - BASE_Y, length), _look.skirt.lightened(0.05))
		var z: float = deck.z0 - 1.5
		var index := 0
		while z > deck.z1 + 1.0:
			var width: float = _rng.randf_range(2.0, 2.4)
			var wall: float = _rng.randf_range(1.9, 2.5) if index % 3 != 1 else 2.9
			var at := Vector3(deck.x0 - 3.4, bank, z)
			if deck.name != "BellCourt" and _may_stand(AABB(at - Vector3(1.0, 0, width * 0.5 + 0.2), Vector3(2.2, wall + width * 0.5 + 0.9, width + 0.4))):
				_tomb(at, PI * 0.5, width, wall, 1.6, index % 3 != 2)
				if index % 2 == 0:
					_creeper(_batch, at + Vector3(0.9, wall + 0.5, -width * 0.45), Vector3.RIGHT, wall + 0.2, 4, 0.3)
			# A second, taller row behind, lost in the dust.
			var far := Vector3(deck.x0 - 5.2, BASE_Y, z - 1.4)
			var high: float = floor_y - BASE_Y + _rng.randf_range(1.0, 3.0)
			if _may_stand(AABB(far - Vector3(1.2, 0, 1.4), Vector3(2.4, high + 2.2, 2.8))):
				_tomb(far, PI * 0.5, 2.3, high, 1.8, false)
			z -= 3.1
			index += 1


## Where a floor ends to the north with nothing beyond it, tombs close the view and face the camera.
func _north_walls() -> void:
	for spec: Array in [["Landing", -5.0, 3.0], ["WellYard", -19.0, -5.0], ["LowerA", 11.0, 16.0], ["BellCourt", -8.0, -2.5],
			["BellCourt", 6.5, 12.0]]:
		var deck := _deck(spec[0])
		var x: float = maxf(float(spec[1]), deck.x0) + 1.4
		var index := 0
		while x < minf(float(spec[2]), deck.x1) - 0.9:
			var at := Vector3(x, deck.y1, deck.z1 - 1.5)
			var wall: float = 2.6 if index % 2 == 0 else 2.0
			if _may_stand(AABB(at - Vector3(1.25, 0, 0.9), Vector3(2.5, wall + 2.0, 1.9))):
				_batch.box(&"base", Vector3(x, (BASE_Y + at.y) * 0.5, at.z), Vector3(2.7, at.y - BASE_Y, 2.2), _look.skirt)
				_tomb(at, 0.0, 2.1, wall, 1.6, true)
				_creeper(_batch, at + Vector3(-0.9, wall + 0.4, 0.86), Vector3.BACK, wall, 3, 0.3)
			x += 2.7
			index += 1


## The city of the dead all round and below: roofs that never reach the lowest floor, then spires far off.
func _city_below() -> void:
	var z := 14.0
	while z > -132.0:
		var x := -40.0
		while x < 34.0:
			var at := Vector3(x + _city_rng.randf_range(-1.75, 1.75), BASE_Y,
				z + _city_rng.randf_range(-1.6, 1.6))
			x += _city_rng.randf_range(3.7, 5.9)
			var wall: float = _city_rng.randf_range(1.2, 4.1)
			var width: float = _city_rng.randf_range(1.6, 2.85)
			if _overlaps_floor(AABB(at - Vector3(2.4, -5.0, 2.4), Vector3(4.8, 20.0, 4.8))):
				continue
			var turn: float = 0.0 if _city_rng.randf() < 0.66 else PI * 0.5
			_tomb(at, turn, width, wall, _city_rng.randf_range(1.8, 2.5), false)
			if _city_rng.randf() < 0.36:
				var height: float = _city_rng.randf_range(0.9, 2.9)
				var peak: Vector3 = at + Vector3.UP * (wall + 0.2)
				_cone(_batch, &"base", peak, peak + Vector3.UP * height, width * 0.34, 0.035,
					_look.iron, 4)
				_batch.box(&"glow", at + Vector3(0, wall * 0.48, 1.27),
					Vector3(width * 0.08, wall * 0.26, 0.035), Color("9b682e"))
		z -= _city_rng.randf_range(3.9, 5.9)
	var spires: Array[Vector3] = []
	var at_z: float = -10.0
	while at_z > -128.0:
		spires.append(Vector3(-31.0 - _rng.randf_range(0.0, 7.0), BASE_Y, at_z))
		at_z -= 6.5
	var at_x: float = -26.0
	while at_x < 26.0:
		spires.append(Vector3(at_x, BASE_Y, -128.0 - _rng.randf_range(0.0, 7.0)))
		at_x += 5.5
	for at: Vector3 in spires:
		var height: float = _rng.randf_range(7.0, 13.0)
		if not _may_stand(AABB(at - Vector3(1.6, 0, 1.6), Vector3(3.2, height + 4.0, 3.2))):
			continue
		var shade: Color = _look.skirt.lerp(_look.fog, 0.25)
		_batch.box(&"base", at + Vector3.UP * height * 0.5, Vector3(2.4, height, 2.4), shade)
		_cone(_batch, &"base", at + Vector3.UP * height, at + Vector3.UP * (height + 3.6), 1.5, 0.02, shade, 4)
		for side: Vector3 in [Vector3(1.1, 0, 1.1), Vector3(-1.1, 0, 1.1), Vector3(1.1, 0, -1.1)]:
			_cone(_batch, &"base", at + side + Vector3.UP * height, at + side + Vector3.UP * (height + 1.6), 0.3, 0.02, shade, 4)
		_batch.box(&"glow", at + Vector3(0, height - 1.4, 1.22), Vector3(0.24, 0.8, 0.04), Color("6b4526"))


## North of the court: the great bell in its frame, and a long stair going on up out of the city.
func _bell_and_far_stair() -> void:
	var at := Vector3(0.0, 0.0, -111.6)
	# Hung low: the camera sees little that is high up.
	var hang := Vector3.UP * 1.2
	for side: float in [-1.0, 1.0]:
		var x: float = at.x + side * 2.7
		_batch.box(&"stone", Vector3(x, (BASE_Y + 6.2) * 0.5, at.z), Vector3(0.9, 6.2 - BASE_Y, 0.9), _look.wall)
		_batch.box(&"stone", Vector3(x, 3.25, at.z), Vector3(1.3, 0.5, 1.3), _look.coping.darkened(0.2))
		_cone(_batch, &"stone", Vector3(x, 6.2, at.z), Vector3(x, 7.8, at.z), 0.6, 0.02, _look.coping, 4)
		_creeper(_batch, Vector3(x, 5.6, at.z + 0.5), Vector3.BACK, 3.4, 5, 0.35)
	_batch.box(&"stone", Vector3(at.x, 5.6, at.z) + hang, Vector3(6.0, 0.5, 0.7), _look.wall)
	_batch.box(&"winch", Vector3(at.x, 5.2, at.z) + hang, Vector3(0.5, 0.42, 0.4), BRONZE.darkened(0.3))
	_cone(_batch, &"winch", Vector3(at.x, 5.05, at.z) + hang, Vector3(at.x, 4.4, at.z) + hang, 0.5, 0.78, BRONZE, 16)
	_cone(_batch, &"winch", Vector3(at.x, 4.4, at.z) + hang, Vector3(at.x, 3.0, at.z) + hang, 0.78, 0.98, BRONZE, 16)
	_cone(_batch, &"winch", Vector3(at.x, 3.0, at.z) + hang, Vector3(at.x, 2.55, at.z) + hang, 0.98, 1.42, BRONZE, 16)
	_cone(_batch, &"winch", Vector3(at.x, 2.58, at.z) + hang, Vector3(at.x, 2.4, at.z) + hang, 1.48, 1.48, BRONZE.lightened(0.15), 16)
	_disc(&"glow", Vector3(at.x, 2.41, at.z) + hang, 1.25, HOLLOW)
	_lamp(Vector3(at.x, 3.4, at.z + 2.4) + hang, _look.lantern, 1.3, 7.0)
	tall.append(AABB(at - Vector3(3.4, -BASE_Y, 0.8), Vector3(6.8, 8.0 - BASE_Y, 1.6)))
	for step: int in 22:
		var y: float = -2.6 + step * 0.42
		var z: float = -116.0 - step * 0.62
		_batch.box(&"stone", Vector3(2.0, (BASE_Y + y) * 0.5, z), Vector3(5.6, y - BASE_Y, 0.64), _look.wall.darkened(0.08))
		_batch.box(&"stone", Vector3(2.0, y + 0.03, z + 0.26), Vector3(5.6, 0.07, 0.14), _look.coping)
		if step % 5 == 0:
			for side: float in [-1.0, 1.0]:
				_batch.box(&"stone", Vector3(2.0 + side * 3.2, y + 0.9, z), Vector3(0.5, 1.8, 0.5), _look.wall)
				_cone(_batch, &"stone", Vector3(2.0 + side * 3.2, y + 1.8, z), Vector3(2.0 + side * 3.2, y + 2.7, z), 0.3, 0.02, _look.coping, 4)
	# The well at the head of that stair, the one the ending speaks of.
	var head := Vector3(2.0, -2.6 + 22 * 0.42, -131.0)
	_cone(_batch, &"stone", head, head + Vector3.UP * 0.9, 1.4, 1.4, _look.wall, 12)
	_disc(&"glow", head + Vector3.UP * 0.91, 1.1, EMBER.darkened(0.2))


## The bridge stands on two tall arches over the drowned dark, with pale posts along its parapets.
func _bridge_span() -> void:
	var deck := _deck("Bridge")
	var under: float = deck.y0 - DECK_DEPTH
	var middle: float = (deck.z0 + deck.z1) * 0.5
	var ends: Array[float] = [deck.z0, middle, deck.z1]
	for x: float in [deck.x1 - 0.3, deck.x0 + 0.3]:
		for index: int in 2:
			_arch(_batch, Vector3(x, BASE_Y, ends[index]), Vector3(x, BASE_Y, ends[index + 1]), under - 2.6, under, 0.6,
				_look.wall.darkened(0.1))
	_batch.box(&"base", Vector3((deck.x0 + deck.x1) * 0.5, deck.y0 - DECK_DEPTH * 0.5 - 0.02, middle),
		Vector3(deck.x1 - deck.x0 - 0.3, DECK_DEPTH - 0.04, deck.z0 - deck.z1), _look.skirt)
	var z: float = deck.z0 - 0.4
	while z > deck.z1:
		var edge: Vector2 = _site_edge(deck, z)
		for x: float in [edge.x - 0.1, edge.y + 0.1]:
			_batch.box(&"stone", Vector3(x, deck.y0 + 0.5, z), Vector3(0.34, 1.0, 0.34), _look.wall)
			_batch.box(&"stone", Vector3(x, deck.y0 + 1.05, z), Vector3(0.44, 0.12, 0.44), _look.coping)
		z -= 2.6
	# West of the bridge the drop holds drowned arches with a little fire far down.
	_lamp(Vector3(deck.x0 - 3.0, -1.6, middle), Color("ff8a3c"), 1.6, 8.0)


func _wall_growth() -> void:
	for rail_data: Dictionary in _rails:
		var a: Vector3 = rail_data.a
		var b: Vector3 = rail_data.b
		var face: Vector3 = rail_data.face
		var length: float = a.distance_to(b)
		var at: float = _rng.randf_range(0.3, 1.8)
		while at < length - 0.3:
			var spot: Vector3 = a.lerp(b, at / length)
			if _rng.randf() < 0.42:
				_creeper(_batch, spot + face * 0.17, face, 0.66 if rail_data.far else _rng.randf_range(1.0, 2.4), 3, 0.35)
			at += _rng.randf_range(1.5, 3.6)


## Leaves lie along the walls and hardly anywhere else: the middle of every floor stays clean for warnings.
func _fallen_leaves() -> void:
	for deck: Dictionary in _decks:
		var z: float = deck.z0 - 0.3
		while z > deck.z1 + 0.3:
			for west: bool in [true, false]:
				for index: int in (4 if west else 2):
					var edge: Vector2 = _layout.span_at(deck, z)
					var x: float = edge.x + 0.2 + _rng.randf() * _rng.randf() * 1.6 if west else edge.y - 0.2 - _rng.randf() * _rng.randf()
					var at := Vector3(x, _deck_y(deck, z) + 0.016, z + _rng.randf_range(-0.4, 0.4))
					_batch.leaf(&"foliage", at, Vector3.UP, Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU),
						_rng.randf_range(0.14, 0.24), _look.wine if _rng.randf() < 0.4 else _look.wine_dark)
			z -= 0.8


## On the camera's side only low stones: leaning grave slabs outside the east parapets.
func _low_graves() -> void:
	for label: String in ["FarGate", "StreetA", "StreetB", "LowerA", "LowerB", "BellCourt", "Landing"]:
		var deck := _deck(label)
		var z: float = deck.z0 - 0.9
		while z > deck.z1 + 0.4:
			var edge: Vector2 = _site_edge(deck, z)
			var at := Vector3(edge.y + 0.95 + _rng.randf_range(-0.2, 0.3), deck.y0 - 0.35, z)
			if not _overlaps_floor(AABB(at - Vector3(0.4, 0, 0.4), Vector3(0.8, 1.2, 0.8))):
				_batch.box(&"base", Vector3(at.x, (BASE_Y + at.y) * 0.5, z), Vector3(1.3, at.y - BASE_Y, 1.3), _look.skirt)
				var yaw: float = _rng.randf_range(-0.2, 0.2)
				var height: float = _rng.randf_range(0.7, 1.15)
				_batch.box(&"stone", at + Vector3.UP * height * 0.5, Vector3(0.18, height, 0.66), _look.wall, yaw)
				_batch.box(&"stone", at + Vector3.UP * (height + 0.06), Vector3(0.24, 0.14, 0.5), _look.coping.darkened(0.15), yaw)
			z -= 1.9


## Shoes taken off the dead and set in rows by size, along the foot of the walls.
func _shoes() -> void:
	for spec: Array in [["StreetB", 1, -31.8, 14], ["StreetA", 0, -19.0, 12], ["LowerB", 0, -79.4, 13],
			["BellCourt", 0, -91.6, 22], ["BellCourt", 1, -103.0, 12]]:
		var deck := _deck(spec[0])
		var east: bool = spec[1] == 1
		for index: int in spec[3]:
			var size: float = 1.15 - 0.5 * index / float(spec[3])
			var z: float = float(spec[2]) - index * 0.55
			var span: Vector2 = _site_edge(deck, z)
			var x: float = (span.y - 0.45 if east else span.x + 0.45) + _rng.randf_range(-0.04, 0.04)
			var leather: Color = SHOE.lerp(Color("8a6f55"), _rng.randf())
			for side: float in [-0.085, 0.085]:
				var at := Vector3(x, deck.y0, z + side * size)
				var yaw: float = _rng.randf_range(-0.14, 0.14)
				# Sole and upper, the toe to the street.
				_batch.box(&"stone", at + Vector3(0, 0.035 * size, 0), Vector3(0.36 * size, 0.07 * size, 0.13 * size), leather, yaw)
				_batch.box(&"stone", at + Vector3((0.09 if east else -0.09) * size, 0.12 * size, 0), Vector3(0.16 * size, 0.12 * size, 0.12 * size),
					leather.darkened(0.3), yaw)


## The two plates and the small bell, bright enough to be found.
func _finds() -> void:
	for id: String in ["plate_688", "plate_702"]:
		var at: Vector3 = _layout.point(id)
		_disc(&"stone", at + Vector3.UP * 0.005, 0.42, _look.skirt)
		_batch.box(&"glow", at + Vector3.UP * 0.05, Vector3(0.36, 0.03, 0.22), PLATE, 0.5)
		for side: float in [-0.12, 0.12]:
			_batch.box(&"stone", at + Vector3(side, 0.07, -side * 0.55), Vector3(0.04, 0.02, 0.04), HOLLOW, 0.5)
		_batch.box(&"winch", at + Vector3(0.28, 0.03, -0.14), Vector3(0.3, 0.02, 0.025), BRONZE, -0.4)
	var bell: Vector3 = _layout.point("small_bell")
	_batch.box(&"stone", bell + Vector3(0.22, 0.5, 0), Vector3(0.09, 1.0, 0.09), _look.iron)
	_batch.box(&"stone", bell + Vector3(0.05, 1.0, 0), Vector3(0.44, 0.08, 0.08), _look.iron)
	_cone(_batch, &"winch", bell + Vector3(-0.1, 0.94, 0), bell + Vector3(-0.1, 0.72, 0), 0.07, 0.11, BRONZE.lightened(0.2), 10)
	_cone(_batch, &"winch", bell + Vector3(-0.1, 0.72, 0), bell + Vector3(-0.1, 0.66, 0), 0.11, 0.17, BRONZE.lightened(0.2), 10)
	_lamp(bell + Vector3(-0.4, 1.2, 0.4), _look.lantern, 0.7, 2.6)


## Grave candles mark the way on: a pair at every mouth, the only warm points along the road.
func _lamps() -> void:
	for spec: Array in [[-3.3, 6, -6.6, true], [3.3, 6, -6.6, false], [1.7, 3.5, -15.5, true],
			[-3.4, 2.5, -44.3, false], [-13.5, 2.5, -46.8, true], [13.4, 2.5, -52.4, false],
			[10.5, 5, -68.4, true], [18.4, 5, -68.4, false], [-0.1, 3, -89.7, true], [8.2, 3, -89.7, false]]:
		var at := Vector3(spec[0], spec[1], spec[2])
		_batch.box(&"stone", at + Vector3.UP * 0.4, Vector3(0.26, 0.8, 0.26), _look.wall)
		_batch.box(&"stone", at + Vector3.UP * 0.82, Vector3(0.42, 0.1, 0.42), _look.coping)
		for index: int in 3:
			var wick: Vector3 = at + Vector3(_rng.randf_range(-0.12, 0.12), 0.84, _rng.randf_range(-0.12, 0.12))
			_cone(_batch, &"stone", wick, wick + Vector3.UP * (0.12 + index * 0.05), 0.035, 0.03, _look.coping.lightened(0.3), 5)
			_cone(_batch, &"glow", wick + Vector3.UP * (0.14 + index * 0.05), wick + Vector3.UP * (0.24 + index * 0.05), 0.03, 0.005,
				Color("ffd9a0"), 4)
		if spec[3]:
			_lamp(at + Vector3.UP * 1.7, Color("ffd6a0"), 0.9, 4.6)


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.3
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 48.0
	lamp.distance_fade_length = 8.0
	_art.add_child(lamp, true)


## Static crevice shadow along the broken coping. It follows the deck's grade and fades
## before the combat floor, including when the directional shadow is disabled on low settings.
func _ground_contacts() -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rail: Dictionary in _rails:
		var a: Vector3 = rail.a - Vector3.UP * 0.446
		var b: Vector3 = rail.b - Vector3.UP * 0.446
		var inside: Vector3 = rail.face if rail.far else -rail.face
		var width: float = 0.79 + 0.18 * sin(a.x * 1.47 + a.z * 0.71)
		var corners: Array[Vector3] = [a, b, b + inside * width, a + inside * width]
		var uv: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			strip.set_uv(uv[index])
			strip.add_vertex(corners[index])
	var tone := ShaderMaterial.new()
	tone.shader = CONTACT
	tone.set_shader_parameter("grain_map", _art.grain)
	tone.render_priority = -3
	_sheet("CopingShadow", strip.commit(), tone, Vector3.ZERO)


## Somebody is holding them all up: fine threads gathering to knots far overhead, off the edges of the floors.
func _threads() -> void:
	for knot: Array in [[Vector3(-12.0, 13.0, -24.0), 9], [Vector3(-9.0, 11.0, -82.0), 9], [Vector3(2.0, 12.0, -114.0), 26],
			[Vector3(-22.0, 11.0, -52.0), 8]]:
		var at: Vector3 = knot[0]
		_batch.clump(&"stone", at, Vector3.ONE * 0.22, _look.wine, _rng)
		for index: int in knot[1]:
			var turn: float = TAU * index / float(knot[1])
			var end := at + Vector3(cos(turn) * _rng.randf_range(3.0, 8.0), -_rng.randf_range(4.5, 8.0),
				sin(turn) * _rng.randf_range(2.0, 5.0))
			_cone(_batch, &"glass", at, end, 0.014, 0.01, THREAD, 3)


## Broad pale shafts falling from the north, which is up and to the right on the screen.
func _dust() -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var across := Vector3(1, 0, -1).normalized()
	for spec: Array in [[Vector3(-2.4, 3.2, -23.1), 1.38], [Vector3(6, 2.5, -55), 2.2], [Vector3(-21.6, -0.4, -61.9), 1.6],
			[Vector3(3.6, 4.15, -73.4), 1.7], [Vector3(1, 4.2, -85), 1.8], [Vector3(8.7, 2.65, -107.3), 1.9], [Vector3(-5, 3, -106), 2.0],
			[Vector3(4, 0, -111), 3.4], [Vector3(-10, 6, -6), 2.2], [Vector3(10, 0, -118), 3.0],
			[Vector3(-10.0, -5.5, -31.8), 2.5], [Vector3(-8.2, -6.0, -53.5), 2.6],
			[Vector3(-2.0, -6.0, -68.1), 2.8], [Vector3(15.8, -6.0, -93.5), 3.4],
			[Vector3(-13.0, -5.1, -93.3), 2.2], [Vector3(-11.8, 2.5, -37.8), 1.85]]:
		var foot: Vector3 = spec[0]
		var half: Vector3 = across * float(spec[1])
		var head: Vector3 = foot + Vector3(2.0, 11.0, -7.0)
		var corners: Array[Vector3] = [head - half * 0.6, head + half * 0.6, foot + half, foot - half]
		var coords: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			vertices.append(corners[index])
			uvs.append(coords[index])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var light := ShaderMaterial.new()
	light.shader = _art.SHAFT
	light.set_shader_parameter("grain_map", _art.grain)
	light.set_shader_parameter("strength", 0.33)
	_shafts = _sheet("Shafts", mesh, light, Vector3.ZERO)
