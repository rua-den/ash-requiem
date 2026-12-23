extends "res://game/campaign/garden/terrain/garden_base.gd"
## Map 3, the ash road (+4 m down to 0 m). Marker IDs are the ones in garden/logic/encounter_data.tres.


func _has_map(map: int) -> bool:
	return map == 3


func _author(_map: int) -> void:
	_map_three()


## Ground path through ramps and yards, in the listed direction.
func path(id: String) -> PackedVector3Array:
	match id:
		"road":
			return _path_through(["map_entry", "07a", "07b", "07c", "M3_07C", "07d", Vector3(0, 2, -68),
				"07e", "07f", "07g", "M3_07G", "map_exit"])
		"ledge":
			return _path_through(["07d", Vector3(8.5, 2, -64), Vector3(11.5, 2, -65), Vector3(11.5, 2, -68),
				Vector3(11.5, 3.5, -76), "N1", Vector3(18.5, 3.5, -81), Vector3(18.5, 3.5, -90), "T05"])
	return PackedVector3Array()


func _map_three() -> void:
	_deck("Road07a", -5, 5, 3, 4, -15, 4, ASH)
	_deck("Road07b", -5.5, 5.5, -15, 4, -30, 4, ASH)
	_deck("DipRamp", -5, 5, -30, 4, -38, 2, ROCK)
	_deck("Sunken07c", -5, 5, -38, 2, -52, 2, ASH)
	_deck("CartYard07d", -7, 7, -52, 2, -68, 2, ASH)
	_deck("LedgeMouth", 7, 13.5, -60, 2, -68, 2, ROCK)
	_deck("LedgeRamp", 9.5, 13.5, -68, 2, -76, 3.5, ROCK)
	_deck("Ledge", 9.5, 20.5, -76, 3.5, -94, 3.5, ROCK)
	_deck("Descent", -5, 5, -68, 2, -76, 0, ROCK)
	_deck("Vines07e", -5, 5, -76, 0, -90, 0, ASH)
	_deck("Arch07f", -5.5, 5.5, -90, 0, -105, 0, ASH)
	_deck("Gate07g", -8, 8, -105, 0, -121, 0, COURT)
	_deck("GardenPath", -3, 3, -121, 0, -127, 0, ROCK)

	_group("07a", "Road07a", Vector2(0, -4), [Vector2(0, -12)])
	_group("07b", "Road07b", Vector2(0, -17), [Vector2(2, -24), Vector2(-1, -27), Vector2(1.5, -25.5)])
	_group("07c", "Sunken07c", Vector2(0, -40), [Vector2(0, -48), Vector2(1.5, -49.5)])
	_group("07d", "CartYard07d", Vector2(0, -54), [Vector2(-3.5, -63), Vector2(3, -61), Vector2(0, -64)])
	# C starts behind the low wall from the entry line, P in the open.
	_group("N1", "Ledge", Vector2(15, -78), [Vector2(13.4, -88), Vector2(17.5, -85)])
	_group("07e", "Vines07e", Vector2(0, -78), [Vector2(0, -85)])
	_group("07f", "Arch07f", Vector2(0, -92), [Vector2(0, -99), Vector2(-2.5, -101), Vector2(2.5, -100)])
	_group("07g", "Gate07g", Vector2(0, -107), [Vector2(-4, -115), Vector2(3, -115), Vector2(-1, -116.5),
		Vector2(2, -112)])

	_mark("map_entry", 0, 4, 0)
	_mark("M3_ENTRY", 0, 4, 0)
	_mark("M3_07C", 0, 2, -51)
	_mark("M3_07G", 0, 0, -119.5)
	_mark("map_exit", 0, 0, -125)
	_mark("T05", 15, 3.5, -92)
	# Story beats: the harmless arrow hangs here before 07e and flies into the empty cart after 07f.
	_mark("arrow_hang", -4.4, 0, -77)
	_mark("arrow_cart", -4.4, 0, -102)

	_prop(-4.5, 4, -25, Vector3(2.0, 1.1, 2.4))  # broken cart
	_prop(-5.9, 2, -58, Vector3(2.0, 1.1, 2.6))  # cart yard
	_prop(-5.9, 2, -65.5, Vector3(2.0, 1.0, 2.2))
	_prop(13.8, 3.5, -85, Vector3(2.0, 1.18, 0.8))  # low wall: above the 1.1 m bolt, under Kane
	_prop(-4.5, 0, -103.6, Vector3(1.6, 1.1, 1.8))  # empty cart

	# Tall scenery only on the west and north, where it cannot stand between Kane and the camera.
	_box("SunkenBank", Vector3(-5.9, 3.2, -45), Vector3(1.2, 2.4, 13), WALL)
	_box("ArchPillar", Vector3(-6.4, 2.2, -97), Vector3(1.2, 4.4, 1.2), WALL)
	_box("ArchStub", Vector3(-6.4, 1.2, -102), Vector3(1.2, 2.4, 1.2), WALL)
	_box("ArchLintel", Vector3(-6.4, 4.2, -98.4), Vector3(0.9, 0.6, 2.6), WALL)
	_prop(-4.2, 0, -121, Vector3(1.2, 3.5, 1.2))  # garden gate posts
	_prop(4.2, 0, -121, Vector3(1.2, 3.5, 1.2))
