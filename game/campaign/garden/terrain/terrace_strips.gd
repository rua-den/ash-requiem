extends "res://game/campaign/garden/terrain/garden_base.gd"
## Garden-only ruled surfaces; the other chapters keep their own base terrain.
## A station is (z, west x, east x, height). Adjacent station pairs are one solid convex prism.
## x0/x1 are the enclosing footprint for conservative scenery rejection, never the walkable bounds.

const FlatJoint := preload("res://game/campaign/maps/flat_ribbon_joint.gd")

var _floor_faces := PackedVector3Array()
var _drawing_floor := false
var _rooms: Dictionary[String, String] = {}


func build(map: int, dressed: bool = true) -> void:
	_rooms.clear()
	_floor_faces.clear()
	super.build(map, dressed)


func _deck(label: String, x0: float, x1: float, z0: float, y0: float, z1: float, y1: float, color: Color) -> void:
	_terrace_strip(label, [Vector4(z0, x0, x1, y0), Vector4(z1, x0, x1, y1)], color)


func _terrace_strip(label: String, authored: Array[Vector4], color: Color, straight_inner_bank: bool = false) -> void:
	var rows: Array[Vector4] = _round_banks(authored)
	if straight_inner_bank:
		# On a sustained descending grade a pinch on the INSIDE can deflect Kane's dash
		# outward into the air. Keep a straight sliding shoulder; the outside still bends.
		var south: Vector4 = authored[0]
		var north: Vector4 = authored[-1]
		for index: int in rows.size():
			rows[index].y = lerpf(south.y, north.y, inverse_lerp(south.x, north.x, rows[index].x))
	for i: int in range(1, rows.size()):
		var s: Vector4 = rows[i - 1]
		var n: Vector4 = rows[i]
		assert(s.x > n.x and s.z > s.y and n.z > n.y)
		decks.append({"name": label, "x0": minf(s.y, n.y), "x1": maxf(s.z, n.z),
			"z0": s.x, "z1": n.x, "y0": s.w, "y1": n.w, "s": s, "n": n})
		var piece_name := label if i == 1 else "%s_strip_%d" % [label, i]
		_drawing_floor = true
		_prism(piece_name, (s.y + s.z) * 0.5, (n.y + n.z) * 0.5,
			Vector3(s.z - s.y, s.w, s.x), Vector3(n.z - n.y, n.w, n.x), DECK_DEPTH, color)
		_drawing_floor = false
		FlatJoint.surface(_floor_faces, Vector3(s.y, s.w, s.x), Vector3(s.z, s.w, s.x),
			Vector3(n.z, n.w, n.x), Vector3(n.y, n.w, n.x), DECK_DEPTH)


## Interpolate only the two banks, never a floor's grade. A monotone tangent keeps the
## authored width extrema and true hollow intact; a zero tangent at each room mouth
## joins its next ribbon without a mitred corner or altering the gate width.
func _round_banks(points: Array[Vector4]) -> Array[Vector4]:
	if points.size() < 3:
		return points
	var out: Array[Vector4] = [points[0]]
	for i: int in range(1, points.size()):
		var a: Vector4 = points[i - 1]
		var b: Vector4 = points[i]
		var length: float = a.x - b.x
		var steps: int = clampi(ceili(length / 1.15), 2, 5)
		for j: int in range(1, steps):
			var t := j / float(steps)
			var v: Vector4 = a.lerp(b, t)
			for k: int in [1, 2]:
				var av: float = _tangent(points, i - 1, k) * length
				var bv: float = _tangent(points, i, k) * length
				v[k] = (1.0 - t) * (1.0 - t) * ((1.0 + 2.0 * t) * a[k] + t * av) + \
					t * t * ((3.0 - 2.0 * t) * b[k] - (1.0 - t) * bv)
			out.append(v)
		out.append(b)
	return out


func _tangent(points: Array[Vector4], i: int, axis: int) -> float:
	if i == 0 or i == points.size() - 1:
		return 0.0
	var before: float = (points[i][axis] - points[i - 1][axis]) / (points[i - 1].x - points[i].x)
	var after: float = (points[i + 1][axis] - points[i][axis]) / (points[i].x - points[i + 1].x)
	return 2.0 * before * after / (before + after) if before * after > 0.0 else 0.0


## Preserve the builder's mesh exactly; the ground is owned by the single stitched body.
func _piece(label: String, center: Vector3, mesh: Mesh, shape: Shape3D, color: Color) -> void:
	super._piece(label, center, mesh, null if _drawing_floor else shape, color)


## Actual section (west,east,height), including the mouth at either end.
func section(label: String, z: float) -> Vector3:
	for d: Dictionary in decks:
		if d.name == label and z <= d.z0 + SEAM and z >= d.z1 - SEAM:
			var v: Vector4 = (d.s as Vector4).lerp(d.n, clampf(inverse_lerp(d.z0, d.z1, z), 0, 1))
			return Vector3(v.y, v.z, v.w)
	return Vector3.INF


func _spine(label: String, z: float) -> Vector3:
	var sec: Vector3 = section(label, z)
	return Vector3((sec.x + sec.y) * 0.5, sec.z, z)


## The AABB handed to steering fits INSIDE every cross-section, not over a bay.
## Combat doors/entry checks instead take the full width at their own Z.
func _group(id: String, deck: String, entry: Vector2, spawns: Array[Vector2]) -> void:
	var west := -INF
	var east := INF
	var south := -INF
	var north := INF
	for d: Dictionary in decks:
		if d.name != deck:
			continue
		var s: Vector4 = d.s
		var n: Vector4 = d.n
		assert(is_equal_approx(s.w, n.w), "Groups must be flat")
		west = maxf(west, maxf(s.y, n.y))
		east = minf(east, minf(s.z, n.z))
		south = maxf(south, s.x)
		north = minf(north, n.x)
	var y: float = section(deck, entry.y).z
	assert(east > west and y < INF, "Absent or disconnected fight core")
	_rooms[id] = deck
	areas[id] = AABB(Vector3(west, y, north), Vector3(east - west, 0, south - north))
	_mark(id, entry.x, y, entry.y)
	for i: int in spawns.size():
		_mark("%s.%s.%02d" % [actor_prefix, id, i + 1], spawns[i].x, y, spawns[i].y)


func fight_section(id: String, z: float) -> Vector3:
	return section(_rooms[id], z)


## Follow the actual centre at turns and changes of grade. Keep the real group and chest
## waypoints so both a walking player and the campaign bot cross the same entry lines.
func _ribbon_path(labels: Array[String], special: Array[String]) -> PackedVector3Array:
	var result := PackedVector3Array()
	for label: String in labels:
		var pts: Array[Vector3] = []
		for d: Dictionary in decks:
			if d.name != label:
				continue
			if pts.is_empty():
				pts.append(_spine(label, d.z0))
			pts.append(_spine(label, d.z1))
		for id: String in special:
			var at: Vector3 = point(id)
			if section(label, at.z).is_finite():
				pts.append(at)
		pts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
		for p: Vector3 in pts:
			if result.is_empty() or result[-1].distance_to(p) > SEAM:
				result.append(p)
	return result


func _rails() -> void:
	for d: Dictionary in decks:
		for north: bool in [false, true]:
			var row: Vector4 = d.n if north else d.s
			var covered: Array[Vector2] = []
			for other: Dictionary in decks:
				var next: Vector4 = other.s if north else other.n
				if absf(next.x - row.x) < SEAM and absf(next.w - row.w) < SEAM:
					covered.append(Vector2(next.y, next.z))
			for gap: Vector2 in _gaps(row.y, row.z, covered):
				var west := Vector3(gap.x, row.w, row.x)
				var east := Vector3(gap.y, row.w, row.x)
				FlatJoint.skirt(_floor_faces, east if north else west, west if north else east, DECK_DEPTH)
				_parapet("Rail", Vector3((gap.x + gap.y) * 0.5, row.w + RAIL_HEIGHT - RAIL_DEPTH * 0.5, row.x),
					Vector3(gap.y - gap.x, RAIL_DEPTH, RAIL_WIDTH))
		for side: int in [1, 2]:
			var covered: Array[Vector2] = []
			for other: Dictionary in decks:
				# The map 3 ledge shares a PART of the yard's long side. Compare the
				# two linear edges at both ends of the overlap, including their heights.
				var hi := minf(d.z0, other.z0)
				var lo := maxf(d.z1, other.z1)
				if hi <= lo or other == d:
					continue
				if _edge_at(d, side, hi).distance_to(_edge_at(other, 3 - side, hi)) < SEAM \
						and _edge_at(d, side, lo).distance_to(_edge_at(other, 3 - side, lo)) < SEAM:
					covered.append(Vector2(lo, hi))
			for gap: Vector2 in _gaps(d.z1, d.z0, covered):
				var a: Vector3 = _edge_at(d, side, gap.y)
				var b: Vector3 = _edge_at(d, side, gap.x)
				FlatJoint.skirt(_floor_faces, b if side == 1 else a, a if side == 1 else b, DECK_DEPTH)
				var start := Vector3(RAIL_WIDTH, a.y + RAIL_HEIGHT, a.z)
				var finish := Vector3(RAIL_WIDTH, b.y + RAIL_HEIGHT, b.z)
				_prism("Rail", a.x, b.x, start, finish, RAIL_DEPTH, WALL)
				var lift := Vector3.UP * FENCE_HEIGHT
				_fence(_prism_points(a.x, b.x, start + lift, finish + lift, FENCE_HEIGHT))
	FlatJoint.install(_geometry, _floor_faces, "GardenWalkSurface")


func _edge_at(d: Dictionary, side: int, z: float) -> Vector3:
	var row: Vector4 = (d.s as Vector4).lerp(d.n, inverse_lerp(d.z0, d.z1, z))
	return Vector3(row[side], row.w, z)
