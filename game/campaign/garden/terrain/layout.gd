extends "res://game/campaign/garden/terrain/fountain.gd"
## Map 3, the ash road (+4 m down to 0 m), and map 4, the terraces (0 m to +7 m) ending in the fountain
## court. Marker IDs are the ones in garden/logic/encounter_data.tres. build(3) or build(4).

## Widths, along X, of the openings map 4 may have to bar. Each has a marker of the same name.
const GATE_WIDTHS := {"winch_gate": 4.0, "winch_gate_fork": 4.0, "U_exit": 11.0, "D_exit": 9.0}


func _has_map(map: int) -> bool:
	return map == 3 or map == 4


func _author(map: int) -> void:
	if map == 3:
		_map_three()
	else:
		_map_four()
		_court()


## Ground path in the listed direction, with a waypoint at every change of slope.
func path(id: String) -> PackedVector3Array:
	match id:
		"road":
			return _path_through(["map_entry", "07a", "07b", Vector3(0, 4, -30), Vector3(0, 2, -38), "07c",
				"M3_07C", "07d", Vector3(0, 2, -68), Vector3(0, 0, -76), "07e", "07f", "07g", Vector3(2.4, 0, -112), Vector3(-1.2, 0, -118), "M3_07G", _spine("GardenPath", -123.3), "map_exit"])
		"ledge":
			return _path_through(["07d", Vector3(8.5, 2, -64), Vector3(11.5, 2, -65), Vector3(11.5, 2, -68),
				Vector3(11.5, 3.5, -76), "N1", Vector3(18.5, 3.5, -81), Vector3(18.5, 3.5, -90), "T05"])
		"approach":
			return _path_through(["map_entry", "08a", "08b", "M4_FORK"])
		"U", "D":
			var upper := id == "U"
			var steps := PackedVector3Array([point("M4_FORK"), Vector3(-11 if upper else 10, 3, -24)])
			var labels: Array[String] = ["ChannelFall", "ChannelD1", "ShellDrop", "ChannelD2", "ShellRise", "ChannelD3", "ChannelRise"]
			var specials: Array[String] = ["D1", "D2", "D3", "T06"]
			if upper:
				labels = ["ColonnadeRise", "ColonnadeU1", "RootWestNeck", "ColonnadeU2", "RootEastNeck", "ColonnadeU3", "ColonnadeFall"]
				specials = ["U1", "U2", "U3"]
			steps.append_array(_ribbon_path(labels, specials))
			steps.append(point("M4_POOL"))
			return steps
		"shortcut":
			return _path_through(["M4_POOL", "winch", "winch_gate", Vector3(0, 4, -34), "winch_gate_fork",
				Vector3(0, 3, -26), "M4_FORK"])
		"court":
			return _path_through(["M4_POOL", "08c", "08d", "M4_STEPS", Vector3(0, 4, -120), Vector3(-0.5, 4.56, -122), Vector3(-0.5, 4.56, -123.5), Vector3(0, 5, -126),
				"09", "Garden.09.01", "map_exit"])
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
	_terrace_strip("Arch07f", [
		Vector4(-90, -5.5, 5.5, 0), Vector4(-94, -6.9, 5.2, 0), Vector4(-99, -6.55, 5.9, 0),
		Vector4(-102, -5.8, 7.3, 0), Vector4(-105, -5.6, 7.6, 0),
	], COURT)
	_terrace_strip("Gate07g", [
		Vector4(-105, -5.6, 7.6, 0), Vector4(-108, -6.8, 8.65, 0), Vector4(-111, -7.35, 8.0, 0),
		Vector4(-114, -6.35, 6.2, 0), Vector4(-117, -5.35, 5.8, 0), Vector4(-119.5, -5.7, 7.5, 0),
		Vector4(-121, -6.0, 7.7, 0),
	], COURT)
	_terrace_strip("GardenPath", [
		Vector4(-121, -3.0, 3.0, 0), Vector4(-122.15, -4.35, 0.6, 0), Vector4(-123.3, -5.1, -0.85, 0), Vector4(-125, -4.8, 1.75, 0),
		Vector4(-127, -3.5, 2.35, 0),
	], ROCK)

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
	_mark("map_exit", -1.5, 0, -125)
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
	_box("ArchPillar", Vector3(-8.0, 2.2, -97), Vector3(1.2, 4.4, 1.2), WALL)
	_box("ArchStub", Vector3(-8.0, 1.2, -102), Vector3(1.2, 2.4, 1.2), WALL)
	_box("ArchLintel", Vector3(-8.0, 4.2, -98.4), Vector3(0.9, 0.6, 2.6), WALL)
	_prop(-4.2, 0, -121, Vector3(1.2, 3.5, 1.2))  # garden gate posts
	_prop(4.2, 0, -121, Vector3(1.2, 3.5, 1.2))


func _map_four() -> void:
	_deck("Gate08a", -6, 6, 3, 3, -12, 3, COURT)
	_deck("Fork08b", -16.5, 14.5, -12, 3, -26, 3, COURT)
	# Upper colonnade west, dry channel east, shortcut between them. West is the high side, so neither
	# the colonnade nor the shortcut ever stands between the camera and a lower floor.
	_terrace_strip("ColonnadeRise", [
		Vector4(-26, -16.5, -5.5, 3), Vector4(-30, -17.3, -7.9, 4.6), Vector4(-33.5, -17.7, -9.55, 6.0),
		Vector4(-36, -17.4, -5.7, 7),
	], ROCK, true)
	_terrace_strip("ColonnadeU1", [
		Vector4(-36, -17.4, -5.7, 7), Vector4(-39, -18.4, -5.3, 7), Vector4(-43, -18.0, -4.8, 7),
		Vector4(-46, -17.4, -5.6, 7), Vector4(-47.5, -17.7, -6.2, 7),
	], FOUNDRY)
	_terrace_strip("RootWestNeck", [
		Vector4(-47.5, -17.7, -6.2, 7), Vector4(-49, -20.35, -12.35, 7.3), Vector4(-51, -21, -10.15, 7.65),
	], FOUNDRY)
	_terrace_strip("ColonnadeU2", [
		Vector4(-51, -21.0, -10.15, 7.65), Vector4(-54, -22.0, -8.9, 7.65), Vector4(-57, -21.8, -8.25, 7.65),
		Vector4(-59.5, -20.9, -8.5, 7.65), Vector4(-61, -20.6, -9.45, 7.65),
	], FOUNDRY)
	_terrace_strip("RootEastNeck", [
		Vector4(-61, -20.6, -9.45, 7.65), Vector4(-62.45, -14.05, -6.1, 7.35), Vector4(-64, -16.2, -4.25, 7),
	], FOUNDRY)
	_terrace_strip("ColonnadeU3", [
		Vector4(-64, -16.2, -4.25, 7), Vector4(-67, -16.45, -3.55, 7), Vector4(-70, -16.7, -3.95, 7),
		Vector4(-73, -16.8, -5.15, 7), Vector4(-75, -16.5, -5.5, 7),
	], FOUNDRY)
	_terrace_strip("ColonnadeFall", [
		Vector4(-75, -16.5, -5.5, 7), Vector4(-78, -17.75, -8.6, 6.1), Vector4(-81, -18.2, -8.8, 5.2),
		Vector4(-85, -16.5, -5.5, 4),
	], ROCK)
	_terrace_strip("ChannelFall", [
		Vector4(-26, 5.5, 14.5, 3), Vector4(-30, 5.6, 15.55, 1.8), Vector4(-33.5, 4.7, 14.7, 0.75),
		Vector4(-36, 4.65, 14.95, 0),
	], ROCK)
	_terrace_strip("ChannelD1", [
		Vector4(-36, 4.65, 14.95, 0), Vector4(-39, 4.45, 15.8, 0), Vector4(-42, 4.35, 16, 0),
		Vector4(-45, 5.2, 15.35, 0), Vector4(-47.5, 5.75, 15.0, 0), Vector4(-49, 5.7, 15.55, 0),
	], CANAL)
	_terrace_strip("ShellDrop", [
		Vector4(-49, 5.7, 15.55, 0), Vector4(-50.5, 8.1, 17.8, -0.5), Vector4(-52, 10.3, 20.2, -1),
	], CANAL)
	_terrace_strip("ChannelD2", [
		Vector4(-52, 10.3, 20.2, -1), Vector4(-54.5, 9.15, 20.85, -1), Vector4(-57, 9.6, 21.35, -1),
		Vector4(-59, 10.1, 21.05, -1), Vector4(-61, 10.4, 19.9, -1),
	], CANAL)
	_terrace_strip("ShellRise", [
		Vector4(-61, 10.4, 19.9, -1), Vector4(-62.5, 7.45, 17.25, -0.5), Vector4(-64, 5.8, 15.9, 0),
	], CANAL)
	_terrace_strip("ChannelD3", [
		Vector4(-64, 5.8, 15.9, 0), Vector4(-67, 5.0, 16.2, 0), Vector4(-70, 4.65, 16.6, 0),
		Vector4(-73, 5.6, 15.5, 0), Vector4(-75, 5.65, 14.95, 0),
	], CANAL)
	_terrace_strip("ChannelRise", [
		Vector4(-75, 5.65, 14.95, 0), Vector4(-78, 6.5, 15.95, 1.2), Vector4(-81, 7.3, 16.35, 2.4),
		Vector4(-85, 5.5, 14.5, 4),
	], ROCK, true)
	_deck("ShortcutRise", -2, 2, -26, 3, -34, 4, ROCK)
	_deck("Shortcut", -2, 2, -34, 4, -85, 4, WEIR)
	_deck("PoolLanding", -16.5, 14.5, -85, 4, -90, 4, COURT)
	_terrace_strip("Pool08c", [
		Vector4(-90, -9.2, 9.0, 4), Vector4(-93, -10.1, 8.65, 4), Vector4(-96, -11.15, 7.6, 4),
		Vector4(-98.5, -11.1, 6.65, 4), Vector4(-101, -10.55, 7.05, 4), Vector4(-104, -8.7, 8.15, 4),
		Vector4(-106, -7.55, 8.65, 4),
	], COURT)
	_deck("Approach08d", -7, 7, -106, 4, -120, 4, COURT)
	_terrace_strip("FountainSteps", [
		Vector4(-120, -6, 6, 4), Vector4(-122, -6.6, 5.45, 4.56), Vector4(-123.5, -6.5, 5.55, 4.56),
		Vector4(-126, -6.25, 6.25, 5),
	], WEIR)

	_group("08a", "Gate08a", Vector2(0, -3), [Vector2(0, -10)])
	_group("08b", "Fork08b", Vector2(0, -13.5), [Vector2(0, -22.5), Vector2(-4, -20), Vector2(4, -21)])
	_group("U1", "ColonnadeU1", Vector2(-11, -37.5), [Vector2(-11, -46), Vector2(-11, -43)])
	_group("U2", "ColonnadeU2", Vector2(-15, -52), [Vector2(-17, -59), Vector2(-13, -59.5), Vector2(-15, -56)])
	_group("U3", "ColonnadeU3", Vector2(-11, -64.8), [Vector2(-14.5, -73), Vector2(-8, -66), Vector2(-11, -71)])
	_group("D1", "ChannelD1", Vector2(10, -37.5), [Vector2(11.5, -43), Vector2(9, -48)])
	_group("D2", "ChannelD2", Vector2(15, -53), [Vector2(15, -58), Vector2(13, -56.5), Vector2(19.39, -59)])
	_group("D3", "ChannelD3", Vector2(10, -64.8), [Vector2(10, -71), Vector2(7.5, -72), Vector2(12, -69)])
	_group("08c", "Pool08c", Vector2(0, -91.5), [Vector2(0, -99), Vector2(4, -101), Vector2(-3, -100)])
	_group("08d", "Approach08d", Vector2(0, -107.5), [Vector2(-3, -115), Vector2(3, -115), Vector2(0, -117.5),
		Vector2(2.5, -112)])

	_mark("map_entry", 0, 3, 0)
	_mark("M4_ENTRY", 0, 3, 0)
	_mark("M4_FORK", 0, 3, -24)
	_mark("M4_POOL", 0, 4, -88)
	_mark("M4_STEPS", 0, 4, -119)
	_mark("T06", 13, 0, -73)
	_mark("winch", 3.4, 4, -87.2)
	_mark("winch_gate", 0, 4, -84.5)
	_mark("winch_gate_fork", 0, 3.0625, -26.5)  # inside the walls, so a bar there cannot be walked round
	_mark("U_exit", -11, 4, -85)
	_mark("D_exit", 10, 4, -85)

	_prop(4.6, 4, -87.2, Vector3(0.9, 1.0, 0.9))  # winch drum
	_prop(-7.6, 4, -98, Vector3(3.7, 1.0, 8.0))  # pool basin
	_box("PoolWater", Vector3(-7.6, 5.02, -98), Vector3(2.7, 0.06, 7.4), WATER, false)
	# U1 teaches closing in under cover: two staggered stubs, above the 1.1 m bolt and under Kane.
	_prop(-8.2, 7, -41.5, Vector3(1.2, 1.18, 1.2))
	_prop(-14.0, 7, -44.5, Vector3(1.2, 1.18, 1.2))
	# Colonnade columns, outside the west rail.
	for column: int in 8:
		var z: float = -38.5 - column * 5.0
		var room: String = "ColonnadeU1" if z > -47.5 else ("ColonnadeU2" if z <= -51 and z >= -61 else "ColonnadeU3")
		var side: Vector3 = section(room, z)
		if not side.is_finite():
			continue
		_box("Column", Vector3(side.x - 1.15, side.z + 1.5, z), Vector3(0.8, 3.0, 0.8), WALL)
