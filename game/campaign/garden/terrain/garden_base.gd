extends "res://game/campaign/veyr/terrain/layout.gd"
## Grey-box Garden terrain on the Veyr builder: flat decks and ramps that run along Z. Every deck edge
## that no other deck continues gets a low rail with an unseen player wall above it. Positions are
## layout-local metres. North is -Z and every group is entered heading north.

const RAIL_HEIGHT := 0.9
const RAIL_WIDTH := 0.24
const RAIL_DEPTH := 0.95
const DECK_DEPTH := 0.8
const SEAM := 0.001

## Spawn markers are "<prefix>.<group>.NN".
var actor_prefix := "Garden"
## {name, x0, x1, z0 (south end), y0, z1 (north end), y1}
var decks: Array[Dictionary] = []
## The flat deck each group fights on: position is (west x, floor y, north z), size is (width, 0, length).
var areas: Dictionary[String, AABB] = {}


func build(map: int, _unused_dressed: bool = true) -> void:
	assert(_has_map(map), "Unknown Garden terrain map")
	for root: Node3D in [_geometry, _anchors]:
		if is_instance_valid(root):
			remove_child(root)
			root.queue_free()
	points.clear()
	decks.clear()
	areas.clear()
	_dressed = false
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)
	_anchors = Node3D.new()
	_anchors.name = "Anchors"
	add_child(_anchors)
	_build_light(_light_stage(map))
	_author(map)
	_rails()


## The group's fight floor, or an empty box for an ID this map does not have.
func area(id: String) -> AABB:
	return areas.get(id, AABB())


func _has_map(_map: int) -> bool:
	return false


func _author(_map: int) -> void:
	pass


## Which of the Veyr builder's two placeholder skies a grey box wears until it is dressed.
func _light_stage(map: int) -> int:
	return 1 if map == 3 else 2


func _markers(positions: Dictionary) -> void:
	for id: String in positions:
		var marker := Marker3D.new()
		marker.name = id.replace(".", "_")
		marker.set_meta("garden_id", id)
		marker.position = positions[id]
		_anchors.add_child(marker)
		points[id] = marker.position


func _mark(id: String, x: float, y: float, z: float) -> void:
	_markers({id: Vector3(x, y, z)})


## South end first: (z0, y0) to (z1, y1) with z1 < z0.
func _deck(label: String, x0: float, x1: float, z0: float, y0: float, z1: float, y1: float, color: Color) -> void:
	decks.append({"name": label, "x0": x0, "x1": x1, "z0": z0, "y0": y0, "z1": z1, "y1": y1})
	var center: float = (x0 + x1) * 0.5
	_prism(label, center, center, Vector3(x1 - x0, y0, z0), Vector3(x1 - x0, y1, z1), DECK_DEPTH, color)


## Entry line marker `id`, spawn markers <actor_prefix>.<id>.NN in wave order, and the flat floor they stand on.
## `entry` and `spawns` are (x, z).
func _group(id: String, deck: String, entry: Vector2, spawns: Array[Vector2]) -> void:
	for floor_deck: Dictionary in decks:
		if floor_deck.name != deck:
			continue
		var y: float = floor_deck.y0
		areas[id] = AABB(Vector3(floor_deck.x0, y, floor_deck.z1),
			Vector3(floor_deck.x1 - floor_deck.x0, 0.0, floor_deck.z0 - floor_deck.z1))
		_mark(id, entry.x, y, entry.y)
		for index: int in spawns.size():
			_mark("%s.%s.%02d" % [actor_prefix, id, index + 1], spawns[index].x, y, spawns[index].y)
		return
	push_error("Garden terrain: no deck " + deck + " for group " + id)


## A solid prop standing on the floor. The player wall above it keeps Kane from climbing on it.
func _prop(x: float, floor_y: float, z: float, size: Vector3) -> void:
	_parapet("Prop", Vector3(x, floor_y + size.y * 0.5, z), size)


func _height(deck: Dictionary, z: float) -> float:
	return lerpf(deck.y0, deck.y1, (deck.z0 - z) / (deck.z0 - deck.z1))


func _rails() -> void:
	for deck: Dictionary in decks:
		for north: bool in [false, true]:
			var z: float = deck.z1 if north else deck.z0
			var y: float = deck.y1 if north else deck.y0
			var covered: Array[Vector2] = []
			for other: Dictionary in decks:
				if absf((other.z0 if north else other.z1) - z) < SEAM and absf((other.y0 if north else other.y1) - y) < SEAM:
					covered.append(Vector2(other.x0, other.x1))
			for span: Vector2 in _gaps(deck.x0, deck.x1, covered):
				_parapet("Rail", Vector3((span.x + span.y) * 0.5, y + RAIL_HEIGHT - RAIL_DEPTH * 0.5, z),
					Vector3(span.y - span.x, RAIL_DEPTH, RAIL_WIDTH))
		for east: bool in [false, true]:
			var x: float = deck.x1 if east else deck.x0
			var covered: Array[Vector2] = []
			for other: Dictionary in decks:
				if absf((other.x0 if east else other.x1) - x) >= SEAM:
					continue
				var from: float = maxf(deck.z1, other.z1)
				var to: float = minf(deck.z0, other.z0)
				if to > from and absf(_height(deck, from) - _height(other, from)) < SEAM \
						and absf(_height(deck, to) - _height(other, to)) < SEAM:
					covered.append(Vector2(from, to))
			for span: Vector2 in _gaps(deck.z1, deck.z0, covered):
				_side_rail(x, span.y, _height(deck, span.y), span.x, _height(deck, span.x))


func _side_rail(x: float, z0: float, y0: float, z1: float, y1: float) -> void:
	var start := Vector3(RAIL_WIDTH, y0 + RAIL_HEIGHT, z0)
	var finish := Vector3(RAIL_WIDTH, y1 + RAIL_HEIGHT, z1)
	_prism("Rail", x, x, start, finish, RAIL_DEPTH, WALL)
	var rise: Vector3 = Vector3.UP * FENCE_HEIGHT
	_fence(_prism_points(x, x, start + rise, finish + rise, FENCE_HEIGHT))


## The parts of [low, high] that no interval in `covered` (x to y) reaches.
func _gaps(low: float, high: float, covered: Array[Vector2]) -> Array[Vector2]:
	covered.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var result: Array[Vector2] = []
	var at: float = low
	for span: Vector2 in covered:
		if span.x > at + SEAM and at < high:
			result.append(Vector2(at, minf(span.x, high)))
		at = maxf(at, span.y)
	if high > at + SEAM:
		result.append(Vector2(at, high))
	return result
