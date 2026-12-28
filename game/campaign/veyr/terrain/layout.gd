extends Node3D
## Authored metre-space geometry for the two Veyr maps. Positions are layout-local.
## The parent map owns encounter activation, interaction and gate state.

const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const ViewCover := preload("res://game/camera/view_cover.gd")
const ASHFIELD_GROUND := preload("res://game/campaign/veyr/terrain/ashfield_ground.gdshader")
const STONEWORK := preload("res://game/campaign/veyr/terrain/stonework.gdshader")
const AQUEDUCT_STONE := preload("res://game/campaign/veyr/terrain/aqueduct_stone.gdshader")
const RITUAL_INLAY := preload("res://game/campaign/veyr/terrain/ritual_inlay.gdshader")
const BRIDGE_CHAIN := preload("res://game/campaign/veyr/terrain/modules/bridge_chain.glb")
const FURNACE_STACK := preload("res://game/campaign/veyr/terrain/modules/furnace_stack.glb")
const TRIP_HAMMER := preload("res://game/campaign/veyr/terrain/modules/trip_hammer.glb")
const RESERVOIR := preload("res://game/campaign/veyr/terrain/reservoir.gdshader")
const OUTCROP := preload("res://game/campaign/veyr/terrain/modules/ash_outcrop.glb")
const AqueductMasonry := preload("res://game/campaign/veyr/terrain/aqueduct_masonry.gd")
const AqueductBanks := preload("res://game/campaign/veyr/terrain/aqueduct_banks.gd")
const FLOWERS := preload("res://game/campaign/veyr/terrain/modules/red_flowers.glb")
const ASH_CART := preload("res://game/campaign/veyr/terrain/modules/ash_cart.glb")
const PILLAR := preload("res://game/campaign/veyr/terrain/modules/ashlar_pillar.glb")
const MOLD := preload("res://game/campaign/veyr/terrain/modules/bell_mold.glb")
const BRIDGE := preload("res://game/campaign/veyr/terrain/modules/bridge_deck.glb")
const BROKEN_ARCH := preload("res://game/campaign/veyr/terrain/modules/broken_arch.glb")
const STANDARD := preload("res://game/campaign/veyr/terrain/modules/crimson_standard.glb")
const ARCH := preload("res://game/campaign/veyr/terrain/modules/gate_arch.glb")
const GRILLE := preload("res://game/campaign/veyr/terrain/modules/iron_portcullis.glb")
const WHEEL := preload("res://game/campaign/veyr/terrain/modules/sluice_wheel.glb")
const TOWER := preload("res://game/campaign/veyr/terrain/modules/weir_tower.glb")
const WINCH := preload("res://game/campaign/veyr/terrain/modules/winding_drum.glb")

const ASH := Color("5c5356")
const ROCK := Color("6a6059")
const CANAL := Color("547773")
const WEIR := Color("8a775c")
const COURT := Color("786960")
const FOUNDRY := Color("715f58")
const BANNER := Color("856365")
const WALL := Color("4b4645")
const WATER := Color("364f54")
const TEAL := Color("69b5ac")
const BRASS := Color("d7a55d")
## Physics layer of the unseen walls over both maps' parapets. Only the campaign's player
## motor collides with it, so bolts, arrows, sight lines and ground rays pass straight over.
const PLAYER_FENCE_LAYER := 1 << 5
## Above the parapet top; jumps and follow-jumps peak under 2 m.
const FENCE_HEIGHT := 6.0
const STONE_DEPOSITS := {
	ROCK: Color("403d47"), CANAL: Color("314e4d"), WEIR: Color("514438"),
	COURT: Color("50414a"), FOUNDRY: Color("443a42"), BANNER: Color("573a40"),
}
const STONE_INLAYS := {
	CANAL: Color("395753"), WEIR: Color("6f513b"), COURT: Color("65504e"),
	FOUNDRY: Color("4f4448"),
}

const CAUSEWAY_POINTS := {
	"02a": Vector3(0, 1.5, -16), "02a_reverse": Vector3(0, 3, -20),
	"Veyr.02a.01": Vector3(-3.5, 3, -19), "Veyr.02a.02": Vector3(3.5, 3, -19),
	"02b": Vector3(0, 3, -27), "02b_reverse": Vector3(0, 3, -31),
	"Veyr.02b.01": Vector3(-4, 3, -30), "Veyr.02b.02": Vector3(4, 3, -30),
	"CPR": Vector3(0, 3, -32),
	"route_a": Vector3(-16, 3, -35), "route_b": Vector3(16, 3, -35),
	"waystone_a": Vector3(-8, 3, -33), "waystone_b": Vector3(8, 3, -33),
	"A1": Vector3(-16, -2, -46), "A1_reverse": Vector3(-16, -2, -53),
	"Veyr.A1.01": Vector3(-18, -2, -52), "pillar_a": Vector3(-18, -2, -49),
	"A2": Vector3(-16, -2, -56), "A2_reverse": Vector3(-16, -2, -65),
	"Veyr.A2.01": Vector3(-18.5, -2, -61), "Veyr.A2.02": Vector3(-13.5, -2, -61),
	"Veyr.A2.03": Vector3(-17.5, -2, -64),
	"A3": Vector3(-16, -2, -67), "A3_reverse": Vector3(-16, -2, -75),
	"Veyr.A3.01": Vector3(-18.5, -2, -72), "Veyr.A3.02": Vector3(-13.5, -2, -73),
	"A4": Vector3(-16, -2, -79), "A4_reverse": Vector3(-16, -2, -87),
	"Veyr.A4.01": Vector3(-13.8, -2, -83), "Veyr.A4.02": Vector3(-18, -2, -86),
	"pillar_a_reverse": Vector3(-18, -2, -84),
	"B1": Vector3(16, 8, -46), "B1_reverse": Vector3(16, 8, -53),
	"Veyr.B1.01": Vector3(16, 8, -51),
	"B2": Vector3(16, 8, -56), "B2_reverse": Vector3(16, 8, -65),
	"Veyr.B2.01": Vector3(16, 8, -60), "Veyr.B2.02": Vector3(13.5, 8, -61),
	"Veyr.B2.03": Vector3(18.5, 8, -63),
	"B3": Vector3(16, 8, -67), "B3_reverse": Vector3(16, 8, -76),
	"Veyr.B3.01": Vector3(14, 8, -69), "Veyr.B3.02": Vector3(18, 8, -69),
	"bridge_gate": Vector3(16, 8, -73), "bridge_winch": Vector3(17, 8, -88),
	"bridge_winch_forward": Vector3(18.6, 8, -68.4),
	"B4": Vector3(16, 8, -79), "B4_reverse": Vector3(16, 8, -87),
	"Veyr.B4.01": Vector3(13.5, 8, -84), "Veyr.B4.02": Vector3(17.8, 8, -86),
	"court_a": Vector3(-16, 0.5, -93), "court_b": Vector3(16, 6.928571, -93),
	"04a": Vector3(0, 5, -107), "04a_reverse": Vector3(0, 5, -114),
	"Veyr.04a.01": Vector3(-5, 5, -110), "Veyr.04a.02": Vector3(5, 5, -110),
	"Veyr.04a.03": Vector3(0, 5, -112),
	"04b": Vector3(0, 5, -118), "04b_reverse": Vector3(0, 5, -125),
	"Veyr.04b.01": Vector3(-5, 5, -121), "Veyr.04b.02": Vector3(5, 5, -121),
	"Veyr.04b.03": Vector3(0, 5, -124),
	"04c": Vector3(0, 5, -129), "04c_reverse": Vector3(0, 5, -137),
	"Veyr.04c.01": Vector3(0, 5, -134),
	"court_winch": Vector3(6.2, 5, -127.5), "CP1": Vector3(0, 5, -139),
	"shortcut_gate": Vector3(0, 3.061538, -38), "shortcut_gate_court": Vector3(0, 4.938462, -99),
	"shortcut_winch": Vector3(3, 5, -104), "map_exit": Vector3(0, 5, -145),
	"T01": Vector3(-19.5, -2, -55), "T02": Vector3(19.5, 8, -55),
	"T04": Vector3(-23, 0, -70), "wheel": Vector3(-24.5, 0, -71.7),
}

const ASH_FIELD_POINTS := {
	"CP0": Vector3(0, 0, 8),
	"01a": Vector3(0, 0, 2), "01a_reverse": Vector3(0, 0, -5),
	"footprints": Vector3(-0.8, 0, 3.5),
	"Veyr.01a.01": Vector3(2, 0, -3),
	"01b": Vector3(0, 0, -9), "01b_reverse": Vector3(0, 0, -13),
	"Veyr.01b.01": Vector3(-2, 0, -12),
}

const FOUNDRY_POINTS := {
	"map_return": Vector3(0, 8, 11), "map_entry": Vector3(0, 8, 8),
	"05a": Vector3(0, 8, 3), "05a_reverse": Vector3(0, 8, -8),
	"Veyr.05a.01": Vector3(-2, 8, -6), "pillar_forge": Vector3(-2, 8, -3.5),
	"05b": Vector3(0, 8, -12), "05b_reverse": Vector3(0, 8, -21),
	"Veyr.05b.01": Vector3(-5.5, 8, -16), "Veyr.05b.02": Vector3(5.5, 8, -17),
	"machine_stop": Vector3(5.7, 8, -20), "CPX": Vector3(-4, 8, -19),
	"05c": Vector3(0, 8, -27), "05c_reverse": Vector3(0, 8, -36),
	"Veyr.05c.01": Vector3(-4, 8, -30), "Veyr.05c.02": Vector3(4, 8, -32),
	"Veyr.05c.03": Vector3(-2, 8, -34),
	"05d": Vector3(0, 8, -42), "05d_reverse": Vector3(0, 8, -51),
	"Veyr.05d.01": Vector3(0, 8, -46), "Veyr.05d.02": Vector3(-4, 8, -47),
	"Veyr.05d.03": Vector3(4, 8, -48),
	"vault_gate": Vector3(8, 8, -42), "vault_winch": Vector3(6.5, 8, -46),
	"K": Vector3(13, 8, -42), "K_reverse": Vector3(23, 8, -42),
	"Veyr.K.01": Vector3(17, 8, -44.5), "Veyr.K.02": Vector3(19, 8, -38.5),
	"Veyr.K.03": Vector3(23, 8, -42), "T03": Vector3(25, 8, -42),
	"05e": Vector3(0, 8, -57), "05e_reverse": Vector3(0, 8, -64),
	"Veyr.05e.01": Vector3(-4, 8, -61), "Veyr.05e.02": Vector3(3, 8, -63),
	"Veyr.05e.03": Vector3(1, 8, -60), "CP2": Vector3(0, 8, -62),
	"red_door": Vector3(0, 8, -65), "boss_entry": Vector3(0, 12, -78),
	"06": Vector3(0, 12, -87), "06_reverse": Vector3(0, 12, -100),
	"Veyr.06.01": Vector3(0, 12, -96), "banner": Vector3(0, 12, -105),
}

var points: Dictionary[String, Vector3] = {}
var _geometry: Node3D
var _anchors: Node3D
var _materials: Dictionary[Color, Material] = {}
var _dressed: bool


func build(stage: int, dressed: bool = true) -> void:
	assert(stage == 1 or stage == 2, "Unknown Veyr terrain stage")
	for root: Node3D in [_geometry, _anchors]:
		if is_instance_valid(root):
			remove_child(root)
			root.queue_free()
	points.clear()
	_dressed = dressed
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)
	_anchors = Node3D.new()
	_anchors.name = "Anchors"
	add_child(_anchors)
	_build_light(stage)
	if stage == 1:
		_markers(ASH_FIELD_POINTS)
		_markers(CAUSEWAY_POINTS)
		_build_ash_field()
		_build_causeway()
	else:
		_markers(FOUNDRY_POINTS)
		_build_foundry()
	if dressed:
		_dress(stage)


func point(id: String) -> Vector3:
	return points.get(id, Vector3.INF)


## Ground path through junctions and gate mouths, in the listed direction.
func path(id: String) -> PackedVector3Array:
	match id:
		"approach":
			return _path_through(["CP0", "01a", "01b", "02a", "02b", "CPR"])
		"A":
			return _path_through(["CPR", "route_a", "A1", "A2", "A3", "A4", "court_a",
				Vector3(-16, 5, -104), Vector3(0, 5, -104), "04a", "04b", "04c", "CP1"])
		"B":
			return _path_through(["CPR", "route_b", "B1", "B2", "B3", "B4", "court_b",
				Vector3(16, 5, -104), Vector3(0, 5, -104), "04a", "04b", "04c", "CP1"])
		"shortcut":
			return _path_through(["CP1", "04c", "04b", "04a", "shortcut_gate_court", "shortcut_gate", "CPR"])
		"wheel_access":
			return _path_through(["A3", Vector3(-16, -2, -78.7), Vector3(-23, -2, -78.7), "T04"])
		"forge":
			return _path_through(["map_entry", "05a", "05b", "05c", "05d", "05e", "CP2"])
		"vault":
			return _path_through(["05d", "vault_gate", "K", "T03"])
		"boss":
			return _path_through(["CP2", "red_door", "boss_entry", "06", "banner"])
	return PackedVector3Array()


func _path_through(waypoints: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for waypoint: Variant in waypoints:
		result.append(waypoint if waypoint is Vector3 else point(waypoint))
	return result


func _markers(positions: Dictionary) -> void:
	for id: String in positions:
		var marker := Marker3D.new()
		marker.name = id.replace(".", "_")
		marker.set_meta("veyr_id", id)
		marker.position = positions[id]
		_anchors.add_child(marker)
		points[id] = marker.position


func _build_ash_field() -> void:
	_strip("AshField", 0, [Vector3(14, 0, 13), Vector3(14, 0, -14)], ASH)
	_strip("GateApproach", 0, [Vector3(14, 0, -14), Vector3(14, 3, -18),
		Vector3(14, 3, -31)], ROCK)
	_parapet("SouthEmbankment", Vector3(0, 0.6, 13), Vector3(14, 1.2, 0.4))
	_box("BrokenCart", Vector3(4.8, 0.45, -8), Vector3(2.4, 0.9, 2.2), WALL)
	_box("GatePierWest", Vector3(-5.6, 4.4, -23.7), Vector3(1.3, 2.8, 2.1), WALL)
	_box("GatePierEast", Vector3(5.6, 4.4, -23.7), Vector3(1.3, 2.8, 2.1), WALL)


func _build_causeway() -> void:
	_strip("Fork", 0, [Vector3(41, 3, -31), Vector3(41, 3, -36)], ROCK, false)
	# Close the fork shoulder except where the three decks leave it.
	_parapet("ForkSouthWest", Vector3(-13.75, 3.5, -31), Vector3(13.5, 1, 0.3))
	_parapet("ForkSouthEast", Vector3(13.75, 3.5, -31), Vector3(13.5, 1, 0.3))
	_parapet("ForkOuterWest", Vector3(-20.5, 3.5, -33.5), Vector3(0.3, 1, 5))
	_parapet("ForkOuterEast", Vector3(20.5, 3.5, -33.5), Vector3(0.3, 1, 5))
	_parapet("ForkNorthWest", Vector3(-7, 3.5, -36), Vector3(9.4, 1, 0.3))
	_parapet("ForkNorthEast", Vector3(7, 3.5, -36), Vector3(9.4, 1, 0.3))

	_strip("Aqueduct", -16, [Vector3(8.6, 3, -36), Vector3(8.6, -2, -44),
		Vector3(8.6, -2, -77)], CANAL)
	_strip("AqueductLedge", -16, [Vector3(8.6, -2, -77), Vector3(8.6, -2, -80.5)], CANAL, false)
	_parapet("LedgeEastParapet", Vector3(-11.7, -1.56, -78.75), Vector3(0.24, 0.95, 3.5))
	_strip("AqueductNorth", -16, [Vector3(8.6, -2, -80.5), Vector3(8.6, -2, -87),
		Vector3(6.4, -2, -88), Vector3(6.4, 5, -102)], CANAL)
	_strip("NorthWeir", 16, [Vector3(8.6, 3, -36), Vector3(8.6, 8, -44),
		Vector3(8.6, 8, -68), Vector3(4.6, 8, -71), Vector3(4.6, 8, -74),
		Vector3(8.6, 8, -76), Vector3(8.6, 8, -87), Vector3(6.4, 8, -88),
		Vector3(6.4, 5, -102)], WEIR)
	_strip("Shortcut", 0, [Vector3(4.6, 3, -36), Vector3(4.6, 5, -101),
		Vector3(4.6, 5, -102)], ROCK)
	_box("A1Cover", point("pillar_a") + Vector3(0, 1.15, 0), Vector3(1.35, 2.3, 1.35), WALL)
	_box("CanalBaffle", Vector3(-13.5, -1.1, -64.5), Vector3(1.4, 1.8, 1.4), WALL)
	_box("A4Cover", point("pillar_a_reverse") + Vector3(0, 1.15, 0), Vector3(1.35, 2.3, 1.35), WALL)
	_box("LeftBridgePier", Vector3(13.4, 8.8, -58), Vector3(1.25, 1.6, 1.25), WALL)
	_box("RightBridgePier", Vector3(18.7, 8.8, -64.5), Vector3(1.25, 1.6, 1.25), WALL)

	# The reservoir is visual. Only the aqueduct ledge and its stone decks bear weight.
	_box("Water", Vector3(-15, -2.85, -67), Vector3(29, 0.12, 60), WATER, false)
	_box("WheelLedge", Vector3(-23, -0.25, -70), Vector3(5, 0.5, 6), CANAL)
	_parapet("WheelFront", Vector3(-22, 0.85, -67), Vector3(6.8, 1.7, 0.4))
	_parapet("WheelLip", Vector3(-25.5, 0.85, -70), Vector3(0.4, 1.7, 6))
	# A2 signalled detour into the gated relic ledge. The upper footprint lands in the ledge.
	_strip("WheelSteps", -23, [Vector3(4.5, 0, -73), Vector3(4.5, -2, -78)], CANAL)
	_box("WheelLanding", Vector3(-20.2, -2.28, -78.4), Vector3(6, 0.56, 3), CANAL)

	_strip("CourtShoulders", 0, [Vector3(39, 5, -102), Vector3(39, 5, -108)], COURT)
	_strip("Court", 0, [Vector3(39, 5, -108), Vector3(18, 5, -113), Vector3(18, 5, -147)], COURT)
	# The court's south edge between and beside the three route mouths.
	for span: Vector2 in [Vector2(-19.5, -19.2), Vector2(-12.8, -2.3), Vector2(2.3, 12.8), Vector2(19.2, 19.5)]:
		_parapet("CourtSouthParapet", Vector3((span.x + span.y) * 0.5, 5.425, -102),
			Vector3(span.y - span.x, 0.95, 0.24))
	_parapet("CourtNorthWallWest", Vector3(-5.9, 6.1, -145.5), Vector3(6.2, 2.2, 0.5))
	_parapet("CourtNorthWallEast", Vector3(5.9, 6.1, -145.5), Vector3(6.2, 2.2, 0.5))
	_parapet("CourtEnd", Vector3(0, 5.55, -147), Vector3(5.6, 1.1, 0.5))
	_route_signal(-6.6, 3, -32.75, 1, TEAL)
	_route_signal(6.6, 3, -32.75, 2, BRASS)
	_route_signal(-16, 3, -34, 1, TEAL)
	_route_signal(16, 3, -34, 2, BRASS)


func _build_foundry() -> void:
	_strip("Foundry", 0, [Vector3(16, 8, 12), Vector3(16, 8, -39.2)], FOUNDRY)
	_strip("FoundryVaultJunction", 0, [Vector3(16, 8, -39.2), Vector3(16, 8, -44.8)], FOUNDRY, false)
	_strip("FoundryApproach", 0, [Vector3(16, 8, -44.8), Vector3(16, 8, -63),
		Vector3(6, 8, -65)], FOUNDRY)
	_parapet("FoundrySouthWall", Vector3(0, 8.5, 12), Vector3(16, 1, 0.4))
	_parapet("VaultLeftRail", Vector3(-8, 8.5, -42), Vector3(0.3, 1, 5.6))
	_box("VaultPassage", Vector3(10.25, 7.6, -42), Vector3(4.5, 0.8, 5.6), FOUNDRY)
	_parapet("VaultPassageSouth", Vector3(10.25, 8.5, -39.2), Vector3(4.5, 1, 0.25))
	_parapet("VaultPassageNorth", Vector3(10.25, 8.5, -44.8), Vector3(4.5, 1, 0.25))
	_strip("Vault", 19.5, [Vector3(14, 8, -36), Vector3(14, 8, -48)], FOUNDRY, false)
	_parapet("VaultEast", Vector3(26.5, 8.7, -42), Vector3(0.4, 1.4, 12))
	_parapet("VaultNorth", Vector3(19.5, 8.7, -48), Vector3(14, 1.4, 0.4))
	_parapet("VaultSouth", Vector3(19.5, 8.7, -36), Vector3(14, 1.4, 0.4))
	_parapet("VaultWestNorth", Vector3(12.5, 8.7, -46.4), Vector3(0.4, 1.4, 3.2))
	_parapet("VaultWestSouth", Vector3(12.5, 8.7, -37.6), Vector3(0.4, 1.4, 3.2))
	_box("ForgeCover", point("pillar_forge") + Vector3(0, 1.15, 0), Vector3(1.4, 2.3, 1.4), WALL)
	_box("ForgeSidePier", Vector3(5.6, 8.69, -6), Vector3(1.08, 1.38, 1.08), WALL)
	_box("Furnace", Vector3(5.9, 9.05, -28), Vector3(2.9, 2.1, 4.3), WALL)
	_box("RedDoorCover", Vector3(3.1, 8.8, -58.3), Vector3(1.3, 1.6, 1.3), WALL)
	_strip("RedRamp", 0, [Vector3(6, 8, -65), Vector3(6, 12, -75), Vector3(6, 12, -79)], FOUNDRY)
	_strip("BannerCourt", 0, [Vector3(6, 12, -79), Vector3(24, 12, -84),
		Vector3(24, 12, -108)], BANNER)
	_parapet("BannerEnd", Vector3(0, 12.55, -108), Vector3(24, 1.1, 0.4))


func _build_light(stage: int) -> void:
	var world := WorldEnvironment.new()
	world.name = "VeyrAtmosphere"
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("282831") if stage == 1 else Color("29232e")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("afc2c7") if stage == 1 else Color("c5a9bb")
	atmosphere.ambient_light_energy = 0.69 if stage == 1 else 0.65
	atmosphere.fog_enabled = true
	atmosphere.fog_mode = Environment.FOG_MODE_DEPTH
	atmosphere.fog_light_color = Color("655965") if stage == 1 else Color("6e5051")
	atmosphere.fog_density = 0.64
	atmosphere.fog_depth_begin = 36.0
	atmosphere.fog_depth_end = 88.0
	world.environment = atmosphere
	_geometry.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "AshLight"
	sun.rotation_degrees = Vector3(-53, -29, 11)
	sun.light_color = Color("f0e4d2") if stage == 1 else Color("ffd09f")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 49.0
	_geometry.add_child(sun)
	if _dressed:
		HeroLight.mount(_geometry, Color("d4e7ed") if stage == 1 else Color("e4c5cd"),
			Color("deb589") if stage == 1 else Color("ffc27b"), Vector2(0.44, 0.93))


func _dress(stage: int) -> void:
	# Imported meshes are visual siblings. Existing footprints stay authoritative.
	_box("ValleyAsh", Vector3(0, -8, -69), Vector3(150, 1, 191), Color("413a44"), false)
	if stage == 1:
		_dress_causeway()
	else:
		_dress_foundry()


func _dress_causeway() -> void:
	_dress_ashfield()
	for step: int in range(5):
		var left: bool = step % 2 == 0
		var print_center := Vector3(-0.8 - (0.17 if left else -0.17), 0.013, 4.48 - step * 0.43)
		_box("AshTrack", print_center, Vector3(0.12, 0.024, 0.24), Color("3e373d"), false)
	_replace("BrokenCart", ASH_CART, Vector3(4.8, 0, -8), 18)
	_replace("GatePierWest", PILLAR, Vector3(-5.6, 3, -23.7), 0, Vector3(0.97, 1.22, 1.3))
	_replace("GatePierEast", PILLAR, Vector3(5.6, 3, -23.7), 0, Vector3(0.97, 1.22, 1.3))
	_replace("A1Cover", PILLAR, point("pillar_a"))
	var a4_art := _replace("A4Cover", PILLAR, point("pillar_a_reverse"))
	ViewCover.mark(_geometry.get_node("A4Cover") as StaticBody3D, a4_art)
	_replace("CanalBaffle", PILLAR, Vector3(-13.5, -2, -64.5), 0, Vector3(1, 0.78, 1))
	_replace("LeftBridgePier", PILLAR, Vector3(13.4, 8, -58), 0, Vector3(0.93, 0.7, 0.93))
	_replace("RightBridgePier", PILLAR, Vector3(18.7, 8, -64.5), 0, Vector3(0.93, 0.7, 0.93))
	_replace("NorthWeirDeck", BRIDGE, Vector3(16, 8, -72.5))
	_module(BROKEN_ARCH, Vector3(-10.9, -0.2, -24.8), -12)
	_module(TOWER, Vector3(10.7, -1.2, -29.6), 22)
	_module(WHEEL, point("wheel"), 90)
	_module(WINCH, point("bridge_winch") + Vector3(0.82, 0, 0.15), -80)
	_module(WINCH, point("bridge_winch_forward") + Vector3(0.83, 0, 0.28), -82)
	_module(BRIDGE_CHAIN, Vector3(13.53, 8, -72.5))
	_module(BRIDGE_CHAIN, Vector3(18.47, 8, -72.5))
	_module(WINCH, point("shortcut_winch") + Vector3(0.65, 0, 0.4), 18)
	_module(WINCH, point("court_winch") + Vector3(0.66, 0, -0.08), -25, Vector3(1.28, 1.28, 1.28))
	_module(BROKEN_ARCH, Vector3(-12.4, 4.15, -125), 8)
	_module(TOWER, Vector3(13.1, 3.4, -131), 17)
	_terrace(Vector3(-12.2, 3.26, -116), Vector2(5.5, 10.4), COURT)
	_terrace(Vector3(12.6, 3.26, -125), Vector2(6.3, 14.2), COURT)
	_terrace(Vector3(-12.7, 2.55, -137), Vector2(6.08, 9.2), COURT)
	_module(BROKEN_ARCH, Vector3(-11.7, 4.42, -113.5), 73, Vector3(0.74, 0.78, 0.74))
	_module(PILLAR, Vector3(-9.85, 4.42, -121.7))
	_module(PILLAR, Vector3(10.1, 4.42, -119.8))
	_module(STANDARD, Vector3(10.55, 4.42, -125.5), 10, Vector3(0.61, 0.61, 0.61))
	_module(ARCH, point("map_exit") + Vector3(0, 0, -0.3))
	for z: float in [-51.0, -62.0, -82.0]:
		_module(ARCH, Vector3(16, 0.95, z), 90, Vector3(1.1, 1.32, 1.1))
	for z: float in [-44.0, -53.0, -62.0, -80.0, -90.0]:
		var deck_y: float = lerpf(3.0, 5.0, (-z - 36.0) / 65.0)
		var support_y: float = (deck_y - 0.8 + 6.2) / 2.3
		_module(PILLAR, Vector3(0, -6.2, z), 0, Vector3(1.24, support_y, 1.24))
	_module(PILLAR, point("waystone_a") + Vector3(0, 0, -1.3), 25, Vector3(0.54, 0.42, 0.54))
	_module(PILLAR, point("waystone_b") + Vector3(0, 0, -1.3), -25, Vector3(0.54, 0.42, 0.54))
	_scree([Vector3(12.7, -1.3, -19), Vector3(-15, -2.65, -26), Vector3(16, -1.6, -27)], 3)
	AqueductMasonry.dress(_geometry)
	AqueductBanks.dress(_geometry, _geometry.get_node("Water") as MeshInstance3D)
	# Preserve original spin and scale on all other outcrops.
	_scree([Vector3(23.5, 0.15, -58), Vector3(25, 0.25, -76), Vector3(24, 1.2, -92),
		Vector3(-22, 1.3, -106), Vector3(13.9, 1.5, -145)], 9)


## The first field is an ash-buried approach, not another tiled combat hall.
## Everything here is decorative and outside the authored 14 m walk span.
func _dress_ashfield() -> void:
	_ash_ruin_bank("AshFieldRuinBankWest", PackedVector2Array([
		Vector2(-7.55,5.0), Vector2(-11.4,5.9), Vector2(-15.4,3.5), Vector2(-15.35,-8.4),
		Vector2(-13.2,-12.65), Vector2(-9.45,-12.2), Vector2(-7.55,-8.8)]))
	_ash_ruin_bank("AshFieldRuinBankEast", PackedVector2Array([
		Vector2(7.85,2.0), Vector2(11.5,3.4), Vector2(15.9,1.8), Vector2(17.1,-7.5),
		Vector2(15.5,-17.0), Vector2(9.1,-16.3), Vector2(7.85,-11.5)]))
	var ruins := Node3D.new()
	ruins.name = "AshFieldRuins"
	_geometry.add_child(ruins)
	# Side-on broken arcade, remnant pillars and small fallen material tell of
	# the old road. Use only the project's existing Veyr stone modules.
	_module(BROKEN_ARCH, Vector3(-10.8, -1.4, 1.2), 86, Vector3(0.75, 0.74, 0.75), ruins)
	_module(BROKEN_ARCH, Vector3(13.0, -1.4, -8.8), -12, Vector3(0.65, 0.58, 0.68), ruins)
	_module(PILLAR, Vector3(-9.1, -1.4, -2.4), 15, Vector3(0.80, 0.74, 0.80), ruins)
	_module(PILLAR, Vector3(10.1, -1.4, -4.9), 72, Vector3(0.75, 0.68, 0.75), ruins)
	_module(OUTCROP, Vector3(-12.5, -1.4, -7.8), 22, Vector3.ONE * 0.55, ruins)
	_module(OUTCROP, Vector3(-9.7, -1.4, -10.3), 105, Vector3.ONE * 0.45, ruins)
	_module(OUTCROP, Vector3(12.0, -1.4, -3.4), 43, Vector3.ONE * 0.58, ruins)
	_module(OUTCROP, Vector3(13.0, -1.4, -12.3), 117, Vector3.ONE * 0.48, ruins)


## Off-road eroded shoulders meet the existing valley, not a floating box.
## Visual mesh only: the innermost toe stays beyond the authored deck and rails.
func _ash_ruin_bank(label: String, outline: PackedVector2Array) -> void:
	var centre := Vector2.ZERO
	for p: Vector2 in outline: centre += p
	centre /= float(outline.size())
	var top := PackedVector3Array()
	var foot := PackedVector3Array()
	for p: Vector2 in outline:
		top.append(Vector3(p.x, -1.4, p.y))
		var toe := p + (p-centre).normalized()*3.7
		toe.x = minf(toe.x,-7.22) if centre.x < 0.0 else maxf(toe.x,7.22)
		foot.append(Vector3(toe.x, -7.49, toe.y))
	var summit := Vector3(centre.x,-1.4,centre.y)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in top.size():
		var j := (i+1)%top.size()
		_ash_bank_face(surface,summit,top[i],top[j],Vector3.UP)
		var outward := (top[i]+top[j])*0.5-summit
		_ash_bank_face(surface,top[i],foot[i],foot[j],outward)
		_ash_bank_face(surface,top[i],foot[j],top[j],outward)
	surface.generate_normals()
	_piece(label, Vector3.ZERO, surface.commit(), null, ASH)


func _ash_bank_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	# Front faces in Godot are clockwise; orient top and slope consistently.
	surface.add_vertex(a)
	if (b-a).cross(c-a).dot(outward) > 0.0:
		surface.add_vertex(c)
		surface.add_vertex(b)
	else:
		surface.add_vertex(b)
		surface.add_vertex(c)


func _dress_foundry() -> void:
	_replace("ForgeCover", PILLAR, point("pillar_forge"))
	_replace("ForgeSidePier", PILLAR, Vector3(5.6, 8, -6), 0, Vector3(0.8, 0.6, 0.8))
	_replace("Furnace", MOLD, Vector3(5.9, 8, -28), 90, Vector3(1.0, 1.16, 1.0))
	_replace("RedDoorCover", PILLAR, Vector3(3.1, 8, -58.3), 0, Vector3(0.95, 0.7, 0.95))
	_module(ARCH, point("map_return"))
	_module(ARCH, point("red_door"), 0, Vector3(1.12, 1, 1))
	_module(GRILLE, Vector3(-7.6, 8, -35.35), 90)
	_module(MOLD, Vector3(7.05, 8, -13.0), 0, Vector3(0.64, 0.85, 0.64))
	_module(MOLD, Vector3(-7.2, 8, -21.4), 30, Vector3(0.58, 0.66, 0.58))
	_module(WINCH, point("machine_stop") + Vector3(0.8, 0, -0.38), 21)
	_module(WINCH, point("vault_winch") + Vector3(0.8, 0, -0.25), -75)
	_terrace(Vector3(10.92, 6.84, -15.4), Vector2(6.2, 14.0), FOUNDRY)
	_terrace(Vector3(-10.64, 6.84, -20.6), Vector2(5.82, 13.2), FOUNDRY)
	_module(TRIP_HAMMER, Vector3(9.65, 8, -15.0), 0, Vector3(0.97, 1.0, 1.0))
	_module(FURNACE_STACK, Vector3(10.33, 8, -22.35), 12)
	_module(FURNACE_STACK, Vector3(-10.25, 8, -16.80), 155, Vector3(0.92, 1.0, 0.92))
	_module(BROKEN_ARCH, Vector3(-10.3, 8, -23.2), 87, Vector3(0.9, 0.9, 0.9))
	_ritual_floor(Vector3(0, 12, -94))
	_terrace(Vector3(-14.88, 10.09, -98.9), Vector2(7.02, 16.35), BANNER)
	_terrace(Vector3(14.3, 10.09, -96.3), Vector2(6.35, 18), BANNER)
	_module(PILLAR, Vector3(-12.89, 11.25, -90.3), 0, Vector3(1.0, 1.15, 1.0))
	_module(PILLAR, Vector3(12.9, 11.28, -92.6), 0, Vector3(1.0, 1.15, 1.0))
	_module(STANDARD, point("banner"))
	_module(TOWER, Vector3(-14, 9, -95), -11)
	_module(BROKEN_ARCH, Vector3(15.8, 9, -99), -24)
	_module(STANDARD, Vector3(-12.6, 11.25, -105), -5, Vector3(0.7, 0.7, 0.7))
	_module(STANDARD, Vector3(12.6, 11.25, -105), 12, Vector3(0.7, 0.7, 0.7))
	_scree([Vector3(-12, 4.9, 2), Vector3(13, 4.4, -12), Vector3(-12, 5.2, -24),
		Vector3(14, 5.5, -28), Vector3(-13, 5.4, -46), Vector3(25, 5.9, -52),
		Vector3(11, 5.15, -64), Vector3(11.5, 7.3, -81), Vector3(-11, 7.0, -84)])
	for flowers: Vector3 in [Vector3(-2, 12, -105.5), Vector3(1.6, 12, -105.7),
			Vector3(2.3, 12, -104.7), Vector3(-1.7, 12, -103.4)]:
		_module(FLOWERS, flowers, flowers.x * 51)
	_glow(Vector3(6.05, 9.46, -28), Color("ffab66"), 0.95)
	_glow(Vector3(-5.8, 9.07, -17.8), Color("f1a761"), 0.65)
	_glow(Vector3(9.17, 9.54, -15.65), Color("ffb46d"), 0.83)


func _terrace(base: Vector3, footprint: Vector2, cap_color: Color) -> void:
	_box("TerraceFoundation", base, Vector3(footprint.x, 1.52, footprint.y), WALL, false)
	_box("TerraceCourse", base + 0.75 * Vector3.UP, Vector3(footprint.x - 0.37, 0.43, footprint.y - 0.37), ROCK, false)
	_box("TerraceCap", base + 1.05 * Vector3.UP, Vector3(footprint.x - 0.56, 0.22, footprint.y - 0.56), cap_color, false)


func _ritual_floor(at: Vector3) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(18, 18)
	var material := ShaderMaterial.new()
	material.shader = RITUAL_INLAY
	var mark := MeshInstance3D.new()
	mark.name = "BellRiteInlay"
	mark.mesh = mesh
	mark.material_override = material
	mark.position = at + Vector3.UP * 0.016
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geometry.add_child(mark)


func _scree(positions: Array[Vector3], first_index: int = 0) -> void:
	for index: int in range(positions.size()):
		var original_index := index + first_index
		var scale_factor: float = 1.5 + (original_index % 4) * 0.18
		_module(OUTCROP, positions[index], original_index * 47.0, Vector3.ONE * scale_factor)


func _glow(at: Vector3, color: Color, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 7.2
	_geometry.add_child(lamp)


func _replace(block: String, scene: PackedScene, at: Vector3, yaw: float = 0.0,
		size: Vector3 = Vector3.ONE) -> Node3D:
	var body: StaticBody3D = _geometry.get_node(block)
	var old_mesh: MeshInstance3D = body.get_child(0)
	old_mesh.hide()
	return _module(scene, at, yaw, size)


func _module(scene: PackedScene, at: Vector3, yaw: float = 0.0, size: Vector3 = Vector3.ONE, parent: Node3D = null) -> Node3D:
	var visual: Node3D = scene.instantiate()
	visual.position = at
	visual.rotation_degrees.y = yaw
	visual.scale = size
	var host := _geometry if parent == null else parent
	host.add_child(visual, true)
	return visual


func _route_signal(x: float, y: float, z: float, bars: int, color: Color) -> void:
	for index: int in range(bars):
		var bar_x: float = x + (index - (bars - 1) * 0.5) * 0.6
		_box("RouteStroke", Vector3(bar_x, y + 0.012, z), Vector3(0.28, 0.024, 2.4), color, false)


## Cross-sections are (width, surface height, z); adjacent sections share exact endpoints.
func _strip(label: String, x: float, sections: Array[Vector3], color: Color, rails: bool = true) -> void:
	for index: int in range(sections.size() - 1):
		var start: Vector3 = sections[index]
		var finish: Vector3 = sections[index + 1]
		var deck_name: String = "NorthWeirDeck" if label == "NorthWeir" and start.z == -71 else label
		_prism(deck_name, x, x, start, finish, 0.8, color)
		if rails:
			for side: float in [-1.0, 1.0]:
				var start_rail := Vector3(0.24, start.y + 0.9, start.z)
				var finish_rail := Vector3(0.24, finish.y + 0.9, finish.z)
				_prism(label + "Parapet", x + side * start.x * 0.5, x + side * finish.x * 0.5,
					start_rail, finish_rail, 0.95, WALL)
				var rise: Vector3 = Vector3.UP * FENCE_HEIGHT
				_fence(_prism_points(x + side * start.x * 0.5, x + side * finish.x * 0.5,
						start_rail + rise, finish_rail + rise, FENCE_HEIGHT))
		if _dressed and STONE_INLAYS.has(color) and deck_name != "NorthWeirDeck":
			_lane_inlay(label, x, start, finish, STONE_INLAYS[color])


func _lane_inlay(label: String, x: float, start: Vector3, finish: Vector3, color: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var edge_start: float = x + side * (start.x * 0.5 - 0.33)
		var edge_finish: float = x + side * (finish.x * 0.5 - 0.33)
		var start_left := Vector3(edge_start - 0.045, start.y + 0.009, start.z)
		var finish_left := Vector3(edge_finish - 0.045, finish.y + 0.009, finish.z)
		var bar_width: Vector3 = 0.09 * Vector3.RIGHT
		for vertex: Vector3 in [start_left, finish_left, finish_left + bar_width,
				start_left, finish_left + bar_width, start_left + bar_width]:
			surface.add_vertex(vertex)
		var span: float = start.z - finish.z
		for tick: int in range(1, floori(span / 1.72) + 1):
			var base: Vector3 = start_left.lerp(finish_left, tick * 1.67 / span)
			var along: Vector3 = (finish_left - start_left).normalized() * 0.07
			var lead: Vector3 = base - along
			var tail: Vector3 = base + along
			var tip: Vector3 = base + Vector3(-side * 0.26, 0, 0)
			for vertex: Vector3 in ([lead, tail, tip] if side < 0.0 else [lead, tip, tail]):
				surface.add_vertex(vertex)
	surface.generate_normals()
	_piece(label + "Engraving", Vector3.ZERO, surface.commit(), null, color)


func _prism(label: String, start_x: float, finish_x: float, start: Vector3, finish: Vector3,
		depth: float, color: Color) -> void:
	var vertices: PackedVector3Array = _prism_points(start_x, finish_x, start, finish, depth)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Godot front faces use clockwise winding.
	for face: Vector4i in [Vector4i(0, 3, 2, 1), Vector4i(4, 5, 6, 7), Vector4i(0, 1, 5, 4),
			Vector4i(1, 2, 6, 5), Vector4i(2, 3, 7, 6), Vector4i(3, 0, 4, 7)]:
		surface.set_smooth_group(-1)
		for index: int in [face.x, face.y, face.z, face.x, face.z, face.w]:
			surface.add_vertex(vertices[index])
	surface.generate_normals()
	var shape := ConvexPolygonShape3D.new()
	shape.points = vertices
	_piece(label, Vector3.ZERO, surface.commit(), shape, color)


## Top face first (four corners), then the same corners `depth` lower.
func _prism_points(start_x: float, finish_x: float, start: Vector3, finish: Vector3,
		depth: float) -> PackedVector3Array:
	var vertices := PackedVector3Array([
		Vector3(start_x - start.x * 0.5, start.y, start.z),
		Vector3(start_x + start.x * 0.5, start.y, start.z),
		Vector3(finish_x + finish.x * 0.5, finish.y, finish.z),
		Vector3(finish_x - finish.x * 0.5, finish.y, finish.z),
	])
	for corner: int in range(4):
		vertices.append(vertices[corner] - Vector3.UP * depth)
	return vertices


## A visible wall with the same unseen player wall above it as the deck rails.
func _parapet(label: String, center: Vector3, size: Vector3) -> void:
	_box(label, center, size, WALL)
	var top: Vector3 = center + Vector3.UP * (size.y * 0.5 + FENCE_HEIGHT)
	_fence(_prism_points(center.x, center.x, Vector3(size.x, top.y, top.z + size.z * 0.5),
		Vector3(size.x, top.y, top.z - size.z * 0.5), FENCE_HEIGHT))


func _fence(corners: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.name = "PlayerFence"
	body.collision_layer = PLAYER_FENCE_LAYER
	body.collision_mask = 0
	var shape := ConvexPolygonShape3D.new()
	shape.points = corners
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	_geometry.add_child(body, true)


func _box(label: String, center: Vector3, size: Vector3, color: Color, solid: bool = true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape: BoxShape3D
	if solid:
		shape = BoxShape3D.new()
		shape.size = size
	_piece(label, center, mesh, shape, color)


func _piece(label: String, center: Vector3, mesh: Mesh, shape: Shape3D, color: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(color)
	if shape == null:
		visual.name = label
		visual.position = center
		_geometry.add_child(visual, true)
		return
	var body := StaticBody3D.new()
	body.name = label
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	_geometry.add_child(body, true)
	body.add_child(visual)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _material(color: Color) -> Material:
	if not _materials.has(color):
		if color == ASH and _dressed:
			var ashfield := ShaderMaterial.new()
			ashfield.shader = ASHFIELD_GROUND
			ashfield.set_shader_parameter("lane_color", Color("57524d"))
			ashfield.set_shader_parameter("shoulder_color", Color("42403e"))
			ashfield.set_shader_parameter("buried_stone", Color("6c6459"))
			_materials[color] = ashfield
		elif color == WATER:
			var water := ShaderMaterial.new()
			water.shader = RESERVOIR
			_materials[color] = water
		elif color in [ROCK, CANAL, WEIR, COURT, FOUNDRY, BANNER, WALL]:
			var stone := ShaderMaterial.new()
			stone.shader = AQUEDUCT_STONE if color == CANAL else STONEWORK
			stone.set_shader_parameter("stone_color", color)
			stone.set_shader_parameter("deposit_color", STONE_DEPOSITS.get(color, Color("3c3841")))
			_materials[color] = stone
		else:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.91
			_materials[color] = material
	return _materials[color]
