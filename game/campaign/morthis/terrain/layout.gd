extends "res://game/campaign/garden/terrain/garden_base.gd"
## Map 5, Morthis: the far gate (+6 m), a narrow stair under the great bridge, the sunken street of tombs, a landing
## with the well yard beside it, a bridge, the lower street and the bell court (0 m). 115 m from south to north.
## Marker IDs are the ones in docs/campaign/morthis-r01/PLAN.md section 3. build(5).

const MAP := 5
## Centre of the bell court and of the well's stonework (the "well" marker is where Kane stands at its rim).
const COURT_CENTER := Vector3(2, 0, -100)
const WELL_AT := Vector3(-15.5, 2.5, -45.5)


func _init() -> void:
	actor_prefix = "Morthis"


func _has_map(map: int) -> bool:
	return map == MAP


func _light_stage(_map: int) -> int:
	return 2


## Ground path in the listed direction, with a waypoint at every change of slope.
func path(id: String) -> PackedVector3Array:
	match id:
		"road":
			return _path_through(["map_entry", "10a", Vector3(0, 6, -7), Vector3(0, 3.5, -15), "10b", "10c",
				Vector3(0, 3.5, -39), Vector3(0, 2.5, -42), "M5_WELL", Vector3(8, 2.5, -48), "10d", Vector3(8, 2.5, -63),
				Vector3(8, 1, -65), "10e", Vector3(6, 1, -74), "10f", Vector3(5, 1, -87), Vector3(5, 0, -90),
				"M5_COURT", "10z_center"])
		"well":
			return _path_through(["M5_WELL", "W", "two_at_well"])
	return PackedVector3Array()


func _author(_map: int) -> void:
	_deck("FarGate", -8, 8, 5, 6, -7, 6, COURT)
	_deck("Stair", -2.75, 2.75, -7, 6, -15, 3.5, ROCK)
	_deck("StreetA", -6, 6, -15, 3.5, -27, 3.5, ASH)
	_deck("StreetB", -6, 6, -27, 3.5, -39, 3.5, ASH)
	_deck("StreetFall", -3.5, 3.5, -39, 3.5, -42, 2.5, ROCK)
	_deck("Landing", -5, 13, -42, 2.5, -52, 2.5, COURT)
	_deck("WellYard", -19, -5, -42, 2.5, -52, 2.5, ASH)
	_deck("Bridge", 3, 13, -52, 2.5, -63, 2.5, WEIR)
	_deck("BridgeFall", 4.5, 11.5, -63, 2.5, -65, 1, ROCK)
	_deck("LowerA", 2, 16, -65, 1, -76, 1, ASH)
	_deck("LowerB", -3, 11, -76, 1, -87, 1, ASH)
	_deck("CourtFall", 1, 9, -87, 1, -90, 0, ROCK)
	_deck("BellCourt", -8, 12, -90, 0, -110, 0, COURT)

	_group("10a", "FarGate", Vector2(0, 0), [Vector2(0, -4.5), Vector2(-4, -4), Vector2(4, -4)])
	_group("10b", "StreetA", Vector2(0, -16.5), [Vector2(-2.5, -22), Vector2(2.5, -23), Vector2(-2, -25.5),
		Vector2(2.5, -25)])
	# The holder stands behind its two puppets.
	_group("10c", "StreetB", Vector2(0, -28.5), [Vector2(0, -36.5), Vector2(-3, -33), Vector2(3, -33.5)])
	_group("W", "WellYard", Vector2(-7, -43), [Vector2(-10, -48.5), Vector2(-14, -50)])
	_group("10d", "Bridge", Vector2(8, -53.5), [Vector2(8, -61.5), Vector2(5.5, -59), Vector2(10.5, -60)])
	_group("10e", "LowerA", Vector2(9, -66.5), [Vector2(9, -71), Vector2(9, -74), Vector2(12.5, -72.5)])
	_group("10f", "LowerB", Vector2(4, -77.5), [Vector2(4, -85), Vector2(0, -82.5), Vector2(7.5, -81.5),
		Vector2(4, -83), Vector2(1, -85)])
	_group("10z", "BellCourt", Vector2(2, -92.5), [Vector2(2, -100)])

	_mark("map_entry", 0, 6, 3)
	_mark("M5_ENTRY", 0, 6, 3)
	_mark("M5_WELL", 0, 2.5, -44)
	_mark("M5_COURT", 4, 0, -91)
	_mark("kagari_start", -1.8, 6, 3.4)
	_mark("arrow_from", 3, 6, -5.5)
	_mark("plate_688", -4.9, 3.5, -20.5)
	_mark("small_bell", 4.7, 3.5, -37)
	_mark("well", WELL_AT.x + 2.2, WELL_AT.y, WELL_AT.z)
	_mark("two_at_well", -13.2, 2.5, -48.6)
	_mark("plate_702", 14.6, 1, -67.5)
	_mark("10z_center", COURT_CENTER.x, COURT_CENTER.y, COURT_CENTER.z)
	var strings: Array[Vector2] = [Vector2(-3.5, -96), Vector2(7.5, -96), Vector2(-3.5, -105), Vector2(7.5, -105)]
	for index: int in strings.size():
		_mark("10z_string_%d" % (index + 1), strings[index].x, 0, strings[index].y)
	_mark("last_plate", 4.6, 0, -101.5)

	# The well's kerb is the one solid thing on a floor: waist high, under Kane, in the yard's far corner.
	_prop(WELL_AT.x, WELL_AT.y, WELL_AT.z, Vector3(2.4, 0.9, 2.4))
