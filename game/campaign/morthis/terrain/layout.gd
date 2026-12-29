extends "res://game/campaign/garden/terrain/garden_base.gd"
## Morthis: a broken city on a cliff. A station is a complete transverse slice (west X,
## east X, floor Y, Z). Floor mesh, physics, rim and dressing all consume those same slices.
const FlatJoint := preload("res://game/campaign/maps/flat_ribbon_joint.gd")
const MAP := 5
const COURT_CENTER := Vector3(2, 3, -100)
const WELL_AT := Vector3(-19.4, 0, -55.0)
var _floor_faces := PackedVector3Array()
var _drawing_floor := false
var sites: Dictionary[String, Dictionary] = {}
var fight_sites: Dictionary[String, String] = {}


func _init() -> void:
	actor_prefix = "Morthis"


func _has_map(map: int) -> bool:
	return map == MAP


func _light_stage(_map: int) -> int:
	return 2


func path(id: String) -> PackedVector3Array:
	match id:
		"road":
			return _path_through(["map_entry", "10a", Vector3(0, 6, -7), Vector3(1.3, 5.2, -10.5),
				Vector3(7, 3.5, -15), "10b", Vector3(8, 3.5, -24), Vector3(6, 3.5, -27),
				Vector3(-1.7, 3.5, -31), "10c", Vector3(-3.8, 3.5, -39), Vector3(-3.6, 3.5, -41),
				Vector3(1, 2.5, -44), "M5_WELL", Vector3(7.5, 2.5, -46.1), Vector3(7.5, 2.5, -50), "10d", Vector3(7, 2.5, -62),
				Vector3(11.4, 3.6, -65), Vector3(14.5, 5, -68), "10e", Vector3(13.2, 5, -76),
				Vector3(8, 4.2, -79), "10f", Vector3(6.5, 4.2, -87), Vector3(4, 3, -90),
				"M5_COURT", "10z_center"])
		"well":
			return _path_through(["M5_WELL", Vector3(-10, 2.5, -47), Vector3(-12, 1.25, -49.5),
				Vector3(-15, 0, -52), "W", "two_at_well"])
	return PackedVector3Array()


func _author(_map: int) -> void:
	sites.clear()
	fight_sites.clear()
	_floor_faces.clear()
	_ribbon("FarGate", COURT, [Vector4(-8, 8, 6, 5), Vector4(-8, 8, 6, -7)])
	_ribbon("Stair", ROCK, [Vector4(-2.9, 2.9, 6, -7), Vector4(-1.6, 4.2, 5.2, -10.5), Vector4(3.4, 10.7, 3.5, -15)])
	_ribbon("StreetA", ASH, [Vector4(1.5, 13, 3.5, -15), Vector4(2.1, 15, 3.5, -20),
		Vector4(1.2, 13.6, 3.5, -24), Vector4(0.5, 11.7, 3.5, -27)])
	_ribbon("HandTurn", ASH, [Vector4(2.6, 8.6, 3.5, -27), Vector4(-4.6, 1.8, 3.5, -31)])
	_ribbon("StreetB", ASH, [Vector4(-7.5, 4.5, 3.5, -31), Vector4(-9, 4.1, 3.5, -36),
		Vector4(-8.3, 3.2, 3.5, -41)])
	_ribbon("StreetFall", ROCK, [Vector4(-6.8, -0.3, 3.5, -41), Vector4(-2.5, 4.5, 2.5, -44)])
	_ribbon("Landing", COURT, [Vector4(-13.2, 10, 2.5, -44), Vector4(-13.2, 12.6, 2.5, -47)])
	_ribbon("BridgeEntry", WEIR, [Vector4(3.6, 11.4, 2.5, -47), Vector4(3, 13.4, 2.5, -52)])
	_ribbon("Bridge", WEIR, [Vector4(2.5, 14.4, 2.5, -52), Vector4(1.7, 13.3, 2.5, -57), Vector4(2.5, 13.8, 2.5, -62)])
	# The well is a genuinely lower side court; its curving stair and the main bridge straddle air.
	_ribbon("WellDescent", ROCK, [Vector4(-13.2, -7.2, 2.5, -47), Vector4(-15.4, -9.2, 1.25, -49.5),
		Vector4(-18.4, -12, 0, -52)])
	_ribbon("WellYard", ASH, [Vector4(-22, -9.6, 0, -52), Vector4(-23.2, -10.6, 0, -57.5),
		Vector4(-22.2, -10.1, 0, -62)])
	_ribbon("BridgeFall", ROCK, [Vector4(4.1, 10.1, 2.5, -62), Vector4(8.4, 14.6, 3.6, -65), Vector4(11.3, 17.6, 5, -68)])
	_ribbon("LowerA", ASH, [Vector4(7, 20, 5, -68), Vector4(6.4, 21, 5, -72.2), Vector4(7.5, 19.3, 5, -76)])
	_ribbon("TowerTurn", ROCK, [Vector4(10.2, 16.2, 5, -76), Vector4(5.1, 11.3, 4.2, -79)])
	_ribbon("LowerB", ASH, [Vector4(0.6, 13.7, 4.2, -79), Vector4(-0.7, 14.2, 4.2, -83), Vector4(1.2, 13.1, 4.2, -87)])
	_ribbon("CourtFall", ROCK, [Vector4(3.1, 9.4, 4.2, -87), Vector4(0.8, 7.5, 3, -90)])
	# An 18 x 20 m inscribed fighting/dodge court plus the back haunch and a cantilevered east bay.
	_ribbon("BellCourt", COURT, [Vector4(-7, 11, 3, -90), Vector4(-10.7, 13.8, 3, -93.7),
		Vector4(-11.0, 16.3, 3, -98.1), Vector4(-9.6, 16.8, 3, -102.3), Vector4(-8.8, 13.4, 3, -107.5),
		Vector4(-7, 11, 3, -110)])
	_fight("10a", "FarGate", Vector2(0, 0), [Vector2(0, -4.5), Vector2(-4, -4), Vector2(4, -4)])
	_fight("10b", "StreetA", Vector2(7.5, -16.5), [Vector2(5, -21), Vector2(9.6, -22.6), Vector2(4.5, -24.4), Vector2(9.5, -24)])
	_fight("10c", "StreetB", Vector2(-2.5, -32), [Vector2(-2.8, -39.3), Vector2(-5.6, -36.7), Vector2(0.5, -36.5)])
	_fight("W", "WellYard", Vector2(-14.3, -53.4), [Vector2(-14.4, -57.4), Vector2(-17.8, -60)])
	_fight("10d", "Bridge", Vector2(8, -53.5), [Vector2(8, -60.8), Vector2(5.5, -58.6), Vector2(10.5, -60)])
	_fight("10e", "LowerA", Vector2(14.5, -68.9), [Vector2(13.8, -72.5), Vector2(13.8, -74.4), Vector2(17.2, -73)])
	_fight("10f", "LowerB", Vector2(7, -79.9), [Vector2(7, -85.5), Vector2(3.4, -83.6), Vector2(10.2, -82.8),
		Vector2(7, -84.4), Vector2(3.8, -85.2)])
	_fight("10z", "BellCourt", Vector2(2, -95.5), [Vector2(COURT_CENTER.x, COURT_CENTER.z)])
	_mark("map_entry", 0, 6, 3)
	_mark("M5_ENTRY", 0, 6, 3)
	_mark("M5_WELL", 0.1, 2.5, -45.4)
	_mark("M5_COURT", 4, 3, -91)
	_mark("kagari_start", -1.8, 6, 3.4)
	_mark("arrow_from", 3, 6, -5.5)
	_mark("plate_688", 3.4, 3.5, -20.5)
	_mark("small_bell", 2, 3.5, -37)
	_mark("well", WELL_AT.x + 2.2, WELL_AT.y, WELL_AT.z)
	_mark("two_at_well", -16.3, 0, -56.8)
	_mark("plate_702", 18.5, 5, -70.5)
	_mark("10z_center", COURT_CENTER.x, COURT_CENTER.y, COURT_CENTER.z)
	for index: int in 4:
		var peg: Vector2 = [Vector2(-3.5, -96), Vector2(7.5, -96), Vector2(-3.5, -105), Vector2(7.5, -105)][index]
		_mark("10z_string_%d" % (index + 1), peg.x, COURT_CENTER.y, peg.y)
	_mark("last_plate", 4.6, COURT_CENTER.y, -101.5)
	_prop(WELL_AT.x, WELL_AT.y, WELL_AT.z, Vector3(2.4, 0.9, 2.4))


func _ribbon(label: String, color: Color, stations: Array[Vector4]) -> void:
	var core := Vector2(-INF, INF)
	for v: Vector4 in stations:
		core = Vector2(maxf(core.x, v.x), minf(core.y, v.y))
	sites[label] = {"name": label, "x0": core.x, "x1": core.y, "z0": stations[0].w,
		"y0": stations[0].z, "z1": stations[-1].w, "y1": stations[-1].z, "stations": stations}
	for i: int in stations.size() - 1:
		var a: Vector4 = stations[i]
		var b: Vector4 = stations[i + 1]
		var piece := "%s__%d" % [label, i]
		decks.append({"name": piece, "site": label, "x0": minf(a.x, b.x), "x1": maxf(a.y, b.y),
			"z0": a.w, "y0": a.z, "z1": b.w, "y1": b.z, "south": Vector2(a.x, a.y), "north": Vector2(b.x, b.y)})
		_drawing_floor = true
		_prism(piece, (a.x + a.y) * 0.5, (b.x + b.y) * 0.5, Vector3(a.y - a.x, a.z, a.w), Vector3(b.y - b.x, b.z, b.w), DECK_DEPTH, color)
		_drawing_floor = false
		FlatJoint.surface(_floor_faces, Vector3(a.x, a.z, a.w), Vector3(a.y, a.z, a.w),
			Vector3(b.y, b.z, b.w), Vector3(b.x, b.z, b.w), DECK_DEPTH)


## The drawn prisms keep their silhouettes; only one collider owns the joined walking surface.
func _piece(label: String, center: Vector3, mesh: Mesh, shape: Shape3D, color: Color) -> void:
	super._piece(label, center, mesh, null if _drawing_floor else shape, color)


func _fight(id: String, label: String, entry: Vector2, spawns: Array[Vector2]) -> void:
	var site: Dictionary = sites[label]
	var y: float = site.y0
	fight_sites[id] = label
	areas[id] = AABB(Vector3(site.x0, y, site.z1), Vector3(site.x1 - site.x0, 0, site.z0 - site.z1))
	_mark(id, entry.x, y, entry.y)
	for i: int in spawns.size():
		_mark("%s.%s.%02d" % [actor_prefix, id, i + 1], spawns[i].x, y, spawns[i].y)


static func span_at(deck: Dictionary, z: float) -> Vector2:
	return (deck.south as Vector2).lerp(deck.north, clampf((deck.z0 - z) / (deck.z0 - deck.z1), 0, 1))


func gate_span(id: String, north: bool) -> Vector2:
	var stations: Array = sites[fight_sites[id]].stations
	var station: Vector4 = stations[-1 if north else 0]
	return Vector2(station.x, station.y)


func fight_span(id: String, z: float) -> Vector2:
	var site: String = fight_sites[id]
	for deck: Dictionary in decks:
		if deck.site == site and z <= deck.z0 and z >= deck.z1:
			return span_at(deck, z)
	return Vector2(INF, INF)


## Ordered XZ outline of the playable boss shelf, consumed by his warnings and recovery.
func court_rim() -> PackedVector2Array:
	var stations: Array = sites["BellCourt"].stations
	var rim := PackedVector2Array()
	for station: Vector4 in stations:
		rim.append(Vector2(station.x, station.w))
	for i: int in range(stations.size() - 1, -1, -1):
		var station: Vector4 = stations[i]
		rim.append(Vector2(station.y, station.w))
	return rim


func _rails() -> void:
	for deck: Dictionary in decks:
		for east: int in 2:
			var start := Vector3(RAIL_WIDTH, deck.y0 + RAIL_HEIGHT, deck.z0)
			var end := Vector3(RAIL_WIDTH, deck.y1 + RAIL_HEIGHT, deck.z1)
			var a: float = deck.south[east]
			var b: float = deck.north[east]
			var south := Vector3(a, deck.y0, deck.z0)
			var north := Vector3(b, deck.y1, deck.z1)
			FlatJoint.skirt(_floor_faces, south if east else north, north if east else south, DECK_DEPTH)
			_prism("Rail", a, b, start, end, RAIL_DEPTH, WALL)
			var up := Vector3.UP * FENCE_HEIGHT
			_fence(_prism_points(a, b, start + up, end + up, FENCE_HEIGHT))
		for north: bool in [false, true]:
			var z: float = deck.z1 if north else deck.z0
			var y: float = deck.y1 if north else deck.y0
			var edge: Vector2 = deck.north if north else deck.south
			var joins: Array[Vector2] = []
			for other: Dictionary in decks:
				if absf((other.z0 if north else other.z1) - z) < SEAM and absf((other.y0 if north else other.y1) - y) < SEAM:
					joins.append(other.south if north else other.north)
			for gap: Vector2 in _gaps(edge.x, edge.y, joins):
				var west := Vector3(gap.x, y, z)
				var east := Vector3(gap.y, y, z)
				FlatJoint.skirt(_floor_faces, east if north else west, west if north else east, DECK_DEPTH)
				_parapet("Rail", Vector3((gap.x + gap.y) * 0.5, y + RAIL_HEIGHT - RAIL_DEPTH * 0.5, z),
					Vector3(gap.y - gap.x, RAIL_DEPTH, RAIL_WIDTH))
	FlatJoint.install(_geometry, _floor_faces, "MorthisWalkSurface")
